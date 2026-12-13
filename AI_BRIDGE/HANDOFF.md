# Phase 3 handoff

| Item | Record |
|---|---|
| Development branch | `phase-3-acceptance-hardening` |
| Signing implementation commit | `b0407005aae008a6eee4440d0bb630cb6ff26077` |
| Current draft head and checks | [PR #12](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/pull/12) |
| Acceptance source | `main` at `d0393c26ff1f152501c265afbb0029a9136affce` |
| Manual acceptance CI | All five jobs passed in [run 46943301015](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46943301015) |
| Previous failed signing run | [Run 46930639809](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46930639809), APK built and signer extraction returned an empty digest |
| Production migration | Owner reported applying the Phase 3 migration. A read-only dashboard query confirmed seven expected tables, RLS on all seven, and four expected RPCs. |
| Production worker | Owner reported deploying the Phase 3 version. [Live run 46924541112](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46924541112) called the scheduler with zero due occurrences. |
| Production Auth | The dashboard shows email confirmation disabled. No setting was changed. |
| APK | [Signed ARM64 artifact](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46943301015/artifacts/15642875113), application ID `com.abdulrahmanalsaeed.talabatalbeit`, version 1.2.0, code 5. Public release remains v1.1.1, code 4. |
| APK SHA-256 | `234e28bf088e45d1b225ccbbdf8fa9aafb682426c2d7ef0e673cd429f033ae9f` |
| Permanent certificate SHA-256 | `8b46001d5083135b895224e4fd3416dfb9e674b60942400261eb0738aa296fed`, verified with `apksigner verify --verbose --print-certs` and matched independently against v1.1.1 |
| Device and owner acceptance | Pending on the two Galaxy A16s |

`actionlint .github/workflows/ci.yml .github/workflows/release.yml` and
`bash -n tool/verify_android_apk.sh` passed. The verifier passed on v1.1.1
and rejected a wrong version, a debug signer and an invalid APK.
`git diff --check` passed for the signing change.

The manual run on `main` passed the locked dependency install, localization
and Drift generation, formatting, analysis, 57 Flutter tests and debug APK
build. PostgreSQL pgTAP passed 48 Phase 2 and 67 Phase 3 assertions. Deno
passed eight worker tests and Gitleaks passed. The downloaded archive digest
matched the Actions API, and the extracted APK matched `SHA256SUMS.txt`.
`aapt dump badging` confirmed the package ID, version and minimum SDK 26.
The APK contained one Flutter application library for ARM64.

See the [acceptance checklist](../docs/PHASE3_ACCEPTANCE.md), the
[source audit](../docs/PHASE3_PLAN.md#source-audit-after-merge) and
[next tasks](NEXT_TASKS.md) for device checks and corrective work.

## Phase 4 development

The owner confirmed the v1.2.0 update and shared shopping checklist steps
on both phones, then directed the start of Phase 4. Develop on
`phase-4-food`, based on [draft PR #12](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/pull/12).
The new candidate is `1.3.0+6`, built from
`99e976f6f48f74ab121c59e1577c7da04df081dd`.
[Draft PR #13](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/pull/13)
records the [passing signing workflow](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46954034449),
64 Flutter tests, 137 pgTAP assertions, eight Deno tests, the debug build,
and the verified [ARM64 APK](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46954034449/artifacts/15646242166).

The owner approved `20261203130000_phase4_food.sql` for the current
production project. The Supabase SQL Editor returned
`phase_4_migration_committed`. A separate read-only catalog query verified
five Food tables and RLS flags, four client-inaccessible tables, the
household SELECT policy, the command RPC grants and the Realtime feed.
All seven Phase 3 RLS flags were still present. The pinned migration
SHA-256 is `275ab3f91a3ab388009d7bbcf2791fda11959e9c761091c356aa7dc3575a7d5e`.

The owner confirmed name-only idea sync, per-account favorites, voting,
filtered random selection and independent field edits on both phones.
The other [Phase 4 cases](../docs/PHASE4_ACCEPTANCE.md) remain open.

## Phase 5 development

`phase-5-finances` is based on the Phase 4 draft. The `1.4.0+7` preview
includes manual receipts and expenses, audited changes, and budgets.
`20261203140000_phase5_finances.sql` adds the ledger and transaction
functions. The owner-approved finance migration committed in production.
The first two-device expense sync check is pending. The development PR
records the exact build commit, CI and signing results.
See the [Phase 5 status](../docs/PHASE5_STATUS.md) for the remaining work.

## Revised completion plan

Task recurrence [PR #37](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/pull/37)
merged at `947ee0b569a3c83f635461fc25f28b3e23af59fc`. The exact main CI
[passed](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/49123493466)
with debug APK and signed acceptance skipped. Begin Phase 8 from this verified
base. Use [Phase 8 status](../docs/PHASE8_STATUS.md) for report scope; do not
infer production deployment or signed acceptance from code merges.
