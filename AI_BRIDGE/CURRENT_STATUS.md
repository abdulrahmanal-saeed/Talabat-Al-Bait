# Current Status (2026-12-02, evening)
Phase 1 merged to main (PR #1, merge commit 41622f8). Phase 2 in review as
PR #2 (branch phase-2-auth-household): Supabase identity + households
migration, RLS + 45-assertion pgTAP suite (all passing on a local
Postgres 14 + pgTAP stack with an auth-schema mock), auth + household
screens, account-scoped Drift swap on login/logout, FCM token registration
behind a config flag, notification history + queue, send-notifications
Edge Function (written, deploy pending the Firebase service account), and
a 5-minute GitHub Actions worker cron (green no-op until its two secrets
exist). A review round on the migration SQL (owner, 2026-12-02) is fully
incorporated: single-use invitation accept with row locking, rate limiting
that survives failed attempts, one-household unique index, device-token
reassignment without tripping immutability, read_at-only notification
updates, explicit authenticated revokes on server-only RPCs, and dedupe
across both history and queue. Migration NOT applied to production yet
(owner gate: review + local pgTAP first). Release signing active: all 4
signing secrets + GOOGLE_SERVICES_JSON + SUPABASE_URL/ANON_KEY exist;
CI green including secrets-injected builds. Remaining owner actions:
review/merge PR #2, deploy the Edge Function + FIREBASE_SERVICE_ACCOUNT,
add NOTIFICATION_FUNCTION_URL + SUPABASE_SERVICE_ROLE_KEY secrets, then
the two-device Galaxy A16 integration test on the signed v1.1.0 APK.
Phase 3 must not start before Phase 2 passes review and that test.

UPDATE (2026-12-02, 5:25 PM): owner completed ALL his setup - 3 migrations
applied to production, worker_config set, Edge Function deployed with
WORKER_SECRET (his 403 + authorized tests passed), all 9 GitHub secrets in
place. Final verification round done: production schema/permissions
verified live (9 tables + locked worker_config + 42501 on server RPCs),
APK v1.1.0 verified with apksigner (fingerprints reported to owner),
two-device acceptance checklist written (docs/PHASE2_ACCEPTANCE.md).
Known limit: the recovery cron activates only when
notification-worker.yml reaches main (i.e. at PR #2 merge); the PAT
cannot workflow_dispatch (403), so a manual run is an owner tap in the
Actions tab. WAITING ON: owner runs the two-device acceptance test; then
he reviews/merges PR #2. Do not merge or start Phase 3.
