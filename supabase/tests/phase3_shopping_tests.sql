-- pgTAP suite for Phase 3 shopping: products, lists, items, recurring
-- engine, sessions, RLS isolation, notifications, worker dedupe.
-- Same harness as phase2_identity_tests.sql: self-contained helpers,
-- transaction rolled back at the end. Requires the Phase 2 + Phase 3
-- migrations applied on a Postgres with pgcrypto + pgtap and the auth
-- schema mock.

begin;
set local search_path = public, extensions, pg_catalog;

create schema tests;
grant usage on schema tests to anon, authenticated, service_role;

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

select plan(67);

create temp table ctx (k text primary key, v text) on commit drop;
grant select, insert, update, delete on ctx to anon, authenticated, service_role;
insert into ctx values
  ('alice', tests.create_supabase_user('alice')::text),
  ('bob',   tests.create_supabase_user('bob')::text),
  ('carol', tests.create_supabase_user('carol')::text);

-- Households: A = alice (owner) + bob (member), B = carol.
select tests.authenticate_as('alice');
insert into ctx values ('household_a', public.create_household('Bayt A')::text);
insert into ctx values ('code_a',
  public.create_invitation((select v from ctx where k='household_a')::uuid));
select tests.authenticate_as('bob');
select public.accept_invitation((select v from ctx where k='code_a'));
select tests.authenticate_as('carol');
insert into ctx values ('household_b', public.create_household('Bayt B')::text);

-- A. Products ----------------------------------------------------------------
select tests.authenticate_as('alice');
with t as (
  insert into public.products (household_id, name, category, created_by)
  values (
    (select v from ctx where k='household_a')::uuid, 'Milk', 'Dairy',
    (select v from ctx where k='alice')::uuid)
  returning id
)
insert into ctx select 'product_milk', id::text from t;
select ok((select v from ctx where k='product_milk') is not null,
  'alice adds a product to household A');                                        -- 1
select ok(tests.throws_with_state(
  $$ insert into public.products (household_id, name, created_by)
     values ((select v from ctx where k='household_a')::uuid, '  MILK ',
             (select v from ctx where k='alice')::uuid) $$, '23505'),
  'duplicate product name (case-insensitive) is rejected');                     -- 2

select tests.authenticate_as('bob');
select is((select count(*) from public.products
  where household_id = (select v from ctx where k='household_a')::uuid)::int, 1,
  'bob (member) reads the catalog');                                            -- 3

select tests.authenticate_as('carol');
select is((select count(*) from public.products)::int, 0,
  'carol sees none of household A products');                                   -- 4
select ok(tests.throws_with_state(
  $$ insert into public.products (household_id, name, created_by)
     values ((select v from ctx where k='household_a')::uuid, 'Hack',
             (select v from ctx where k='carol')::uuid) $$, '42501'),
  'carol cannot write into household A');                                       -- 5

-- B. Lists and items ---------------------------------------------------------
select tests.authenticate_as('alice');
with t as (
  insert into public.shopping_lists (household_id, name, created_by)
  values ((select v from ctx where k='household_a')::uuid, 'Weekly',
          (select v from ctx where k='alice')::uuid)
  returning id
)
insert into ctx select 'list_a', id::text from t;
select ok((select v from ctx where k='list_a') is not null,
  'alice creates a shopping list');                                             -- 6

select tests.authenticate_as('bob');
with t as (
  insert into public.shopping_items
    (household_id, list_id, name, quantity, unit, priority, requested_by)
  values (
    (select v from ctx where k='household_a')::uuid,
    (select v from ctx where k='list_a')::uuid,
    'Bread', 2, 'pcs', 'urgent',
    (select v from ctx where k='bob')::uuid)
  returning id
)
insert into ctx select 'item_bread', id::text from t;
select ok((select v from ctx where k='item_bread') is not null,
  'bob adds an item (name-only style, urgent)');                                -- 7
select ok(tests.throws_with_state(
  $$ insert into public.shopping_items
       (household_id, list_id, name, requested_by)
     values ((select v from ctx where k='household_a')::uuid,
             (select v from ctx where k='list_a')::uuid, 'Forged',
             (select v from ctx where k='alice')::uuid) $$, '42501'),
  'an item cannot be attributed to someone else');                              -- 8

-- Notification trigger: bob added the item, so alice (and not bob) is told.
-- notification_queue is a system table with no client policies, so the
-- counts run as service_role.
select tests.as_service_role();
select is((select count(*) from public.notification_queue
  where type = 'shopping_item_added')::int, 1,
  'exactly one member is notified of the new item');                            -- 9
select is((select user_id::text from public.notification_queue
  where type = 'shopping_item_added'),
  (select v from ctx where k='alice'),
  'the notification goes to the other member');                                 -- 10

-- Muted preferences stop the notification.
select tests.authenticate_as('alice');
insert into public.notification_preferences (household_id, user_id, muted_types)
values ((select v from ctx where k='household_a')::uuid,
        (select v from ctx where k='alice')::uuid, '{shopping_item_added}');
select tests.authenticate_as('bob');
insert into public.shopping_items (household_id, list_id, name, requested_by)
values ((select v from ctx where k='household_a')::uuid,
        (select v from ctx where k='list_a')::uuid, 'Eggs',
        (select v from ctx where k='bob')::uuid);
select tests.as_service_role();
select is((select count(*) from public.notification_queue
  where type = 'shopping_item_added')::int, 1,
  'a muted member is not notified');                                            -- 11

-- C. Recurring engine --------------------------------------------------------
select tests.authenticate_as('alice');
with t as (
  insert into public.recurring_rules
    (household_id, name, frequency, next_run_at, auto_add, created_by)
  values ((select v from ctx where k='household_a')::uuid, 'Yogurt',
          'daily', now() - interval '1 minute', true,
          (select v from ctx where k='alice')::uuid)
  returning id
)
insert into ctx select 'rule_daily', id::text from t;
insert into ctx values ('rule_due_at',
  (select next_run_at::text from public.recurring_rules
   where id = (select v from ctx where k='rule_daily')::uuid));
select ok(tests.throws_with_state(
  $$ select public.process_recurring_due() $$, '42501'),
  'authenticated cannot run the scheduler');                                    -- 12

select tests.as_service_role();
select is(public.process_recurring_due(), 1,
  'the scheduler processes the due rule');                                      -- 13
select is((select count(*) from public.shopping_items
  where recurring_rule_id = (select v from ctx where k='rule_daily')::uuid)::int,
  1, 'auto_add put the item on the list');                                      -- 14
select is((select count(*) from public.recurring_runs
  where rule_id = (select v from ctx where k='rule_daily')::uuid)::int, 1,
  'the run is recorded once');                                                  -- 15
select is(
  (select count(*) from public.recurring_runs
   where rule_id = (select v from ctx where k='rule_daily')::uuid
     and item_id is not null)::int, 1,
  'the run links the created item');                                            -- 16
select is(public.process_recurring_due(), 0,
  'nothing is due right after processing');                                     -- 17

-- Dedupe: force the rule due again with the SAME occurrence time; the unique
-- (rule_id, scheduled_for) makes the second execution add nothing.
update public.recurring_rules
set next_run_at = (select v from ctx where k='rule_due_at')::timestamptz
where id = (select v from ctx where k='rule_daily')::uuid;
select is(public.process_recurring_due(), 0,
  'a duplicated execution claims nothing new');                                 -- 18
select is((select count(*) from public.shopping_items
  where recurring_rule_id = (select v from ctx where k='rule_daily')::uuid)::int,
  1, 'no duplicate item was created');                                          -- 19
select ok((select next_run_at > (select v from ctx where k='rule_due_at')::timestamptz
  from public.recurring_rules
  where id = (select v from ctx where k='rule_daily')::uuid),
  'the schedule still advanced past the duplicated occurrence');                -- 20

-- Next-occurrence computation.
select is(
  public.compute_next_occurrence('interval', 3, null, null,
    '2026-12-01 09:00+00'::timestamptz),
  '2026-12-04 09:00+00'::timestamptz,
  'interval: +3 days keeps the time of day');                                   -- 21
select is(
  public.compute_next_occurrence('weekdays', null, '{1}', null,
    '2026-12-02 09:00+00'::timestamptz), -- Wednesday
  '2026-12-07 09:00+00'::timestamptz, -- next Monday
  'weekdays: next Monday');                                                     -- 22
select is(
  public.compute_next_occurrence('specific_dates', null, null,
    '{2026-12-05,2026-12-20}'::date[],
    '2026-12-06 09:00+00'::timestamptz),
  '2026-12-20 09:00+00'::timestamptz,
  'specific_dates: the next listed date');                                      -- 23
select ok(public.compute_next_occurrence('specific_dates', null, null,
    '{2026-12-05}'::date[], '2026-12-06 09:00+00'::timestamptz) is null,
  'specific_dates: null when no date remains');                                 -- 24

-- Skip (member RPC).
select tests.authenticate_as('bob');
select public.skip_recurring_occurrence(
  (select v from ctx where k='rule_daily')::uuid,
  (select next_run_at from public.recurring_rules
    where id = (select v from ctx where k='rule_daily')::uuid));
select is((select status::text from public.recurring_runs
  where rule_id = (select v from ctx where k='rule_daily')::uuid
  order by scheduled_for desc limit 1), 'skipped',
  'a member can skip the current occurrence');                                  -- 25
select tests.authenticate_as('carol');
select ok(tests.throws_with_state(
  $$ select public.skip_recurring_occurrence(
       (select v from ctx where k='rule_daily')::uuid, now()) $$, '42501'),
  'a non-member cannot skip');                                                  -- 26

-- History reads.
select tests.authenticate_as('bob');
select ok((select count(*) from public.recurring_runs) > 0,
  'members read recurrence history');                                           -- 27
select tests.authenticate_as('carol');
select is((select count(*) from public.recurring_runs)::int, 0,
  'carol sees none of household A history');                                    -- 28

-- D. Shopping sessions -------------------------------------------------------
select tests.authenticate_as('alice');
with t as (
  insert into public.shopping_sessions
    (household_id, list_id, store, trip_budget, started_by)
  values ((select v from ctx where k='household_a')::uuid,
          (select v from ctx where k='list_a')::uuid, 'Carrefour', 200,
          (select v from ctx where k='alice')::uuid)
  returning id
)
insert into ctx select 'session_a', id::text from t;
select tests.authenticate_as('bob');
select ok(tests.throws_with_state(
  $$ insert into public.shopping_sessions (household_id, started_by)
     values ((select v from ctx where k='household_a')::uuid,
             (select v from ctx where k='bob')::uuid) $$, '23505'),
  'only one active session per household');                                     -- 29

select public.finalize_shopping_session(
  (select v from ctx where k='session_a')::uuid);
select public.finalize_shopping_session(
  (select v from ctx where k='session_a')::uuid);
select is((select status::text from public.shopping_sessions
  where id = (select v from ctx where k='session_a')::uuid), 'completed',
  'finalize completes the session and is idempotent');                          -- 30

-- E. Owner review hardening (PR #11 review, 12 points) ----------------------

-- (1) Cross-member purchase: bob buys an item alice added; attribution
-- (requested_by) stays alice's.
select tests.authenticate_as('alice');
with t as (
  insert into public.shopping_items (household_id, list_id, name, requested_by)
  values ((select v from ctx where k='household_a')::uuid,
          (select v from ctx where k='list_a')::uuid, 'Rice',
          (select v from ctx where k='alice')::uuid)
  returning id
)
insert into ctx select 'item_rice', id::text from t;
select tests.authenticate_as('bob');
update public.shopping_items
set status = 'purchased',
    purchased_by = (select v from ctx where k='bob')::uuid,
    purchased_at = now(),
    actual_price = 42.5
where id = (select v from ctx where k='item_rice')::uuid;
select is((select status::text from public.shopping_items
  where id = (select v from ctx where k='item_rice')::uuid), 'purchased',
  'a member can purchase an item another member added');                     -- 31
select is((select requested_by::text from public.shopping_items
  where id = (select v from ctx where k='item_rice')::uuid),
  (select v from ctx where k='alice'),
  'the purchase keeps the original requester');                             -- 32

-- (2) purchased_by can never be forged as someone else.
select ok(tests.throws_with_state(
  $$ update public.shopping_items
     set purchased_by = (select v from ctx where k='alice')::uuid
     where id = (select v from ctx where k='item_rice')::uuid $$, 'P0001'),
  'purchased_by cannot be forged as another member (DB trigger, P0001 before RLS 42501)'); -- 33

-- (2) Immutability triggers: requested_by, created_by, household_id.
select ok(tests.throws_with_state(
  $$ update public.shopping_items
     set requested_by = (select v from ctx where k='bob')::uuid
     where id = (select v from ctx where k='item_rice')::uuid $$, 'P0001'),
  'requested_by is immutable');                                              -- 34
select ok(tests.throws_with_state(
  $$ update public.shopping_items
     set household_id = (select v from ctx where k='household_b')::uuid
     where id = (select v from ctx where k='item_rice')::uuid $$, 'P0001'),
  'household_id is immutable');                                              -- 35
select ok(tests.throws_with_state(
  $$ update public.shopping_lists
     set created_by = (select v from ctx where k='bob')::uuid
     where id = (select v from ctx where k='list_a')::uuid $$, 'P0001'),
  'created_by is immutable');                                                -- 36

-- (7) A completed session is terminal: the client update policy never
-- matches it, so the row simply does not change.
select tests.authenticate_as('alice');
update public.shopping_sessions
set status = 'active'
where id = (select v from ctx where k='session_a')::uuid;
select is((select status::text from public.shopping_sessions
  where id = (select v from ctx where k='session_a')::uuid), 'completed',
  'a completed session cannot be reopened');                                -- 37

-- (6) Paused still holds the one-unfinished-session slot.
select tests.authenticate_as('bob');
with t as (
  insert into public.shopping_sessions (household_id, store, started_by)
  values ((select v from ctx where k='household_a')::uuid, 'Lulu',
          (select v from ctx where k='bob')::uuid)
  returning id
)
insert into ctx select 'session_b', id::text from t;
update public.shopping_sessions
set status = 'paused'
where id = (select v from ctx where k='session_b')::uuid;
select ok(tests.throws_with_state(
  $$ update public.shopping_sessions
     set started_by = (select v from ctx where k='alice')::uuid
     where id = (select v from ctx where k='session_b')::uuid $$, 'P0001'),
  'started_by is immutable');                                                -- 36b
select ok(tests.throws_with_state(
  $$ insert into public.shopping_sessions (household_id, started_by)
     values ((select v from ctx where k='household_a')::uuid,
             (select v from ctx where k='bob')::uuid) $$, '23505'),
  'a paused session still blocks a second active one');                      -- 38

-- (3) Deleting a product nulls the reference, not household_id.
select tests.as_service_role();
insert into ctx values ('product_to_delete',
  (select id::text from public.products
   where household_id = (select v from ctx where k='household_a')::uuid
   limit 1));
update public.shopping_items
set product_id = (select v from ctx where k='product_to_delete')::uuid
where id = (select v from ctx where k='item_rice')::uuid;
delete from public.products
where id = (select v from ctx where k='product_to_delete')::uuid;
select ok((select product_id is null
  and household_id = (select v from ctx where k='household_a')::uuid
  from public.shopping_items
  where id = (select v from ctx where k='item_rice')::uuid),
  'product delete nulls product_id only');                                  -- 39

-- (8) Month-end: Jan 31 clamps to Feb 28 without crashing or skipping.
select is(
  public.compute_next_occurrence(
    'monthly', null, null, null,
    '2026-01-31 10:00:00+00'::timestamptz, 'UTC', 31::smallint
  ),
  '2026-02-28 10:00:00+00'::timestamptz,
  'monthly from Jan 31 lands on Feb 28');                                   -- 40
-- ...and the anchor day restores the 31st the month after.
select is(
  public.compute_next_occurrence(
    'monthly', null, null, null,
    '2026-02-28 10:00:00+00'::timestamptz, 'UTC', 31::smallint
  ),
  '2026-03-31 10:00:00+00'::timestamptz,
  'the monthly anchor restores the 31st after a short month');              -- 41

-- (8) Household timezone: daily at 22:30 UTC is 02:30 the next day in
-- Dubai, so the next occurrence is the following Dubai day, not the UTC one.
select is(
  public.compute_next_occurrence(
    'daily', null, null, null,
    '2026-12-01 22:30:00+00'::timestamptz, 'Asia/Dubai', null
  ),
  '2026-12-02 22:30:00+00'::timestamptz,
  'daily recurrence follows the household timezone');                       -- 42

-- (4) auto_add with no active list: nothing is recorded, the rule stays
-- due, and the item appears once a list exists.
select tests.authenticate_as('carol');
with t as (
  insert into public.recurring_rules
    (household_id, name, frequency, next_run_at, auto_add, created_by)
  values ((select v from ctx where k='household_b')::uuid, 'Oil',
          'daily', now() - interval '1 minute', true,
          (select v from ctx where k='carol')::uuid)
  returning id
)
insert into ctx select 'rule_nolist', id::text from t;
select tests.as_service_role();
select is(public.process_recurring_due(), 0,
  'a rule with no active list is not processed');                            -- 43
select is((select count(*) from public.recurring_runs
  where rule_id = (select v from ctx where k='rule_nolist')::uuid)::int, 0,
  'no run is recorded without a list');                                     -- 44
select ok((select next_run_at <= now() from public.recurring_rules
  where id = (select v from ctx where k='rule_nolist')::uuid),
  'the rule stays due until a list exists');                                -- 45
select tests.authenticate_as('carol');
insert into public.shopping_lists (household_id, name, created_by)
values ((select v from ctx where k='household_b')::uuid, 'Weekly',
        (select v from ctx where k='carol')::uuid);
select tests.as_service_role();
select is(public.process_recurring_due(), 1,
  'the due rule is processed once a list exists');                           -- 46
select is((select count(*) from public.shopping_items
  where recurring_rule_id = (select v from ctx where k='rule_nolist')::uuid)::int,
  1, 'the item appears on the new list');                                    -- 47


-- Fixtures in household B for the cross-household checks and the skip test.
select tests.authenticate_as('carol');
with t as (
  insert into public.shopping_lists (household_id, name, created_by)
  values ((select v from ctx where k='household_b')::uuid, 'B List',
          (select v from ctx where k='carol')::uuid)
  returning id
)
insert into ctx select 'list_b', id::text from t;
with t as (
  insert into public.products (household_id, name, created_by)
  values ((select v from ctx where k='household_b')::uuid, 'B Product',
          (select v from ctx where k='carol')::uuid)
  returning id
)
insert into ctx select 'product_b', id::text from t;
with t as (
  insert into public.recurring_rules
    (household_id, name, frequency, next_run_at, auto_add, created_by)
  values ((select v from ctx where k='household_b')::uuid, 'B Rule',
          'weekly', now() + interval '1 day', false,
          (select v from ctx where k='carol')::uuid)
  returning id
)
insert into ctx select 'rule_b', id::text from t;

-- (1) Cross-household references rejected at the database level: the
-- validation triggers are the Postgres-14 equivalent of composite FKs with
-- targeted SET NULL.
select tests.authenticate_as('alice');
select ok(tests.throws_with_state(
  $$ insert into public.shopping_items (household_id, list_id, name, requested_by)
     values ((select v from ctx where k='household_a')::uuid,
             (select v from ctx where k='list_b')::uuid, 'X',
             (select v from ctx where k='alice')::uuid) $$, 'P0001'),
  'an item cannot point at another household list');                        -- 49
select ok(tests.throws_with_state(
  $$ insert into public.shopping_items (household_id, product_id, name, requested_by)
     values ((select v from ctx where k='household_a')::uuid,
             (select v from ctx where k='product_b')::uuid, 'X',
             (select v from ctx where k='alice')::uuid) $$, 'P0001'),
  'an item cannot point at another household product');                     -- 50
select ok(tests.throws_with_state(
  $$ insert into public.shopping_sessions (household_id, list_id, started_by)
     values ((select v from ctx where k='household_a')::uuid,
             (select v from ctx where k='list_b')::uuid,
             (select v from ctx where k='alice')::uuid) $$, 'P0001'),
  'a session cannot point at another household list');                      -- 51

-- (2) Buyer attribution at the database level.
select ok(tests.throws_with_state(
  $$ insert into public.shopping_items
       (household_id, list_id, name, requested_by, status, purchased_by, purchased_at)
     values ((select v from ctx where k='household_a')::uuid,
             (select v from ctx where k='list_a')::uuid, 'X',
             (select v from ctx where k='alice')::uuid, 'purchased',
             (select v from ctx where k='bob')::uuid, now()) $$, 'P0001'),
  'an inserted purchased item must attribute the caller');                  -- 52
with t as (
  insert into public.shopping_items
    (household_id, list_id, name, requested_by, status, purchased_by, purchased_at)
  values ((select v from ctx where k='household_a')::uuid,
          (select v from ctx where k='list_a')::uuid, 'Yogurt',
          (select v from ctx where k='alice')::uuid, 'purchased',
          (select v from ctx where k='alice')::uuid, now())
  returning id
)
insert into ctx select 'item_yogurt', id::text from t;
select ok((select status = 'purchased' from public.shopping_items
  where id = (select v from ctx where k='item_yogurt')::uuid),
  'an inserted purchased item attributed to the caller is accepted');       -- 53
update public.shopping_items
set actual_price = 9.5, quantity = 3
where id = (select v from ctx where k='item_yogurt')::uuid;
select is((select purchased_by::text from public.shopping_items
  where id = (select v from ctx where k='item_yogurt')::uuid),
  (select v from ctx where k='alice'),
  'editing a purchased item keeps the original buyer');                     -- 54

-- (7) Skip records the specific scheduled occurrence; re-skipping or a
-- duplicated scheduler pass never creates a second run.
select tests.authenticate_as('carol');
insert into ctx values ('skip_target', (
  select next_run_at::text from public.recurring_rules
  where id = (select v from ctx where k='rule_b')::uuid));
select public.skip_recurring_occurrence(
  (select v from ctx where k='rule_b')::uuid,
  (select v from ctx where k='skip_target')::timestamptz);
select is((select count(*) from public.recurring_runs
  where rule_id = (select v from ctx where k='rule_b')::uuid)::int, 1,
  'skip records one run for the occurrence');                               -- 55
select is((select status::text from public.recurring_runs
  where rule_id = (select v from ctx where k='rule_b')::uuid), 'skipped',
  'the skipped occurrence is marked skipped');                              -- 56

-- Replaying the exact same skip after a lost acknowledgement is a no-op.
insert into ctx values ('after_skip', (
  select next_run_at::text from public.recurring_rules
  where id = (select v from ctx where k='rule_b')::uuid));
select public.skip_recurring_occurrence(
  (select v from ctx where k='rule_b')::uuid,
  (select v from ctx where k='skip_target')::timestamptz);
select is((select count(*) from public.recurring_runs
  where rule_id = (select v from ctx where k='rule_b')::uuid)::int, 1,
  'replayed skip does not create a second run');
select is((select next_run_at::text from public.recurring_rules
  where id = (select v from ctx where k='rule_b')::uuid),
  (select v from ctx where k='after_skip'),
  'replayed skip does not advance the next occurrence');

select tests.authenticate_as('bob');
update public.shopping_items set quantity = 4
  where id = (select v from ctx where k='item_yogurt')::uuid;
select ok((select quantity = 4 and purchased_by =
  (select v from ctx where k='alice')::uuid from public.shopping_items
  where id = (select v from ctx where k='item_yogurt')::uuid),
  'a different member can edit a purchased item without stealing its attribution');
select ok(tests.throws_with_state(
  $$ insert into public.recurring_rules
     (household_id, product_id, name, frequency, created_by)
     values ((select v from ctx where k='household_a')::uuid,
             (select v from ctx where k='product_b')::uuid, 'Cross house',
             'daily', (select v from ctx where k='bob')::uuid) $$, 'P0001'),
  'a recurring rule cannot reference another household product');
select ok(tests.throws_with_state(
  $$ insert into public.shopping_items
     (household_id, list_id, name, requested_by, purchased_by)
     values ((select v from ctx where k='household_a')::uuid,
             (select v from ctx where k='list_a')::uuid, 'Forged pending',
             (select v from ctx where k='bob')::uuid,
             (select v from ctx where k='alice')::uuid) $$, 'P0001'),
  'a pending item cannot carry forged buyer attribution');

-- Idempotent item patches: a lost ack cannot overwrite a later edit.
select tests.authenticate_as('bob');
select public.apply_shopping_item_patch(
  (select v from ctx where k='item_yogurt')::uuid,
  'bob-edit-1', '{"name":"Greek yogurt"}');
select is((select name from public.shopping_items
  where id = (select v from ctx where k='item_yogurt')::uuid),
  'Greek yogurt', 'a member can patch another member''s purchased item');
select tests.authenticate_as('alice');
select public.apply_shopping_item_patch(
  (select v from ctx where k='item_yogurt')::uuid,
  'alice-edit-1', '{"name":"Fresh yogurt","quantity":6}');
select tests.authenticate_as('bob');
select public.apply_shopping_item_patch(
  (select v from ctx where k='item_yogurt')::uuid,
  'bob-edit-1', '{"name":"Greek yogurt"}');
select is((select name from public.shopping_items
  where id = (select v from ctx where k='item_yogurt')::uuid),
  'Fresh yogurt', 'retry after a lost ack preserves the later edit');
select public.apply_shopping_item_patch(
  (select v from ctx where k='item_yogurt')::uuid,
  'bob-edit-2', '{"notes":"Fresh"}');
select ok((select quantity = 6 and notes = 'Fresh'
  from public.shopping_items
  where id = (select v from ctx where k='item_yogurt')::uuid),
  'patching a different field preserves the other member''s quantity');
select ok(tests.throws_with_state(
  $$ select public.apply_shopping_item_patch(
      (select v from ctx where k='item_yogurt')::uuid,
      'bad-patch', '{"requested_by":"not-allowed"}') $$, '22023'),
  'the patch RPC rejects changes to attribution and other protected fields');
select tests.authenticate_as('carol');
select public.apply_shopping_item_patch(
  (select v from ctx where k='item_yogurt')::uuid,
  'outside-edit', '{"name":"Hack"}');
select tests.authenticate_as('alice');
select is((select name from public.shopping_items
  where id = (select v from ctx where k='item_yogurt')::uuid),
  'Fresh yogurt', 'outside-household patch cannot modify the item');
select ok(not has_table_privilege('authenticated',
  'public.market_item_operations','SELECT'),
  'clients cannot read the private operation ledger');

select * from finish();
rollback;
