import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/features/food/domain/food_models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talabatalbeit/core/supabase/supabase_providers.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/features/food/presentation/meal_estimate_panel.dart';
import 'package:talabatalbeit/features/food/data/food_providers.dart';
import 'package:talabatalbeit/features/food/data/food_repository.dart';
import 'package:talabatalbeit/features/market/data/market_models.dart';
import 'package:talabatalbeit/features/household/data/household_api.dart';
import 'package:talabatalbeit/features/household/data/household_providers.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_api.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_providers.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_repository.dart';
import 'package:talabatalbeit/features/inventory/domain/inventory_records.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

class _InventoryApi implements InventoryApi {
  @override
  Future<void> submit(String fn, InventoryJson params) async =>
      throw UnsupportedError('read only');
  @override
  Future<List<InventoryChange>> changes(String home, int after) async => [];
  @override
  Future<List<InventoryMovement>> movements(String home, String item) async =>
      [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    await (FontLoader(
      'Cairo',
    )..addFont(rootBundle.load('assets/fonts/Cairo.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final (lang, weekly) in [
    ('ar', false),
    ('en', false),
    ('ar', true),
    ('en', true),
  ]) {
    testWidgets(
      'prices a confirmed shortage and uses weekly stock once ($lang, weekly=$weekly)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final key = GlobalKey();
        final writes = <Map<String, dynamic>>[];
        final locale = Locale(lang);
        final l = lookupAppLocalizations(locale);
        final name = lang == 'ar' ? 'أرز' : 'Rice';
        final product = lang == 'ar' ? 'أرز بسمتي' : 'Basmati rice';
        final time = DateTime.utc(2026, 12, 13, 22);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              backendEnabledProvider.overrideWithValue(true),
              authUserIdProvider.overrideWith((_) => Stream.value('actor')),
              confirmedMealsProvider.overrideWith(
                (_) => Stream.value([
                  PlannedMeal(
                    id: 'meal',
                    entryId: 'r',
                    day: DateTime.utc(2026, 12, 14),
                    slot: 'dinner',
                  ),
                  if (weekly) ...[
                    PlannedMeal(
                      id: 'second',
                      entryId: 'r',
                      day: DateTime.utc(2026, 12, 15),
                      slot: 'dinner',
                    ),
                    PlannedMeal(
                      id: 'cooked',
                      entryId: 'r',
                      day: DateTime.utc(2026, 12, 16),
                      slot: 'dinner',
                      cookedAt: time,
                    ),
                  ],
                ]),
              ),
              mealEstimateSaveProvider.overrideWithValue((params) async {
                writes.add(params);
                if (writes.length == 1) throw StateError('uncertain response');
              }),
              mealEstimateClockProvider.overrideWithValue(() => time),
              membershipProvider.overrideWith(
                (ref) async => const HouseholdInfo(
                  id: 'home',
                  name: 'Home',
                  currency: 'AED',
                  timezone: 'Asia/Dubai',
                  role: 'member',
                ),
              ),
              foodRepositoryProvider.overrideWithValue(
                FoodRepository(db, null, 'home', 'actor'),
              ),
              confirmedFoodEntriesProvider.overrideWith(
                (ref) => Stream.value({
                  'r': FoodEntry(
                    id: 'r',
                    kind: FoodKind.recipe,
                    name: name,
                    ingredients: [FoodIngredient(name, 50, IngredientUnit.kg)],
                  ),
                }),
              ),
              inventoryRepositoryProvider.overrideWithValue(
                InventoryRepository(db, _InventoryApi(), 'home', 'actor'),
              ),
              inventorySnapshotProvider.overrideWith(
                (ref) => Stream.value(
                  InventorySnapshot(
                    [InventoryItem('rice', name, 'kg')],
                    const [InventoryBatch('b', 'rice', 200, '2026-12-15', 1)],
                    const [],
                    initialSyncComplete: true,
                  ),
                ),
              ),
              recipeCatalogProvider('home').overrideWith(
                (ref) => Stream.value([
                  Product(
                    id: 'p',
                    householdId: 'home',
                    name: product,
                    createdBy: 'actor',
                    createdAt: time,
                    updatedAt: time,
                  ),
                ]),
              ),
              recipePriceProvider((
                home: 'home',
                actor: 'actor',
                product: 'p',
                currency: 'AED',
                unit: 'kg',
                day: '2026-12-14',
              )).overrideWith(
                (ref) async => {
                  'receipt_id': 'receipt',
                  'line_number': 1,
                  'paid_minor': 999,
                  'quantity': '3.000',
                  'package_size': '0.250',
                  'package_unit': 'kg',
                  'purchased_on': '2026-12-01',
                },
              ),
            ],
            child: RepaintBoundary(
              key: key,
              child: MaterialApp(
                locale: locale,
                theme: AppTheme.light(),
                debugShowCheckedModeBanner: false,
                localizationsDelegates: [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  appBar: AppBar(title: Text(l.mealEstimateTitle)),
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: MealEstimatePanel(
                      household: 'home',
                      actor: 'actor',
                      id: 'r',
                      planId: weekly ? null : 'meal',
                      week: weekly ? DateTime.utc(2026, 12, 14) : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(l.mealEstimateNoTotal), findsOneWidget);
        expect(find.text(l.mealEstimateSave), findsNothing);
        expect(writes, isEmpty);
        await tester.tap(find.byType(DropdownButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text(product).last);
        await tester.pumpAndSettle();
        expect(
          find.text(l.mealEstimateTotal(weekly ? '10.66 AED' : '4.00 AED')),
          findsOneWidget,
        );
        expect(find.text(l.mealEstimateNoTotal), findsNothing);
        final dir =
            Platform.environment[weekly
                ? 'WEEKLY_ESTIMATE_CAPTURE_DIR'
                : 'MEAL_ESTIMATE_CAPTURE_DIR'];
        if (dir != null) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final shot = await boundary.toImage();
            final bytes = await shot.toByteData(format: ui.ImageByteFormat.png);
            await File('$dir/talabat-estimate-$lang.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            shot.dispose();
          });
        }
        if (weekly) {
          expect(find.text(l.mealEstimateWeekScope), findsOneWidget);
          expect(find.text(l.mealEstimateSave), findsNothing);
          expect(writes, isEmpty);
          return;
        }
        await tester.tap(find.text(l.mealEstimateSave));
        await tester.pumpAndSettle();
        expect(writes.single['p_expected_minor'], 400);
        expect(writes.single['p_meal'], 'meal');
        expect(writes.single['p_products'], ['p']);
        expect(
          (writes.single['p_expected_sources'] as List).single['receipt'],
          'receipt',
        );
        expect(find.text(l.mealEstimateSaveDone), findsNothing);
        await tester.tap(find.text(l.mealEstimateSave));
        await tester.pumpAndSettle();
        expect(writes.length, 2);
        expect(writes.first['p_operation'], writes.last['p_operation']);
        expect(find.text(l.mealEstimateSaveDone), findsOneWidget);
      },
    );
  }
}
