# Phase 3 acceptance — two Samsung Galaxy A16 phones

## Before installing

- PR #11 stays draft; do not merge or publish a GitHub Release yet.
- Download the **talabat-v1.2.0-signed-acceptance** artifact from a successful
  PR CI run. Extract the ZIP; it contains an ARM64 APK, SHA256SUMS.txt, and
  BUILD.txt. Verify the APK checksum and signing certificate against the
  previously installed permanent-key release. Never uninstall to work around
  a signature mismatch.
- The signed build uses the existing production backend configuration.
  Do not exercise Market against production until the owner separately
  approves and applies the reviewed Phase 3 migration and deploys the
  matching notification worker. Keep a backup; do not alter Phase 2 secrets.
- The four existing CI jobs must pass and the signed artifact job must pass.
  CI uses a local PostgreSQL/Supabase mock and scripted in-memory Flutter API;
  it does not establish live FCM, Realtime or two-device acceptance.

## A. Installation and shared lists

1. Update both phones in place from v1.1.1. Confirm version 1.2.0, login,
   household membership and notification permissions are preserved.
2. Owner creates a list; member sees it. Add different items on both devices,
   edit quantity and price of each other's items, verify both lists converge.
3. Member marks owner's item purchased; owner edits its quantity/price.
   Confirm original requester and buyer remain attributed correctly.
4. Copy the list as text; share via Android share sheet. Archive and reuse
   the list; the new list has new item IDs and pending status, not old prices
   paid or buyer metadata.

## B. Offline, reconnect, concurrency

5. Turn on airplane mode on one phone. Add, edit and delete an item;
   confirm local visibility and queued sync status. Restart the app offline.
6. Reconnect, confirm the queue drains, each item appears once on both phones.
7. Edit the same item on both phones; edit distinct fields and verify both
   survive. Retry a pending operation after loss of connectivity; verify no
   old acknowledged edit overwrites a later one.
8. Delete remotely and test undo, including deleting and undoing another
   member's item. Verify neither phone shows stale duplicates. A remote
   deletion may take up to the periodic reconciliation interval plus latency.
9. Verify network loss, app resume and logout/login do not mix account data.

## C. Recurrence and shopping mode

10. Create a recurring rule; pause/resume; skip one known occurrence offline
    and reconnect. Verify only that occurrence was skipped.
11. Test the scheduler on the approved backend with a due rule, including
    a repeated invocation. Verify one occurrence/item, correct notification
    and next-run schedule. Test an archived/no-active-list case.
12. Start a shopping session, set store and trip budget, purchase items,
    check totals and overspend warning, pause/resume, finalize while offline,
    reconnect. Confirm one finalized session; cannot reopen it.
13. Verify cross-account notifications arrive and in-app state updates;
    verify membership restrictions and existing Phase 2 behavior.
14. Report any failure with steps, screenshots and timestamps; do not
    delete local data or rerun migrations to hide failures.

## Gate

Only after the owner accepts all tests may the PR merge and a public release
be published. Barcode and voice input remain deferred. CI success alone is
not owner acceptance.
