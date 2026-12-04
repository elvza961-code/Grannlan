-- GrannLån core schema: profiles, private locations, points catalog, listings,
-- loans, and the points ledger.
--
-- Rules (agreed with product owner):
--   * Every user gets 10 starting points (signup_grant) once, when their
--     email or phone is first verified.
--   * Points are charged per loan, not per day. The price comes from the
--     item type in the catalog and is copied onto the listing and the loan.
--   * Each user has available and held points. On accept, the cost moves
--     from the borrower's available to held. It is released back if the loan
--     is cancelled before handover, and paid out (borrower held -> lender
--     available) when both parties confirm the return, or automatically 48
--     hours after the lender confirms if the borrower hasn't objected.
--   * See docs/qa/loan-state-machine.md for the QA state machine; status
--     names here follow it, plus return_pending for the 48 h window.
--   * Search only shows listings within 5 km. Exact home locations are never
--     readable by other users; search returns rounded distance and an
--     approximate map position.
--
-- All state changes to loans and points go through security-definer RPC
-- functions (see 20261204220100_loan_flow.sql). Clients cannot write to
-- loans, point_transactions or points_balance directly.

create extension if not exists btree_gist with schema extensions;

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
create type public.item_condition as enum ('new', 'good', 'used', 'worn');
create type public.listing_status as enum ('active', 'paused', 'removed');
create type public.loan_status as enum (
  'requested',      -- borrower asked, waiting for lender (expires after 48 h)
  'accepted',       -- lender accepted, borrower's points are held
  'on_loan',        -- both confirmed handover, item is with borrower
  'return_pending', -- lender confirmed return; paid when borrower confirms or after 48 h
  'returned',       -- return confirmed, points paid out to lender
  'closed',         -- both rated, or 14 days passed (ratings PR)
  'declined',       -- lender said no
  'cancelled',      -- cancelled before handover (held points released)
  'expired',        -- request not answered within 48 h
  'disputed',       -- a party objected; points stay held until support resolves
  'lost'            -- support resolved a dispute as lost/damaged
);
create type public.point_tx_kind as enum (
  'signup_grant', -- +10 available, once, on first verification
  'hold',         -- borrower: available -> held, on accept
  'release',      -- borrower: held -> available, on cancel or dispute refund
  'payout',       -- borrower held -cost and lender available +cost (two rows)
  'bonus',        -- monthly top-up, first listings (later: 5-star return, invites)
  'admin_adjust'  -- manual correction by support, with reason and actor
);

-- ---------------------------------------------------------------------------
-- Profiles
-- ---------------------------------------------------------------------------
create table public.profiles (
  id               uuid primary key references auth.users (id) on delete cascade,
  display_name     text not null default '' check (char_length(display_name) <= 60),
  avatar_url       text,
  bio              text check (char_length(bio) <= 500),
  -- Cached from the ledger; changed only by apply_points().
  points_available integer not null default 0 check (points_available >= 0),
  points_held      integer not null default 0 check (points_held >= 0),
  -- Verification flags. Set by auth hooks / service role, never by the user.
  email_verified   boolean not null default false,
  phone_verified   boolean not null default false,
  bankid_verified  boolean not null default false,
  locale           text not null default 'sv' check (locale in ('sv', 'en')),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
comment on table public.profiles is 'Public profile. points_available/points_held are maintained only by apply_points().';

-- Exact home location: only the owner can read or write it.
create table public.user_locations (
  user_id     uuid primary key references public.profiles (id) on delete cascade,
  lat         double precision not null check (lat between -90 and 90),
  lng         double precision not null check (lng between -180 and 180),
  updated_at  timestamptz not null default now()
);
create index user_locations_lat_lng_idx on public.user_locations (lat, lng);

create table public.blocks (
  blocker_id  uuid not null references public.profiles (id) on delete cascade,
  blocked_id  uuid not null references public.profiles (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

-- ---------------------------------------------------------------------------
-- Points catalog
-- ---------------------------------------------------------------------------
create table public.item_categories (
  slug     text primary key,
  name_sv  text not null,
  name_en  text not null,
  sort     integer not null default 0
);

create table public.item_types (
  slug      text primary key,
  category  text not null references public.item_categories (slug),
  name_sv   text not null,
  name_en   text not null,
  points    integer not null check (points between 1 and 100)
);
create index item_types_category_idx on public.item_types (category);

-- ---------------------------------------------------------------------------
-- Listings
-- ---------------------------------------------------------------------------
create table public.listings (
  id              uuid primary key default gen_random_uuid(),
  owner_id        uuid not null references public.profiles (id) on delete cascade,
  item_type       text not null references public.item_types (slug),
  title           text not null check (char_length(title) between 2 and 80),
  description     text not null default '' check (char_length(description) <= 2000),
  condition       public.item_condition not null default 'good',
  -- Storage paths in the listing-photos bucket: "<owner_id>/<listing_id>/<file>".
  -- The client generates the listing id, uploads photos, then inserts.
  photo_paths     text[] not null check (cardinality(photo_paths) between 1 and 8),
  -- Always the catalog value (set by listings_guard; a different value is rejected).
  points_cost     integer not null,
  -- Owner's estimate, shown to borrowers. No upper limit (product decision);
  -- lost items go through the dispute process.
  estimated_value_sek integer not null check (estimated_value_sek between 0 and 10000000),
  status          public.listing_status not null default 'active',
  available_from  date not null,
  available_to    date not null,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  check (available_to >= available_from)
);
create index listings_owner_idx on public.listings (owner_id);
create index listings_status_type_idx on public.listings (status, item_type);

-- ---------------------------------------------------------------------------
-- Loans
-- ---------------------------------------------------------------------------
create table public.loans (
  id                         uuid primary key default gen_random_uuid(),
  listing_id                 uuid not null references public.listings (id) on delete restrict,
  borrower_id                uuid not null references public.profiles (id) on delete restrict,
  lender_id                  uuid not null references public.profiles (id) on delete restrict,
  start_date                 date not null,
  end_date                   date not null,
  points_cost                integer not null check (points_cost > 0),
  status                     public.loan_status not null default 'requested',
  message                    text check (char_length(message) <= 1000),
  expires_at                 timestamptz not null default now() + interval '48 hours',
  borrower_handover_at       timestamptz,
  lender_handover_at         timestamptz,
  borrower_return_at         timestamptz,
  lender_return_at           timestamptz,
  disputed_at                timestamptz,
  disputed_by                uuid references public.profiles (id),
  dispute_reason             text check (char_length(dispute_reason) <= 1000),
  returned_at                timestamptz,
  decided_at                 timestamptz,
  cancelled_by               uuid references public.profiles (id),
  created_at                 timestamptz not null default now(),
  updated_at                 timestamptz not null default now(),
  check (end_date >= start_date),
  check (borrower_id <> lender_id),
  -- An item can only be committed to one loan at a time.
  constraint loans_no_overlap exclude using gist (
    listing_id with =,
    daterange(start_date, end_date, '[]') with &&
  ) where (status in ('accepted', 'on_loan', 'disputed'))
);
create index loans_borrower_idx on public.loans (borrower_id, status);
create index loans_lender_idx on public.loans (lender_id, status);
create index loans_listing_idx on public.loans (listing_id, status);

-- ---------------------------------------------------------------------------
-- Points ledger (append-only)
-- ---------------------------------------------------------------------------
create table public.point_transactions (
  id               bigint generated always as identity primary key,
  user_id          uuid references public.profiles (id) on delete set null, -- null after GDPR deletion
  loan_id          uuid references public.loans (id) on delete set null,
  kind             public.point_tx_kind not null,
  delta_available  integer not null,
  delta_held       integer not null,
  available_after  integer not null check (available_after >= 0),
  held_after       integer not null check (held_after >= 0),
  -- Points not credited because the balance cap (100) was reached.
  forfeited        integer not null default 0 check (forfeited >= 0),
  -- Idempotency key for bonuses, e.g. 'topup:2026-12' or 'first_listing:2'.
  bonus_key        text,
  actor_id         uuid,            -- who caused it (null = system job)
  note             text,
  created_at       timestamptz not null default now(),
  check (delta_available <> 0 or delta_held <> 0 or forfeited <> 0),
  check ((kind = 'bonus') = (bonus_key is not null)),
  check (kind <> 'admin_adjust' or note is not null)
);
create index point_transactions_user_idx on public.point_transactions (user_id, created_at desc);
-- Each ledger effect happens at most once per loan and user (idempotency).
create unique index point_transactions_once_per_loan
  on public.point_transactions (loan_id, user_id, kind)
  where loan_id is not null and kind in ('hold', 'release', 'payout');
create unique index point_transactions_one_signup_grant
  on public.point_transactions (user_id) where kind = 'signup_grant';
create unique index point_transactions_one_bonus_per_key
  on public.point_transactions (user_id, bonus_key) where bonus_key is not null;

-- Append-only, also for the service role.
create or replace function public.point_transactions_immutable()
returns trigger language plpgsql as $$
begin
  -- Allow only the GDPR anonymisation (user_id -> null).
  if tg_op = 'UPDATE' and new.user_id is null
     and (new.id, new.loan_id, new.kind, new.delta_available, new.delta_held,
          new.available_after, new.held_after, new.forfeited, new.bonus_key, new.created_at)
         is not distinct from
         (old.id, old.loan_id, old.kind, old.delta_available, old.delta_held,
          old.available_after, old.held_after, old.forfeited, old.bonus_key, old.created_at) then
    return new;
  end if;
  raise exception 'ledger_is_append_only';
end $$;
create trigger point_transactions_no_update before update or delete on public.point_transactions
  for each row execute function public.point_transactions_immutable();

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger profiles_touch before update on public.profiles
  for each row execute function public.touch_updated_at();
create trigger listings_touch before update on public.listings
  for each row execute function public.touch_updated_at();
create trigger loans_touch before update on public.loans
  for each row execute function public.touch_updated_at();

-- Highest balance (available + held) a user can earn up to. Earnings (signup grant,
-- payouts, bonuses) above it are forfeited and recorded on the ledger row,
-- so the economy can't pile up with a few lenders. Released holds and
-- support adjustments are not capped.
create or replace function public.max_points_balance()
returns integer language sql immutable as $$ select 100 $$;

-- The single place that changes a user's points. Updates the cached
-- available/held on the profile and appends the ledger row in the same
-- transaction. The CHECK constraints make any overdraft fail.
create or replace function public.apply_points(
  p_user uuid, p_kind public.point_tx_kind,
  p_delta_available integer, p_delta_held integer,
  p_loan uuid default null, p_note text default null,
  p_bonus_key text default null
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_available integer;
  v_held      integer;
  v_forfeited integer := 0;
begin
  if p_kind in ('signup_grant', 'payout', 'bonus') and p_delta_available > 0 then
    select points_available, points_held into v_available, v_held from public.profiles where id = p_user for update;
    v_forfeited := greatest(0, least(p_delta_available,
                                     v_available + v_held + p_delta_available - public.max_points_balance()));
    p_delta_available := p_delta_available - v_forfeited;
  end if;

  update public.profiles
     set points_available = points_available + p_delta_available,
         points_held      = points_held + p_delta_held
   where id = p_user
  returning points_available, points_held into v_available, v_held;

  if not found then
    raise exception 'profile_not_found';
  end if;

  insert into public.point_transactions
    (user_id, loan_id, kind, delta_available, delta_held, available_after, held_after,
     forfeited, bonus_key, actor_id, note)
  values
    (p_user, p_loan, p_kind, p_delta_available, p_delta_held, v_available, v_held,
     v_forfeited, p_bonus_key, auth.uid(), p_note);
exception when check_violation then
  raise exception 'insufficient_points';
end $$;
revoke all on function public.apply_points(uuid, public.point_tx_kind, integer, integer, uuid, text, text)
  from public, anon, authenticated;

-- Points that can be granted or adjusted by support (service role) only.
create or replace function public.admin_adjust_points(p_user uuid, p_delta integer, p_reason text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if p_reason is null or btrim(p_reason) = '' then raise exception 'reason_required'; end if;
  perform public.apply_points(p_user, 'admin_adjust', p_delta, 0, null, p_reason);
end $$;
revoke all on function public.admin_adjust_points(uuid, integer, text) from public, anon, authenticated;


-- "Today" in Sweden. Dates in the app are local Swedish dates, so date rules
-- must not use UTC public.today() (off by one around midnight, AC-DATE-7).
create or replace function public.today()
returns date language sql stable as $$ select (now() at time zone 'Europe/Stockholm')::date $$;

-- Great-circle distance in km.
create or replace function public.distance_km(lat1 double precision, lng1 double precision,
                                              lat2 double precision, lng2 double precision)
returns double precision language sql immutable parallel safe as $$
  select 2 * 6371.0088 * asin(sqrt(
    power(sin(radians(lat2 - lat1) / 2), 2) +
    cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lng2 - lng1) / 2), 2)
  ));
$$;

-- Grants the 10 starting points once, the first time the user is verified.
create or replace function public.grant_signup_points(p_user uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from public.point_transactions
                  where user_id = p_user and kind = 'signup_grant') then
    perform public.apply_points(p_user, 'signup_grant', 10, 0, null, 'Startpoäng');
  end if;
end $$;
revoke all on function public.grant_signup_points(uuid) from public, anon, authenticated;

-- New auth user -> profile. Points are granted at verification, not here.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, display_name, email_verified, phone_verified, locale)
  values (
    new.id,
    left(btrim(coalesce(new.raw_user_meta_data ->> 'display_name', '')), 60),
    new.email_confirmed_at is not null,
    new.phone_confirmed_at is not null,
    case when new.raw_user_meta_data ->> 'locale' = 'en' then 'en' else 'sv' end
  );
  if new.email_confirmed_at is not null or new.phone_confirmed_at is not null then
    perform public.grant_signup_points(new.id);
  end if;
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Keep verification flags in sync when Supabase Auth confirms email/phone,
-- and grant starting points on first verification.
create or replace function public.handle_auth_user_verified()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  update public.profiles
     set email_verified = new.email_confirmed_at is not null,
         phone_verified = new.phone_confirmed_at is not null
   where id = new.id;
  if new.email_confirmed_at is not null or new.phone_confirmed_at is not null then
    perform public.grant_signup_points(new.id);
  end if;
  return new;
end $$;

create trigger on_auth_user_verified
  after update of email_confirmed_at, phone_confirmed_at on auth.users
  for each row execute function public.handle_auth_user_verified();

create or replace function public.is_verified(p_user uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select email_verified or phone_verified or bankid_verified
                     from public.profiles where id = p_user), false);
$$;

-- Listing rules enforced for every write:
--   * the price is the catalog value; a client-sent different value is rejected
--   * only verified users can list, availability starts today or later
--   * ownership can't change; a listing with an accepted or on-loan loan
--     can be paused but not removed
create or replace function public.listings_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_points integer;
begin
  select points into v_points from public.item_types where slug = new.item_type;
  if v_points is null then raise exception 'unknown_item_type'; end if;

  if tg_op = 'INSERT' then
    if not public.is_verified(new.owner_id) then raise exception 'verification_required'; end if;
    if new.points_cost is not null and new.points_cost <> v_points then
      raise exception 'points_cost_mismatch';
    end if;
    if new.available_from < public.today() then raise exception 'start_in_past'; end if;
  else
    new.owner_id := old.owner_id;
    if new.points_cost is distinct from old.points_cost and new.points_cost <> v_points then
      raise exception 'points_cost_mismatch';
    end if;
    if new.available_from is distinct from old.available_from and new.available_from < public.today() then
      raise exception 'start_in_past';
    end if;
    if new.status = 'removed' and old.status <> 'removed' and exists (
         select 1 from public.loans where listing_id = new.id and status in ('accepted', 'on_loan', 'disputed')) then
      raise exception 'listing_has_active_loan';
    end if;
  end if;

  new.points_cost := v_points;
  if exists (select 1 from unnest(new.photo_paths) p where p not like new.owner_id::text || '/%') then
    raise exception 'invalid_photo_path';
  end if;
  return new;
end $$;

create trigger listings_guard before insert or update on public.listings
  for each row execute function public.listings_guard();

-- Users can't edit their own points or verification flags.
create or replace function public.profiles_guard()
returns trigger language plpgsql as $$
begin
  if current_user in ('authenticated', 'anon') then
    new.points_available := old.points_available;
    new.points_held      := old.points_held;
    new.email_verified   := old.email_verified;
    new.phone_verified   := old.phone_verified;
    new.bankid_verified  := old.bankid_verified;
  end if;
  return new;
end $$;

create trigger profiles_guard before update on public.profiles
  for each row execute function public.profiles_guard();

-- ---------------------------------------------------------------------------
-- Row level security
-- ---------------------------------------------------------------------------
alter table public.profiles            enable row level security;
alter table public.user_locations      enable row level security;
alter table public.blocks              enable row level security;
alter table public.item_categories     enable row level security;
alter table public.item_types          enable row level security;
alter table public.listings            enable row level security;
alter table public.loans               enable row level security;
alter table public.point_transactions  enable row level security;

-- Profiles: you read and edit your own row. Others see public_profiles.
create policy profiles_read_own on public.profiles for select to authenticated using (id = auth.uid());
create policy profiles_update_own on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- Locations: owner only.
create policy user_locations_own on public.user_locations for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Blocks: you see and manage your own blocks.
create policy blocks_own on public.blocks for all to authenticated
  using (blocker_id = auth.uid()) with check (blocker_id = auth.uid());

-- Catalog: readable by everyone (also before sign-in, for the onboarding screens).
create policy item_categories_read on public.item_categories for select to anon, authenticated using (true);
create policy item_types_read on public.item_types for select to anon, authenticated using (true);

-- Listings: direct reads are limited to your own listings and listings you
-- have a loan on. Browsing goes through search_listings/get_listing, which
-- apply the distance limit and blocks.
create policy listings_read on public.listings for select to authenticated
  using (owner_id = auth.uid()
         or exists (select 1 from public.loans lo
                     where lo.listing_id = listings.id and lo.borrower_id = auth.uid()));
create policy listings_insert_own on public.listings for insert to authenticated
  with check (owner_id = auth.uid());
create policy listings_update_own on public.listings for update to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
-- No delete policy: owners set status = 'removed' so loan history stays intact.

-- Loans: parties can read; writes only through RPC functions.
create policy loans_read_party on public.loans for select to authenticated
  using (auth.uid() in (borrower_id, lender_id));

-- Ledger: you see your own transactions.
create policy point_transactions_read_own on public.point_transactions for select to authenticated
  using (user_id = auth.uid());

-- What other users may see about a person: no points, no contact details.
create view public.public_profiles as
  select p.id, p.display_name, p.avatar_url, p.bio,
         (p.email_verified or p.phone_verified or p.bankid_verified) as is_verified,
         p.bankid_verified, p.created_at
    from public.profiles p;
comment on view public.public_profiles is 'Public profile fields for other users. Ratings are added with the ratings feature.';
revoke all on public.public_profiles from anon, public;
grant select on public.public_profiles to authenticated;

-- Column-level hardening on top of RLS.
revoke insert, update, delete on public.loans, public.point_transactions from anon, authenticated;
revoke insert, delete on public.profiles from anon, authenticated;
revoke insert, update, delete on public.item_types, public.item_categories from anon, authenticated;

-- ---------------------------------------------------------------------------
-- Storage bucket for listing photos (public read, owner-scoped writes:
-- path must start with the uploader's user id, e.g. "<uid>/<listing>/1.jpg").
-- ---------------------------------------------------------------------------
do $$
begin
  if exists (select 1 from pg_namespace where nspname = 'storage') then
    insert into storage.buckets (id, name, public)
    values ('listing-photos', 'listing-photos', true)
    on conflict (id) do nothing;

    execute $p$
      create policy listing_photos_insert_own on storage.objects for insert to authenticated
        with check (bucket_id = 'listing-photos' and (storage.foldername(name))[1] = auth.uid()::text)
    $p$;
    execute $p$
      create policy listing_photos_delete_own on storage.objects for delete to authenticated
        using (bucket_id = 'listing-photos' and (storage.foldername(name))[1] = auth.uid()::text)
    $p$;
  end if;
end $$;
