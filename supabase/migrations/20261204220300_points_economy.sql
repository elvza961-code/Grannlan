-- Mirrors packages/shared/src/economy.ts; change both together.
-- Points economy rules from the research report (approved by the product owner):
--   * Monthly top-up: verified users whose balance (available + held) is
--     below 6 get up to 3 points, never above 6. Keeps borrowers from going broke when
--     active lenders accumulate points.
--   * +3 points for each of a user's first 3 listings, to seed supply.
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

-- +3 points for each of the owner's first 3 listings. Counted from the bonuses
-- already paid, so removing and re-creating listings doesn't earn more.
create or replace function public.listings_first_bonus()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_n integer;
begin
  select count(*) + 1 into v_n from public.point_transactions
   where user_id = new.owner_id and bonus_key like 'first\_listing:%';
  if v_n <= public.first_listing_bonus_count() then
    perform public.apply_points(new.owner_id, 'bonus', public.first_listing_bonus(), 0, null,
                                'Bonus för annons ' || v_n, 'first_listing:' || v_n);
  end if;
  return new;
end $$;

create trigger listings_first_bonus after insert on public.listings
  for each row execute function public.listings_first_bonus();

do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    -- 06:00 UTC on the 1st of every month.
    perform cron.schedule('monthly-topup', '0 6 1 * *', 'select public.monthly_topup()');
  end if;
end $$;
