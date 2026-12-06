begin;
select plan(7);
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
                                     p_from date default current_date, p_to date default current_date + 30,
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

-- 18+ rule.
select tests.create_user('Teen') as teen \gset
select tests.create_user('Owner', tests.north(0.5)) as owner \gset
select tests.create_listing(:'owner', 'drill') as drill \gset
update profiles set birth_date = null where id = :'teen';

select tests.as_user(:'teen');
select throws_ok(format('select request_loan(%L, public.today(), public.today() + 1)', :'drill'),
                 'P0001', 'verification_required', 'user without birth date cannot borrow');
select lives_ok(format($$select set_birth_date((public.today() - interval '17 years')::date)$$), 'teen sets birth date');
select throws_ok(format('select request_loan(%L, public.today(), public.today() + 1)', :'drill'),
                 'P0001', 'verification_required', 'under-18 cannot borrow');
select throws_ok($$select set_birth_date(date '1990-01-01')$$, 'P0001', 'birth_date_already_set', 'birth date can only be set once');
update profiles set birth_date = date '1990-01-01' where id = :'teen';
reset role;
select ok((select birth_date > date '2000-01-01' from profiles where id = :'teen'), 'users cannot edit birth_date directly');
update profiles set birth_date = (public.today() - interval '18 years')::date where id = :'teen';
select tests.as_user(:'teen');
select ok(is_adult(:'teen'), 'exactly 18 today counts as adult');
select lives_ok(format('select request_loan(%L, public.today(), public.today() + 1)', :'drill'), 'adult can borrow');
reset role;

select * from finish();
rollback;
