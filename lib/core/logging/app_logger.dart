import 'package:flutter/foundation.dart';

/// Minimal logger that redacts likely secrets and personal values.
/// Never log tokens, emails or amounts. Silent in release builds unless a
/// sink is supplied.
class AppLogger {
  AppLogger({void Function(String line)? sink})
    : _sink = sink ?? (kReleaseMode ? null : debugPrint);

  final void Function(String line)? _sink;

  static final _patterns = <RegExp>[
    RegExp(r'eyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{5,}'),
    RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+'),
    RegExp(r'(?<=(token|key|password|secret)[=:]\s?)\S+', caseSensitive: false),
  ];

  static String redact(String input) {
    var out = input;
    for (final p in _patterns) {
      out = out.replaceAll(p, '[redacted]');
    }
    return out;
  }

  void info(String message) => _sink?.call('I ${redact(message)}');
  void warn(String message) => _sink?.call('W ${redact(message)}');
  void error(String message, [Object? error]) => _sink?.call(
    'E ${redact(message)}${error == null ? '' : ' (${error.runtimeType})'}',
  );
}
