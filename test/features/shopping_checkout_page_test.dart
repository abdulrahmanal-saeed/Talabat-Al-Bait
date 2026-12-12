import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/supabase/supabase_providers.dart';
import 'package:talabatalbeit/features/budget/data/finance_api.dart';
import 'package:talabatalbeit/features/budget/data/finance_providers.dart';
import 'package:talabatalbeit/features/budget/data/finance_repository.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';
import 'package:talabatalbeit/features/household/data/household_api.dart';
import 'package:talabatalbeit/features/household/data/household_providers.dart';
import 'package:talabatalbeit/features/market/data/market_models.dart';
import 'package:talabatalbeit/features/market/data/market_providers.dart';
import 'package:talabatalbeit/features/market/data/market_repository.dart';
import 'package:talabatalbeit/features/market/presentation/shopping_mode_page.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

class _FinanceApi implements FinanceApi {
  @override
  Future<List<FinanceChange>> changes(String household, int after) async => [];
  @override
  Future<void> submit(String function, FinanceJson parameters) async =>
      throw StateError('Checkout must wait for Market in this test');
}

void main() {
  testWidgets(
    'Finish asks for an explicit total and queues Finance, not legacy finalize',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final finance = FinanceRepository(
        db,
        _FinanceApi(),
        'home',
        'actor',
        prepareCheckout: () async => false,
      );
      final day = DateTime(2026, 12, 13);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            backendEnabledProvider.overrideWithValue(true),
            marketRealtimeProvider.overrideWith((ref) {}),
            marketRepositoryProvider.overrideWithValue(
              MarketRepository(db, null),
            ),
            financeRepositoryProvider.overrideWithValue(finance),
            financeSnapshotProvider.overrideWith(
              (ref) => Stream.value(const FinanceSnapshot()),
            ),
            membershipProvider.overrideWith(
              (ref) async => const HouseholdInfo(
                id: 'home',
                name: 'Home',
                currency: 'AED',
                timezone: 'Asia/Dubai',
                role: 'owner',
              ),
            ),
            activeSessionProvider.overrideWith(
              (ref) => Stream.value(
                ShoppingSession(
                  id: 'trip',
                  householdId: 'home',
                  startedBy: 'actor',
                  startedAt: day,
                  actualTotal: 10.0,
                  createdAt: day,
                  updatedAt: day,
                ),
              ),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ShoppingModePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish trip'));
      await tester.pumpAndSettle();
      final total = find.byWidgetPredicate(
        (w) =>
            w is TextField && w.decoration?.labelText == 'Confirmed total paid',
      );
      expect(tester.widget<TextField>(total).controller!.text, isEmpty);
      await tester.enterText(total, '42.37');
      final save = find.text('Save');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      final queued = await db.select(db.outbox).getSingle();
      expect(queued.entity, 'finance');
      final payload = jsonDecode(queued.payload) as FinanceJson;
      expect(payload['parameters']['p_finalize_session'], true);
      expect(payload['parameters']['p_purchase']['amount'], '42.37');
      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
}
