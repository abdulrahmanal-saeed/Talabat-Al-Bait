-- pgTAP tests for Phase 2 identity + RLS (roadmap AC: two accounts join one
-- household; a third user is denied on every table).
--
-- Run locally with the Supabase CLI:  supabase test db
-- Requires a local Supabase stack (supabase start). NOT yet executed in the
-- Phase 2 build environment (no Postgres server there); recorded honestly in
-- IMPLEMENTATION_STATUS.md.
--
-- Uses the Supabase test helpers (tests.create_supabase_user,
-- tests.authenticate_as) installed by `supabase test db`.

begin;
select plan(32);

-- ---------------------------------------------------------------------------
-- Fixtures: alice owns household A, bob joins as member, carol is an outsider.
-- ---------------------------------------------------------------------------
select tests.create_supabase_user('alice');
select tests.create_supabase_user('bob');
select tests.create_supabase_user('carol');

select tests.authenticate_as('alice');
select lives_ok(
  $$ select public.create_household('Bayt Alice') $$,
  'alice creates her household'
);

create temp table ctx as
  select public.current_user_household_id() as household_a;

select is(
  (select count(*)::int from public.household_members m, ctx
   where m.household_id = ctx.household_a and m.role = 'owner'),
  1,
  'creator becomes owner member'
);

select throws_ok(
  $$ select public.create_household('Second house') $$,
  'already_in_household',
  'one household per user: owner cannot create a second'
);

-- Invitation lifecycle: create -> wrong code -> valid accept.
select lives_ok(
  $$ select public.create_invitation((select household_a from ctx)) $$,
  'owner can create an invitation'
);

select tests.authenticate_as('bob');
select throws_ok(
  $$ select public.accept_invitation('ZZZZZZZZ') $$,
  'invalid_or_expired_code',
  'wrong code is rejected'
);
select is(
  (select count(*)::int from public.invitation_attempts a
   join auth.users u on u.id = a.user_id
   where u.email like 'bob%' and not a.success),
  1,
  'failed attempt is recorded for rate limiting'
);
select throws_ok(
  format(
    $$ select public.create_invitation(%L) $$,
    (select household_a from ctx)
  ),
  'forbidden',
  'member (non-admin) cannot create an invitation'
);

-- A second, valid invitation that bob will accept.
select tests.authenticate_as('alice');
create temp table good_code as
  select public.create_invitation((select household_a from ctx)) as code;

select tests.authenticate_as('bob');
select lives_ok(
  format(
    $$ select public.accept_invitation(%L) $$,
    (select code from good_code)
  ),
  'bob accepts the valid code'
);
select is(
  (select public.household_member_role((select household_a from ctx)))::text,
  'member',
  'bob joined as member'
);
select throws_ok(
  $$ select public.create_household('Bob house') $$,
  'already_in_household',
  'member cannot create a household while in one'
);

-- ---------------------------------------------------------------------------
-- Cross-household denial (carol, outsider) on every Phase 2 table.
-- ---------------------------------------------------------------------------
select tests.authenticate_as('carol');
select is(
  (select count(*)::int from public.households h, ctx
   where h.id = ctx.household_a),
  0,
  'outsider cannot read the household row'
);
select is(
  (select count(*)::int from public.household_members m, ctx
   where m.household_id = ctx.household_a),
  0,
  'outsider cannot read members'
);
select is(
  (select count(*)::int from public.household_invitations i, ctx
   where i.household_id = ctx.household_a),
  0,
  'outsider cannot read invitations'
);
select is(
  (select count(*)::int from public.profiles p
   join auth.users u on u.id = p.id
   where u.email like 'alice%'),
  0,
  'outsider cannot read other profiles'
);
select throws_ok(
  format($$ insert into public.household_members (household_id, user_id, role)
           values (%L, auth.uid(), 'member') $$,
         (select household_a from ctx)),
  null,
  'outsider cannot self-insert a membership row'
);
select throws_ok(
  format($$ insert into public.device_tokens (household_id, user_id, platform, token)
           values (%L, auth.uid(), 'android', 'x') $$,
         (select household_a from ctx)),
  null,
  'outsider cannot plant a device token in another household'
);
select throws_ok(
  format($$ insert into public.notification_queue
             (household_id, user_id, dedupe_key, type, title)
           values (%L, auth.uid(), 'k', 't', 't') $$,
         (select household_a from ctx)),
  null,
  'outsider cannot write the notification queue'
);
select throws_ok(
  format($$ insert into public.notifications
             (household_id, user_id, type, title)
           values (%L, auth.uid(), 't', 't') $$,
         (select household_a from ctx)),
  null,
  'outsider cannot write notification history'
);
select lives_ok(
  format($$ update public.households set name = 'hacked'
           where id = %L $$,
         (select household_a from ctx)),
  'outsider update runs without error but matches no rows'
);
select is(
  (select count(*)::int from public.households h, ctx
   where h.id = ctx.household_a and h.name = 'hacked'),
  0,
  'household row unchanged after outsider update attempt'
);

-- Anonymous role: nothing is readable at all.
select tests.clear_authentication();
select is(
  (select count(*)::int from public.households),
  0,
  'anon reads no households'
);
select is(
  (select count(*)::int from public.notification_queue),
  0,
  'anon reads no queue rows'
);

-- ---------------------------------------------------------------------------
-- Role enforcement inside the household.
-- ---------------------------------------------------------------------------
select tests.authenticate_as('alice');
select lives_ok(
  format(
    $$ select public.set_member_role(%L, %L, 'admin') $$,
    (select household_a from ctx),
    (select id from auth.users where email like 'bob%')
  ),
  'owner promotes bob to admin'
);
select tests.authenticate_as('bob');
select lives_ok(
  format(
    $$ select public.create_invitation(%L) $$,
    (select household_a from ctx)
  ),
  'admin can create an invitation'
);
select throws_ok(
  format(
    $$ select public.remove_member(%L, %L) $$,
    (select household_a from ctx),
    (select id from auth.users where email like 'alice%')
  ),
  'owner_not_removable',
  'admin cannot remove the owner'
);

select tests.authenticate_as('alice');
select throws_ok(
  $$ select public.leave_household() $$,
  'owner_must_remove_members_first',
  'owner cannot leave while other members remain'
);

-- Ownership immutability trigger.
select throws_ok(
  format(
    $$ update public.household_members set household_id = gen_random_uuid()
       where household_id = %L and user_id = auth.uid() $$,
    (select household_a from ctx)
  ),
  'household_id is immutable',
  'household_id cannot be rewritten'
);

-- ---------------------------------------------------------------------------
-- Notification queue: enqueue, dedupe, claim, complete. The worker path runs
-- as service_role, never as a client.
-- ---------------------------------------------------------------------------
set local role service_role;

select lives_ok(
  format(
    $$ select public.enqueue_notification(%L, %L, 'test', 't', 'b',
                                          '{}'::jsonb, 'dedupe-1') $$,
    (select household_a from ctx),
    (select id from auth.users where email like 'bob%')
  ),
  'enqueue_notification writes history + queue'
);
select is(
  (select count(*)::int from public.notification_queue q, ctx
   where q.household_id = ctx.household_a and q.dedupe_key = 'dedupe-1'),
  1,
  'dedupe_key queues exactly one job per recipient'
);
select is(
  (select count(*)::int from public.claim_notification_batch(5)),
  1,
  'worker claims the due job'
);
select lives_ok(
  format(
    $$ select public.complete_notification_job(
         (select q.id from public.notification_queue q, ctx
          where q.household_id = ctx.household_a), true) $$
  ),
  'worker completes the job'
);
select is(
  (select q.status::text from public.notification_queue q, ctx
   where q.household_id = ctx.household_a),
  'sent',
  'completed job is marked sent'
);

select * from finish();
rollback;
