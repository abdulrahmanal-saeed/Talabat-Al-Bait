# Phase 0 Amendments (owner review, 2026-12-02)
Owner decisions: app id `com.abdulrahmanalsaeed.talabatalbeit`; Arabic default, English secondary; AED; Asia/Dubai; Western digits default with Arabic-Indic option; min SDK 26 (provisional); All Rights Reserved; PR workflow + GitHub Actions; Firebase config outside Git, injected by CI; Supabase default email first (evaluate SMTP before production); separate Supabase and Firebase projects for this app only; no paid resources; keystore generated later with the owner.
Repository: owner kept the existing PUBLIC repo `abdulrahmanal-saeed/Talabat-Al-Bait` (overriding the earlier private/renamed plan). License stays All Rights Reserved; public visibility is not a license. No secret, real household data or receipt may ever be committed.

## 1. Financial integrity
- One canonical `expenses` row per real purchase, identified by `purchase_key uuid`. Receipts and shopping sessions both link to that row; neither creates another.
- Order independence: one SQL function `reconcile_purchase(...)` finds the expense linked via the other side (shared `purchase_key`, session link or receipt link) and attaches, otherwise creates. Unique partial indexes on `expenses(receipt_id)`, `expenses(shopping_session_id)`, `expenses(household_id, purchase_key)` make duplicates impossible under concurrency (loser re-reads).
- `expense_adjustments(expense_id, kind refund|partial_refund|return|correction, amount, reason, created_by)` append-only. Effective spend = expense minus adjustments. Corrections are audited rows, never overwrites.
- Money: PostgreSQL NUMERIC(14,2) + currency; Drift INTEGER minor units; Dart `Money` (int minor units, no doubles; implemented and tested in Phase 1).
- Required tests: concurrent finalize, repeated request with same idempotency key, receipt-first and session-first.

## 2. Database security
- Composite household FKs everywhere; `UNIQUE (household_id, id)` on parents; cross-household references impossible.
- BEFORE UPDATE trigger blocks changes to `household_id` and ownership fields.
- Roles owner/admin/member with explicit permission matrix (`has_permission(household, perm)` used by RLS).
- Privileged functions: SECURITY DEFINER, `SET search_path = ''`, schema-qualified names, first statement checks `auth.uid()` membership/role, `REVOKE ALL FROM PUBLIC, anon`, grant only needed roles.
- System tables (`inventory_transactions`, `scheduled_jobs`, `notification_queue`, `activity_logs`, `expense_adjustments`) have no client write policies; RPC only.
- pgTAP tests: cross-household read/write/reference denial on every table, privilege escalation, forged household_id, direct system-table writes.

## 3. Offline synchronization
- Durable catch-up: a `changes` log with monotonic `change_id`; clients pull `change_id > cursor` in pages and advance the cursor only after applying the page. Gaps from concurrent transactions are avoided by reading only up to a safe watermark (lowest in-flight transaction) with a small idempotent overlap re-read. Realtime is only a hint to pull. Timestamp-only cursors are not used.
- Outbox persisted in Drift (implemented): idempotent `op_id`, retries, `needs_attention` state; money never dropped.
- Conflicts: field-level merge when different fields changed, explicit resolve prompt for important entities; inventory by deltas; money immutable with audited corrections.
- Local data: one DB file per `userId_householdId` (implemented: `openScopedDatabase`, `bindScope`, `wipeScopedDatabase`); wipe on logout, account removal, revoked membership. SQLCipher evaluation in Phase 2 (key in secure storage). Exclude DB from Android backup.

## 4. Notifications and scheduled jobs
- `notification_queue`: status pending|processing|sent|failed|dead, attempts, next_attempt_at, locked_until, dedupe_key unique per recipient.
- Worker claims with `FOR UPDATE SKIP LOCKED`; expired locks return to pending (crash recovery); exponential backoff with jitter; dead-letter after max attempts, visible to admins.
- Before sending: verify active membership, apply preferences and quiet hours in the household timezone (`AT TIME ZONE`, no fixed offsets), then FCM; invalid tokens deleted. In-app history is written first as fallback.
- Recurring occurrences unique on `(rule_id, occurrence_date)`; dates in household timezone; month-end clamps.
- Limits (documented for owner): a force-stopped app gets no FCM until reopened; Samsung battery optimization can delay messages; mitigation = battery exemption guide, high-priority messages, in-app center.

## 5. Inventory
Batches with expiry; append-only transactions via RPC with row locks; cached quantity reconciled with the ledger; deltas only; never auto-deduct without confirmation; simple "have / low / out" mode with optional exact quantities.

## 6. UX
Name-only add for shopping item, food idea, task (title); other fields optional under "more details"; frequent-product suggestions; advanced features on secondary screens.

## 7. Backup and recovery
Versioned export `{format:"talabat-household-export", version:1, ...}` with stable UUIDs; restore does a dry-run validation (schema version, referential integrity, household scope), upserts by id/`purchase_key`/idempotency key so re-import creates no duplicates, and recomputes totals against stored ones. DB recovery: verify Supabase free-tier backup limits; app export + documented `pg_dump`; migrations forward-only (rollback = corrective migration). Keystore: generate with owner, keep two offline copies; losing it blocks in-place updates.
