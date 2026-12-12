# Phase 3 acceptance — two Samsung Galaxy A16 phones

## Before installing

- [PR #11](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/pull/11)
  merged as `e0c8c6c`. The public v1.2.0 release requires owner acceptance.
- Download [talabat-v1.2.0-signed-acceptance](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46943301015/artifacts/15642875113)
  from the successful manual `CI` run on `main`. The ZIP contains the ARM64
  APK, `SHA256SUMS.txt` and `BUILD.txt`. The verified APK SHA-256 is
  `234e28bf088e45d1b225ccbbdf8fa9aafb682426c2d7ef0e673cd429f033ae9f`.
  Verify the signing certificate against the previously installed permanent-key
  release (`8b46001d5083135b895224e4fd3416dfb9e674b60942400261eb0738aa296fed`).
  Stop on any signature mismatch and keep the installed app and data.
- The owner reported applying `20261203120000_phase3_shopping.sql` and
  deploying the matching `send-notifications` worker to the existing Supabase
  project. The [live worker run](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46924541112)
  returned `recurring_processed: 0`. A read-only dashboard query confirmed
  seven expected tables with RLS enabled and four shopping RPCs. The
  dashboard currently shows email confirmation off. Confirm the final
  production setting with the owner.
- The four existing CI jobs must pass and the signed artifact job must pass.
  CI exercises a local PostgreSQL/Supabase mock and a scripted in-memory
  Flutter API. The checks below exercise live FCM, Realtime and both phones.
- Review the [Phase 3 source audit](PHASE3_PLAN.md#source-audit-after-merge)
  before the shared-list and offline tests.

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

5. Turn on airplane mode on one phone. Add, edit and delete an item, then
   confirm local visibility and queued sync status. Restart the app offline.
6. Reconnect, confirm the queue drains, each item appears once on both phones.
7. Edit the same item on both phones; edit distinct fields and verify both
   survive. Retry a pending operation after loss of connectivity; verify no
   old acknowledged edit overwrites a later one.
8. Delete remotely and test undo with disposable test items. Test cross-member
   undo after the correction in the [source audit](PHASE3_PLAN.md#source-audit-after-merge).
   Verify neither phone shows stale duplicates. Remote deletion may take one
   periodic reconciliation interval plus latency.
9. Verify network loss, app resume and logout/login do not mix account data.

## C. Recurrence and shopping mode

10. Create a recurring rule; pause/resume; skip one known occurrence offline
    and reconnect. Verify only that occurrence was skipped.
11. Schedule a controlled due rule while both apps are closed normally.
    Verify one occurrence and item, the correct notification and the next
    scheduled time in the household timezone. Check deduplication after the
    scheduler runs again. Test the archived or no-active-list case.
12. Start a shopping session, set store and trip budget, purchase items,
    check totals and overspend warning, pause/resume, finalize while offline,
    reconnect. Confirm one finalized session; cannot reopen it.
13. Verify cross-account notifications arrive and in-app state updates;
    verify membership restrictions and existing Phase 2 behavior.
14. Report any failure with steps, screenshots and timestamps; do not
    delete local data or rerun migrations to hide failures.

## Gate

The owner confirmed in-place installation, startup, account and household
retention and shared-list synchronization on both phones, then directed
work to start on Phase 4. Track the remaining device cases and outstanding
audit issues before any Phase 3 public release. Barcode scanning and voice
input remain deferred.
