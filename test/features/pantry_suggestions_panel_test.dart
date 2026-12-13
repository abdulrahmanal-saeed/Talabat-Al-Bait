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
import 'package:talabatalbeit/features/food/presentation/pantry_suggestions_panel.dart';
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
  setUpAll(() async {
    await (FontLoader(
      'Cairo',
    )..addFont(rootBundle.load('assets/fonts/Cairo.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final lang in ['ar', 'en']) {
    testWidgets('lists synced matches and opens the recipe ($lang)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final key = GlobalKey();
      final locale = Locale(lang);
      final l = lookupAppLocalizations(locale);
      final name = lang == 'ar' ? 'أرز بالحليب' : 'Rice pudding';
      FoodEntry? opened;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            membershipProvider.overrideWith(
              (ref) async => const HouseholdInfo(
                id: 'home',
                name: 'Home',
                currency: 'AED',
                timezone: 'Asia/Dubai',
                role: 'member',
              ),
            ),
            inventoryRepositoryProvider.overrideWithValue(
              InventoryRepository(db, _InventoryApi(), 'home', 'actor'),
            ),
            inventorySnapshotProvider.overrideWith(
              (ref) => Stream.value(
                const InventorySnapshot(
                  [
                    InventoryItem('rice', 'Rice', 'kg'),
                    InventoryItem('milk', 'Milk', 'l'),
                  ],
                  [
                    InventoryBatch('rice-stock', 'rice', 1000, '2200-01-01', 1),
                    InventoryBatch('milk-stock', 'milk', 1000, null, 1),
                  ],
                  [],
                  initialSyncComplete: true,
                ),
              ),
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
                appBar: AppBar(title: Text(l.foodRecipes)),
                body: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: PantrySuggestionsPanel(
                    household: 'home',
                    actor: 'actor',
                    recipes: [
                      FoodEntry(
                        id: 'match',
                        kind: FoodKind.recipe,
                        name: name,
                        ingredients: const [
                          FoodIngredient('Rice', 12000, IngredientUnit.g),
                          FoodIngredient('Milk', 40000, IngredientUnit.ml),
                        ],
                      ),
                      const FoodEntry(
                        id: 'no',
                        kind: FoodKind.recipe,
                        name: 'No stock',
                        ingredients: [
                          FoodIngredient('Eggs', 100, IngredientUnit.unit),
                        ],
                      ),
                    ],
                    open: (entry) => opened = entry,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.pantrySuggestionTitle));
      await tester.pumpAndSettle();
      expect(find.text(l.pantrySuggestionScope), findsOneWidget);
      expect(find.text(name), findsOneWidget);
      expect(find.text('No stock'), findsNothing);
      expect(tester.takeException(), isNull);
      final dir = Platform.environment['TALABAT_PANTRY_RENDER_DIR'];
      if (dir != null) {
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File('$dir/talabat-pantry-suggest-$lang.png')
              .writeAsBytes(bytes.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.tap(find.text(name));
      expect(opened?.id, 'match');
    });
  }
}
