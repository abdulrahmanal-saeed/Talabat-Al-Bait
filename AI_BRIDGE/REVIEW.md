# Review log

- The previous manual acceptance build failed at certificate extraction.
  The old matcher expected `Signer #1`. The current runner emits
  `V2 Signer: certificate SHA-256 digest:`.
  [Failed run 46930639809](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46930639809)
- [Manual run 46943301015](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46943301015)
  passed all jobs and uploaded the acceptance APK. The APK's checksum and
  permanent signing certificate were verified locally.
- [Draft PR #12](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/pull/12)
  pins the Android verification tools and checks the APK against a single
  established permanent signer. The release workflow stops on missing signing
  inputs, tag mismatch, invalid APK signature or unexpected package metadata.
- `actionlint` passed for both workflows and `bash -n` passed for the shared
  verifier. The verifier accepted the published v1.1.1 APK and rejected a wrong
  version, the debug-signed v1.0.0 APK, and a malformed file. It also accepted
  the downloaded v1.2.0 candidate. A shell check confirmed the tag workflow
  stops when each signing variable is missing or when the tag differs from
  the version in `pubspec.yaml`.
- Prioritize cross-member delete/undo, which re-inserts using original
  attribution and can fail at the insert policy after remote deletion.
  The [source audit](../docs/PHASE3_PLAN.md#source-audit-after-merge) documents
  the affected outbox, recurring edits, snapshot pagination, account scope
  and missing Market options.
- The production dashboard confirmed seven expected tables, seven enabled
  RLS flags and four expected RPCs. Email confirmation is disabled. The
  owner still needs to confirm the final setting and complete
  [device acceptance](../docs/PHASE3_ACCEPTANCE.md).
- The owner reported in-place update and launch success on both phones,
  including account and household retention, and confirmed shared-list
  synchronization. He then directed the start of Phase 4.
- Phase 4 adds pgTAP tests for tenant isolation, durable operation IDs,
  preference ownership, scheduling deduplication, the change feed and
  notification deduplication. Flutter tests cover the persisted outbox
  across restart, page rollback, explicit retry, compatible unit merging,
  Market list creation and name-only entry in both layout directions.
- The approved Phase 4 migration was applied in one transaction from the
  Supabase SQL Editor, using the exact file from the signed build commit.
  A separate metadata read confirmed five RLS-enabled Food tables, four
  without client grants, authenticated read-only access to the household
  feed, restricted command execution and the feed in Supabase Realtime.
  The next evidence comes from both Galaxy A16 phones.
- The owner confirmed Phase 4 idea sync, voting, favorites, filtered random
  selection and independent field edits on both phones, then requested Phase 5.
- Phase 5 reviews immutable financial amounts, link conflicts, cross-household
  isolation, idempotent operations, exact monthly totals and concurrent
  settlement on the existing database test harness. Receipt images and
  checkout integration are still tracked in [Phase 5 status](../docs/PHASE5_STATUS.md).
