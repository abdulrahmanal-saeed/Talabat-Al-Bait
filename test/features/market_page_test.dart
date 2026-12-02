import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/database/scoped_database.dart';
import 'package:talabatalbeit/core/supabase/supabase_providers.dart';
import 'package:talabatalbeit/core/sync/sync_providers.dart';
import 'package:talabatalbeit/features/market/data/market_models.dart';
import 'package:talabatalbeit/features/market/data/market_providers.dart';
import 'package:talabatalbeit/features/market/data/market_repository.dart';
import 'package:talabatalbeit/features/market/presentation/market_page.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

/// Widget coverage for the Market tab in local-only mode (backend off):
/// rendering, list creation, quick add and the purchase toggle.
///
/// The Drift-backed stream providers are fed from broadcast controllers
/// carrying plain snapshots: Drift's stream engine schedules real short-lived
/// timers that the fake-async test zone never fires, wedging the runner
/// ("Timer still pending" invariant). Writes go through the REAL repository +
/// in-memory Drift database, so persistence is verified against the database
/// directly; after each write the fresh snapshot is read from the database
/// and pushed into the feed controllers, then the tree is re-pumped.
/// Realtime and auto-sync are stubbed (plugins absent in tests).
class _TestHouseholdId extends ActiveHouseholdId {
  @override
  String? build() => 'h1';
}

class _Feeds {
  final lists = StreamController<List<ShoppingList>>.broadcast();
  final products = StreamController<List<Product>>.broadcast();
  final items = StreamController<List<ShoppingItem>>.broadcast();
}

class _Harness {
  _Harness(this.db, this.feeds, this.container);

  final AppDatabase db;
  final _Feeds feeds;
  final ProviderContainer container;

  MarketRepository get repo => container.read(marketRepositoryProvider);

  Future<void> pushSnapshots() async {
    final listRows = await db.select(db.localShoppingLists).get();
    feeds.lists.add([for (final r in listRows) repo.listFromLocal(r)]);
    final itemRows = await db.select(db.localShoppingItems).get();
    feeds.items.add([for (final r in itemRows) repo.itemFromLocal(r)]);
    feeds.products.add(const <Product>[]);
  }
}

Future<_Harness> _pump(WidgetTester tester, AppDatabase db) async {
  SharedPreferences.setMockInitialValues({});
  final feeds = _Feeds();
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      backendEnabledProvider.overrideWithValue(false),
      activeHouseholdIdProvider.overrideWith(_TestHouseholdId.new),
    ],
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: ProviderScope(
        overrides: [
          marketRealtimeProvider.overrideWith((ref) {}),
          marketAutoSyncProvider.overrideWith((ref) {}),
          shoppingListsProvider.overrideWith((ref) => feeds.lists.stream),
          productsProvider.overrideWith((ref) => feeds.products.stream),
          shoppingItemsProvider.overrideWith(
            (ref, listId) => feeds.items.stream,
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: MarketPage()),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  final h = _Harness(db, feeds, container);
  await h.pushSnapshots();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  return h;
}

Future<void> _createList(WidgetTester tester, _Harness h, String name) async {
  await tester.tap(find.text('New list'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.enterText(find.widgetWithText(TextField, 'List name'), name);
  await tester.tap(find.text('Create'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await h.pushSnapshots();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  // No db.close(): closing with the page's subscriptions under the test
  // zone is flaky; the database is in-memory and dies with the process.

  testWidgets('empty state and list creation persist to Drift', (tester) async {
    final h = await _pump(tester, db);
    expect(
      find.text('No lists yet. Create the first one and start adding items.'),
      findsOneWidget,
    );

    await _createList(tester, h, 'Weekly');

    final lists = await db.select(db.localShoppingLists).get();
    expect(lists.single.name, 'Weekly');
    expect(lists.single.householdId, 'h1');
    expect(find.text('Weekly'), findsWidgets);
  });

  testWidgets('quick add persists the item with an outbox entry', (
    tester,
  ) async {
    final h = await _pump(tester, db);
    await _createList(tester, h, 'Weekly');

    final field = find.descendant(
      of: find.byType(MarketPage),
      matching: find.byType(TextField),
    );
    await tester.enterText(field.first, 'Milk');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final items = await db.select(db.localShoppingItems).get();
    expect(items.single.name, 'Milk');
    // Local-only mode: the write queued an idempotent outbox op.
    final ops = await db.select(db.outbox).get();
    final itemOps = ops.where((o) => o.entity == 'shopping_item').toList();
    expect(itemOps.single.action, 'insert');
  });

  testWidgets('purchase toggle persists the purchased state', (tester) async {
    final h = await _pump(tester, db);
    await _createList(tester, h, 'Weekly');

    final field = find.descendant(
      of: find.byType(MarketPage),
      matching: find.byType(TextField),
    );
    await tester.enterText(field.first, 'Bread');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await h.pushSnapshots();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final row = await db.select(db.localShoppingItems).getSingle();
    expect(row.status, 'purchased');
  });
}
