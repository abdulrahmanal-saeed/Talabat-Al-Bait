import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/errors/app_failure.dart';
import 'package:talabatalbeit/features/market/data/market_api.dart';
import 'package:talabatalbeit/features/market/data/market_models.dart';
import 'package:talabatalbeit/features/market/data/market_repository.dart';

/// Fake API whose failures and calls are scripted by the test.
class FakeMarketApi implements MarketApi {
  bool offline = false;
  final inserted = <ShoppingItem>[];
  final updated = <ShoppingItem>[];
  final deleted = <String>[];
  final createdLists = <ShoppingList>[];

  void _guard() {
    if (offline) throw const NetworkFailure();
  }

  @override
  Future<void> insertItem(ShoppingItem item) async {
    _guard();
    inserted.add(item);
  }

  @override
  Future<void> updateItem(
    ShoppingItem item, {
    String? operationId,
    Map<String, dynamic>? patch,
  }) async {
    _guard();
    updated.add(item);
  }

  @override
  Future<void> deleteItem(String itemId) async {
    _guard();
    deleted.add(itemId);
  }

  @override
  Future<String> createList(ShoppingList list) async {
    _guard();
    createdLists.add(list);
    return list.id;
  }

  @override
  Future<List<ShoppingItem>> fetchItems(String householdId, String listId) =>
      Future.value(const []);

  @override
  Future<List<ShoppingList>> fetchLists(String householdId) =>
      Future.value(const []);

  @override
  Future<List<Product>> fetchProducts(String householdId) =>
      Future.value(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

ShoppingItem makeItem(String id, {String name = 'Bread'}) => ShoppingItem(
  id: id,
  householdId: 'h1',
  listId: 'l1',
  name: name,
  requestedBy: 'u1',
  createdAt: DateTime.utc(2026, 12, 1),
  updatedAt: DateTime.utc(2026, 12, 1),
);

void main() {
  late AppDatabase db;
  late FakeMarketApi api;
  late MarketRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    api = FakeMarketApi();
    repo = MarketRepository(db, api);
  });
  tearDown(() => db.close());

  test('online add writes local row and pushes to server', () async {
    await repo.addItem(makeItem('i1'));
    expect(api.inserted.map((i) => i.id), ['i1']);
    final items = await repo.watchItems('l1').first;
    expect(items.single.name, 'Bread');
    expect(await db.watchPendingCount().first, 0);
  });

  test(
    'offline add keeps the row locally and queues an idempotent op',
    () async {
      api.offline = true;
      await repo.addItem(makeItem('i2'));
      expect(api.inserted, isEmpty);
      final items = await repo.watchItems('l1').first;
      expect(items.single.id, 'i2');
      expect(await db.watchPendingCount().first, 1);

      // Coming back online replays the op with the same row id.
      api.offline = false;
      expect(await repo.flushOutbox(), 1);
      expect(api.inserted.single.id, 'i2');
      expect(await db.watchPendingCount().first, 0);
    },
  );

  test('delete hides the item; restore resurrects it and cancels the pending '
      'delete', () async {
    api.offline = true;
    await repo.addItem(makeItem('i3'));
    await repo.deleteItem('i3');
    expect(await repo.watchItems('l1').first, isEmpty);

    await repo.restoreItem(makeItem('i3'));
    expect((await repo.watchItems('l1').first).single.id, 'i3');

    api.offline = false;
    await repo.flushOutbox();
    // The delete op must never reach the server.
    expect(api.deleted, isEmpty);
    expect(api.inserted.map((i) => i.id), contains('i3'));
  });

  test('purchased status round-trips through update', () async {
    await repo.addItem(makeItem('i4'));
    final bought = makeItem('i4').copyWith(
      status: ShoppingItemStatus.purchased,
      actualPrice: 12.5,
      purchasedBy: 'u1',
      purchasedAt: DateTime.utc(2026, 12, 2),
    );
    await repo.updateItem(bought);
    expect(api.updated.single.status, ShoppingItemStatus.purchased);
    final local = (await repo.watchItems('l1').first).single;
    expect(local.status, ShoppingItemStatus.purchased);
    expect(local.actualPrice, 12.5);
  });
}
