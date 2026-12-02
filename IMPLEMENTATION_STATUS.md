# Implementation Status
| Phase | Status |
|---|---|
| 0 Planning | Approved with amendments |
| 1 Foundation | Merged to main (PR #1, merge commit 41622f8, 2026-12-02) |
| 2 Auth and Household | In progress on branch `phase-2-auth-household` (see below) |
| 3 to 9 | Not started |

Last updated: 2026-12-02. Verified versions: docs/DEPENDENCIES.md.

## Phase 1 verification record
- Code: branch `phase-1-foundation`, head commit `89a116d`, PR #1 (open, awaiting owner review and merge).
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

Signing: the owner deprioritized the permanent keystore (2026-12-02, "we'll just install each new APK, it's fine"); releases stay debug-signed and each APK is installed from scratch (uninstall first). docs/SIGNING.md stays accurate for when he wants it; the release workflow picks his key up automatically if the secrets ever appear.

## Phase 2 (in progress, 2026-12-02)

Owner approval: "كمل" (2026-12-02). Branch: `phase-2-auth-household`.

Implemented and verified locally (format clean, flutter analyze clean, 28 tests pass incl. 9 new):
- supabase/migrations/20261202090000_phase2_identity.sql: profiles, households, household_members, household_invitations (sha256-hashed codes, expiry, revoke), device_tokens, notifications, notification_queue (SKIP LOCKED claim, backoff+jitter, dead-letter), notification_preferences, invitation_attempts (rate limiting); roles owner/admin/member with has_household_permission matrix; RLS on every table; ownership-immutability triggers; RPCs for create/accept/revoke invitation, member management, token registration, queue claim/complete. One household per user (owner decision).
- supabase/tests/phase2_identity_tests.sql: pgTAP suite (32 assertions) covering the Phase 2 acceptance criteria (two accounts join one household; a third user denied on every table; role enforcement; rate limiting; queue contract). NOT yet executed: no Postgres server in the build environment. Run with `supabase test db` (supabase/README.md).
- App: Supabase init behind --dart-define (SUPABASE_URL/SUPABASE_ANON_KEY; build without them behaves exactly like Phase 1, golden tests prove it); email sign-in/up screen; household create/join gate on the Home tab; household management page (members, roles, invitations with one-time code + share sheet); account section in settings (sign out); scoped Drift database swap on login/logout (one file per userId_householdId, wiped on sign-out); FCM token registration behind FIREBASE_ENABLED (firebase_messaging 17 register()/onRegistered); CI + release workflows inject SUPABASE_URL/SUPABASE_ANON_KEY/GOOGLE_SERVICES_JSON when the GitHub secrets exist.
- 45 l10n keys added (ar + en).

Not yet done / pending owner (docs/PHASE2_SETUP.md):
- Supabase project created by the owner (2026-12-02); project URL + sb_publishable_ key verified live and added as GitHub secrets SUPABASE_URL/SUPABASE_ANON_KEY by the assistant. Still pending: owner applies the migrations (supabase/README.md), runs pgTAP, creates the Firebase project and adds GOOGLE_SERVICES_JSON. The app then needs a release built with the secrets for the live acceptance criteria (two accounts, two devices, push foreground/background/closed).
- Edge Function push worker: the queue + claim/complete RPCs are in place; the worker itself lands once the Firebase service account exists.

