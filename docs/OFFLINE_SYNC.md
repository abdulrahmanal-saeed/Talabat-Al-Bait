# Offline Sync
Phase 1 added Drift outbox records, cursors and scope-specific database files.
Phase 3 Market uses serialized snapshot reconciliation and an ordered outbox,
with Realtime, reconnect and periodic refresh as triggers. Shopping-item
edits store a field patch and durable operation ID for server-side deduplication.

The approved design in [Phase 0 amendments](PHASE0_AMENDMENTS.md#3-offline-synchronization)
calls for a monotonic change log, a safe watermark and paged pulls. The
[Phase 3 source audit](PHASE3_PLAN.md#source-audit-after-merge) tracks those
gaps along with conflict handling and outbox recovery.
