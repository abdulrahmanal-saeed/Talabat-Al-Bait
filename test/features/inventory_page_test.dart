import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/features/household/data/household_api.dart';
import 'package:talabatalbeit/features/household/data/household_providers.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_api.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_providers.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_repository.dart';
import 'package:talabatalbeit/features/inventory/domain/inventory_records.dart';
import 'package:talabatalbeit/features/inventory/presentation/inventory_page.dart';
import 'package:talabatalbeit/core/supabase/supabase_providers.dart';
import 'package:talabatalbeit/features/market/data/market_models.dart';
import 'package:talabatalbeit/features/market/data/market_providers.dart';
import 'package:talabatalbeit/features/market/data/market_repository.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

class _Settings extends SettingsController {
  @override
  AppSettings build() => const AppSettings();
}

class _Api implements InventoryApi {
  @override
  Future<void> submit(String function, InventoryJson parameters) async {}
  @override
  Future<List<InventoryChange>> changes(String household, int after) async =>
      [];
  @override
  Future<List<InventoryMovement>> movements(
    String household,
    String item,
  ) async => [];
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey key,
  String language,
) async {
  final path = Platform.environment['TALABAT_INVENTORY_RENDER_DIR'];
  if (path == null) return;
  await tester.runAsync(() async {
    final widget =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await widget.toImage();
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    await File('$path/talabat-inventory-$language.png')
        .writeAsBytes(bytes.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  for (final language in ['ar', 'en']) {
    testWidgets(
      'inventory excludes expired stock and adds a missing item to a selected list ($language)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final db = AppDatabase(NativeDatabase.memory());
        final repo = InventoryRepository(db, _Api(), 'home', 'actor');
        final key = GlobalKey();
        final name = language == 'ar' ? 'حليب' : 'Milk';
        final local = language == 'ar';
        final lowName = local ? 'أرز' : 'Rice';
        final now = DateTime(2026, 12, 1);
        final lists = [
          for (final (id, home, name, archived) in [
            ('weekly', 'home', local ? 'الأسبوع' : 'Weekly', false),
            ('archived', 'home', 'Archived groceries', true),
            ('outside', 'other', 'Outside household', false),
          ])
            ShoppingList(
              id: id,
              householdId: home,
              name: name,
              isArchived: archived,
              createdBy: 'actor',
              createdAt: now,
              updatedAt: now,
            ),
        ];
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              settingsProvider.overrideWith(_Settings.new),
              authUserIdProvider.overrideWith((_) => Stream.value('actor')),
              shoppingListsProvider.overrideWith((_) => Stream.value(lists)),
              marketRepositoryProvider.overrideWithValue(
                MarketRepository(db, null),
              ),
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
                      InventoryItem('milk', name, 'l'),
                      InventoryItem('rice', lowName, 'kg'),
                    ],
                    const [
                      InventoryBatch('old', 'milk', 1250, '2020-12-09', 1),
                      InventoryBatch('fresh', 'milk', 2500, null, 1),
                    ],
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
        expect(
          Directionality.of(tester.element(find.text(name))),
          language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
        await tester.tap(find.text(l.inventoryDetails));
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
        expect(find.text(l.inventoryExpired), findsOneWidget);
        expect(find.textContaining('2.5'), findsNWidgets(2));
        expect(find.textContaining('1.25'), findsOneWidget);
        expect(find.textContaining('3.75'), findsNothing);
        await _capture(tester, key, language);
        await tester.tap(
          find.byWidgetPredicate((widget) => widget is PopupMenuButton).first,
        );
        await tester.pumpAndSettle();
        expect(find.text(l.inventoryUse), findsNothing);
        await tester.tap(find.text(l.inventoryDiscard));
        await tester.pumpAndSettle();
        expect(find.text(l.inventoryDiscardPrompt), findsOneWidget);
        await tester.tap(find.text(l.marketCancel));
        await tester.pumpAndSettle();
        expect(find.text(l.inventoryRestockShopping), findsNothing);
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
        await tester.tap(find.text(lowName));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.inventoryRestockShopping));
        await tester.pumpAndSettle();
        expect(find.text('Archived groceries'), findsNothing);
        expect(find.text('Outside household'), findsNothing);
        expect(find.text(l.inventoryRestockHint(lowName)), findsOneWidget);
        await _capture(tester, key, 'restock-$language');
        await tester.tap(find.text(lists.first.name));
        await tester.pumpAndSettle();
        final item = await db.select(db.localShoppingItems).getSingle();
        expect(item.name, lowName);
        expect(item.listId, 'weekly');
        expect(item.estimatedPrice, isNull);
        expect(item.actualPrice, isNull);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(db.close);
      },
    );
  }
}
