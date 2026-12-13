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
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/features/household/data/household_api.dart';
import 'package:talabatalbeit/features/household/data/household_providers.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_api.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_providers.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_repository.dart';
import 'package:talabatalbeit/features/inventory/domain/inventory_records.dart';
import 'package:talabatalbeit/features/inventory/presentation/inventory_page.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

class _Settings extends SettingsController {
  @override
  AppSettings build() => const AppSettings();
}

class _Api implements InventoryApi {
  final submitted = <InventoryJson>[];
  List<InventoryMovement> history = const [];
  @override
  Future<void> submit(String function, InventoryJson parameters) async {
    submitted.add(parameters);
  }

  @override
  Future<List<InventoryChange>> changes(String household, int after) async =>
      [];
  @override
  Future<List<InventoryMovement>> movements(String household, String item) =>
      Future.value(history);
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
  for (final language in ['ar', 'en']) {
    testWidgets('configurable low stock and movement history ($language)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = AppDatabase(NativeDatabase.memory());
      final api = _Api();
      final repo = InventoryRepository(db, api, 'home', 'actor');
      final key = GlobalKey();
      final name = language == 'ar' ? 'أرز' : 'Rice';
      api.history = [
        InventoryMovement(
          'consume',
          -750,
          DateTime(2026, 12, 12, 10, 30),
          null,
        ),
        InventoryMovement('add', 1000, DateTime(2026, 12, 1, 18, 5), null),
      ];
      // 1.25 kg in stock against a configured 1.5 kg threshold: low.
      final item = InventoryItem(
        'rice',
        name,
        'kg',
        lowStockThreshold: 1500,
        storagePlace: 'pantry',
        stockNote: language == 'ar' ? 'كيس احتياطي' : 'Spare bag',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith(_Settings.new),
            membershipProvider.overrideWith(
              (_) async => const HouseholdInfo(
                id: 'home',
                name: 'Home',
                role: 'owner',
                currency: 'AED',
                timezone: 'Asia/Dubai',
              ),
            ),
            inventoryRepositoryProvider.overrideWithValue(repo),
            inventorySnapshotProvider.overrideWith(
              (_) => Stream.value(
                InventorySnapshot(
                  [
                    item,
                    InventoryItem(
                      'milk',
                      language == 'ar' ? 'حليب' : 'Milk',
                      'l',
                      storagePlace: 'fridge',
                    ),
                  ],
                  const [InventoryBatch('b1', 'rice', 1250, null, 1)],
                  const [],
                  initialSyncComplete: true,
                ),
              ),
            ),
          ],
          child: RepaintBoundary(
            key: key,
            child: MaterialApp(
              locale: Locale(language),
              debugShowCheckedModeBanner: false,
              localizationsDelegates: [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              theme: AppTheme.light(),
              supportedLocales: AppLocalizations.supportedLocales,
              home: const InventoryPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l = AppLocalizations.of(tester.element(find.byType(ListView)));
      expect(find.textContaining(l.inventoryLow), findsOneWidget);
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      Future<void> capture(String screen) async {
        final path = Platform.environment['TALABAT_STOCK_ORG_RENDER_DIR'];
        if (path != null) {
          await tester.runAsync(() async {
            final render =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await render.toImage();
            final data = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$path/talabat-stock-$screen-$language.png')
                .writeAsBytes(data.buffer.asUint8List());
            image.dispose();
          });
        }
      }

      expect(find.text(l.inventoryPantry), findsOneWidget);
      expect(find.text(l.inventoryFridge), findsOneWidget);
      expect(find.text(item.stockNote!), findsOneWidget);
      await capture('location-groups');
      // Movement history dialog lists newest first.
      await tester.tap(find.text(l.inventoryMovements));
      await tester.pumpAndSettle();
      expect(find.textContaining('-0.75'), findsOneWidget);
      expect(find.textContaining(l.inventoryUse), findsOneWidget);
      await capture('history');
      expect(find.textContaining(l.inventoryAddBatch), findsWidgets);
      await tester.tap(find.text(l.close));
      await tester.pumpAndSettle();
      // Edit item: raise the threshold; the write goes through the outbox.
      await tester.tap(find.text(l.inventoryEditItem));
      await tester.pumpAndSettle();
      expect(
        find.text(l.inventoryLowStockThreshold(l.inventoryKg)),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField).at(1), '2.5');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.inventoryCustomLocation).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.marketSave));
      await tester.pumpAndSettle();
      expect(find.text(l.inventoryCustomLocationRequired), findsOneWidget);
      final custom = language == 'ar' ? 'الرف السفلي' : 'Lower shelf';
      await tester.enterText(find.byType(TextField).at(2), custom);
      await tester.pumpAndSettle();
      expect(find.text(l.inventoryCustomLocationRequired), findsNothing);
      await capture('location-edit');
      await tester.tap(find.text(l.marketSave));
      await tester.pumpAndSettle();
      expect(api.submitted, hasLength(1));
      expect(api.submitted.single['p_item'], {
        'id': 'rice',
        'name': name,
        'unit': 'kg',
        'low_stock_threshold': '2.5',
        'storage_place': 'custom',
        'custom_place': custom,
      });
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(db.close);
    });
  }
}
