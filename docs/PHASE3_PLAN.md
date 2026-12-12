# Phase 3 Plan: Products, Shopping Lists, Recurring, Shopping Mode

Spec source: owner specification 2026-12-02 (sections 7-9), UX rule: a
shopping item needs only a name; everything else optional; frequent
products suggested; advanced features in secondary screens.

## Scope (from the spec)

1. Shared shopping list (طلبات السوق): real-time, name-only quick add,
   optional fields (category, quantity, unit, brand, store, estimated/actual
   price, image, barcode, notes, priority, requested/purchased by, dates,
   status). 16 default categories + custom categories (create/edit/reorder).
   Features: multi-add, quick-add suggestions, product search, duplicate
   detection, drag reorder, group by category or store, urgent/normal,
   purchase/restore, delete with undo, multiple lists, archive, previous
   lists, reuse, copy as text, WhatsApp share. Notify members on add
   (respect notification preferences).
2. Recurring shopping (طلبات البيت المتكررة): daily / every-X-days / weekly
   / specific weekdays / monthly / specific dates / custom interval.
   Default quantity, brand, store, estimated cost, next date, auto-add or
   confirmation mode, reminders. Pause/resume/skip/snooze/edit-future/
   cancel/history. No duplicate entries or double job execution. Runs from
   a reliable backend scheduler with both apps closed.
3. Shopping Mode (وضع التسوق): full-screen simplified UI, department
   grouping, large checkboxes, purchased/remaining separation, actual price
   + quantity entry, progress, estimated total, running actual total,
   remaining trip budget + overspend warning, keep-screen-awake option.
   Sessions: start (store, trip budget), pause/resume, real-time new items,
   receipt scan/photo, finalize. Finalize: mark items purchased, create/link
   receipt, record expenses, update price history, offer inventory update,
   update monthly budget, notify members. No double-counting with receipts.
   Offline sessions with later sync.

## Offline sync and conflict strategy (review round 2, points 4-11)

Local-first with an idempotent outbox:

- Atomicity: every local write and its outbox entry land in ONE Drift
  transaction; the remote call runs after commit, and the op is dequeued on
  success. A crash between the remote call and the dequeue replays the op,
  so creation retries use insert-once UUIDs and recurring skips retain the
  scheduled occurrence. Shopping-item edits send only changed fields
  with a durable operation id; the private database ledger prevents a lost
  ack from reapplying an older edit. Unrelated field edits are preserved,
  and the first concurrent purchase keeps its original buyer.
  Recurring-rule edits and other entities still require separate conflict
  tests before claiming exactly-once semantics for all writes.
- Repository refresh, local writes and outbox flushes are serialized per
  scope. The outbox is replayed in SQLite insertion order; newer operations
  do not overtake an unresolved failed dependency.
- Conflict resolution: server state wins for every row WITHOUT a pending
  local op; a row with a pending op keeps its local version until the op
  replays (local wins for that row). Delete tombstones behave the same: a
  pending delete is never resurrected by a refresh.
- Remote deletes propagate as local hard-deletes on refresh, except for
  rows with pending local ops.
- Sessions finalize offline: the session closes locally and an idempotent
  'finalize' op queues; the server RPC is safe to replay (a completed
  session cannot reopen, a repeated finalize is a no-op).
- Auto-sync: the outbox flushes and state refreshes when connectivity
  returns and when the app resumes, with exponential backoff (10s doubling
  to 5min) while ops remain; the pending count is visible in settings
  (SyncStatusBadge).
- Realtime: postgres_changes subscriptions on the household's market tables
  trigger a debounced refresh; the channel lives only while the Market tab
  is open; on subscription/reconnect and every 30 seconds a full
  reconciliation is performed as a fallback for filtered DELETE events.
  Instant cross-device deletion is not yet guaranteed.

## Deferred to future enhancements (owner decision, 2026-12-02)

- Barcode scanning (mobile_scanner) and voice input (speech_to_text) are NOT
  part of Phase 3. Viability was verified (mobile_scanner 7.5.0,
  speech_to_text 7.5.0, both Android+iOS and actively maintained), but the
  owner deferred both features with no phase commitment: no new packages,
  no camera/microphone permissions. Priority is core function, stability,
  offline sync, realtime updates, performance and UX.

## Backend (migration 20261203120000_phase3_shopping.sql)

Tables (all household-scoped, RLS like Phase 2, created_by/updated_by on
every row per spec):
- products: household catalog (name, default category/unit/brand/store,
  estimated price, barcode, image, times_purchased, last_price for
  suggestions + duplicate detection).
- shopping_lists: multiple named lists, archived flag.
- shopping_items: list_id, product_id?, free-text name, qty, unit, brand,
  store, est/actual price, notes, priority, status (pending/purchased),
  sort order, requested_by, purchased_by, purchased_at.
- recurring_rules: product/name, qty, brand, store, est cost, frequency
  fields, next_run_at, auto_add bool, paused, reminder prefs, history table
  recurring_runs (dedupe: unique(rule_id, scheduled_for)).
- shopping_sessions: list_id?, store, trip_budget, status
  (active/paused/completed), started/ended, receipt_id?, totals.
Worker: extend the existing worker pattern (claim/process RPCs + 5-minute
GitHub Actions cron already on main) with a process_recurring_due RPC that
materializes due rules into shopping_items exactly once (unique index +
claim semantics). No new secrets; worker_config gains a row for the
recurring processor if needed.
pgTAP suite on the local Postgres 14 stack, same standard as Phase 2 (RLS
isolation between two households, RPC guards, recurring dedupe).

## App (lib/features/market)

- Market tab: active list view (group by category/store toggle), quick-add
  field (name only) with frequent-product suggestions, item edit sheet
  (advanced fields), undo snackbar, multi-add, copy/WhatsApp share, previous
  lists + reuse.
- Recurring screen (secondary): rules list, create/edit, pause/resume/skip.
- Shopping Mode: full-screen session UI per spec.
- Drift: new local tables + outbox ops for offline; Realtime subscription
  for list updates when backend enabled.
- Localization: ar (default) + en for every new string.

## Gates

dart format, flutter analyze, all Flutter tests run, pgTAP run locally,
gitleaks, CI green, then signed test APK (v1.2.0+5) and the owner's
two-device acceptance before the public release and the start of Phase 4.

## Review / acceptance status

- Barcode and voice input remain deferred.
- SQL tests added for occurrence replay, buyer attribution and cross-household
  references; CI must pass the entire declared TAP plan (SQL errors fail CI).
- Two-repository tests use a scriptable in-memory backend, not live Supabase.
- Validate the actual signed release on two phones: create a list, add from both
  accounts, buy another member's item, share/copy/reuse a list, archive it,
  reconnect after offline changes, and skip exactly one scheduled occurrence.
- Verify Realtime delivery (including remote deletes), one actual due
  occurrence, and production RLS before acceptance. The owner reported
  applying the migration and deploying the worker after PR #11 merged.
  Production corrections require approval and a new migration.

## Source audit after merge

| Area | In the merged candidate | Remaining work |
|---|---|---|
| Delete and undo | Delete hides the Drift row and deletes it remotely. Undo re-inserts with the original attribution. | The insert policy requires the caller to be the original requester. Online undo of a different member's deleted item can fail and leave the outbox blocked. Restore must preserve requester and buyer without relaxing normal insert rules. Use a forward-only migration for the server fix. |
| Shopping item replay | Edits persist a field patch and operation UUID. The server ledger deduplicates acknowledged edits. The mocked tests cover lost acknowledgements, concurrent flushes, dirty rows and remote deletion. | Queued insert replays from the current local row. Offline create followed by an edit or purchase before its first sync still needs a restart test, including attribution. |
| Recurring rules | Exact occurrence skip, monthly anchor handling and scheduler deduplication have pgTAP coverage. | Rule creation and edit replay send a whole row, including `next_run_at`. A stale edit can overwrite a newer schedule. Add versioned edit handling and device coverage for the due occurrence. |
| Sessions | Server uniqueness covers active and paused sessions. Finalization locks the session row and completed is terminal. Queued insert uses the ID, list, store and budget; finalize follows it. | The Flutter offline-finalize test starts with an existing server session. Add offline start → finalize across restart and handle the losing device's outbox after concurrent starts. |
| Pull and reconciliation | Snapshot pulls are serialized with local changes. Realtime and periodic refresh trigger reconciliation. Archived list items are pulled for reuse when their lists appear in the snapshot. | Queries are unpaged. A partial result caused by a backend row cap can be mistaken for deletions. Implement complete paged pulling and the approved monotonic change log with a safe watermark. |
| Retry and account scope | The outbox survives restart and retries in insertion order. Timers and channels dispose with their providers. Drift paths include both user and household IDs. | A permanent failure can block later rows and keep retrying. The UI shows a count without repair actions. Test in-flight replay during account changes and deletion of cached data after revoked membership. The app manifest has no explicit database backup exclusion. |
| Market UI | Name-only add, catalog-backed suggestions, category grouping, list reuse, share sheet, quantities and estimated price. | Custom category management, catalog management, duplicate detection, multi-add, drag reorder, store grouping and editing item category/brand/store are missing from the current UI. |
| Recurring UI | Rule editor supports the current schedules, quantity, auto-add, pause/resume, skip and cancel. History is recorded by the backend. | Add a history viewer, snooze, a confirmation flow for non-auto-add rules and UI for the additional metadata in the scope. |
| Shopping Mode | Store and trip budget, grouped items, actual price, total, overspend warning, pause/resume and finalize. | The displayed total uses estimates for purchased items with no actual price and uses doubles in Dart. Use exact money arithmetic and distinguish missing actual prices before carrying totals into financial reports. Keep-screen-awake and session-completion push are missing. Receipt/expense reconciliation is due in Phase 5 and inventory/price history in Phase 6. |

Device acceptance still covers app startup and scoped state during airplane
mode, remote delete timing, notifications and a controlled scheduled rule.
Resolve the cross-member undo and outbox blockage before accepting Phase 3.
