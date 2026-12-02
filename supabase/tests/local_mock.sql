-- Local/CI stand-in for the Supabase platform pieces the migrations and
-- pgTAP suites touch: the auth schema (users + auth.uid()), the pg_net
-- net.http_post function (the real extension is unavailable locally), the
-- Supabase roles, and the extensions the schema relies on. Apply BEFORE the
-- migrations; apply local_grants.sql AFTER them. The on_auth_user_created
-- trigger is intentionally NOT created here: migration
-- 20261202090000_phase2_identity.sql creates it together with
-- public.handle_new_user.

create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;
create extension if not exists pgtap;

-- Supabase roles (no-op when they already exist).
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then
    create role anon nologin;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'service_role') then
    create role service_role nologin;
  end if;
end $$;

create schema if not exists auth;

-- auth.uid() as PostgREST provides it: the sub claim of the request JWT.
create or replace function auth.uid()
returns uuid
language sql
stable
set search_path = ''
as $$ select (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub')::uuid $$;

create table if not exists auth.users (
  instance_id uuid,
  id uuid not null primary key,
  aud text,
  role text,
  email text unique,
  encrypted_password text,
  email_confirmed_at timestamptz,
  raw_app_meta_data jsonb,
  raw_user_meta_data jsonb,
  created_at timestamptz,
  updated_at timestamptz
);

-- pg_net stand-in: the trigger in migration 20261202110000 calls
-- net.http_post; locally it is a no-op (delivery is covered by the worker
-- recovery cron and the Deno tests).
create schema if not exists net;
create or replace function net.http_post(
  url text,
  body jsonb default '{}'::jsonb,
  params jsonb default '{}'::jsonb,
  headers jsonb default '{}'::jsonb,
  timeout_milliseconds integer default 5000
)
returns integer
language plpgsql
set search_path = ''
as $$ begin return 0; end $$;
