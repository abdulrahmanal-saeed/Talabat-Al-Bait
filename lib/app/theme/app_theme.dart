import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Approved palette (docs/DESIGN_SYSTEM.md).
class AppColors {
  const AppColors._();
  static const primary = Color(0xFF52796F);
  static const secondary = Color(0xFF84A98C);
  static const darkGreen = Color(0xFF354F52);
  static const accent = Color(0xFFE9A66C);
  // Darker accent for text on light surfaces: #E9A66C on white is 2.1:1
  // (fails WCAG AA), this shade is 5.2:1. See docs/DESIGN_SYSTEM.md.
  static const accentTextOnLight = Color(0xFFA15C1D);
  static const lightBg = Color(0xFFF7F8F2);
  static const darkBg = Color(0xFF121A18);
}

class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.darkGreen,
      secondary: AppColors.primary,
      tertiary: AppColors.accentTextOnLight,
      surface: AppColors.lightBg,
    ),
  );

  static ThemeData dark() => _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.secondary,
      tertiary: AppColors.accent,
      surface: AppColors.darkBg,
    ),
  );

  static ThemeData _build(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: 'Cairo',
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.brightness == Brightness.light
            ? Colors.white
            : const Color(0xFF1B2623),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        elevation: 0,
        centerTitle: false,
        // Explicit status/navigation bar contrast for both themes.
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: scheme.brightness == Brightness.light
              ? Brightness.dark
              : Brightness.light,
          statusBarBrightness: scheme.brightness == Brightness.light
              ? Brightness.light
              : Brightness.dark,
          systemNavigationBarColor: scheme.surface,
          systemNavigationBarIconBrightness:
              scheme.brightness == Brightness.light
              ? Brightness.dark
              : Brightness.light,
          systemNavigationBarContrastEnforced: false,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.secondary.withValues(alpha: 0.25),
      ),
    );
  }
}
