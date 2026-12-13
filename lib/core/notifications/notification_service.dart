import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../env/app_env.dart';
import '../logging/app_logger.dart';
import 'notification_hint.dart';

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
  String? get previousToken => _previousToken;
  String? _previousToken;
  bool _muted = false;
  bool get isMuted => _muted;
  Future<void> _binding = Future.value();
  Future<void> bind(Future<void> Function() action) {
    _binding = _binding
        .then((_) async {
          if (!_muted) await action();
        })
        .catchError((Object _) {
          _log.info('FCM installation binding unavailable');
        });
    return _binding;
  }

  Future<void> suspendDelivery(Future<void> Function(String) release) async {
    _muted = true;
    try {
      await _binding.timeout(const Duration(seconds: 3));
    } catch (_) {
      /* Keep native and server revocation bounded. */
    }
    final identifiers = <String?>{
      _currentToken,
      _previousToken,
    }.whereType<String>();
    for (final id in identifiers) {
      try {
        await release(id).timeout(const Duration(seconds: 3));
      } catch (_) {
        /* Native unregister still runs. */
      }
    }
    if (AppEnv.firebaseEnabled) {
      try {
        final messaging = FirebaseMessaging.instance;
        await messaging
            .setAutoInitEnabled(false)
            .timeout(const Duration(seconds: 2));
        await messaging.unregister().timeout(const Duration(seconds: 3));
      } catch (_) {
        _log.info('FCM unregistration unavailable');
      }
    }
  }

  void resumeDelivery() {
    if (!_muted) return;
    _muted = false;
    if (!AppEnv.firebaseEnabled) return;
    unawaited(
      FirebaseMessaging.instance.register().catchError((Object _) {
        _log.info('FCM registration unavailable');
      }),
    );
  }

  final _hints = StreamController<NotificationHint>.broadcast();
  Stream<NotificationHint> get hints => _hints.stream;
  NotificationHint? _coldStart;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  bool _disposed = false;
  Future<void>? _initializing;

  NotificationHint? takeColdStart() {
    final result = _coldStart;
    _coldStart = null;
    return result;
  }

  void dispose() {
    _disposed = true;
    for (final sub in _subscriptions) {
      unawaited(sub.cancel());
    }
    unawaited(_hints.close());
  }

  void _accept(RemoteMessage message, {required bool open, bool cold = false}) {
    if (_disposed) return;
    final hint = NotificationHint.parse(message.data, open: open);
    if (hint == null) return;
    if (cold && !_hints.hasListener) {
      _coldStart = hint;
    } else {
      _hints.add(hint);
    }
  }

  /// Called for the initial registration token and every rotation. The app
  /// layer assigns this to upsert the token to the backend.
  Future<void> Function(String token)? onTokenAvailable;

  String? get currentToken => _currentToken;

  Future<void> init() => _initializing ??= _init();

  Future<void> _init() async {
    if (!AppEnv.firebaseEnabled) {
      _log.info('FCM disabled (FIREBASE_ENABLED not set)');
      return;
    }
    await Firebase.initializeApp();
    _log.info('fcm: firebase initialized');
    FirebaseMessaging.onBackgroundMessage(fcmBackgroundHandler);
    if (_disposed) return;
    final messaging = FirebaseMessaging.instance;
    _subscriptions.add(
      FirebaseMessaging.onMessage.listen((m) => _accept(m, open: false)),
    );
    _subscriptions.add(
      FirebaseMessaging.onMessageOpenedApp.listen(
        (m) => _accept(m, open: true),
      ),
    );
    unawaited(
      messaging
          .getInitialMessage()
          .then((m) {
            if (m != null) _accept(m, open: true, cold: true);
          })
          .catchError((Object _) {
            _log.info('FCM initial message unavailable');
          }),
    );
    // Android 13+ runtime notification permission.
    final permission = await messaging.requestPermission();
    _log.info('fcm: permission ${permission.authorizationStatus.name}');
    if (_disposed) return;
    _subscriptions.add(
      messaging.onRegistered.listen((token) {
        if (_muted) return;
        if (_currentToken != token) {
          _previousToken = _currentToken ?? _previousToken;
        }
        _currentToken = token;
        onTokenAvailable?.call(token);
      }),
    );
    // Registration is async; the token arrives on onRegistered. This awaits
    // Play services and can hang on some devices, so main() runs it after
    // the first frame with a timeout.
    if (!_muted) await messaging.register();
    _log.info('fcm: register() returned');
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService(AppLogger());
  ref.onDispose(service.dispose);
  return service;
});

final notificationHintsProvider = Provider<Stream<NotificationHint>>(
  (ref) => ref.watch(notificationServiceProvider).hints,
);
