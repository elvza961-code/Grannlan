-- Search and loan flow RPCs.
--
-- Errors are raised with a stable machine-readable message (e.g.
-- 'insufficient_points') so the app can map them to Swedish/English copy.
-- Invalid transitions raise 'invalid_status' (the app treats it as 409).
-- Repeating a call that already took effect (double tap, retry) returns the
-- loan unchanged and never applies a ledger effect twice.
--
-- Loan lifecycle (matches docs/qa/loan-state-machine.md):
--   requested --lender accepts--> accepted            HOLD borrower available -> held
--   requested --lender declines--> declined
--   requested --borrower cancels--> cancelled
--   requested --48 h unanswered--> expired            (settle job)
--   accepted --either cancels--> cancelled            RELEASE held -> available
--   accepted --no handover by start + 48 h--> cancelled RELEASE (settle job)
--   accepted --both confirm handover--> on_loan
--   on_loan --both confirm return--> returned         PAYOUT borrower held -> lender available
--   on_loan --lender confirms return--> return_pending
--   return_pending --borrower confirms--> returned    PAYOUT
--   return_pending --48 h, no objection--> returned   PAYOUT (settle job)
--   on_loan --either disputes--> disputed
--   return_pending --borrower disputes within 48 h--> disputed
--   disputed --support--> returned | lost             PAYOUT, or RELEASE if refunded

-- Distance rules. Keep in sync with MAX_DISTANCE_KM and pickAutoRadius in packages/shared/src.
create or replace function public.max_distance_km()
returns numeric language sql immutable as $$ select 10.0::numeric $$;

-- Auto radius: the smallest of these that shows at least auto_radius_min_items().
create or replace function public.auto_radius_steps_km()
returns numeric[] language sql immutable as $$ select array[0.5, 1, 2, 5, 10]::numeric[] $$;

create or replace function public.auto_radius_min_items()
returns integer language sql immutable as $$ select 20 $$;

create or replace function public.return_objection_window()
returns interval language sql immutable as $$ select interval '48 hours' $$;

-- ---------------------------------------------------------------------------
-- Location
-- ---------------------------------------------------------------------------
create or replace function public.set_home_location(p_lat double precision, p_lng double precision)
returns void language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'not_authenticated'; end if;
  insert into public.user_locations (user_id, lat, lng)
  values (v_uid, p_lat, p_lng)
  on conflict (user_id) do update set lat = excluded.lat, lng = excluded.lng, updated_at = now();
end $$;

-- Stable pseudo-random offset of 150-400 m per listing, so the map never
-- shows the real address and repeated requests can't be averaged out.
create or replace function public.fuzz_point(p_id uuid, p_lat double precision, p_lng double precision,
                                             out lat double precision, out lng double precision)
language plpgsql immutable as $$
declare
  h      text := md5(p_id::text);
  angle  double precision := ((('x' || substr(h, 1, 8))::bit(32)::bigint & 4294967295) / 4294967296.0) * 2 * pi();
  meters double precision := 150 + ((('x' || substr(h, 9, 8))::bit(32)::bigint & 4294967295) / 4294967296.0) * 250;
begin
  lat := p_lat + (meters * cos(angle)) / 111320.0;
  lng := p_lng + (meters * sin(angle)) / (111320.0 * greatest(cos(radians(p_lat)), 0.01));
end $$;

-- ---------------------------------------------------------------------------
-- Search
-- ---------------------------------------------------------------------------
-- Active listings from other users near the caller's home. With p_max_km
-- the radius is that value clamped to 0.1 km..max_distance_km() (inclusive).
-- Without it ("auto"), the radius is the smallest auto_radius_steps_km()
-- step that has at least auto_radius_min_items() matches, else the max.
-- The chosen radius is returned in radius_km on every row.
-- With p_from/p_to, only listings whose availability fully contains the
-- range and that aren't lent out in it. Distance is rounded to 0.1 km; the
-- map point is fuzzed (fuzz_point).
create or replace function public.search_listings(
  p_query      text    default null,
  p_item_type  text    default null,
  p_category   text    default null,
  p_from       date    default null,
  p_to         date    default null,
  p_max_km     numeric default null,
  p_limit      integer default 50,
  p_offset     integer default 0
)
returns table (
  id                   uuid,
  title                text,
  description          text,
  item_type            text,
  category             text,
  condition            public.item_condition,
  photo_paths          text[],
  points_cost          integer,
  estimated_value_sek  integer,
  available_from       date,
  available_to         date,
  owner_id             uuid,
  owner_name           text,
  owner_avatar         text,
  distance_km          numeric,
  approx_lat           double precision,
  approx_lng           double precision,
  created_at           timestamptz,
  radius_km            numeric
)
language plpgsql stable security definer set search_path = public as $$
declare
  v_uid   uuid := auth.uid();
  v_lat   double precision;
  v_lng   double precision;
  v_max   double precision := public.max_distance_km();
  v_km    double precision := case when p_max_km is null then v_max
                                   else least(greatest(p_max_km, 0.1), v_max) end;
  v_dlat  double precision;
  v_dlng  double precision;
  v_from  date := coalesce(p_from, p_to);
  v_to    date := coalesce(p_to, p_from);
  -- Escape LIKE wildcards so "%" or "_" in the query match literally.
  v_q     text := replace(replace(replace(nullif(btrim(p_query), ''), '\', '\\'), '%', '\%'), '_', '\_');
begin
  if v_uid is null then raise exception 'not_authenticated'; end if;
  select ul.lat, ul.lng into v_lat, v_lng from public.user_locations ul where ul.user_id = v_uid;
  if v_lat is null then raise exception 'location_required'; end if;
  if v_to < v_from then raise exception 'invalid_dates'; end if;

  -- Bounding box prefilter (uses the lat/lng index), then exact distance.
  v_dlat := (v_km + 0.01) / 110.5;
  v_dlng := (v_km + 0.01) / (110.5 * greatest(cos(radians(v_lat)), 0.01));

  return query
  with nearby as (
    select l.*, ul.lat as o_lat, ul.lng as o_lng,
           public.distance_km(v_lat, v_lng, ul.lat, ul.lng) as dist
      from public.listings l
      join public.user_locations ul on ul.user_id = l.owner_id
     where l.status = 'active'
       and l.owner_id <> v_uid
       and ul.lat between v_lat - v_dlat and v_lat + v_dlat
       and ul.lng between v_lng - v_dlng and v_lng + v_dlng
  ),
  matches as (
    select n.*, it.category as cat
      from nearby n
      join public.item_types it on it.slug = n.item_type
      join public.item_categories c on c.slug = it.category
     where n.dist <= v_km + 0.001  -- 1 m tolerance for float rounding; the limit is inclusive
       and (p_item_type is null or n.item_type = p_item_type)
       and (p_category is null or it.category = p_category)
       and (v_q is null
            or n.title ilike '%' || v_q || '%'
            or n.description ilike '%' || v_q || '%'
            or it.name_sv ilike '%' || v_q || '%'
            or it.name_en ilike '%' || v_q || '%'
            or c.name_sv ilike '%' || v_q || '%'
            or c.name_en ilike '%' || v_q || '%')
       and not exists (select 1 from public.blocks b
                        where (b.blocker_id = v_uid and b.blocked_id = n.owner_id)
                           or (b.blocker_id = n.owner_id and b.blocked_id = v_uid))
       and (v_from is null or (
              n.available_from <= v_from
          and n.available_to   >= v_to
          and not exists (select 1 from public.loans lo
                           where lo.listing_id = n.id
                             and lo.status in ('accepted', 'on_loan', 'disputed')
                             and daterange(lo.start_date, lo.end_date, '[]') && daterange(v_from, v_to, '[]'))))
  ),
  radius as (
    select case when p_max_km is not null then v_km::numeric
                else coalesce((select min(r) from unnest(public.auto_radius_steps_km()) r
                                where r <= v_max
                                  and (select count(*) from matches m where m.dist <= r + 0.001)
                                      >= public.auto_radius_min_items()),
                              v_max::numeric)
           end as km
  )
  select m.id, m.title, m.description, m.item_type, m.cat, m.condition, m.photo_paths,
         m.points_cost, m.estimated_value_sek, m.available_from, m.available_to,
         m.owner_id, p.display_name, p.avatar_url,
         round(m.dist::numeric, 1),
         f.lat, f.lng,
         m.created_at,
         r.km
    from matches m
    cross join radius r
    join public.profiles p on p.id = m.owner_id
    cross join lateral public.fuzz_point(m.id, m.o_lat, m.o_lng) f
   where m.dist <= r.km + 0.001
   order by m.dist, m.created_at desc
   limit least(greatest(coalesce(p_limit, 50), 1), 100) offset greatest(coalesce(p_offset, 0), 0);
end $$;

-- Booked date ranges for a listing (for the date picker, AC-DATE-6).
create or replace function public.listing_booked_ranges(p_listing uuid)
returns table (start_date date, end_date date)
language sql stable security definer set search_path = public as $$
  select lo.start_date, lo.end_date from public.loans lo
   where lo.listing_id = p_listing and lo.status in ('accepted', 'on_loan', 'disputed')
     and lo.end_date >= public.today()
     and auth.uid() is not null
   order by lo.start_date;
$$;

-- One listing for the detail screen, with the same shape, distance limit and
-- block rules as search. Your own listings and listings you have a loan on
-- are always returned (distance shown as 0 for your own).
create or replace function public.get_listing(p_listing uuid)
returns table (
  id              uuid,
  title           text,
  description     text,
  item_type       text,
  category        text,
  condition       public.item_condition,
  photo_paths     text[],
  points_cost     integer,
  estimated_value_sek integer,
  status          public.listing_status,
  available_from  date,
  available_to    date,
  owner_id        uuid,
  owner_name      text,
  owner_avatar    text,
  distance_km     numeric,
  approx_lat      double precision,
  approx_lng      double precision,
  created_at      timestamptz
)
language plpgsql stable security definer set search_path = public as $$
declare
  v_uid  uuid := auth.uid();
  v_me   public.user_locations;
begin
  if v_uid is null then raise exception 'not_authenticated'; end if;
  select * into v_me from public.user_locations ul where ul.user_id = v_uid;

  return query
  select l.id, l.title, l.description, l.item_type, it.category, l.condition, l.photo_paths,
         l.points_cost, l.estimated_value_sek, l.status, l.available_from, l.available_to,
         l.owner_id, p.display_name, p.avatar_url,
         round(public.distance_km(v_me.lat, v_me.lng, o.lat, o.lng)::numeric, 1),
         f.lat, f.lng, l.created_at
    from public.listings l
    join public.item_types it on it.slug = l.item_type
    join public.profiles p on p.id = l.owner_id
    left join public.user_locations o on o.user_id = l.owner_id
    left join lateral public.fuzz_point(l.id, o.lat, o.lng) f on true
   where l.id = p_listing
     and (
       l.owner_id = v_uid
       or exists (select 1 from public.loans lo where lo.listing_id = l.id and lo.borrower_id = v_uid)
       or (l.status = 'active'
           and v_me.user_id is not null and o.user_id is not null
           and public.distance_km(v_me.lat, v_me.lng, o.lat, o.lng) <= public.max_distance_km() + 0.001
           and not exists (select 1 from public.blocks b
                            where (b.blocker_id = v_uid and b.blocked_id = l.owner_id)
                               or (b.blocker_id = l.owner_id and b.blocked_id = v_uid)))
     );
end $$;

-- ---------------------------------------------------------------------------
-- Loan flow
-- ---------------------------------------------------------------------------
create or replace function public.request_loan(
  p_listing uuid, p_start date, p_end date, p_message text default null
) returns public.loans
language plpgsql security definer set search_path = public as $$
declare
  v_uid     uuid := auth.uid();
  v_listing public.listings;
  v_balance integer;
  v_b       public.user_locations;
  v_o       public.user_locations;
  v_loan    public.loans;
begin
  if v_uid is null then raise exception 'not_authenticated'; end if;
  if not public.is_verified(v_uid) then raise exception 'verification_required'; end if;
  if p_start is null or p_end is null or p_end < p_start then raise exception 'invalid_dates'; end if;
  if p_start < public.today() then raise exception 'start_in_past'; end if;
  -- A borrower with an unresolved dispute can't borrow more (terms §7).
  if exists (select 1 from public.loans where borrower_id = v_uid and status = 'disputed') then
    raise exception 'open_dispute';
  end if;

  select * into v_listing from public.listings where id = p_listing;
  if not found or v_listing.status <> 'active' then raise exception 'listing_not_available'; end if;
  if v_listing.owner_id = v_uid then raise exception 'cannot_borrow_own_item'; end if;
  if p_start < v_listing.available_from or p_end > v_listing.available_to then
    raise exception 'outside_availability';
  end if;

  if exists (select 1 from public.blocks
              where (blocker_id = v_uid and blocked_id = v_listing.owner_id)
                 or (blocker_id = v_listing.owner_id and blocked_id = v_uid)) then
    raise exception 'listing_not_available';
  end if;

  select * into v_b from public.user_locations where user_id = v_uid;
  if not found then raise exception 'location_required'; end if;
  select * into v_o from public.user_locations where user_id = v_listing.owner_id;
  if not found or public.distance_km(v_b.lat, v_b.lng, v_o.lat, v_o.lng) > public.max_distance_km() + 0.001 then
    raise exception 'too_far_away';
  end if;

  if exists (select 1 from public.loans
              where listing_id = p_listing and status in ('accepted', 'on_loan', 'disputed')
                and daterange(start_date, end_date, '[]') && daterange(p_start, p_end, '[]')) then
    raise exception 'dates_taken';
  end if;

  if exists (select 1 from public.loans
              where listing_id = p_listing and borrower_id = v_uid and status = 'requested'
                and daterange(start_date, end_date, '[]') && daterange(p_start, p_end, '[]')) then
    raise exception 'request_already_pending';
  end if;

  -- Pending requests don't hold points (QA Q3); accept re-checks atomically.
  select points_available into v_balance from public.profiles where id = v_uid;
  if v_balance < v_listing.points_cost then
    raise exception 'insufficient_points'
      using detail = json_build_object('available', v_balance, 'cost', v_listing.points_cost)::text;
  end if;

  insert into public.loans (listing_id, borrower_id, lender_id, start_date, end_date, points_cost, message)
  values (p_listing, v_uid, v_listing.owner_id, p_start, p_end, v_listing.points_cost,
          nullif(btrim(p_message), ''))
  returning * into v_loan;
  return v_loan;
end $$;

-- Lock a loan the caller is a party to.
create or replace function public._lock_loan(p_loan uuid)
returns public.loans language plpgsql security definer set search_path = public as $$
declare
  v_loan public.loans;
begin
  select * into v_loan from public.loans where id = p_loan for update;
  if not found or auth.uid() is null or auth.uid() not in (v_loan.borrower_id, v_loan.lender_id) then
    raise exception 'loan_not_found';
  end if;
  return v_loan;
end $$;

-- Pays the lender: borrower held -cost, lender available +cost.
create or replace function public._payout(p_loan public.loans, p_status public.loan_status default 'returned')
returns public.loans language plpgsql security definer set search_path = public as $$
declare
  v_loan public.loans;
begin
  update public.loans set status = p_status, returned_at = now()
   where id = p_loan.id returning * into v_loan;
  perform public.apply_points(p_loan.borrower_id, 'payout', 0, -p_loan.points_cost, p_loan.id, 'Lån återlämnat');
  perform public.apply_points(p_loan.lender_id, 'payout', p_loan.points_cost, 0, p_loan.id, 'Utlåning klar');
  return v_loan;
end $$;

-- Returns held points to the borrower.
create or replace function public._release(p_loan public.loans, p_note text)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public.apply_points(p_loan.borrower_id, 'release', p_loan.points_cost, -p_loan.points_cost, p_loan.id, p_note);
end $$;

revoke all on function public._lock_loan(uuid) from public, anon, authenticated;
revoke all on function public._payout(public.loans, public.loan_status) from public, anon, authenticated;
revoke all on function public._release(public.loans, text) from public, anon, authenticated;

-- Lender accepts or declines. Accepting holds the borrower's points and
-- declines other pending requests for overlapping dates (AC-DATE-5).
create or replace function public.respond_to_loan(p_loan uuid, p_accept boolean)
returns public.loans
language plpgsql security definer set search_path = public as $$
declare
  v_loan public.loans := public._lock_loan(p_loan);
begin
  if v_loan.lender_id <> auth.uid() then raise exception 'only_lender'; end if;
  -- Idempotent repeat.
  if (p_accept and v_loan.status = 'accepted') or (not p_accept and v_loan.status = 'declined') then
    return v_loan;
  end if;
  if v_loan.status <> 'requested' then raise exception 'invalid_status'; end if;
  if v_loan.expires_at <= now() then
    -- Return the expired loan (raising would roll the update back).
    update public.loans set status = 'expired' where id = p_loan returning * into v_loan;
    return v_loan;
  end if;

  if not p_accept then
    update public.loans set status = 'declined', decided_at = now()
     where id = p_loan returning * into v_loan;
    return v_loan;
  end if;

  if not exists (select 1 from public.listings
                  where id = v_loan.listing_id and status = 'active'
                    and v_loan.start_date >= available_from and v_loan.end_date <= available_to) then
    raise exception 'listing_not_available';
  end if;
  if v_loan.start_date < public.today() then raise exception 'start_in_past'; end if;
  if exists (select 1 from public.blocks
              where (blocker_id = v_loan.lender_id and blocked_id = v_loan.borrower_id)
                 or (blocker_id = v_loan.borrower_id and blocked_id = v_loan.lender_id)) then
    raise exception 'listing_not_available';
  end if;

  begin
    update public.loans set status = 'accepted', decided_at = now()
     where id = p_loan returning * into v_loan;
  exception when exclusion_violation then
    raise exception 'dates_taken';
  end;

  -- Locks the borrower's profile row; a concurrent accept for the same
  -- borrower waits and then fails the CHECK if points ran out (AC-PTS-7).
  perform public.apply_points(v_loan.borrower_id, 'hold', -v_loan.points_cost, v_loan.points_cost,
                              v_loan.id, 'Reserverat för lån');

  update public.loans set status = 'declined', decided_at = now()
   where listing_id = v_loan.listing_id and id <> v_loan.id and status = 'requested'
     and daterange(start_date, end_date, '[]') && daterange(v_loan.start_date, v_loan.end_date, '[]');

  return v_loan;
end $$;

-- Borrower cancels a request; either party cancels an accepted loan
-- before handover (held points are released).
create or replace function public.cancel_loan(p_loan uuid)
returns public.loans
language plpgsql security definer set search_path = public as $$
declare
  v_loan public.loans := public._lock_loan(p_loan);
begin
  if v_loan.status = 'cancelled' then return v_loan; end if;
  if v_loan.status = 'requested' then
    if v_loan.borrower_id <> auth.uid() then raise exception 'only_borrower'; end if;
  elsif v_loan.status <> 'accepted' then
    raise exception 'invalid_status';
  end if;

  update public.loans set status = 'cancelled', cancelled_by = auth.uid()
   where id = p_loan returning * into v_loan;
  if v_loan.decided_at is not null then
    perform public._release(v_loan, 'Lån avbrutet');
  end if;
  return v_loan;
end $$;

-- Each party confirms the handover; when both have, the loan is on_loan.
create or replace function public.confirm_handover(p_loan uuid)
returns public.loans
language plpgsql security definer set search_path = public as $$
declare
  v_loan public.loans := public._lock_loan(p_loan);
  v_is_borrower boolean := auth.uid() = v_loan.borrower_id;
begin
  if (v_is_borrower and v_loan.borrower_handover_at is not null)
     or (not v_is_borrower and v_loan.lender_handover_at is not null) then
    return v_loan;  -- idempotent repeat
  end if;
  if v_loan.status <> 'accepted' then raise exception 'invalid_status'; end if;

  if v_is_borrower then
    update public.loans set borrower_handover_at = now() where id = p_loan returning * into v_loan;
  else
    update public.loans set lender_handover_at = now() where id = p_loan returning * into v_loan;
  end if;
  if v_loan.borrower_handover_at is not null and v_loan.lender_handover_at is not null then
    update public.loans set status = 'on_loan' where id = p_loan returning * into v_loan;
  end if;
  return v_loan;
end $$;

-- Each party confirms the return. Both confirmed -> returned + payout.
-- Lender alone -> return_pending; paid when the borrower confirms or after
-- 48 h without objection (settle_loans).
create or replace function public.confirm_return(p_loan uuid)
returns public.loans
language plpgsql security definer set search_path = public as $$
declare
  v_loan public.loans := public._lock_loan(p_loan);
  v_is_borrower boolean := auth.uid() = v_loan.borrower_id;
begin
  if (v_is_borrower and v_loan.borrower_return_at is not null)
     or (not v_is_borrower and v_loan.lender_return_at is not null) then
    return v_loan;  -- idempotent repeat
  end if;
  if v_loan.status not in ('on_loan', 'return_pending') then raise exception 'invalid_status'; end if;

  if v_is_borrower then
    update public.loans set borrower_return_at = now() where id = p_loan returning * into v_loan;
  else
    update public.loans set lender_return_at = now(), status = 'return_pending'
     where id = p_loan returning * into v_loan;
  end if;

  if v_loan.borrower_return_at is not null and v_loan.lender_return_at is not null then
    v_loan := public._payout(v_loan);
  end if;
  return v_loan;
end $$;

-- Either party disputes while the item is out; the borrower can also object
-- within 48 h of the lender confirming the return. Points stay held.
create or replace function public.dispute_loan(p_loan uuid, p_reason text)
returns public.loans
language plpgsql security definer set search_path = public as $$
declare
  v_loan public.loans := public._lock_loan(p_loan);
begin
  if v_loan.status = 'disputed' then return v_loan; end if;
  if p_reason is null or btrim(p_reason) = '' then raise exception 'reason_required'; end if;
  if v_loan.status = 'return_pending' then
    if v_loan.borrower_id <> auth.uid() then raise exception 'only_borrower'; end if;
    if v_loan.lender_return_at + public.return_objection_window() <= now() then
      raise exception 'objection_window_closed';
    end if;
  elsif v_loan.status <> 'on_loan' then
    raise exception 'invalid_status';
  end if;
  update public.loans
     set status = 'disputed', disputed_at = now(), disputed_by = auth.uid(), dispute_reason = btrim(p_reason)
   where id = p_loan returning * into v_loan;
  return v_loan;
end $$;

-- Support resolves a dispute (service role only).
--   p_outcome 'returned' or 'lost'; p_pay_lender false releases the points
--   back to the borrower instead.
create or replace function public.resolve_dispute(p_loan uuid, p_outcome public.loan_status,
                                                  p_pay_lender boolean default true, p_note text default null)
returns public.loans
language plpgsql security definer set search_path = public as $$
declare
  v_loan public.loans;
begin
  if p_outcome not in ('returned', 'lost') then raise exception 'invalid_outcome'; end if;
  select * into v_loan from public.loans where id = p_loan for update;
  if not found or v_loan.status <> 'disputed' then raise exception 'invalid_status'; end if;
  if p_outcome = 'lost' then
    update public.listings set status = 'paused' where id = v_loan.listing_id and status = 'active';
  end if;
  if p_pay_lender then
    return public._payout(v_loan, p_outcome);
  end if;
  update public.loans set status = p_outcome, returned_at = now() where id = p_loan returning * into v_loan;
  perform public._release(v_loan, coalesce(p_note, 'Tvist löst'));
  return v_loan;
end $$;

-- Time-based transitions; run by pg_cron every 5 minutes. Safe to run
-- concurrently or repeatedly: rows are locked and status re-checked, and
-- ledger effects are unique per loan (AC-LOAN-4a..d).
create or replace function public.settle_loans()
returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_loan     public.loans;
  v_expired  integer;
  v_cancel   integer := 0;
  v_paid     integer := 0;
begin
  update public.loans set status = 'expired'
   where status = 'requested' and expires_at <= now();
  get diagnostics v_expired = row_count;

  for v_loan in
    select * from public.loans
     where status = 'accepted' and (start_date + 2) <= public.today()
       and (borrower_handover_at is null or lender_handover_at is null)
     for update skip locked
  loop
    update public.loans set status = 'cancelled' where id = v_loan.id;
    perform public._release(v_loan, 'Ingen överlämning');
    v_cancel := v_cancel + 1;
  end loop;

  for v_loan in
    select * from public.loans
     where status = 'return_pending'
       and lender_return_at + public.return_objection_window() <= now()
     for update skip locked
  loop
    perform public._payout(v_loan);
    v_paid := v_paid + 1;
  end loop;

  return jsonb_build_object('expired', v_expired, 'cancelled', v_cancel, 'paid_out', v_paid);
end $$;
revoke all on function public.settle_loans() from public, anon, authenticated;
revoke all on function public.resolve_dispute(uuid, public.loan_status, boolean, text) from public, anon, authenticated;

-- Callable RPCs for signed-in users only.
revoke all on function public.set_home_location(double precision, double precision) from public, anon;
revoke all on function public.search_listings(text, text, text, date, date, numeric, integer, integer) from public, anon;
revoke all on function public.listing_booked_ranges(uuid) from public, anon;
revoke all on function public.get_listing(uuid) from public, anon;
grant execute on function public.get_listing(uuid) to authenticated;
revoke all on function public.request_loan(uuid, date, date, text) from public, anon;
revoke all on function public.respond_to_loan(uuid, boolean) from public, anon;
revoke all on function public.cancel_loan(uuid) from public, anon;
revoke all on function public.confirm_handover(uuid) from public, anon;
revoke all on function public.confirm_return(uuid) from public, anon;
revoke all on function public.dispute_loan(uuid, text) from public, anon;
grant execute on function public.set_home_location(double precision, double precision) to authenticated;
grant execute on function public.search_listings(text, text, text, date, date, numeric, integer, integer) to authenticated;
grant execute on function public.listing_booked_ranges(uuid) to authenticated;
grant execute on function public.request_loan(uuid, date, date, text) to authenticated;
grant execute on function public.respond_to_loan(uuid, boolean) to authenticated;
grant execute on function public.cancel_loan(uuid) to authenticated;
grant execute on function public.confirm_handover(uuid) to authenticated;
grant execute on function public.confirm_return(uuid) to authenticated;
grant execute on function public.dispute_loan(uuid, text) to authenticated;

-- Schedule time-based transitions when pg_cron is available (it is on Supabase).
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('settle-loans', '*/5 * * * *', 'select public.settle_loans()');
  end if;
end $$;
