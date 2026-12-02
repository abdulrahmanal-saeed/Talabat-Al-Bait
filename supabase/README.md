# Supabase backend

Migrations in `migrations/` are applied in filename order. Every schema
change ships as a migration here — never as console edits (owner rule,
docs/PHASE2_SETUP.md).

The owner reported applying the Phase 3 shopping migration
`20261203120000_phase3_shopping.sql` and updating the existing
`send-notifications` function. The live worker returned
`recurring_processed: 0`. A read-only production dashboard query confirmed
seven expected tables, RLS on all seven and four expected RPCs.
Corrections to an applied migration go in a new migration.

## Apply new migrations (owner)

With the Supabase CLI linked to the app's project:

```sh
supabase link --project-ref <project-ref>
supabase db push
```

Or paste each migration file into the project's SQL editor in order.

## Run the pgTAP tests (owner or CI with a local stack)

```sh
supabase start
supabase test db
```

`tests/phase2_identity_tests.sql` covers the Phase 2 acceptance criteria:
household lifecycle, the one-household constraint, invitation security
(hash-only storage, single use, rate limiting that survives failed
attempts, row locking), the role matrix, device-token reassignment,
notification dedupe for history AND queue, read_at-only updates, the
worker claim/complete contract, and negative RLS checks. 48 assertions,
all passing (2026-12-02) against a local Postgres 14 + pgTAP stack with a
minimal auth-schema mock (auth.users, auth.uid()), which is exactly what
`supabase test db` provides on a local Supabase stack. The file is
self-contained: its helper functions are created inside the test
transaction and removed by the final rollback.

`tests/phase3_shopping_tests.sql` covers 67 assertions for shopping,
recurring rules and sessions in the GitHub Actions PostgreSQL 14 suite.

## Worker contract

`claim_notification_batch` / `complete_notification_job` /
`defer_notification_job` are called by the push worker (Edge Function,
service role) only — clients have no execute grant
(`enqueue_notification` too is service_role only). The queue is fully
usable before the function is deployed, with in-app history
(`notifications`) as the fallback channel.

## Edge Function: send-notifications

`functions/send-notifications/index.ts` claims a batch of due jobs,
filters by membership, notification preferences and quiet hours, sends
via FCM v1 (OAuth2 from a Firebase service account, WebCrypto only, no
npm deps), deletes invalid tokens, and completes or defers each job.
The Phase 3 worker also invokes `process_recurring_due`.

## Deploy send-notifications (owner, dashboard only)

1. Generate a dedicated worker secret on your phone (Termux:
   `openssl rand -hex 32`) or in a password manager. It is shared by the
   Edge Function, the pg_net wake trigger and the GitHub recovery cron;
   the powerful service-role key never leaves Supabase.
2. Apply migration `20261202110000_phase2_worker_trigger.sql` in the SQL
   editor (creates `worker_config`, the wake trigger, and the updated
   `complete_notification_job`). If it errors on pg_net, enable the
   pg_net extension under Database > Extensions first and re-run.
3. In the same SQL editor, point the trigger at the function (replace the
   project ref and paste your worker secret):

   ```sql
   insert into public.worker_config (key, value) values
     ('function_url', 'https://<project-ref>.supabase.co/functions/v1/send-notifications'),
     ('worker_secret', '<your generated worker secret>')
   on conflict (key) do update set value = excluded.value;
   ```

4. Edge Functions > send-notifications > Deploy: paste
   `functions/send-notifications/index.ts` and deploy. Under Edge Function
   Secrets set `WORKER_SECRET` to the same value
   (`FIREBASE_SERVICE_ACCOUNT` is already set).
5. GitHub repo secrets: `NOTIFICATION_FUNCTION_URL` (same URL as above)
   and `WORKER_SECRET` (same value). The 5-minute cron in
   `.github/workflows/notification-worker.yml` is the recovery path; the
   trigger delivers instantly on each queued job.

## Verify the production schema (owner, SQL editor)

Expect `9` and `3`:

```sql
select
  (select count(*) from pg_tables where schemaname = 'public'
   and tablename in ('profiles','households','household_members',
     'household_invitations','invitation_attempts','device_tokens',
     'notifications','notification_queue','notification_preferences'))
  as tables_of_9,
  (select count(*) from pg_proc p
   join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname in
     ('claim_notification_batch','complete_notification_job',
      'defer_notification_job')) as worker_rpcs_of_3;
```
