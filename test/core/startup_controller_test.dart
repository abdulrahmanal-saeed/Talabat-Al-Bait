import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:talabatalbeit/core/startup/startup_controller.dart';

SupabaseClient _fakeClient() =>
    SupabaseClient('https://example.supabase.co', 'anon-key');

ProviderContainer _container({
  bool backendConfigured = true,
  Future<SupabaseClient> Function()? backendInit,
  Future<SharedPreferences> Function()? prefsLoader,
}) {
  SharedPreferences.setMockInitialValues({});
  final c = ProviderContainer(
    overrides: [
      backendConfiguredProvider.overrideWithValue(backendConfigured),
      if (backendInit != null)
        backendInitializerProvider.overrideWithValue(backendInit),
      if (prefsLoader != null)
        prefsLoaderProvider.overrideWithValue(prefsLoader),
      prefsTimeoutProvider.overrideWithValue(const Duration(milliseconds: 200)),
      backendTimeoutProvider.overrideWithValue(
        const Duration(milliseconds: 200),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<StartupState> _until(
  ProviderContainer c,
  bool Function(StartupState) match,
) async {
  for (var i = 0; i < 300; i++) {
    final s = c.read(startupProvider);
    if (match(s)) return s;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('state never matched; last: ${c.read(startupProvider)}');
}

void main() {
  test('reaches ready with a client when backend init succeeds', () async {
    final c = _container(backendInit: () async => _fakeClient());
    final s = await _until(c, (s) => s is StartupReady);
    expect((s as StartupReady).client, isNotNull);
  });

  test('hung backend init times out into a failure state', () async {
    final c = _container(backendInit: () => Completer<SupabaseClient>().future);
    final s = await _until(c, (s) => s is StartupFailed);
    expect((s as StartupFailed).stage, 'server');
  });

  test('retry after failure recovers', () async {
    var attempt = 0;
    final c = _container(
      backendInit: () async {
        attempt++;
        if (attempt == 1) throw Exception('boom');
        return _fakeClient();
      },
    );
    await _until(c, (s) => s is StartupFailed);
    await c.read(startupProvider.notifier).retry();
    final s = await _until(c, (s) => s is StartupReady);
    expect((s as StartupReady).client, isNotNull);
    expect(attempt, 2);
  });

  test('continueOffline after failure runs without a client', () async {
    final c = _container(backendInit: () => throw Exception('boom'));
    await _until(c, (s) => s is StartupFailed);
    c.read(startupProvider.notifier).continueOffline();
    final s = c.read(startupProvider);
    expect(s, isA<StartupReady>());
    expect((s as StartupReady).client, isNull);
  });

  test('no backend credentials: ready, local, backend never touched', () async {
    final c = _container(
      backendConfigured: false,
      backendInit: () => throw StateError('must not be called'),
    );
    final s = await _until(c, (s) => s is StartupReady);
    expect((s as StartupReady).client, isNull);
  });

  test('preferences failure falls back to in-memory and continues', () async {
    final c = _container(
      backendConfigured: false,
      prefsLoader: () => throw Exception('prefs broken'),
    );
    final s = await _until(c, (s) => s is StartupReady);
    expect((s as StartupReady).prefs, isNotNull);
  });

  test('hung preferences time out and do not block startup', () async {
    final c = _container(
      backendConfigured: false,
      prefsLoader: () => Completer<SharedPreferences>().future,
    );
    final s = await _until(c, (s) => s is StartupReady);
    expect((s as StartupReady).prefs, isNotNull);
  });
}
