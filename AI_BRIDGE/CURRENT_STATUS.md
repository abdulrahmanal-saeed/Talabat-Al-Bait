# Current status

- Phase 2 passed the owner's two-device acceptance. [PR #2](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/pull/2)
  merged as `53ec290`. The latest public release is [v1.1.1](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/releases/tag/v1.1.1),
  version code 4, signed with the permanent key.
- Phase 3 code merged in [PR #11](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/pull/11)
  as `e0c8c6ce6bab15de6e7d4631cafc7a19b054daa2`. Owner acceptance on the
  two Galaxy A16 phones remains pending.
- The owner reported applying migration `20261203120000_phase3_shopping.sql`
  and deploying the Phase 3 `send-notifications` worker. The [live run](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46924541112)
  returned zero due occurrences. A read-only check in the production dashboard
  confirmed all seven expected tables with RLS enabled and all four shopping
  RPCs. The dashboard currently shows email confirmation off.
- The [manual CI run on main](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46943301015)
  passed all five jobs. The [signed acceptance artifact](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46943301015/artifacts/15642875113)
  was downloaded and independently verified as `1.2.0+5` with the permanent key.
  [Draft PR #12](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/pull/12)
  carries signing hardening and the audit.
- The owner confirmed that both phones upgraded in place, opened, retained
  login and household, and saw the shared test list. The owner directed
  development to Phase 4. The [Phase 3 source audit](../docs/PHASE3_PLAN.md#source-audit-after-merge)
  still tracks cross-member undo, queue blockage and the other unfinished
  acceptance cases.
- Phase 4 work is on `phase-4-food`, based on the Phase 3 signing draft.
  It adds ideas, recipes, weekly planning, history and a deduplicated
  ingredient list in Market. [Draft PR #13](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/pull/13)
  tracks the verified [signed 1.3.0+6 APK](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46954034449/artifacts/15646242166).
- The owner approved migration `20261203130000_phase4_food.sql`. It committed
  on the existing production Supabase project. A separate metadata query
  verified five Food tables with RLS, four private tables, the read-only
  household feed, the guarded command RPC and the Realtime publication.
  Two-device Phase 4 acceptance is underway. See the
  [Phase 4 checklist](../docs/PHASE4_ACCEPTANCE.md).
- The owner confirmed v1.3.0 on both phones, one-time idea sync, reverse
  voting, per-account favorites, the filtered random picker and concurrent
  edits to distinct fields. The owner then directed work to Phase 5.
- Phase 5 preview is on `phase-5-finances`. Manual receipts, expenses,
  audited adjustments and limits use the new scoped ledger. The signed
  `1.4.0+7` preview was verified, and the owner-approved finance migration
  committed on the existing Supabase project. The first two-device expense
  sync check is pending. See [Phase 5 status](../docs/PHASE5_STATUS.md).

## Revised completion sequence

- [Phase 6](../docs/PHASE6_STATUS.md) and [Phase 7](../docs/PHASE7_STATUS.md)
  track merged slices and scope. The exact main run for task recurrence
  [passed CI](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/49123493466)
  including the debug build. This is not the final two-phone acceptance.
- [Phase 8](../docs/PHASE8_STATUS.md) separates the monthly finance report
  from other report sections, exports, backup/restore and sharing.
