begin;
select plan(14);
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

select tests.create_user('Owner') as owner \gset
select tests.create_user('Other') as other \gset
select tests.create_user('Unverified', p_verified => false) as unv \gset
select gen_random_uuid() as lid \gset

select tests.as_user(:'owner');
select lives_ok(format($$insert into listings (id, owner_id, item_type, title, photo_paths, available_from, available_to, estimated_value_sek)
                        values (%L, %L, 'drill', 'Borrmaskin', array[%L], public.today(), public.today() + 7, 1500)$$,
                        :'lid', :'owner', :'owner' || '/' || :'lid' || '/1.jpg'),
                'AC-LIST-2: owner creates a listing');
select is((select points_cost from listings where id = :'lid'), 6, 'AC-LIST-3: cost set from catalog');
select throws_ok(format($$insert into listings (owner_id, item_type, title, photo_paths, available_from, available_to, points_cost, estimated_value_sek)
                          values (%L, 'drill', 'Billig borr', array[%L], public.today(), public.today() + 7, 1, 1500)$$,
                        :'owner', :'owner' || '/x/1.jpg'),
                 'P0001', 'points_cost_mismatch', 'AC-LIST-3: client-sent cost different from catalog is rejected');
select throws_ok(format($$update listings set points_cost = 99 where id = %L$$, :'lid'),
                 'P0001', 'points_cost_mismatch', 'AC-LIST-3: cost cannot be changed on update');
select throws_ok(format($$insert into listings (owner_id, item_type, title, photo_paths, available_from, available_to, estimated_value_sek)
                          values (%L, 'drill', 'Borr', '{}', public.today(), public.today() + 7, 1500)$$, :'owner'),
                 '23514', null, 'AC-LIST-2: at least one photo required');
select throws_ok(format($$insert into listings (owner_id, item_type, title, photo_paths, available_from, available_to, estimated_value_sek)
                          values (%L, 'drill', 'Borr', array['x/1.jpg'], public.today() - 1, public.today() + 7, 1500)$$, :'owner'),
                 'P0001', 'start_in_past', 'AC-LIST-4: availability cannot start in the past');
select throws_ok(format($$insert into listings (owner_id, item_type, title, photo_paths, available_from, available_to, estimated_value_sek)
                          values (%L, 'drill', 'Borr', array[%L], public.today(), public.today() + 7, 1500)$$, :'other', :'other' || '/1.jpg'),
                 '42501', null, 'AC-AUTH-11: cannot create a listing for another user');
select lives_ok(format($$update listings set status = 'paused' where id = %L$$, :'lid'), 'AC-LIST-5: owner pauses listing');

select tests.as_user(:'other');
select is((select count(*) from listings where id = :'lid'), 0::bigint, 'paused listing hidden from others');
update listings set title = 'Hijacked' where id = :'lid';
reset role;
select is((select title from listings where id = :'lid'), 'Borrmaskin', 'AC-LIST-8: cannot edit another user''s listing');

select tests.as_user(:'unv');
select throws_ok(format($$insert into listings (owner_id, item_type, title, photo_paths, available_from, available_to, estimated_value_sek)
                          values (%L, 'drill', 'Borr', array[%L], public.today(), public.today() + 7, 1500)$$, :'unv', :'unv' || '/1.jpg'),
                 'P0001', 'verification_required', 'AC-AUTH-4: unverified user cannot list');

select tests.as_anon();
select ok((select count(*) from item_types) > 0, 'catalog readable before sign-in');
select is((select count(*) from listings), 0::bigint, 'AC-AUTH-1: anon sees no listings');
select is((select count(*) from profiles), 0::bigint, 'AC-AUTH-1: anon sees no profiles');
reset role;

select * from finish();
rollback;
