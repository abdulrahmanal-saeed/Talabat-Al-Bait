import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/env/app_env.dart';
import 'core/logging/app_logger.dart';
import 'core/notifications/notification_service.dart';
import 'core/settings/settings_controller.dart';
import 'core/supabase/supabase_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final log = AppLogger();
  FlutterError.onError = (d) => log.error('flutter error', d.exception);

  final prefs = await SharedPreferences.getInstance();

  if (AppEnv.backendConfigured) {
    await Supabase.initialize(
      url: AppEnv.supabaseUrl,
      publishableKey: AppEnv.supabaseAnonKey,
    );
  } else {
    log.info('backend not configured; running fully local');
  }

  final notifications = NotificationService(log);
  // No-op unless the build carries FIREBASE_ENABLED (CI injects it when the
  // google-services.json secret exists).
  await notifications.init();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        if (AppEnv.backendConfigured)
          supabaseClientProvider.overrideWithValue(Supabase.instance.client),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
      child: const TalabatApp(),
    ),
  );
}
