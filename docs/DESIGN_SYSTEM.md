# Design System
Palette: primary #52796F, secondary #84A98C, dark green #354F52, accent #E9A66C, light bg #F7F8F2, dark bg #121A18 (implemented in `lib/app/theme/app_theme.dart`; light-mode primary uses dark green for contrast; accent orange for fills/icons, not small text; verify AA contrast in Phase 2).
Font: Cairo (bundled, OFL). Shape: 16 card radius, 12 inputs, 8-pt spacing. Components so far: AppCard, ComingSoon, SyncStatusBadge. Planned: PrimaryButton, QuantityStepper, PriceField, EmptyState, SkeletonLoader, UndoSnackbar, ConfirmDialog, ShoppingCheckTile (>=56dp).
Directional layout only (`EdgeInsetsDirectional`). Motion 150-250 ms, respect reduce-motion. Digits: Western default, Arabic-Indic optional (display only).
