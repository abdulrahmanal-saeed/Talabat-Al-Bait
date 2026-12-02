import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talabatalbeit/app/app.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/core/sync/sync_providers.dart';

/// Golden coverage for the home placeholder in every supported
/// theme x locale combination. Goldens are generated on Linux with the
/// Flutter version pinned in CI (.github/workflows/ci.yml); regenerating on
/// another Flutter version or OS can produce false diffs.
Future<Widget> _app(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      appDatabaseProvider.overrideWithValue(db),
      pendingOpsCountProvider.overrideWith((ref) => Stream.value(0)),
    ],
    child: const TalabatApp(),
  );
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();
  });

  final cases = <String, Map<String, Object>>{
    'home_ar_light': {'settings.theme': 'light'},
    'home_ar_dark': {'settings.theme': 'dark'},
    'home_en_light': {'settings.lang': 'en', 'settings.theme': 'light'},
    'home_en_dark': {'settings.lang': 'en', 'settings.theme': 'dark'},
  };

  cases.forEach((name, prefs) {
    testWidgets('golden: $name', (tester) async {
      // Galaxy A16 class display: 1080x2340 @ 2.625 dpr (411x891 logical),
      // so goldens exercise real phone-width text wrapping.
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(await _app(prefs));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    });
  });
}
