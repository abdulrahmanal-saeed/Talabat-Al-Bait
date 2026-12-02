import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:talabatalbeit/app/app.dart';
import 'package:talabatalbeit/app/startup_gate.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/startup/startup_controller.dart';
import 'package:talabatalbeit/core/supabase/supabase_providers.dart';
import 'package:talabatalbeit/core/sync/sync_providers.dart';
import 'package:talabatalbeit/features/household/data/household_providers.dart';

class _FakeSupabaseClient extends Fake implements SupabaseClient {}

Future<Widget> _gate({
  required Future<SupabaseClient> Function() backendInit,
  Duration backendTimeout = const Duration(milliseconds: 300),
}) async {
  SharedPreferences.setMockInitialValues({});
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return ProviderScope(
    overrides: [
      backendConfiguredProvider.overrideWithValue(true),
      backendInitializerProvider.overrideWithValue(backendInit),
      backendTimeoutProvider.overrideWithValue(backendTimeout),
      appDatabaseProvider.overrideWithValue(db),
      pendingOpsCountProvider.overrideWith((ref) => Stream.value(0)),
      // Signed-out, no API: keeps the ready state fully offline in tests.
      authUserIdProvider.overrideWith((ref) => Stream<String?>.value(null)),
      householdApiProvider.overrideWithValue(null),
    ],
    child: const StartupGate(),
  );
}

void main() {
  testWidgets('backend failure shows error with retry and offline choice', (
    tester,
  ) async {
    await tester.pumpWidget(
      await _gate(backendInit: () => throw Exception('no network')),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text("Couldn't reach the server"), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Continue offline'), findsOneWidget);
    expect(find.textContaining('no network'), findsOneWidget);
  });

  testWidgets('hung backend shows loading, then error after the timeout', (
    tester,
  ) async {
    await tester.pumpWidget(
      await _gate(backendInit: () => Completer<SupabaseClient>().future),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text("Couldn't reach the server"), findsOneWidget);
  });

  testWidgets('retry recovers into the app', (tester) async {
    var attempt = 0;
    await tester.pumpWidget(
      await _gate(
        backendInit: () async {
          attempt++;
          if (attempt == 1) throw Exception('boom');
          return _FakeSupabaseClient();
        },
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(TalabatApp), findsOneWidget);
    expect(attempt, 2);
  });

  testWidgets('continue offline enters the app with the offline banner', (
    tester,
  ) async {
    await tester.pumpWidget(
      await _gate(backendInit: () => throw Exception('no network')),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Continue offline'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(TalabatApp), findsOneWidget);
    expect(find.textContaining('عدم الاتصال'), findsOneWidget);
  });
}
