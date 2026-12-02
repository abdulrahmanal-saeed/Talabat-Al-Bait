# Changelog
## Unreleased
- Corrections round 1 (conditional Phase 1 approval):
  - Our Home tab: distinct family icon (family_restroom).
  - Quick-add FAB hidden until a module can use it.
  - Arabic/English strings: non-breaking space keeps "المرحلة N" / "Phase N" on one line.
  - Light theme: accent text now meets WCAG AA (#A15C1D); explicit status/navigation bar contrast for both themes.
  - Custom launcher icon and branded splash screen (tool/generate_icons.py).
  - CI and release workflows pin Flutter 3.50.1 for reproducible builds.
  - Release signing from GitHub secrets when configured (docs/SIGNING.md), debug-key fallback with clear release notes.
  - Android INTERNET and POST_NOTIFICATIONS permissions ahead of Phase 2.
  - Golden tests for all four theme x locale combinations at phone width (19 tests total).
  - Docs: SIGNING.md, PHASE2_SETUP.md, RELEASES.md (private-repo Obtainium), SECURITY.md (visibility decision).

## v1.0.0 - 2026-12-02
- Phase 0 planning documents and amendments.
- Phase 1 foundation (Flutter project, l10n/RTL, theme, navigation, Drift, CI).
- Release pipeline: vX.Y.Z tag builds the APK and publishes a GitHub Release (debug-signed, Obtainium-compatible, docs/RELEASES.md).
- Installed and verified on the owner's Galaxy A16 (all five tabs, Arabic RTL, dark theme).
