-- GL-58: "Looking for" posts, shown to neighbors as "Efterfrågas nära dig"
-- (needed in your area). A verified user describes an item nobody has
-- listed yet; neighbors within the max distance see it and can list one.
-- Posts expire after 30 days unless closed earlier.

create type public.wanted_status as enum ('open', 'fulfilled', 'closed');

create table public.wanted_posts (
  id                    uuid primary key default gen_random_uuid(),
  user_id               uuid not null references public.profiles (id) on delete cascade,
  item_type             text references public.item_types (slug),
  title                 text not null check (char_length(title) between 2 and 80),
  description           text not null default '' check (char_length(description) <= 1000),
  needed_from           date,
  needed_to             date,
  status                public.wanted_status not null default 'open',
  fulfilled_listing_id  uuid references public.listings (id) on delete set null,
  expires_at            timestamptz not null default now() + interval '30 days',
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  check (needed_to is null or needed_from is null or needed_to >= needed_from)
);
create index wanted_posts_user_idx on public.wanted_posts (user_id);
create index wanted_posts_open_idx on public.wanted_posts (status, expires_at);

create trigger wanted_posts_touch before update on public.wanted_posts
  for each row execute function public.touch_updated_at();

-- Not security definer: current_user must be the caller's role so clients
-- can't move expires_at, while support (service role) can. The table CHECK
-- keeps needed_to >= needed_from on every write.
-- Banned-item rules (GL-46) will also apply here when moderation lands.
create or replace function public.wanted_posts_guard()
returns trigger language plpgsql set search_path = public as $$
begin
  if tg_op = 'UPDATE' and current_user in ('authenticated', 'anon') then
    new.user_id := old.user_id;
    new.created_at := old.created_at;
    new.expires_at := old.expires_at;
  end if;

  -- Cap of 5 open posts, checked whenever a post becomes open.
  if new.status = 'open' and (tg_op = 'INSERT' or old.status <> 'open') then
    if (select count(*) from public.wanted_posts
         where user_id = new.user_id and status = 'open' and expires_at > now()
           and id <> new.id) >= 5 then
      raise exception 'too_many_open_posts';
    end if;
  end if;

  if tg_op = 'INSERT' then
    if not public.is_verified(new.user_id) then raise exception 'verification_required'; end if;
    new.expires_at := now() + interval '30 days';
  end if;

  if new.needed_from is distinct from (case when tg_op = 'UPDATE' then old.needed_from end)
     and new.needed_from < public.today() then
    raise exception 'start_in_past';
  end if;
  return new;
end $$;

create trigger wanted_posts_guard before insert or update on public.wanted_posts
  for each row execute function public.wanted_posts_guard();

alter table public.wanted_posts enable row level security;
-- Own posts only; neighbors browse through search_wanted.
create policy wanted_posts_own on public.wanted_posts for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
revoke delete on public.wanted_posts from anon, authenticated;

-- Open "looking for" posts from neighbors within p_max_km (default and
-- maximum: max_distance_km()), nearest first. Blocks apply both ways.
create or replace function public.search_wanted(
  p_query     text    default null,
  p_category  text    default null,
  p_max_km    numeric default null,
  p_limit     integer default 50,
  p_offset    integer default 0
)
returns table (
  id           uuid,
  title        text,
  description  text,
  item_type    text,
  category     text,
  needed_from  date,
  needed_to    date,
  user_id      uuid,
  user_name    text,
  user_avatar  text,
  distance_km  numeric,
  created_at   timestamptz,
  expires_at   timestamptz
)
language plpgsql stable security definer set search_path = public as $$
declare
  v_uid  uuid := auth.uid();
  v_lat  double precision;
  v_lng  double precision;
  v_km   double precision := least(greatest(coalesce(p_max_km, public.max_distance_km()), 0.1),
                                   public.max_distance_km());
  v_q    text := replace(replace(replace(nullif(btrim(p_query), ''), '\', '\\'), '%', '\%'), '_', '\_');
begin
  if v_uid is null then raise exception 'not_authenticated'; end if;
  select ul.lat, ul.lng into v_lat, v_lng from public.user_locations ul where ul.user_id = v_uid;
  if v_lat is null then raise exception 'location_required'; end if;

  return query
  select w.id, w.title, w.description, w.item_type, it.category, w.needed_from, w.needed_to,
         w.user_id, p.display_name, p.avatar_url,
         round(public.distance_km(v_lat, v_lng, ul.lat, ul.lng)::numeric, 1),
         w.created_at, w.expires_at
    from public.wanted_posts w
    join public.user_locations ul on ul.user_id = w.user_id
    join public.profiles p on p.id = w.user_id
    left join public.item_types it on it.slug = w.item_type
   where w.status = 'open' and w.expires_at > now()
     and w.user_id <> v_uid
     and (w.needed_to is null or w.needed_to >= public.today())
     and ul.lat between v_lat - (v_km + 0.01) / 110.5 and v_lat + (v_km + 0.01) / 110.5
     and public.distance_km(v_lat, v_lng, ul.lat, ul.lng) <= v_km + 0.001
     and (p_category is null or it.category = p_category)
     and (v_q is null or w.title ilike '%' || v_q || '%' or w.description ilike '%' || v_q || '%'
          or it.name_sv ilike '%' || v_q || '%' or it.name_en ilike '%' || v_q || '%')
     and not exists (select 1 from public.blocks b
                      where (b.blocker_id = v_uid and b.blocked_id = w.user_id)
                         or (b.blocker_id = w.user_id and b.blocked_id = v_uid))
   order by 11, w.created_at desc
   limit least(greatest(coalesce(p_limit, 50), 1), 100) offset greatest(coalesce(p_offset, 0), 0);
end $$;

-- Most wanted item types near the caller, for the "Efterfrågas nära dig"
-- strip and the create-listing nudge.
create or replace function public.wanted_summary(p_limit integer default 10)
returns table (item_type text, category text, post_count bigint)
language sql stable security definer set search_path = public as $$
  select s.item_type, s.category, count(*)
    from public.search_wanted(p_limit => 100) s
   where s.item_type is not null
   group by s.item_type, s.category
   order by count(*) desc, s.item_type
   limit least(greatest(coalesce(p_limit, 10), 1), 50);
$$;

-- Mark your post fulfilled, optionally pointing at the listing that answered it.
create or replace function public.fulfill_wanted(p_post uuid, p_listing uuid default null)
returns public.wanted_posts
language plpgsql security definer set search_path = public as $$
declare
  v_post public.wanted_posts;
begin
  update public.wanted_posts set status = 'fulfilled', fulfilled_listing_id = p_listing
   where id = p_post and user_id = auth.uid() and status = 'open'
  returning * into v_post;
  if not found then raise exception 'post_not_found'; end if;
  return v_post;
end $$;

revoke all on function public.search_wanted(text, text, numeric, integer, integer) from public, anon;
revoke all on function public.wanted_summary(integer) from public, anon;
revoke all on function public.fulfill_wanted(uuid, uuid) from public, anon;
grant execute on function public.search_wanted(text, text, numeric, integer, integer) to authenticated;
grant execute on function public.wanted_summary(integer) to authenticated;
grant execute on function public.fulfill_wanted(uuid, uuid) to authenticated;
