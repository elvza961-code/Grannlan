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

-- Fixes from QA review of PR #3.
select tests.create_user('Me') as me \gset
select tests.create_user('Neighbor', tests.north(1)) as nb \gset
select tests.create_user('Malmo', 55.6050, 13.0038) as far \gset
select tests.create_user('Blocked', tests.north(2)) as blk \gset
select tests.create_listing(:'nb', 'drill', p_title => 'Borr 100%') as l_nb \gset
select tests.create_listing(:'far', 'drill', p_title => 'Malmöborr') as l_far \gset
select tests.create_listing(:'blk', 'drill', p_title => 'Blockerad borr') as l_blk \gset
insert into blocks values (:'me', :'blk');

select tests.as_user(:'me');
-- 1. Listings: no direct reads of others' listings; get_listing applies distance and blocks.
select is((select count(*) from listings where id in (:'l_far', :'l_nb', :'l_blk')), 0::bigint,
          'AC-SRCH-1: others'' listings cannot be read directly');
select is((select title from get_listing(:'l_nb')), 'Borr 100%', 'get_listing returns a nearby listing');
select is((select count(*) from get_listing(:'l_far')), 0::bigint, 'AC-SRCH-1: get_listing hides listings beyond 5 km');
select is((select count(*) from get_listing(:'l_blk')), 0::bigint, 'AC-SRCH-9: get_listing hides blocked users'' listings');

-- 2. Profiles: points and flags are private; public_profiles has the public fields.
select is((select count(*) from profiles where id <> :'me'), 0::bigint, 'other users'' profile rows are not readable');
select is((select display_name from public_profiles where id = :'nb'), 'Neighbor', 'public_profiles shows the name');
select ok(not exists (select 1 from information_schema.columns
                       where table_name = 'public_profiles' and column_name like 'points%'),
          'public_profiles exposes no points');

-- 7. LIKE wildcards are literal.
select is((select count(*) from search_listings(p_query => '_')), 0::bigint, '"_" does not match everything');
select is((select count(*) from search_listings(p_query => '100%')), 1::bigint, '"100%" matches literally');

-- 4. Disputed loans keep the item booked.
reset role;
insert into loans (listing_id, borrower_id, lender_id, start_date, end_date, points_cost, status)
values (:'l_nb', :'far', :'nb', public.today(), public.today() + 2, 6, 'disputed');
select throws_ok(format($$insert into loans (listing_id, borrower_id, lender_id, start_date, end_date, points_cost, status)
                          values (%L, %L, %L, public.today() + 1, public.today() + 3, 6, 'accepted')$$, :'l_nb', :'me', :'nb'),
                 '23P01', null, 'a disputed loan still blocks overlapping bookings');

-- 5/6. Accept on an expired request returns it as expired; accept re-checks blocks.
select tests.as_user(:'me');
select (request_loan(:'l_nb', public.today() + 5, public.today() + 6)).id as l1 \gset
select (request_loan(:'l_nb', public.today() + 8, public.today() + 9)).id as l2 \gset
reset role;
update loans set expires_at = now() - interval '1 minute' where id = :'l1';
insert into blocks values (:'nb', :'me');
select tests.as_user(:'nb');
select is((respond_to_loan(:'l1', true)).status, 'expired', 'accepting an expired request marks it expired');
select throws_ok(format('select respond_to_loan(%L, true)', :'l2'), 'P0001', 'listing_not_available',
                 'accept re-checks blocks');
reset role;
select is(tests.status(:'l1'), 'expired', 'expired status is persisted');

-- 3. Dates use Swedish local time.
select is(public.today(), (now() at time zone 'Europe/Stockholm')::date, 'today() is the Swedish date');

-- A borrower with an open dispute can't request new loans.
select tests.create_listing(:'nb', 'saw') as l_saw \gset
insert into loans (listing_id, borrower_id, lender_id, start_date, end_date, points_cost, status)
values (:'l_saw', :'me', :'nb', public.today(), public.today() + 1, 4, 'disputed');
delete from blocks;
select tests.as_user(:'me');
select throws_ok(format('select request_loan(%L, public.today() + 20, public.today() + 21)', :'l_nb'),
                 'P0001', 'open_dispute', 'borrower with an open dispute cannot request');
reset role;

select * from finish();
rollback;
