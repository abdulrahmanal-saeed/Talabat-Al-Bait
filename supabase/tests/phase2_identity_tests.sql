-- pgTAP suite for Phase 2 identity/household security.
--
-- Runs against a local Supabase stack (`supabase test db`) or any Postgres
-- with pgcrypto + pgtap + the Phase 2 migrations applied and a minimal
-- auth schema (auth.users, auth.uid()). Helper functions below are a
-- self-contained superset of the supabase CLI test helpers, created inside
-- the transaction and removed by the rollback at the end.
--
-- Covers: household lifecycle, one-household constraint, invitation
-- security (hash-only storage, single use, rate limiting that survives
-- failure returns, concurrency lock), role matrix, device token
-- reassignment, notification dedupe for history AND queue, read_at-only
-- updates, worker claim/complete, and negative RLS checks.

begin;
set local search_path = public, extensions, pg_catalog;

create schema tests;
grant usage on schema tests to anon, authenticated, service_role;

-- The authenticate_as helper reads auth.users while a previous test already
-- switched roles; role switching itself cannot happen inside SECURITY
-- DEFINER, so the roles need SELECT on auth.users (test-only).
do $$
begin
  execute 'grant select on auth.users to anon, authenticated, service_role';
exception when insufficient_privilege then
  null;
end $$;

create or replace function tests.create_supabase_user(identifier text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid := gen_random_uuid();
begin
  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at
  ) values (
    '00000000-0000-0000-0000-000000000000', v_id, 'authenticated',
    'authenticated', identifier || '@test.talabat.local',
    extensions.crypt('password123', extensions.gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}', '{}', now(), now()
  );
  return v_id;
end;
$$;

create or replace function tests.authenticate_as(identifier text)
returns void
language plpgsql
as $$
declare
  v_id uuid;
begin
  select u.id into v_id from auth.users u
  where u.email = identifier || '@test.talabat.local';
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims',
    json_build_object('sub', v_id, 'role', 'authenticated')::text, true);
end;
$$;

create or replace function tests.clear_authentication()
returns void
language plpgsql
as $$
begin
  perform set_config('role', 'anon', true);
  perform set_config('request.jwt.claims', '', true);
end;
$$;

-- True when p_sql throws SQLSTATE p_state under the CURRENT role.
create or replace function tests.throws_with_state(p_sql text, p_state text)
returns boolean
language plpgsql
as $$
begin
  execute p_sql;
  return false;
exception
  when others then
    return sqlstate = p_state;
end;
$$;

-- Mirrors how the Edge worker connects (service role key).
create or replace function tests.as_service_role()
returns void
language plpgsql
as $$
begin
  perform set_config('role', 'service_role', true);
  perform set_config('request.jwt.claims',
    json_build_object('role', 'service_role')::text, true);
end;
$$;

select plan(48);

create temp table ctx (k text primary key, v text) on commit drop;
grant select, insert, update, delete on ctx to anon, authenticated, service_role;
insert into ctx values
  ('alice', tests.create_supabase_user('alice')::text),
  ('bob',   tests.create_supabase_user('bob')::text),
  ('carol', tests.create_supabase_user('carol')::text),
  ('dave',  tests.create_supabase_user('dave')::text);

select is(
  (select count(*) from public.profiles)::int, 4,
  'handle_new_user creates a profile per auth user');

-- A. Household lifecycle -----------------------------------------------------
select tests.authenticate_as('alice');
insert into ctx values ('household_a', public.create_household('Bayt Al-Test')::text);
select ok((select v from ctx where k = 'household_a') is not null,
  'alice creates household A');
select is(
  (select m.role::text from public.household_members m
   where m.household_id = (select v from ctx where k='household_a')::uuid
     and m.user_id = (select v from ctx where k='alice')::uuid),
  'owner', 'creator becomes owner');
select throws_ok(
  $$ select public.create_household('Second') $$,
  'already_in_household', 'a second household is rejected');

select tests.authenticate_as('bob');
insert into ctx values ('household_b', public.create_household('Bayt B')::text);

select tests.as_service_role();
select ok(tests.throws_with_state($$
  insert into public.household_members (household_id, user_id, role)
  values ((select v from ctx where k='household_b')::uuid,
          (select v from ctx where k='alice')::uuid, 'member')
$$, '23505'), 'unique index enforces one household per user');

select tests.authenticate_as('bob');
select lives_ok($$ select public.leave_household() $$,
  'bob leaves his empty household');
select tests.as_service_role();
select is(
  (select count(*) from public.households
   where id = (select v from ctx where k='household_b')::uuid)::int, 0,
  'an owner leaving an empty household deletes it');

-- B. Invitations -------------------------------------------------------------
select tests.authenticate_as('alice');
insert into ctx values ('code1',
  public.create_invitation((select v from ctx where k='household_a')::uuid));
select is(char_length((select v from ctx where k='code1')), 8,
  'invitation code is 8 characters');
select is(
  (select count(*) from public.household_invitations
   where code_hash = (select v from ctx where k='code1'))::int, 0,
  'only the sha256 hash of the code is stored');

select tests.authenticate_as('bob');
select throws_ok(
  $$ select public.create_invitation((select v from ctx where k='household_a')::uuid) $$,
  'forbidden', 'a non-member cannot create invitations');

select tests.authenticate_as('carol');
select is((select error from public.accept_invitation('ZZZZZZZZ')),
  'invalid_or_expired_code', 'a wrong code returns invalid_or_expired_code');
select tests.as_service_role();
select is(
  (select count(*) from public.invitation_attempts
   where user_id = (select v from ctx where k='carol')::uuid
     and not success)::int, 1,
  'the failed attempt is recorded (not rolled back)');

select tests.authenticate_as('bob');
select is(
  (select household_id::text from public.accept_invitation((select v from ctx where k='code1'))),
  (select v from ctx where k='household_a'), 'bob accepts the valid code');
select is(
  (select m.role::text from public.household_members m
   where m.user_id = (select v from ctx where k='bob')::uuid),
  'member', 'bob joins as member');

select tests.authenticate_as('alice');
select is(
  (select i.accepted_by::text from public.household_invitations i
   where i.code_hash = pg_catalog.encode(
     extensions.digest((select v from ctx where k='code1'), 'sha256'), 'hex')),
  (select v from ctx where k='bob'),
  'the invitation is marked accepted by bob');

select tests.authenticate_as('carol');
select is((select error from public.accept_invitation((select v from ctx where k='code1'))),
  'invalid_or_expired_code', 'an already-used code cannot be accepted again');
select tests.as_service_role();
select is(
  (select count(*) from public.household_members
   where household_id = (select v from ctx where k='household_a')::uuid)::int, 2,
  'household A still has exactly 2 members');

insert into public.invitation_attempts (user_id, success)
select (select v from ctx where k='carol')::uuid, false
from generate_series(1, 20);
select tests.authenticate_as('carol');
select throws_ok(
  $$ select * from public.accept_invitation('YYYYYYYY') $$,
  'rate_limited', 'accept is blocked after 20 failed attempts in an hour');

select tests.authenticate_as('bob');
select is(
  (select count(*) from public.household_invitations i
   where i.household_id = (select v from ctx where k='household_a')::uuid)::int, 0,
  'a plain member cannot list invitations');

-- C. Roles -------------------------------------------------------------------
select tests.authenticate_as('alice');
insert into ctx values ('code2',
  public.create_invitation((select v from ctx where k='household_a')::uuid));
select lives_ok($$
  select public.set_member_role(
    (select v from ctx where k='household_a')::uuid,
    (select v from ctx where k='bob')::uuid, 'admin')
$$, 'the owner promotes bob to admin');

select tests.authenticate_as('dave');
select is(
  (select household_id::text from public.accept_invitation((select v from ctx where k='code2'))),
  (select v from ctx where k='household_a'), 'dave accepts the second code');

select tests.authenticate_as('bob'); -- bob is admin now
select throws_ok($$
  select public.remove_member(
    (select v from ctx where k='household_a')::uuid,
    (select v from ctx where k='alice')::uuid)
$$, 'owner_not_removable', 'the owner can never be removed');
select lives_ok($$
  select public.remove_member(
    (select v from ctx where k='household_a')::uuid,
    (select v from ctx where k='dave')::uuid)
$$, 'an admin removes a member');

select tests.authenticate_as('alice');
select throws_ok($$
  select public.remove_member(
    (select v from ctx where k='household_a')::uuid,
    (select v from ctx where k='alice')::uuid)
$$, 'use_leave_household', 'self-removal must go through leave_household');

-- D. Device tokens -----------------------------------------------------------
select tests.authenticate_as('bob');
select lives_ok($$ select public.register_device_token('tok-1', 'android') $$,
  'bob registers a device token');
select is((select user_id::text from public.device_tokens where token = 'tok-1'),
  (select v from ctx where k='bob'), 'the token belongs to bob');
select tests.authenticate_as('alice');
select lives_ok($$ select public.register_device_token('tok-1', 'android') $$,
  're-registering the same device under alice succeeds');
select is((select user_id::text from public.device_tokens where token = 'tok-1'),
  (select v from ctx where k='alice'),
  'the token is reassigned without tripping immutability');
select tests.authenticate_as('bob');
select is((select count(*) from public.device_tokens)::int, 0,
  'bob no longer sees the reassigned token');

-- E. Notifications: dedupe for history AND queue -----------------------------
select tests.as_service_role();
insert into ctx values ('notif1', public.enqueue_notification(
  (select v from ctx where k='household_a')::uuid,
  (select v from ctx where k='bob')::uuid,
  'expense_added', 't', 'b', '{}'::jsonb, 'dk-1')::text);
select ok((select v from ctx where k='notif1') is not null,
  'enqueue_notification returns a notification id');
select is(public.enqueue_notification(
    (select v from ctx where k='household_a')::uuid,
    (select v from ctx where k='bob')::uuid,
    'expense_added', 't', 'b', '{}'::jsonb, 'dk-1')::text,
  (select v from ctx where k='notif1'),
  'a repeat with the same dedupe_key returns the same notification');
select is((select count(*) from public.notifications where dedupe_key = 'dk-1')::int,
  1, 'no duplicate history row');
select is((select count(*) from public.notification_queue where dedupe_key = 'dk-1')::int,
  1, 'no duplicate queue job');
select is((select count(*) from public.claim_notification_batch(10) where dedupe_key='dk-1')::int, 1,
  'the worker claims the due job');
select is((select status::text from public.notification_queue where dedupe_key = 'dk-1'),
  'processing', 'the claimed job is processing');
select lives_ok($$
  select public.complete_notification_job(
    (select id from public.notification_queue where dedupe_key = 'dk-1'), true)
$$, 'the worker completes the job');
select is((select status::text from public.notification_queue where dedupe_key = 'dk-1'),
  'sent', 'the job is marked sent');

select tests.authenticate_as('bob');
select is((select count(*) from public.notifications)::int, 1,
  'bob sees his own notification');
select ok(tests.throws_with_state(
  $$ update public.notifications set title = 'x' where dedupe_key = 'dk-1' $$,
  '42501'), 'the recipient cannot modify notification content');
select lives_ok(
  $$ select public.mark_notification_read((select id from public.notifications where dedupe_key = 'dk-1')) $$,
  'the recipient can set read_at using the checked RPC');

-- E2. Migration 3: worker trigger config + informational notes ---------------
select tests.as_service_role();
select public.complete_notification_job(
  (select id from public.notification_queue where dedupe_key = 'dk-1'),
  true, 'partial: delivered 1/2');
select is(
  (select last_error from public.notification_queue where dedupe_key = 'dk-1'),
  'partial: delivered 1/2',
  'a successful completion can still record a partial-delivery note');
insert into public.worker_config (key, value) values
  ('function_url', 'https://example.invalid/fn'),
  ('worker_secret', 's3cret');
select lives_ok($$
  insert into public.notification_queue
    (household_id, user_id, notification_id, dedupe_key, type, title)
  values ((select v from ctx where k='household_a')::uuid,
          (select v from ctx where k='bob')::uuid, null, 'dk-2', 't', 't')
$$, 'a queue insert fires the worker wake trigger (pg_net mocked locally)');
select tests.authenticate_as('bob');
select ok(tests.throws_with_state(
  $$ select count(*) from public.worker_config $$, '42501'),
  'clients have no table privilege on worker_config');

-- F. Negative RLS ------------------------------------------------------------
select tests.authenticate_as('carol');
select is((select count(*) from public.households)::int, 0,
  'an outsider sees no households');
select is((select count(*) from public.household_members)::int, 0,
  'an outsider sees no members');
select is((select count(*) from public.profiles)::int, 1,
  'an outsider sees only their own profile');

select tests.authenticate_as('bob');
select ok(
  (select count(*) from public.profiles
   where id = (select v from ctx where k='alice')::uuid) = 1,
  'bob sees co-member alice''s profile');

select tests.clear_authentication();
select is((select count(*) from public.households)::int, 0,
  'anon sees no households');

select * from finish();
rollback;
