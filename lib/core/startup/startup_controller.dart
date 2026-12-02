import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../env/app_env.dart';
import '../logging/app_logger.dart';

/// Startup architecture: runApp renders the first frame immediately and this
/// controller drives every blocking stage with a timeout, a visible failure
/// state and retry. No stage can freeze the app on the splash again.

/// Injectable so tests can fake slow, hung or failing stages.
final prefsLoaderProvider = Provider<Future<SharedPreferences> Function()>(
  (ref) => SharedPreferences.getInstance,
);

/// Whether this build carries backend credentials. Injectable for tests.
final backendConfiguredProvider = Provider<bool>(
  (ref) => AppEnv.backendConfigured,
);

/// The real Supabase.initialize call, injectable for tests.
final backendInitializerProvider = Provider<Future<SupabaseClient> Function()>(
  (ref) => () async {
    await Supabase.initialize(
      url: AppEnv.supabaseUrl,
      publishableKey: AppEnv.supabaseAnonKey,
    );
    return Supabase.instance.client;
  },
);

/// Stage timeouts, injectable so tests stay fast.
final prefsTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 5),
);
final backendTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 15),
);

final startupLoggerProvider = Provider<AppLogger>((ref) => AppLogger());

sealed class StartupState {
  const StartupState();
}

class StartupLoading extends StartupState {
  const StartupLoading(this.stage);

  /// 'preferences' or 'server' - shown on the loading screen.
  final String stage;
}

class StartupReady extends StartupState {
  const StartupReady({required this.prefs, required this.client});

  final SharedPreferences prefs;

  /// Null when running without the backend (no credentials, or the user
  /// chose to continue offline after a failure).
  final SupabaseClient? client;
}

class StartupFailed extends StartupState {
  const StartupFailed({required this.stage, required this.message});

  final String stage;
  final String message;
}

class StartupController extends Notifier<StartupState> {
  SharedPreferences? _prefs;

  @override
  StartupState build() {
    unawaited(_start());
    return const StartupLoading('preferences');
  }

  Future<void> _start() async {
    final log = ref.read(startupLoggerProvider);
    // Stage 1: local preferences. A failure here must never block startup:
    // fall back to in-memory defaults (settings simply don't persist).
    try {
      _prefs = await ref
          .read(prefsLoaderProvider)()
          .timeout(ref.read(prefsTimeoutProvider));
      log.info('startup: preferences loaded');
    } catch (e) {
      log.error('startup: preferences failed; using in-memory defaults', e);
      // The mock store is a fully functional in-memory implementation; here
      // it is the runtime fallback so settings work but don't persist.
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      _prefs = await SharedPreferences.getInstance();
    }
    await _initBackend();
  }

  Future<void> _initBackend() async {
    final log = ref.read(startupLoggerProvider);
    if (!ref.read(backendConfiguredProvider)) {
      log.info('startup: no backend credentials; local mode');
      state = StartupReady(prefs: _prefs!, client: null);
      return;
    }
    state = const StartupLoading('server');
    log.info('startup: connecting to server');
    try {
      final client = await ref
          .read(backendInitializerProvider)()
          .timeout(ref.read(backendTimeoutProvider));
      log.info('startup: server connected');
      state = StartupReady(prefs: _prefs!, client: client);
    } catch (e) {
      log.error('startup: server init failed', e);
      // No silent local fallback: the gate shows this failure with retry.
      state = StartupFailed(stage: 'server', message: '$e');
    }
  }

  Future<void> retry() {
    ref.read(startupLoggerProvider).info('startup: retry requested');
    return _initBackend();
  }

  /// Offline mode is the user's explicit choice on the error screen, never a
  /// silent fallback.
  void continueOffline() {
    if (state is StartupFailed) {
      ref.read(startupLoggerProvider).warn('startup: user chose offline mode');
      state = StartupReady(prefs: _prefs!, client: null);
    }
  }
}

final startupProvider = NotifierProvider<StartupController, StartupState>(
  StartupController.new,
);
