-- Mirrors packages/shared/src/economy.ts; change both together.
-- Points economy rules from the research report (approved by the product owner):
--   * Monthly top-up: verified users whose balance (available + held) is
--     below 6 get up to 3 points, never above 6. Keeps borrowers from going broke when
--     active lenders accumulate points.
--   * +3 points for each of a user's first 3 listings, paid when the listing
--     completes its first loan, to seed supply without rewarding fake listings.
--   * Earnings are capped at max_points_balance() (100), see apply_points().
-- Bonuses use the 'bonus' ledger kind with a bonus_key, which makes each one
-- happen at most once per user.

create or replace function public.topup_floor() returns integer language sql immutable as $$ select 6 $$;
create or replace function public.topup_amount() returns integer language sql immutable as $$ select 3 $$;
create or replace function public.first_listing_bonus() returns integer language sql immutable as $$ select 3 $$;
create or replace function public.first_listing_bonus_count() returns integer language sql immutable as $$ select 3 $$;

-- Run monthly by pg_cron. Safe to run repeatedly: one top-up per user and month.
create or replace function public.monthly_topup()
returns integer
language plpgsql security definer set search_path = public as $$
declare
  v_key   text := 'topup:' || to_char(public.today(), 'YYYY-MM');
  v_user  record;
  v_count integer := 0;
begin
  for v_user in
    select p.id, p.points_available + p.points_held as balance
      from public.profiles p
     where p.points_available + p.points_held < public.topup_floor()
       and (p.email_verified or p.phone_verified or p.bankid_verified)
       and not exists (select 1 from public.point_transactions t
                        where t.user_id = p.id and t.bonus_key = v_key)
     for update of p skip locked
  loop
    perform public.apply_points(
      v_user.id, 'bonus',
      least(public.topup_amount(), public.topup_floor() - v_user.balance), 0,
      null, 'Månadspåfyllning', v_key);
    v_count := v_count + 1;
  end loop;
  return v_count;
end $$;
revoke all on function public.monthly_topup() from public, anon, authenticated;

-- +3 points for each of the owner's first 3 listings, paid when that
-- listing completes its first loan (research report: paying on the first
-- loan, not at creation, stops throwaway listings). Called from _payout.
-- Keyed by listing id, so it's paid at most once per listing and at most
-- first_listing_bonus_count() times per user.
create or replace function public.maybe_first_listing_bonus(p_owner uuid, p_listing uuid)
returns void language plpgsql security definer set search_path = public as $$
declare
  v_paid integer;
begin
  select count(*) into v_paid from public.point_transactions
   where user_id = p_owner and bonus_key like 'first\_listing:%';
  if v_paid < public.first_listing_bonus_count()
     and not exists (select 1 from public.point_transactions
                      where user_id = p_owner and bonus_key = 'first_listing:' || p_listing) then
    perform public.apply_points(p_owner, 'bonus', public.first_listing_bonus(), 0, null,
                                'Bonus för första lånet av en annons', 'first_listing:' || p_listing);
  end if;
end $$;
revoke all on function public.maybe_first_listing_bonus(uuid, uuid) from public, anon, authenticated;

-- Hook the bonus into payouts (redefines _payout from the loan-flow migration).
create or replace function public._payout(p_loan public.loans, p_status public.loan_status default 'returned')
returns public.loans language plpgsql security definer set search_path = public as $$
declare
  v_loan public.loans;
begin
  update public.loans set status = p_status, returned_at = now()
   where id = p_loan.id returning * into v_loan;
  perform public.apply_points(p_loan.borrower_id, 'payout', 0, -p_loan.points_cost, p_loan.id, 'Lån återlämnat');
  perform public.apply_points(p_loan.lender_id, 'payout', p_loan.points_cost, 0, p_loan.id, 'Utlåning klar');
  if p_status = 'returned' then
    perform public.maybe_first_listing_bonus(p_loan.lender_id, p_loan.listing_id);
  end if;
  return v_loan;
end $$;
revoke all on function public._payout(public.loans, public.loan_status) from public, anon, authenticated;

do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    -- 06:00 UTC on the 1st of every month.
    perform cron.schedule('monthly-topup', '0 6 1 * *', 'select public.monthly_topup()');
  end if;
end $$;
