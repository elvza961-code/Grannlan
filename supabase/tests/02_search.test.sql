begin;
select plan(19);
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

-- Start from an empty map so seed data doesn't affect counts (rolled back).
delete from loans; delete from listings;

select tests.create_user('Searcher') as me \gset
select tests.create_user('Near', tests.north(0.8)) as near \gset
select tests.create_user('At999', tests.north(9.99)) as at499 \gset
select tests.create_user('At1000', tests.north(10.0)) as at500 \gset
select tests.create_user('At1001', tests.north(10.01)) as at501 \gset
select tests.create_user('Blocker', tests.north(1.0)) as blocker \gset

select tests.create_listing(:'near', 'drill', p_title => 'Borrmaskin') as l_near \gset
select tests.create_listing(:'near', 'saw', p_title => 'Bågsåg', p_to => public.today() + 5) as l_saw \gset
select tests.create_listing(:'at499', 'ladder', p_title => 'Stege') as l_499 \gset
select tests.create_listing(:'at500', 'folding_chair', p_title => 'Fällstol') as l_500 \gset
select tests.create_listing(:'at501', 'trailer', p_title => 'Släpvagn') as l_501 \gset
select tests.create_listing(:'me', 'tent', p_title => 'Mitt tält') as l_mine \gset
select tests.create_listing(:'blocker', 'kayak', p_title => 'Kajak') as l_block \gset
select tests.create_listing(:'near', 'hammer', p_title => 'Pausad hammare') as l_paused \gset
update listings set status = 'paused' where id = :'l_paused';
insert into blocks (blocker_id, blocked_id) values (:'blocker', :'me');

select tests.as_user(:'me');

-- AC-SRCH-1/2: max distance (10 km) boundary and clamping.
select ok(exists (select 1 from search_listings() where id = :'l_499'), '9.99 km is included');
select ok(exists (select 1 from search_listings() where id = :'l_500'), '10.00 km is included');
select ok(not exists (select 1 from search_listings() where id = :'l_501'), '10.01 km is excluded');
select ok(not exists (select 1 from search_listings(p_max_km => 50) where id = :'l_501'), 'radius 50 is clamped to 10 km');
select is((select count(*) from search_listings(p_max_km => 1)), 2::bigint, 'radius 1 km returns only nearby listings');

-- AC-SRCH-9: own, paused and blocked listings excluded.
select ok(not exists (select 1 from search_listings() where id = :'l_mine'), 'own listings excluded');
select ok(not exists (select 1 from search_listings() where id = :'l_paused'), 'paused listings excluded');
select ok(not exists (select 1 from search_listings() where id = :'l_block'), 'listings from users who blocked me excluded');

-- AC-SRCH-4/5, AC-AUTH-12: rounded distance, fuzzed and stable map point.
select is((select distance_km from search_listings() where id = :'l_near'), 0.8::numeric, 'distance rounded to 0.1 km');
select ok((select distance_km(lat, lng, s.approx_lat, s.approx_lng) between 0.149 and 0.401
             from search_listings() s, (select tests.north(0.8) as lat, 18.0950 as lng) o where s.id = :'l_near'),
          'map point offset is 150-400 m');
select is((select approx_lat from search_listings() where id = :'l_near'),
          (select approx_lat from search_listings() where id = :'l_near'), 'map offset is stable');
select is((select count(*) from user_locations), 1::bigint, 'users can only read their own exact location');

-- AC-SRCH-6/7: free text (å/ä/ö, case-insensitive) and category.
select is((select array_agg(title) from search_listings(p_query => 'SÅG')), array['Bågsåg'], 'free text matches å, case-insensitive');
select ok(exists (select 1 from search_listings(p_query => 'elverktyg') where id = :'l_near'), 'free text matches category name');
select is((select array_agg(title) from search_listings(p_category => 'ladders')), array['Stege'], 'category filter');

-- AC-SRCH-8: availability must contain the range; booked ranges excluded.
select ok(not exists (select 1 from search_listings(p_from => public.today() + 3, p_to => public.today() + 7) where id = :'l_saw'),
          'listing not available for whole range is excluded');
reset role;
select tests.create_user('Borrower2', tests.north(0.5)) as b2 \gset
insert into loans (listing_id, borrower_id, lender_id, start_date, end_date, points_cost, status, decided_at)
values (:'l_near', :'b2', :'near', public.today() + 2, public.today() + 4, 6, 'accepted', now());
select tests.as_user(:'me');
select ok(not exists (select 1 from search_listings(p_from => public.today() + 4, p_to => public.today() + 6) where id = :'l_near'),
          'listing booked in the range is excluded (inclusive overlap)');
select ok(exists (select 1 from search_listings(p_from => public.today() + 5, p_to => public.today() + 6) where id = :'l_near'),
          'listing free in the range is included');

-- AC-AUTH-1: anon cannot search.
select tests.as_anon();
select throws_ok('select * from search_listings()', '42501', null, 'anon cannot call search');
reset role;

select * from finish();
rollback;
