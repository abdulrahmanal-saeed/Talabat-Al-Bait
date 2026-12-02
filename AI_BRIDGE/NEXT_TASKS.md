# Next tasks

1. Install the [verified signed 1.2.0+5 APK](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46943301015/artifacts/15642875113)
   over v1.1.1 on both Galaxy A16s and run the launch check in the
   [Phase 3 device checklist](../docs/PHASE3_ACCEPTANCE.md).
2. Fix cross-member undo and its outbox blockage. Prepare a forward-only
   migration and get approval before applying it to production. Track the
   remaining sync and UI gaps in the [source audit](../docs/PHASE3_PLAN.md#source-audit-after-merge).
3. Exercise one real scheduled occurrence and the other two-device
   acceptance cases. Ask the owner to confirm the production
   email-confirmation policy. It is currently disabled.
4. Obtain owner acceptance, verify the reviewed release workflow, and publish
   v1.2.0 only after release approval. Begin Phase 4 on a dedicated branch.
