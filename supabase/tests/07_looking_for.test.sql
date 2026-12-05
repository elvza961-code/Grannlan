begin;
select plan(15);
-- Test helpers (created inside the test transaction, rolled back at the end).
create schema tests;
grant usage on schema tests to anon, authenticated;

create function tests.create_user(p_name text, p_lat double precision default 59.3050,
                                  p_lng double precision default 18.0950, p_verified boolean default true)
returns uuid language plpgsql as $$
declare v_id uuid := gen_random_uuid();
begin
  insert into auth.users (id, email, email_confirmed_at, raw_user_meta_data)
  values (v_id, lower(p_name) || '-' || v_id || '@test.grannlan.se',
          case when p_verified then now() end, jsonb_build_object('display_name', p_name));
  insert into public.user_locations (user_id, lat, lng) values (v_id, p_lat, p_lng);
  update public.profiles set birth_date = date '1990-01-01' where id = v_id;
  return v_id;
end $$;

-- Point p_km due north of (59.3050, 18.0950).
create function tests.north(p_km double precision) returns double precision
language sql immutable as $$ select 59.3050 + p_km / 111.19508 $$;

create function tests.create_listing(p_owner uuid, p_type text default 'drill',
                                     p_from date default public.today(), p_to date default public.today() + 30,
                                     p_title text default 'Test item')
returns uuid language plpgsql as $$
declare v_id uuid := gen_random_uuid();
begin
  insert into public.listings (id, owner_id, item_type, title, photo_paths, available_from, available_to, estimated_value_sek)
  values (v_id, p_owner, p_type, p_title, array[p_owner || '/' || v_id || '/1.jpg'], p_from, p_to, 500);
  return v_id;
end $$;

-- Act as a signed-in user for the rest of the transaction (until tests.as_admin()).
create function tests.as_user(p_user uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);
end $$;

create function tests.as_anon() returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  perform set_config('role', 'anon', true);
end $$;

grant execute on all functions in schema tests to anon, authenticated;

create function tests.avail(p_user uuid) returns integer language sql security definer as $$
  select points_available from public.profiles where id = p_user $$;
create function tests.held(p_user uuid) returns integer language sql security definer as $$
  select points_held from public.profiles where id = p_user $$;
create function tests.status(p_loan uuid) returns public.loan_status language sql security definer as $$
  select status from public.loans where id = p_loan $$;
create function tests.ledger_rows(p_user uuid) returns bigint language sql security definer as $$
  select count(*) from public.point_transactions where user_id = p_user $$;
grant execute on all functions in schema tests to anon, authenticated;
-- end helpers

-- GL-58: "Looking for" posts.
delete from wanted_posts;
select tests.create_user('Me') as me \gset
select tests.create_user('Neighbor', tests.north(1)) as nb \gset
select tests.create_user('Far', tests.north(11)) as far \gset
select tests.create_user('Blocker', tests.north(2)) as blk \gset
select tests.create_user('Unverified', tests.north(1), p_verified => false) as unv \gset
insert into wanted_posts (user_id, item_type, title) values
  (:'nb', 'trailer', 'Behöver släpvagn till flytten'),
  (:'far', 'trailer', 'Släpvagn i Uppsala'),
  (:'blk', 'trailer', 'Blockerad efterfrågan'),
  (:'nb', 'kayak', 'Kajak 100% torr');
insert into blocks values (:'blk', :'me');

select tests.as_user(:'me');
select is((select count(*) from search_wanted()), 2::bigint, 'only neighbors within range and not blocked');
select is((select distance_km from search_wanted() where title like 'Behöver%'), 1.0, 'distance rounded');
select is((select count(*) from search_wanted(p_query => 'SLÄP')), 1::bigint, 'free text, case-insensitive');
select is((select count(*) from search_wanted(p_category => 'sport_outdoor')), 1::bigint, 'category filter');
select is((select count(*) from search_wanted(p_query => '_')), 0::bigint, 'wildcards are literal');
select is((select count(*) from wanted_posts), 0::bigint, 'others'' posts cannot be read directly');
select is((select post_count from wanted_summary() where item_type = 'trailer'), 1::bigint, 'summary counts nearby posts per item type');

select lives_ok(format($$insert into wanted_posts (user_id, item_type, title) values (%L, 'drill', 'Borr')$$, :'me'),
                'verified user can post');
select throws_ok(format($$insert into wanted_posts (user_id, title) values (%L, 'Någon annans')$$, :'nb'),
                 '42501', null, 'cannot post for someone else');
update wanted_posts set expires_at = now() + interval '1 year' where user_id = :'me';
select ok((select expires_at < now() + interval '31 days' from wanted_posts where user_id = :'me'), 'users cannot extend expiry');
select is((fulfill_wanted((select id from wanted_posts where user_id = :'me'))).status, 'fulfilled', 'owner marks post fulfilled');

-- Reopening closed posts can't get past the 5-open cap.
insert into wanted_posts (user_id, title) select :'me', 'Post ' || g from generate_series(1, 5) g;
select throws_ok(format($$update wanted_posts set status = 'open' where user_id = %L and status = 'fulfilled'$$, :'me'),
                 'P0001', 'too_many_open_posts', 'reopening respects the 5-open cap');
select throws_ok(format($$update wanted_posts set needed_from = date '2020-01-01' where user_id = %L$$, :'me'),
                 'P0001', 'start_in_past', 'needed_from cannot be moved into the past');

select tests.as_user(:'unv');
select throws_ok(format($$insert into wanted_posts (user_id, title) values (%L, 'Overifierad')$$, :'unv'),
                 'P0001', 'verification_required', 'unverified user cannot post');

reset role;
update wanted_posts set expires_at = now() - interval '1 minute' where user_id = :'nb' and item_type = 'kayak';
select tests.as_user(:'me');
select is((select count(*) from search_wanted()), 1::bigint, 'expired posts are hidden');
reset role;

select * from finish();
rollback;
