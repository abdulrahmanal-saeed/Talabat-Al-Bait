# Changelog
## Unreleased
- Phase 5 preview adds a household ledger, manual receipts and expenses,
  audited adjustments, exact monthly budget totals and Android backup rules.
- Phase 4 adds shared food ideas, original starter and custom recipes,
  favorites, voting, meal selection, weekly planning and cooking history.
- Build a Market list from the weekly plan by combining ingredients with
  compatible units. Food data uses a paged household change log and a
  persistent outbox.
- Deployed the approved Phase 4 migration for live testing of the signed
  candidate on both phones.
- Phase 3 adds shared shopping lists, name-only quick add, product suggestions,
  recurring rules, Shopping Mode and an offline Market outbox.
- Acceptance and tag workflows verify the Android application ID, APK version
  and permanent signing certificate. The tag workflow requires the signing
  secrets and checks that the release tag matches `pubspec.yaml`.
- Added the Phase 3 source audit and updated the two-device acceptance checklist.

## v1.1.1 - 2026-12-02
- Startup renders the first frame before backend initialization. Supabase
  initialization has a timeout, retry and an offline option. Firebase Messaging
  initializes after the first frame.

## v1.1.0 - 2026-12-02
- Added authentication, households, invitations, member roles, scoped local
  databases, and push notifications.
- First release signed with the permanent owner-controlled key.

## Phase 1 corrections
- Corrections round 1 (conditional Phase 1 approval):
  - Our Home tab: distinct family icon (family_restroom).
  - Quick-add FAB hidden until a module can use it.
  - Arabic/English strings: non-breaking space keeps "المرحلة N" / "Phase N" on one line.
  - Light theme: accent text now meets WCAG AA (#A15C1D); explicit status/navigation bar contrast for both themes.
  - Custom launcher icon and branded splash screen (tool/generate_icons.py).
  - CI and release workflows pin Flutter 3.50.1 for reproducible builds.
  - Added release signing configuration through GitHub secrets (docs/SIGNING.md).
  - Android INTERNET and POST_NOTIFICATIONS permissions ahead of Phase 2.
  - Golden tests for all four theme x locale combinations at phone width (19 tests total).
  - Docs: SIGNING.md, PHASE2_SETUP.md, RELEASES.md (private-repo Obtainium), SECURITY.md (visibility decision).

## v1.0.0 - 2026-12-02
- Phase 0 planning documents and amendments.
- Phase 1 foundation (Flutter project, l10n/RTL, theme, navigation, Drift, CI).
- Release pipeline: vX.Y.Z tag builds the APK and publishes a GitHub Release (debug-signed, Obtainium-compatible, docs/RELEASES.md).
- Installed and verified on the owner's Galaxy A16 (all five tabs, Arabic RTL, dark theme).
