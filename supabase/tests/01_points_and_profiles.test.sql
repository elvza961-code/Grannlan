begin;
select plan(16);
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

-- AC-AUTH-5 / AC-PTS-1: grant at verification, exactly once.
select tests.create_user('Unverified', p_verified => false) as unv \gset
select is(tests.avail(:'unv'), 0, 'unverified user has no starting points');
select is(tests.ledger_rows(:'unv'), 0::bigint, 'unverified user has no ledger rows');
update auth.users set email_confirmed_at = now() where id = :'unv';
select is(tests.avail(:'unv'), 10, 'verification grants 10 points');
select is(tests.held(:'unv'), 0, 'held starts at 0');
update auth.users set email_confirmed_at = now() + interval '1 minute', phone_confirmed_at = now() where id = :'unv';
select is(tests.ledger_rows(:'unv'), 1::bigint, 're-verifying does not grant again');
select is((select kind::text || ':' || delta_available from point_transactions where user_id = :'unv'),
          'signup_grant:10', 'single signup_grant +10 row');
select ok((select phone_verified from profiles where id = :'unv'), 'phone verification flag synced');

-- AC-PTS-14: users can't set their own points or verification flags.
select tests.create_user('Anna') as anna \gset
select tests.as_user(:'anna');
update profiles set points_available = 999, points_held = 5, bankid_verified = true, display_name = 'Anna A' where id = :'anna';
reset role;
select is(tests.avail(:'anna'), 10, 'user cannot change points_available');
select is(tests.held(:'anna'), 0, 'user cannot change points_held');
select ok(not (select bankid_verified from profiles where id = :'anna'), 'user cannot set bankid_verified');
select is((select display_name from profiles where id = :'anna'), 'Anna A', 'user can change display name');

-- AC-PTS-13: ledger is append-only, even for the service role.
select throws_ok(format('update point_transactions set delta_available = 100 where user_id = %L', :'anna'),
                 'P0001', 'ledger_is_append_only', 'ledger rows cannot be updated');
select throws_ok(format('delete from point_transactions where user_id = %L', :'anna'),
                 'P0001', 'ledger_is_append_only', 'ledger rows cannot be deleted');

select tests.as_user(:'anna');
select throws_ok(format($$insert into point_transactions (user_id, kind, delta_available, delta_held, available_after, held_after)
                          values (%L, 'admin_adjust', 50, 0, 60, 0)$$, :'anna'),
                 '42501', null, 'clients cannot insert ledger rows');
select is((select count(*) from point_transactions), 1::bigint, 'users only see their own ledger rows');
reset role;

-- AC-PTS-2: CHECK constraint blocks negative balances.
select throws_ok(format($$select apply_points(%L, 'admin_adjust', -11, 0, null, 'test')$$, :'anna'),
                 'P0001', 'insufficient_points', 'balance can never go negative');

select * from finish();
rollback;
