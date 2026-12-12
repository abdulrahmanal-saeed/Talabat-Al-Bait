import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talabatalbeit/app/app.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/core/sync/sync_providers.dart';
import 'package:talabatalbeit/features/budget/data/finance_providers.dart';
import 'package:talabatalbeit/features/budget/data/finance_repository.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';
import 'package:talabatalbeit/features/food/data/food_providers.dart';
import 'package:talabatalbeit/features/food/data/food_repository.dart';
import 'package:talabatalbeit/features/food/domain/food_models.dart';

Future<Widget> _app({Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      appDatabaseProvider.overrideWithValue(db),
      pendingOpsCountProvider.overrideWith((ref) => Stream.value(0)),
      foodRepositoryProvider.overrideWithValue(
        FoodRepository(db, null, 'device_local', 'device_local'),
      ),
      foodSnapshotProvider.overrideWith(
        (ref) => Stream.value(const FoodSnapshot()),
      ),
      financeRepositoryProvider.overrideWithValue(
        FinanceRepository(db, null, 'device_local', 'device_local'),
      ),
      financeSnapshotProvider.overrideWith(
        (ref) => Stream.value(const FinanceSnapshot()),
      ),
    ],
    child: const TalabatApp(),
  );
}

void main() {
  testWidgets('defaults to Arabic and RTL', (tester) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();
    expect(find.text('الرئيسية'), findsWidgets);
    final dir = Directionality.of(tester.element(find.byType(Scaffold).first));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('all five tabs navigate', (tester) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();
    for (final label in ['السوق', 'الأكل', 'الميزانية', 'بيتنا', 'الرئيسية']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text(label)),
        findsOneWidget,
      );
    }
  });

  testWidgets(
    'budget explains why expense entry is unavailable without a backend',
    (tester) async {
      await tester.pumpWidget(await _app());
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('الميزانية'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'الميزانية محتاجة بيت متصل بالخادم. النسخة دي مش هتقدر تحفظ مصاريف.',
        ),
        findsOneWidget,
      );
      expect(find.text('أضف مصروف'), findsNothing);
    },
  );

  testWidgets('English is LTR and switching language works from settings', (
    tester,
  ) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.byType(Scaffold).first));
    expect(dir, TextDirection.ltr);
  });

  testWidgets('theme dark applies and persists', (tester) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('داكن'));
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(ctx).brightness, Brightness.dark);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('settings.theme'), 'dark');
  });

  testWidgets('quick add is hidden while no module can use it', (tester) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();
    for (final label in ['السوق', 'الأكل', 'الميزانية', 'بيتنا']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FloatingActionButton), findsNothing);
    }
  });

  testWidgets('saved English preference is restored', (tester) async {
    await tester.pumpWidget(await _app(prefs: {'settings.lang': 'en'}));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsWidgets);
  });
}
