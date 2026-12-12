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
- The [source audit](../docs/PHASE3_PLAN.md#source-audit-after-merge) documents
  a cross-member undo defect, outbox blockage and the remaining scope gaps.
  Phase 4 starts after Phase 3 acceptance.
