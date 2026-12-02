# Supabase backend (Phase 2)

Migrations in `migrations/` are applied in filename order. Every schema
change ships as a migration here — never as console edits (owner rule,
docs/PHASE2_SETUP.md).

## Apply migrations (owner)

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
worker claim/complete contract, and negative RLS checks. 45 assertions,
all passing (2026-12-02) against a local Postgres 14 + pgTAP stack with a
minimal auth-schema mock (auth.users, auth.uid()), which is exactly what
`supabase test db` provides on a local Supabase stack. The file is
self-contained: its helper functions are created inside the test
transaction and removed by the final rollback.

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

Deploy (owner, after the Firebase service account JSON exists):

```sh
supabase functions deploy send-notifications
supabase secrets set FIREBASE_SERVICE_ACCOUNT='<service-account-json>'
```

The service account needs only the `Firebase Cloud Messaging API Admin`
role on the app's Firebase project. Then add GitHub secrets
`NOTIFICATION_FUNCTION_URL`
(`https://<project-ref>.supabase.co/functions/v1/send-notifications`) and
`SUPABASE_SERVICE_ROLE_KEY` so `.github/workflows/notification-worker.yml`
can invoke it every 5 minutes (until then that workflow is a green no-op).
The function rejects callers that do not present the service-role key.
