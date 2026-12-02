import 'dart:async';
import 'dart:ui' as ui;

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

/// Startup must never block the first frame: a hung or failed backend init
/// left v1.1.0 stuck on the native splash forever. Now the app always starts;
/// a failed Supabase init falls back to local mode with an on-screen banner,
/// and FCM init runs after the first frame.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final log = AppLogger();
  FlutterError.onError = (d) => log.error('flutter error', d.exception);
  ui.PlatformDispatcher.instance.onError = (error, stack) {
    log.error('uncaught error', error);
    return true;
  };

  final prefs = await SharedPreferences.getInstance();

  SupabaseClient? client;
  String? startupError;
  if (AppEnv.backendConfigured) {
    try {
      await Supabase.initialize(
        url: AppEnv.supabaseUrl,
        publishableKey: AppEnv.supabaseAnonKey,
      ).timeout(const Duration(seconds: 15));
      client = Supabase.instance.client;
    } catch (e) {
      // Offline-first: run without the backend and say why on screen.
      startupError = '$e';
      log.error('supabase init failed', e);
    }
  } else {
    log.info('backend not configured; running fully local');
  }

  final notifications = NotificationService(log);
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        backendEnabledProvider.overrideWithValue(client != null),
        if (client != null) supabaseClientProvider.overrideWithValue(client),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
      child: TalabatApp(startupError: startupError),
    ),
  );

  // FCM registration waits on Google Play services / network and can hang on
  // some devices; it must never block the first frame. Failures are logged
  // and never fatal - the app fully works without push.
  unawaited(
    notifications.init().timeout(const Duration(seconds: 30)).catchError((
      Object e,
    ) {
      log.error('fcm init failed', e);
    }),
  );
}
