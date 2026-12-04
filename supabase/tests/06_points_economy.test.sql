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

-- Research-driven economy rules: cap, first-listing bonus, monthly top-up, auto radius.
delete from loans; delete from listings;

-- ---- Balance cap (100) --------------------------------------------------
create function tests.complete_loan(p_borrower uuid, p_listing uuid, p_offset integer) returns uuid
language plpgsql as $$
declare v_loan uuid; v_lender uuid;
begin
  select owner_id into v_lender from public.listings where id = p_listing;
  perform tests.as_user(p_borrower);
  v_loan := (public.request_loan(p_listing, public.today() + p_offset, public.today() + p_offset)).id;
  perform tests.as_user(v_lender);
  perform public.respond_to_loan(v_loan, true);
  perform public.confirm_handover(v_loan);
  perform tests.as_user(p_borrower);
  perform public.confirm_handover(v_loan);
  perform public.confirm_return(v_loan);
  perform tests.as_user(v_lender);
  perform public.confirm_return(v_loan);
  perform set_config('role', 'none', true);
  return v_loan;
end $$;

select tests.create_user('Rich', tests.north(0.3)) as rich \gset
select tests.create_user('Borrower') as bor \gset
select admin_adjust_points(:'bor', 50, 'Test: top up');
select tests.create_listing(:'rich', 'drill') as drill \gset
select is(tests.avail(:'rich'), 10, 'no bonus when a listing is created');
select admin_adjust_points(:'rich', 88, 'Test: to 98');
select tests.complete_loan(:'bor', :'drill', 0) as loan \gset
reset role;
select is(tests.status(:'loan'), 'returned', 'loan completed');
select is(tests.avail(:'rich'), 100, 'payout above the cap is not credited');
select is((select forfeited from point_transactions where user_id = :'rich' and kind = 'payout'), 4, 'payout records 4 forfeited');
select is((select forfeited from point_transactions where user_id = :'rich' and kind = 'bonus'), 3,
          'first-loan bonus at the cap is fully forfeited');
select is(tests.held(:'bor'), 0, 'borrower still pays the full cost');

-- ---- First-listing bonus: paid on each listing's first completed loan, max 3
select tests.create_user('Newbie', tests.north(0.2)) as nb \gset
select tests.create_listing(:'nb', 'hammer') as h \gset
select tests.create_listing(:'nb', 'saw') as s \gset
select tests.create_listing(:'nb', 'step_ladder') as sl \gset
select tests.create_listing(:'nb', 'waffle_iron') as w \gset
select tests.complete_loan(:'bor', :'h', 1);
select tests.complete_loan(:'bor', :'h', 2);
reset role;
select is(tests.avail(:'nb'), 10 + 3 + 3 + 3, 'two loans of one listing: two payouts, one bonus');
select tests.complete_loan(:'bor', :'s', 3);
select tests.complete_loan(:'bor', :'sl', 4);
select tests.complete_loan(:'bor', :'w', 5);
reset role;
select is((select count(*) from point_transactions where user_id = :'nb' and kind = 'bonus'), 3::bigint,
          'bonus paid for at most 3 listings');

-- ---- Monthly top-up ----------------------------------------------------
select tests.create_user('Broke') as broke \gset
select tests.create_user('Four') as four \gset
select tests.create_user('Six') as six \gset
select tests.create_user('Unverified', p_verified => false) as unv \gset
select admin_adjust_points(:'broke', -10, 'Test: to 0');
select admin_adjust_points(:'four', -6, 'Test: to 4');
select admin_adjust_points(:'six', -4, 'Test: to 6');
-- Held points count toward the floor: 2 available + 4 held = 6, no top-up.
select tests.create_user('Holder') as holder \gset
select admin_adjust_points(:'holder', -8, 'Test: to 2');
update profiles set points_held = 4 where id = :'holder';
select monthly_topup();
select is(tests.avail(:'broke'), 3, 'top-up gives 3 points to a user with 0');
select is(tests.avail(:'four'), 6, 'top-up stops at 6');
select is(tests.avail(:'six'), 6, 'no top-up at 6 or more');
select is(tests.avail(:'unv'), 0, 'no top-up for unverified users');
select is(tests.avail(:'holder'), 2, 'held points count toward the top-up floor');
select is(monthly_topup(), 0, 'second run in the same month tops up nobody');
select is(tests.avail(:'broke'), 3, 'only one top-up per month');

-- ---- Auto radius --------------------------------------------------------
select tests.create_user('Searcher', 59.0, 17.0) as me \gset
select tests.create_user('Near', 59.0 + 0.5 / 111.19508, 17.0) as near \gset
select tests.create_user('Mid', 59.0 + 1.8 / 111.19508, 17.0) as mid \gset
select tests.create_user('Far', 59.0 + 4.0 / 111.19508, 17.0) as far \gset
select tests.create_listing(:'near', 'drill') from generate_series(1, 5);
select tests.create_listing(:'mid', 'drill') from generate_series(1, 16);
select tests.create_listing(:'far', 'drill') as far_listing \gset
select tests.as_user(:'me');
select is((select distinct radius_km from search_listings()), 2::numeric,
          'auto radius picks the smallest step with at least 20 items (2 km)');
select ok(not exists (select 1 from search_listings() where id = :'far_listing'), 'auto radius leaves out items beyond it');
select ok(exists (select 1 from search_listings(p_max_km => 5) where id = :'far_listing'), 'an explicit radius overrides auto');
reset role;

-- Cap counts held points too: 90 available + 6 held, +9 bonus -> only 4 credited.
select tests.create_user('Holding') as hold \gset
select admin_adjust_points(:'hold', 80, 'Test: to 90');
update profiles set points_held = 6 where id = :'hold';
select apply_points(:'hold', 'bonus', 9, 0, null, 'Test', 'test:1');
select is(tests.avail(:'hold'), 94, 'cap counts available + held');

select * from finish();
rollback;
