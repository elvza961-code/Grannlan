-- Minimal stand-in for the parts of Supabase the migrations use, so the
-- migrations and pgTAP tests can run on a plain Postgres (no Docker):
--   bash supabase/scripts/test-local.sh
-- Not used by `supabase db reset` / `supabase test db`, which run on the real stack.
do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'service_role') then create role service_role nologin bypassrls; end if;
end $$;
grant anon, authenticated, service_role to current_user;
create schema if not exists extensions;
create schema if not exists auth;
create extension if not exists pgcrypto with schema extensions;
grant usage on schema auth, public, extensions to anon, authenticated, service_role;
create table if not exists auth.users (
  instance_id         uuid,
  id                  uuid primary key default gen_random_uuid(),
  aud                 text,
  role                text,
  email               text,
  encrypted_password  text,
  confirmation_token  text,
  recovery_token      text,
  email_change_token_new text,
  email_change        text,
  raw_app_meta_data   jsonb not null default '{}',
  updated_at          timestamptz,
  phone               text,
  email_confirmed_at  timestamptz,
  phone_confirmed_at  timestamptz,
  raw_user_meta_data  jsonb not null default '{}',
  created_at          timestamptz not null default now()
);
create or replace function auth.uid() returns uuid language sql stable as $$
  select coalesce(
    nullif(current_setting('request.jwt.claim.sub', true), ''),
    (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub')
  )::uuid
$$;
grant execute on function auth.uid() to anon, authenticated, service_role;
alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
alter default privileges in schema public grant all on sequences to anon, authenticated, service_role;
alter default privileges in schema public grant execute on functions to anon, authenticated, service_role;
