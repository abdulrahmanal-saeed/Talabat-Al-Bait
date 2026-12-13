# Verified dependency versions (resolved by `flutter pub add` on 2026-12-02, Flutter 3.50.1 stable, Dart 3.14.0)
flutter_riverpod 3.5.0, go_router 18.1.5, drift 2.35.4, drift_dev 2.35.3, build_runner 2.17.1, sqlite3 3.9.2 (bundles SQLite via build hooks; sqlite3_flutter_libs is obsolete and not used), material_ui 1.12.0, intl 0.20.3, shared_preferences 2.5.6, flutter_secure_storage 11.2.0, path 1.9.1, path_provider 2.1.6, mocktail 1.0.5, flutter_localizations (SDK). Toolchain: JDK 17, Android SDK platform 36, build-tools 36.0.0, minSdk 26.
Verified = resolved and `flutter analyze` + `flutter test` executed with them. Android build was NOT verified locally (see IMPLEMENTATION_STATUS.md).
Phase 2 additions (resolved 2026-12-02): supabase_flutter 2.18.3 (supabase 2.16.5), firebase_core 7.0.1, firebase_messaging 17.1.0, share_plus 13.3.1. firebase_messaging 17 API: register() + onRegistered stream (getToken/onTokenRefresh deprecated).

Phase 3 uses connectivity_plus 7.3.2 from `pubspec.lock` to retry Market sync when a connection returns.

Phase 8 Excel export adds MIT-licensed archive 4.7.1 and transitive posix 6.5.4. Export is local and uses ZIP packaging only.

Phase 8 PDF export adds Apache-2.0 pdf 3.13.1 (see locked transitives). It renders the PDF offline with the bundled Cairo font. No paid or remote renderer.

Phase 8 task recovery adds file_selector 1.1.0 for the native JSON file picker. No broad storage permission or remote file host.
