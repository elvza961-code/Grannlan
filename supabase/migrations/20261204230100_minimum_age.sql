-- Users must be 18 or older to list, borrow or post (product decision).
-- The birth date is entered once at sign-up through set_birth_date; only
-- support can change it later. BankID verification can fill it in later.

alter table public.profiles add column birth_date date
  check (birth_date is null or birth_date between date '1900-01-01' and public.today());

create or replace function public.minimum_age_years()
returns integer language sql immutable as $$ select 18 $$;

create or replace function public.is_adult(p_user uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select birth_date <= (public.today() - make_interval(years => public.minimum_age_years()))::date
                     from public.profiles where id = p_user), false);
$$;

-- Verified (email, phone or BankID) and at least 18. Used by listing,
-- request and looking-for rules; the app reads profiles.birth_date to tell
-- "verify your email" and "enter your birth date" apart.
create or replace function public.is_verified(p_user uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select (email_verified or phone_verified or bankid_verified)
                     from public.profiles where id = p_user), false)
     and public.is_adult(p_user);
$$;

create or replace function public.set_birth_date(p_birth_date date)
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not_authenticated'; end if;
  if p_birth_date is null or p_birth_date > public.today() or p_birth_date < date '1900-01-01' then
    raise exception 'invalid_birth_date';
  end if;
  update public.profiles set birth_date = p_birth_date
   where id = auth.uid() and birth_date is null;
  if not found then raise exception 'birth_date_already_set'; end if;
end $$;
revoke all on function public.set_birth_date(date) from public, anon;
grant execute on function public.set_birth_date(date) to authenticated;

-- Clients can't edit birth_date directly (set once via set_birth_date).
create or replace function public.profiles_guard()
returns trigger language plpgsql as $$
begin
  if current_user in ('authenticated', 'anon') then
    new.points_available := old.points_available;
    new.points_held      := old.points_held;
    new.email_verified   := old.email_verified;
    new.phone_verified   := old.phone_verified;
    new.bankid_verified  := old.bankid_verified;
    new.birth_date       := old.birth_date;
  end if;
  return new;
end $$;
