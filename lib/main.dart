import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/database/app_database.dart';
import 'core/logging/app_logger.dart';
import 'core/settings/settings_controller.dart';
import 'core/sync/sync_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final log = AppLogger();
  FlutterError.onError = (d) => log.error('flutter error', d.exception);

  final prefs = await SharedPreferences.getInstance();
  final db = await openScopedDatabase(kDeviceLocalScope);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appDatabaseProvider.overrideWithValue(db),
      ],
      child: const TalabatApp(),
    ),
  );
}
