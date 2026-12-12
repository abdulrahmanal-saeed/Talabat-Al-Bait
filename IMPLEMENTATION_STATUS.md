# Implementation Status
| Phase | Status |
|---|---|
| 0 Planning | Approved with amendments |
| 1 Foundation | Merged to main (PR #1, merge commit 41622f8, 2026-12-02) |
| 2 Auth and Household | Complete: merged to main (PR #2, squash 53ec290, 2026-12-02); two-device acceptance test PASSED (owner, 2026-12-02 6:24 PM) |
| 3 Products and Shopping | Merged in PR #11 (`e0c8c6c`). Signed candidate and two-device owner acceptance tracked below. |
| 4 Food | Signed candidate verified and production migration applied. Two-device acceptance underway. |
| 5 Finances | Signed preview verified and production migration applied. Two-device testing is pending. |
| 6 to 9 | Pending |

Last updated: 2026-12-02. Verified versions: docs/DEPENDENCIES.md.

## Phase 1 verification record
- Code: Phase 1 merged in PR #1. The pre-merge verification checkpoint was `89a116d`.
- CI: green on the head commit - `flutter` job (pub get with enforced lockfile, gen-l10n, build_runner, format check, analyze, 15 tests, debug APK build) and `secrets-scan` (gitleaks).
- Release: `v1.0.0` on GitHub Releases with `talabat-al-bait-v1.0.0.apk` attached directly (release build, arm64, debug-signed), built by the release workflow; see docs/RELEASES.md.
- Device acceptance (2026-12-02, owner's Samsung Galaxy A16): APK installed and launched successfully; all five tabs (الرئيسية، السوق، الأكل، الميزانية، بيتنا) render correctly in Arabic RTL dark theme with the coming-soon placeholders. Evidence: docs/screenshots/v1.0.0/.
- Not yet verified on device: light theme, English locale, system status bar contrast (see corrections round 1 below for code-level and golden-test coverage).

## Corrections round 1 (2026-12-02, conditional Phase 1 approval)

Owner corrections and where each landed:

1. CI on the latest commit: confirmed green per run; final confirmation on this round's head commit.
2. Flutter SDK pinned to 3.50.1 in ci.yml and release.yml.
3. PR #1 description updated with the latest verified results (after each push).
4. Light theme, English locale, status bar contrast: golden tests for all four theme x locale combinations at Galaxy A16 width, explicit SystemUiOverlayStyle in the theme, and a WCAG fix for accent text on light surfaces (#A15C1D). Remaining: the owner's on-device visual pass.
5. Our Home tab: family_restroom icon.
6. Quick-add FAB hidden until a module can use it.
7. Arabic wrapping: non-breaking space inside "المرحلة N" / "Phase N"; verified in the phone-width goldens.
8. Custom launcher icon and branded splash (tool/generate_icons.py).
9. Repository visibility decision documented in SECURITY.md (public by owner choice, 2026-12-02).
10. Obtainium against a private repo documented in docs/RELEASES.md.

Signing: PERMANENT since v1.1.0 (2026-12-02) - the owner added the four signing secrets, release.yml signs with his keystore automatically, and the v1.1.0 APK was verified with apksigner (APK Signature Scheme v2, certificate SHA-256 8b46001d5083135b895224e4fd3416dfb9e674b60942400261eb0738aa296fed, SHA-1 91431a20fef7507a127402dc5c11e8f5c733bad8). Installs upgrade in place from now on.

## Phase 2 (acceptance testing, 2026-12-02)

Owner approval: "كمل" (2026-12-02). Branch: `phase-2-auth-household`, PR #2
(merge held by the owner until the two-device acceptance test passes -
docs/PHASE2_ACCEPTANCE.md).

Everything below is EXECUTED-verified, not just written:
- Production schema live: all three migrations applied by the owner
  (20261202090000 identity, 20261202100000 worker RPCs,
  20261202110000 wake trigger + worker_config). Verified live via the
  publishable key: 9 tables + worker_config (401 for anon), server-only
  RPCs exist and refuse anon (42501).
- Migration hardened through two owner/ChatGPT review rounds (9 + 6
  findings): single-use invitation accept with FOR UPDATE locking,
  rate limiting that survives failed attempts (invalid codes RETURN an
  error row instead of raising), one-household unique index, device-token
  reassignment without tripping immutability, read_at-only notification
  updates via column privileges, explicit authenticated revokes on
  server-only RPCs, dedupe across BOTH history and queue, pgcrypto
  schema-qualified.
- pgTAP suite: 48/48 assertions passing on a local Postgres 14 + pgTAP
  stack with an auth-schema mock (supabase/tests/). pg_net is mocked
  locally (Supabase-hosted extension); noted in the test header.
- send-notifications Edge Function deployed by the owner: dedicated
  WORKER_SECRET auth (his 403 unauthorized test + {"claimed":0}
  authorized test both passed), FCM v1 with WebCrypto OAuth, prefs/quiet
  hours, invalid-token cleanup, partial-failure recording. Event-driven
  wake via pg_net trigger on notification_queue; the 5-minute
  notification-worker.yml cron is recovery-only and activates on the
  default branch at PR #2 merge. 7/7 Deno tests; edge-function CI job
  runs them on every push.
- App: Supabase init behind --dart-define (build without secrets behaves
  exactly like Phase 1, golden tests prove it); email auth; household
  create/join gate; members/roles/invitations UI; account section;
  scoped Drift swap per userId_householdId (wiped on sign-out); FCM
  token registration (firebase_messaging 17). 28/28 Flutter tests,
  flutter analyze clean, gitleaks clean on every push.
- v1.1.0 (versionCode 3): first release-signed, backend-connected APK.
  Release lint gate skipped (checkReleaseBuilds=false) - AGP 9.3.1 lint
  crashes on firebase_core's javadoc (upstream tooling bug, documented
  in android/app/build.gradle.kts).

Phase 2 gate PASSED (2026-12-02 6:24 PM, owner's words: everything works,
proceed): two-device acceptance test on the Galaxy A16s including the live
push test. PR #2 squash-merged to main (53ec290); the 5-minute recovery
cron (notification-worker.yml) is now active on the default branch.
v1.1.1 (versionCode 4): startup architecture rework after the v1.1.0
post-splash hang - first frame before any init, StartupController with
timeout/retry/offline-choice, FCM after first frame; 39/39 Flutter tests.

## Phase 3

- Shared shopping lists, catalog suggestions, recurring rules, shopping
  sessions, and Market sync merged in [PR #11](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/pull/11).
- The owner reported applying `20261203120000_phase3_shopping.sql` and
  deploying the matching notification worker. The [worker run](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46924541112)
  confirmed an authenticated scheduler invocation with zero due rules.
  A read-only production metadata query verified seven expected tables,
  seven enabled RLS flags and four RPCs. The dashboard shows email
  confirmation disabled.
- The [manual CI run](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46943301015)
  passed the permanently signed acceptance build. The [ARM64 APK artifact](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46943301015/artifacts/15642875113)
  was downloaded and independently verified at version `1.2.0+5`.
  [Draft PR #12](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/pull/12)
  adds fail-closed signing checks for future builds.
- On `main` at `d0393c2`, Flutter passed 57 tests, PostgreSQL pgTAP
  passed all 115 assertions (48 Phase 2, 67 Phase 3) and Deno passed
  eight tests. Formatting, static analysis, Gitleaks and the debug APK
  build passed.
- Cross-member undo and outbox recovery are outstanding. See the
  [Phase 3 source audit](docs/PHASE3_PLAN.md#source-audit-after-merge) and
  [two-device acceptance checklist](docs/PHASE3_ACCEPTANCE.md).
  The latest public release is v1.1.1.

## Phase 4

The owner confirmed Phase 3 installation and shared-list synchronization
on both Galaxy A16s and directed the start of Phase 4. The phase branch
implements shared ideas and recipes, per-member favorites and votes, random
selection, weekly planning, cooking history and a grouped Market list.
Drift schema v3 adds a Food replica fed by the ordered household change log.
The [Phase 4 checklist](docs/PHASE4_ACCEPTANCE.md) covers the verified,
permanently signed `1.3.0+6` candidate. The approved migration committed
on the existing production Supabase project. Separate metadata verification
confirmed the Food tables, RLS, permissions and Realtime publication.
Two-device Phase 4 acceptance is underway.

## Phase 5

The owner reported Phase 4 idea creation, vote synchronization, local
favorites, filtered random selection and independent field edits working on
both phones, then directed the start of Phase 5. The finance preview adds
the ledger, manual receipts, spending, adjustments and budget limits.
See [Phase 5 status](docs/PHASE5_STATUS.md) for deployment, the signed
preview and the remaining cases.
