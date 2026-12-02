import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../startup/startup_controller.dart';
import 'digits.dart';

/// The preferences loaded during startup. Tests may override directly.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  final s = ref.watch(startupProvider);
  if (s is StartupReady) return s.prefs;
  throw StateError('preferences available after startup');
});

class AppSettings {
  const AppSettings({
    this.locale = const Locale('ar'),
    this.themeMode = ThemeMode.system,
    this.digits = DigitStyle.western,
  });
  final Locale locale;
  final ThemeMode themeMode;
  final DigitStyle digits;

  AppSettings copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    DigitStyle? digits,
  }) => AppSettings(
    locale: locale ?? this.locale,
    themeMode: themeMode ?? this.themeMode,
    digits: digits ?? this.digits,
  );

  TextDirection get direction =>
      locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr;
}

class SettingsController extends Notifier<AppSettings> {
  static const _kLang = 'settings.lang';
  static const _kTheme = 'settings.theme';
  static const _kDigits = 'settings.digits';

  @override
  AppSettings build() {
    final p = ref.read(sharedPreferencesProvider);
    final lang = p.getString(_kLang) == 'en' ? 'en' : 'ar'; // Arabic default
    final theme =
        ThemeMode.values.asNameMap()[p.getString(_kTheme)] ?? ThemeMode.system;
    final digits =
        DigitStyle.values.asNameMap()[p.getString(_kDigits)] ??
        DigitStyle.western;
    return AppSettings(locale: Locale(lang), themeMode: theme, digits: digits);
  }

  Future<void> setLanguage(String code) async {
    state = state.copyWith(locale: Locale(code == 'en' ? 'en' : 'ar'));
    await ref.read(sharedPreferencesProvider).setString(_kLang, code);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await ref.read(sharedPreferencesProvider).setString(_kTheme, mode.name);
  }

  Future<void> setDigits(DigitStyle style) async {
    state = state.copyWith(digits: style);
    await ref.read(sharedPreferencesProvider).setString(_kDigits, style.name);
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);
