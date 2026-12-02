# Design System
Palette: primary #52796F, secondary #84A98C, dark green #354F52, accent #E9A66C, light bg #F7F8F2, dark bg #121A18 (implemented in `lib/app/theme/app_theme.dart`; light-mode primary uses dark green for contrast; accent orange for fills/icons, not small text; verify AA contrast in Phase 2).
Font: Cairo (bundled, OFL). Shape: 16 card radius, 12 inputs, 8-pt spacing. Components so far: AppCard, ComingSoon, SyncStatusBadge. Planned: PrimaryButton, QuantityStepper, PriceField, EmptyState, SkeletonLoader, UndoSnackbar, ConfirmDialog, ShoppingCheckTile (>=56dp).
Directional layout only (`EdgeInsetsDirectional`). Motion 150-250 ms, respect reduce-motion. Digits: Western default, Arabic-Indic optional (display only).

## Corrections round 1 (2026-12-02)

- Accent text on light surfaces: #E9A66C on white is 2.1:1 and fails WCAG AA,
  so accent-colored TEXT in the light theme uses the derived shade #A15C1D
  (5.2:1 on white, 4.8:1 on the light background). #E9A66C stays for fills,
  graphics and dark-theme text (7.5:1 on the dark card).
- Our Home tab uses the family icon (Icons.family_restroom), visually
  distinct from Home's house.
- Launcher icon: the house mark in secondary mint (#84A98C) with a
  knocked-out door on dark green (#354F52). Vector foreground in
  android/.../drawable/ic_launcher_foreground.xml; generated rasters and the
  splash bitmap via `python3 tool/generate_icons.py`. The splash screen uses
  the same mark on the same background, including the API 31+ system splash.
