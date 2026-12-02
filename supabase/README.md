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
two accounts joining one household, a third user denied on every table,
role enforcement, invitation rate limiting, and the notification queue
contract. These tests require a running Postgres with the Supabase test
harness; they were authored but not executed in the Phase 2 build
environment (no Postgres server available there).

## Worker contract

`claim_notification_batch` / `complete_notification_job` are called by the
push worker (Edge Function, service role) only — clients have no execute
grant. The Edge Function itself lands when the Firebase service account
exists (docs/PHASE2_SETUP.md); the queue is fully usable before that,
with in-app history (`notifications`) as the fallback channel.
