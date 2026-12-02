import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/startup_gate.dart';
import 'core/logging/app_logger.dart';

/// The first frame renders before any backend or plugin initialization, so a
/// hung or failed stage can never freeze the app on the splash again (the
/// v1.1.0 bug). StartupGate drives each stage with timeouts, per-stage
/// logging, a visible error and retry; offline mode is the user's choice.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final log = AppLogger();
  FlutterError.onError = (d) => log.error('flutter error', d.exception);
  ui.PlatformDispatcher.instance.onError = (error, stack) {
    log.error('uncaught error', error);
    return true;
  };
  runApp(const ProviderScope(child: StartupGate()));
}
