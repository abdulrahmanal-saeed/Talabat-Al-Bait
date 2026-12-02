import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../env/app_env.dart';
import '../logging/app_logger.dart';

/// Background isolate entry point. No UI and no providers here.
@pragma('vm:entry-point')
Future<void> fcmBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

/// FCM plumbing. Active only in builds where CI injected
/// google-services.json (AppEnv.firebaseEnabled); otherwise every method is a
/// no-op and the app never touches Firebase.
class NotificationService {
  NotificationService(this._log);

  final AppLogger _log;
  String? _currentToken;

  /// Called for the initial registration token and every rotation. The app
  /// layer assigns this to upsert the token to the backend.
  Future<void> Function(String token)? onTokenAvailable;

  String? get currentToken => _currentToken;

  Future<void> init() async {
    if (!AppEnv.firebaseEnabled) {
      _log.info('FCM disabled (FIREBASE_ENABLED not set)');
      return;
    }
    await Firebase.initializeApp();
    _log.info('fcm: firebase initialized');
    FirebaseMessaging.onBackgroundMessage(fcmBackgroundHandler);
    final messaging = FirebaseMessaging.instance;
    // Android 13+ runtime notification permission.
    final permission = await messaging.requestPermission();
    _log.info('fcm: permission ${permission.authorizationStatus.name}');
    messaging.onRegistered.listen((token) {
      _currentToken = token;
      onTokenAvailable?.call(token);
    });
    // Registration is async; the token arrives on onRegistered. This awaits
    // Play services and can hang on some devices, so main() runs it after
    // the first frame with a timeout.
    await messaging.register();
    _log.info('fcm: register() returned');
    FirebaseMessaging.onMessage.listen(
      (m) => _log.info('FCM foreground message ${m.messageId}'),
    );
  }
}

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => throw UnimplementedError('Override in main'),
);
