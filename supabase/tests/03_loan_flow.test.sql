begin;
select plan(50);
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

create function tests.total_points() returns bigint language sql security definer as $$
  select sum(points_available + points_held) from public.profiles $$;
create function tests.minted() returns bigint language sql security definer as $$
  select sum(delta_available + delta_held) from public.point_transactions
   where kind in ('signup_grant', 'admin_adjust', 'bonus') $$;
-- Points removed from circulation by the balance cap.
create function tests.forfeited() returns bigint language sql security definer as $$
  select coalesce(sum(forfeited), 0) from public.point_transactions where kind = 'payout' $$;
grant execute on all functions in schema tests to authenticated;

select tests.create_user('Lender', tests.north(0.5)) as lender \gset
select tests.create_user('Borrower') as borrower \gset
select tests.create_user('Other', tests.north(1)) as other \gset
select tests.create_user('Far', tests.north(11)) as far \gset
select tests.create_user('Unverified', p_verified => false) as unv \gset
-- Costs: drill 6, ladder 8, trailer 20, screwdriver 3.
select tests.create_listing(:'lender', 'drill') as drill \gset
select tests.create_listing(:'lender', 'ladder') as ladder \gset
select tests.create_listing(:'lender', 'trailer') as trailer \gset
select tests.create_listing(:'lender', 'screwdriver') as screw \gset

-- ---- Request validation -------------------------------------------------
select tests.as_user(:'lender');
select throws_ok(format('select request_loan(%L, public.today(), public.today() + 1)', :'drill'),
                 'P0001', 'cannot_borrow_own_item', 'AC-PTS-10: cannot request own listing');
select tests.as_user(:'far');
select throws_ok(format('select request_loan(%L, public.today(), public.today() + 1)', :'drill'),
                 'P0001', 'too_far_away', 'cannot request beyond the max distance');
select tests.as_user(:'unv');
select throws_ok(format('select request_loan(%L, public.today(), public.today() + 1)', :'drill'),
                 'P0001', 'verification_required', 'AC-AUTH-4: unverified user cannot request');
select tests.as_user(:'borrower');
select throws_ok(format('select request_loan(%L, public.today(), public.today() + 1)', :'trailer'),
                 'P0001', 'insufficient_points', 'AC-PTS-3: request refused when available < cost');
select throws_ok(format('select request_loan(%L, public.today() - 1, public.today() + 1)', :'drill'),
                 'P0001', 'start_in_past', 'AC-DATE-2: cannot start in the past');
select throws_ok(format('select request_loan(%L, public.today() + 2, public.today() + 1)', :'drill'),
                 'P0001', 'invalid_dates', 'AC-DATE-2: to must be >= from');
select throws_ok(format('select request_loan(%L, public.today(), public.today() + 31)', :'drill'),
                 'P0001', 'outside_availability', 'AC-DATE-1: must be inside availability');

-- Top up the borrower so the later scenarios can afford their loans.
reset role;
select admin_adjust_points(:'borrower', 30, 'Testpåfyllning');
select tests.as_user(:'borrower');

-- ---- Happy path: request, accept, handover, return (both confirm) --------
select (request_loan(:'drill', public.today() + 1, public.today() + 3, 'Hej!')).id as loan1 \gset
select is(tests.status(:'loan1'), 'requested', 'request created');
select throws_ok(format('select request_loan(%L, public.today() + 1, public.today() + 3)', :'drill'),
                 'P0001', 'request_already_pending', 'no duplicate pending request');
select is(tests.avail(:'borrower'), 40, 'AC-PTS-9/Q3: requesting holds nothing');
select throws_ok(format('select respond_to_loan(%L, true)', :'loan1'),
                 'P0001', 'only_lender', 'AC-LOAN-3: borrower cannot accept');
select throws_ok(format('select confirm_return(%L)', :'loan1'),
                 'P0001', 'invalid_status', 'AC-LOAN-2: confirm return on requested is refused');

select tests.as_user(:'other');
select throws_ok(format('select respond_to_loan(%L, true)', :'loan1'),
                 'P0001', 'loan_not_found', 'AC-AUTH-11: outsider cannot touch the loan');
select is((select count(*) from loans), 0::bigint, 'outsider cannot see the loan');

select tests.as_user(:'lender');
select is((respond_to_loan(:'loan1', true)).status, 'accepted', 'lender accepts');
select is((respond_to_loan(:'loan1', true)).status, 'accepted', 'AC-PTS-8: accepting twice is idempotent');
reset role;
select is(tests.avail(:'borrower'), 34, 'AC-PTS-4: available -6 on accept');
select is(tests.held(:'borrower'), 6, 'AC-PTS-4: held +6 on accept');
select is(tests.avail(:'lender'), 10, 'AC-PTS-4: lender unchanged on accept');

select tests.as_user(:'borrower');
select is((confirm_handover(:'loan1')).status, 'accepted', 'AC-LOAN-4: one handover confirmation does not change state');
select is((confirm_handover(:'loan1')).status, 'accepted', 'handover confirm is idempotent');
select tests.as_user(:'lender');
select is((confirm_handover(:'loan1')).status, 'on_loan', 'both confirmed handover -> on_loan');
select throws_ok(format('select cancel_loan(%L)', :'loan1'),
                 'P0001', 'invalid_status', 'cannot cancel after handover');
select tests.as_user(:'borrower');
select is((confirm_return(:'loan1')).status, 'on_loan', 'borrower confirms return first: still on_loan');
select tests.as_user(:'lender');
select is((confirm_return(:'loan1')).status, 'returned', 'both confirmed return -> returned');
select is((confirm_return(:'loan1')).status, 'returned', 'AC-PTS-8: return confirm is idempotent');
reset role;
select is(tests.held(:'borrower'), 0, 'AC-PTS-6: borrower held -6 on payout');
-- 10 + 6 payout + 3 first-loan bonus for this listing.
select is(tests.avail(:'lender'), 19, 'AC-PTS-6: lender available +6 on payout (+3 first-loan bonus)');
select is((select count(*) from point_transactions where loan_id = :'loan1' and kind = 'payout'), 2::bigint,
          'payout written once per party');

-- ---- Lender confirms first: 48 h window, auto payout ---------------------
select tests.as_user(:'borrower');
select (request_loan(:'screw', public.today(), public.today() + 1)).id as loan2 \gset
select tests.as_user(:'lender');
select respond_to_loan(:'loan2', true);
select confirm_handover(:'loan2');
select tests.as_user(:'borrower');
select confirm_handover(:'loan2');
select tests.as_user(:'lender');
select is((confirm_return(:'loan2')).status, 'return_pending', 'lender confirms alone -> return_pending');
reset role;
select is((settle_loans() ->> 'paid_out')::int, 0, 'no payout before 48 h');
update loans set lender_return_at = now() - interval '48 hours 1 second' where id = :'loan2';
select is((settle_loans() ->> 'paid_out')::int, 1, 'AC-LOAN-4b: payout after 48 h without objection');
select is((settle_loans() ->> 'paid_out')::int, 0, 'AC-LOAN-4c: job running again pays nothing');
select is(tests.status(:'loan2'), 'returned', 'auto-paid loan is returned');
-- 19 + 3 payout + 3 first-loan bonus for the screwdriver.
select is(tests.avail(:'lender'), 25, 'lender paid exactly once');

-- ---- Borrower objects within 48 h -> disputed, points stay held --------
select tests.as_user(:'borrower');
select (request_loan(:'screw', public.today() + 5, public.today() + 6)).id as loan3 \gset
select tests.as_user(:'lender');
select respond_to_loan(:'loan3', true);
select confirm_handover(:'loan3');
select tests.as_user(:'borrower');
select confirm_handover(:'loan3');
select tests.as_user(:'lender');
select confirm_return(:'loan3');
select tests.as_user(:'borrower');
select is((dispute_loan(:'loan3', 'Jag har den fortfarande')).status, 'disputed', 'borrower objects -> disputed');
reset role;
update loans set lender_return_at = now() - interval '3 days' where id = :'loan3';
select settle_loans();
select is(tests.status(:'loan3'), 'disputed', 'AC-LOAN-8: dispute is not auto-paid');
select is(tests.held(:'borrower'), 3, 'AC-LOAN-8: points stay held during dispute');
select is((resolve_dispute(:'loan3', 'returned', false)).status, 'returned', 'support resolves in borrower''s favour');
select is(tests.held(:'borrower'), 0, 'release returns held points');

-- ---- Cancel, decline, expiry, auto-decline, overlap ---------------------
select tests.as_user(:'borrower');
select (request_loan(:'ladder', public.today() + 10, public.today() + 12)).id as loan4 \gset
select tests.as_user(:'other');
select (request_loan(:'ladder', public.today() + 12, public.today() + 14)).id as loan5 \gset
select (request_loan(:'ladder', public.today() + 20, public.today() + 21)).id as loan6 \gset
select tests.as_user(:'lender');
select respond_to_loan(:'loan4', true);
reset role;
select is(tests.status(:'loan5'), 'declined', 'AC-DATE-5: overlapping pending request auto-declined');
select is(tests.status(:'loan6'), 'requested', 'non-overlapping request untouched');
select tests.as_user(:'borrower');
select is((cancel_loan(:'loan4')).status, 'cancelled', 'borrower cancels accepted loan');
select is((cancel_loan(:'loan4')).status, 'cancelled', 'AC-PTS-8: cancel twice is idempotent');
reset role;
select is((select count(*) from point_transactions where loan_id = :'loan4' and kind = 'release'), 1::bigint,
          'AC-PTS-5: exactly one release');

update loans set expires_at = now() - interval '1 second' where id = :'loan6';
select settle_loans();
select is(tests.status(:'loan6'), 'expired', 'AC-LOAN-5: unanswered request expires after 48 h');
select is((select count(*) from point_transactions where loan_id = :'loan6'), 0::bigint, 'AC-PTS-9: expiry writes no ledger rows');

-- Exclusion constraint: overlapping accepted loans are impossible (AC-DATE-3/4).
select throws_ok(format($$insert into loans (listing_id, borrower_id, lender_id, start_date, end_date, points_cost, status)
                          values (%L, %L, %L, public.today() + 3, public.today() + 5, 6, 'accepted'),
                                 (%L, %L, %L, public.today() + 5, public.today() + 7, 6, 'accepted')$$,
                        :'drill', :'borrower', :'lender', :'drill', :'other', :'lender'),
                 '23P01', null, 'AC-DATE-3: overlapping accepted loans violate the constraint');

-- Listing with an accepted loan can't be removed (AC-LIST-6).
select tests.as_user(:'borrower');
select (request_loan(:'screw', public.today() + 8, public.today() + 9)).id as loan7 \gset
select tests.as_user(:'lender');
select respond_to_loan(:'loan7', true);
select throws_ok(format($$update listings set status = 'removed' where id = %L$$, :'screw'),
                 'P0001', 'listing_has_active_loan', 'AC-LIST-6: cannot remove listing with accepted loan');
reset role;

-- AC-PTS-12: conservation of points.
select is(tests.total_points(), tests.minted() - tests.forfeited(), 'AC-PTS-12: total points equal minted minus forfeited points');

select * from finish();
rollback;
