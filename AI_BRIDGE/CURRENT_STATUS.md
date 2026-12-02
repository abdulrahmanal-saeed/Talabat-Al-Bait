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
