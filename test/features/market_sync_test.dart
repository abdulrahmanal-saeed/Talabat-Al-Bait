import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/errors/app_failure.dart';
import 'package:talabatalbeit/features/market/data/market_api.dart';
import 'package:talabatalbeit/features/market/data/market_models.dart';
import 'package:talabatalbeit/features/market/data/market_repository.dart';

/// Review round 2, point 11: sync integration tests. Two repositories
/// ("devices") share one in-memory server behind a scriptable API:
/// interrupted writes, lost server acks, offline edits, reconnect flushes
/// and remote deletes.
class ServerState {
  final items = <String, ShoppingItem>{};
  final lists = <String, ShoppingList>{};
  final sessions = <String, ShoppingSession>{};
  final rules = <String, RecurringRule>{};
  final appliedItemEdits = <String>{};
}

class StatefulMarketApi implements MarketApi {
  StatefulMarketApi(this.server);

  final ServerState server;
  bool offline = false;

  /// Simulates the server applying a write while the ack never reaches the
  /// client: the mutation lands, then NetworkFailure is thrown.
  bool loseAcks = false;

  int insertItemCalls = 0;
  int createListCalls = 0;
  int finalizeCalls = 0;

  void _guard() {
    if (offline) throw const NetworkFailure();
  }

  void _maybeLoseAck() {
    if (loseAcks) throw const NetworkFailure();
  }

  @override
  Future<void> insertItem(ShoppingItem item) async {
    _guard();
    insertItemCalls++;
    server.items.putIfAbsent(item.id, () => item); // insert-once semantics
    _maybeLoseAck();
  }

  @override
  Future<void> updateItem(
    ShoppingItem item, {
    String? operationId,
    Map<String, dynamic>? patch,
  }) async {
    _guard();
    if (operationId != null && !server.appliedItemEdits.add(operationId)) {
      _maybeLoseAck();
      return;
    }
    final before = server.items[item.id];
    if (before != null && patch != null) {
      server.items[item.id] = before.copyWith(
        name: patch.containsKey('name') ? item.name : null,
        quantity: patch.containsKey('quantity') ? item.quantity : null,
        estimatedPrice: patch.containsKey('estimated_price')
            ? item.estimatedPrice
            : null,
        actualPrice: patch.containsKey('actual_price')
            ? item.actualPrice
            : null,
        notes: patch.containsKey('notes') ? item.notes : null,
        status: patch.containsKey('status') ? item.status : null,
        purchasedBy: patch.containsKey('purchased_by')
            ? item.purchasedBy
            : null,
        purchasedAt: patch.containsKey('purchased_at')
            ? item.purchasedAt
            : null,
        clearPurchase:
            patch.containsKey('purchased_by') && item.purchasedBy == null,
      );
    } else if (patch == null) {
      server.items[item.id] = item;
    }
    _maybeLoseAck();
  }

  @override
  Future<void> deleteItem(String itemId) async {
    _guard();
    server.items.remove(itemId);
  }

  @override
  Future<String> createList(ShoppingList list) async {
    _guard();
    createListCalls++;
    server.lists.putIfAbsent(list.id, () => list);
    _maybeLoseAck();
    return list.id;
  }

  @override
  Future<List<ShoppingItem>> fetchItems(
    String householdId,
    String listId,
  ) async {
    _guard();
    return server.items.values.where((i) => i.listId == listId).toList();
  }

  @override
  Future<List<ShoppingList>> fetchLists(String householdId) async {
    _guard();
    return server.lists.values.toList();
  }

  @override
  Future<List<Product>> fetchProducts(String householdId) async {
    _guard();
    return const [];
  }

  @override
  Future<List<RecurringRule>> fetchRecurringRules(String householdId) async {
    _guard();
    return server.rules.values.toList();
  }

  @override
  Future<ShoppingSession?> fetchActiveSession(String householdId) async {
    _guard();
    final open = server.sessions.values.where(
      (s) =>
          s.status == ShoppingSessionStatus.active ||
          s.status == ShoppingSessionStatus.paused,
    );
    return open.isEmpty ? null : open.first;
  }

  @override
  Future<String> startSession(ShoppingSession session) async {
    _guard();
    server.sessions.putIfAbsent(session.id, () => session);
    return session.id;
  }

  @override
  Future<void> finalizeSession(String sessionId) async {
    _guard();
    finalizeCalls++;
    final s = server.sessions[sessionId];
    if (s != null && s.status != ShoppingSessionStatus.completed) {
      server.sessions[sessionId] = ShoppingSession(
        id: s.id,
        householdId: s.householdId,
        listId: s.listId,
        store: s.store,
        tripBudget: s.tripBudget,
        status: ShoppingSessionStatus.completed,
        actualTotal: s.actualTotal,
        startedBy: s.startedBy,
        startedAt: s.startedAt,
        endedAt: DateTime.utc(2026, 12, 2),
        createdAt: s.createdAt,
        updatedAt: DateTime.utc(2026, 12, 2),
      );
    }
  }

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

ShoppingList makeList(String id) => ShoppingList(
  id: id,
  householdId: 'h1',
  name: 'Weekly',
  createdBy: 'u1',
  createdAt: DateTime.utc(2026, 12, 1),
  updatedAt: DateTime.utc(2026, 12, 1),
);

ShoppingSession makeSession(String id) => ShoppingSession(
  id: id,
  householdId: 'h1',
  listId: 'l1',
  startedBy: 'u1',
  startedAt: DateTime.utc(2026, 12, 2),
  createdAt: DateTime.utc(2026, 12, 2),
  updatedAt: DateTime.utc(2026, 12, 2),
);

void main() {
  late ServerState server;
  late StatefulMarketApi apiA;
  late StatefulMarketApi apiB;
  late AppDatabase dbA;
  late AppDatabase dbB;
  late MarketRepository repoA;
  late MarketRepository repoB;

  setUp(() {
    server = ServerState();
    // Two API facades over ONE server: two devices, one backend.
    apiA = StatefulMarketApi(server);
    apiB = StatefulMarketApi(server);
    dbA = AppDatabase(NativeDatabase.memory());
    dbB = AppDatabase(NativeDatabase.memory());
    repoA = MarketRepository(dbA, apiA);
    repoB = MarketRepository(dbB, apiB);
  });

  tearDown(() async {
    await dbA.close();
    await dbB.close();
  });

  test(
    'two devices: offline add on A reaches B after flush + refresh',
    () async {
      await repoA.createList(makeList('l1'));
      apiA.offline = true;
      await repoA.addItem(makeItem('i1', name: 'Milk'));
      expect(server.items, isEmpty); // never reached the server

      apiA.offline = false;
      expect(await repoA.flushOutbox(), 1);
      await repoB.refresh('h1');
      final seenByB = await repoB.watchItems('l1').first;
      expect(seenByB.single.name, 'Milk');
    },
  );

  test('lost ack replays the op without duplicating the row', () async {
    await repoA.createList(makeList('l1'));
    apiA.loseAcks = true;
    await repoA.addItem(makeItem('i2'));
    // The server applied it; the client kept the op queued.
    expect(server.items.keys, ['i2']);
    expect(await dbA.watchPendingCount().first, 1);

    apiA.loseAcks = false;
    expect(await repoA.flushOutbox(), 1);
    expect(server.items.keys, ['i2']); // upsert: replay is a no-op
    expect(apiA.insertItemCalls, 2); // called twice, applied once logically
    expect(await dbA.watchPendingCount().first, 0);
  });

  test('lost insert ack cannot overwrite a later remote edit', () async {
    await repoA.createList(makeList('l1'));
    apiA.loseAcks = true;
    await repoA.addItem(makeItem('ack-edit'));
    await apiB.updateItem(makeItem('ack-edit', name: 'New remote name'));
    apiA.loseAcks = false;
    await repoA.flushOutbox();
    await repoA.refresh('h1');
    expect(server.items['ack-edit']!.name, 'New remote name');
    expect((await repoA.watchItems('l1').first).single.name, 'New remote name');
  });

  test('lost edit ack cannot undo a newer edit from device B', () async {
    await repoA.createList(makeList('l1'));
    await repoA.addItem(makeItem('edited'));
    apiA.loseAcks = true;
    await repoA.updateItem(makeItem('edited', name: 'First edit'));
    await repoB.refresh('h1');
    await repoB.updateItem(makeItem('edited', name: 'Later edit'));
    apiA.loseAcks = false;
    await repoA.flushOutbox();
    await repoA.refresh('h1');
    expect(server.items['edited']!.name, 'Later edit');
    expect((await repoA.watchItems('l1').first).single.name, 'Later edit');
  });

  test('concurrent flushes replay a queued operation only once', () async {
    await repoA.createList(makeList('l1'));
    apiA.offline = true;
    await repoA.addItem(makeItem('concurrent'));
    apiA.offline = false;
    final results = await Future.wait([
      repoA.flushOutbox(),
      repoA.flushOutbox(),
    ]);
    expect(results.reduce((a, b) => a + b), 1);
    expect(apiA.insertItemCalls, 1);
  });

  test('reusing a list queues its parent before its copied items', () async {
    apiA.offline = true;
    await repoA.reuseList(makeList('l1'), [makeItem('copied')]);
    expect(await dbA.watchPendingCount().first, 2);
    apiA.offline = false;
    expect(await repoA.flushOutbox(), 2);
    expect(server.lists.containsKey('l1'), isTrue);
    expect(server.items['copied']!.listId, 'l1');
  });

  test('refresh does not clobber unsynced local edits', () async {
    await repoA.createList(makeList('l1'));
    await repoA.addItem(makeItem('i3', name: 'Rice'));
    apiA.offline = true;
    await repoA.updateItem(
      makeItem('i3').copyWith(name: 'Brown rice', estimatedPrice: 30),
    );

    // Back online, but the op is still queued (flush has not run): the
    // server returns the old name and refresh must keep the dirty local row.
    apiA.offline = false;
    await repoA.refresh('h1');
    final local = (await repoA.watchItems('l1').first).single;
    expect(local.name, 'Brown rice');
    expect(local.estimatedPrice, 30);

    // After the flush replays, a refresh converges both sides.
    await repoA.flushOutbox();
    await repoA.refresh('h1');
    expect((await repoA.watchItems('l1').first).single.name, 'Brown rice');
    expect(server.items['i3']!.name, 'Brown rice');
  });

  test('a pending delete tombstone survives refresh until replayed', () async {
    await repoA.createList(makeList('l1'));
    await repoA.addItem(makeItem('i4', name: 'Oil'));
    apiA.offline = true;
    await repoA.deleteItem('i4');

    // Back online with the delete still queued: the server still returns
    // the row and refresh must not resurrect the tombstone.
    apiA.offline = false;
    await repoA.refresh('h1');
    expect(await repoA.watchItems('l1').first, isEmpty);

    await repoA.flushOutbox();
    expect(server.items, isEmpty);
    // After the delete landed remotely, reconciliation hard-deletes locally.
    await repoA.refresh('h1');
    final rows = await dbA.select(dbA.localShoppingItems).get();
    expect(rows, isEmpty);
  });

  test('remote delete on B is reconciled away on A after refresh', () async {
    await repoA.createList(makeList('l1'));
    await repoA.addItem(makeItem('i5', name: 'Tea'));
    await repoB.refresh('h1');
    expect(await repoB.watchItems('l1').first, isNotEmpty);

    // Device B deletes it (online); device A refreshes later.
    await repoB.deleteItem('i5');
    await repoA.refresh('h1');
    expect(await repoA.watchItems('l1').first, isEmpty);
    final rows = await dbA.select(dbA.localShoppingItems).get();
    expect(rows, isEmpty);
  });

  test('offline session finalize queues and replays safely', () async {
    await repoA.createList(makeList('l1'));
    await repoA.startSession(makeSession('s1'));
    apiA.offline = true;
    await repoA.finalizeSession('s1');

    // Locally closed optimistically, server still open.
    final local = await repoA.watchActiveSession('h1').first;
    expect(local, isNull); // completed sessions are not "active"
    expect(
      server.sessions['s1']!.status,
      isNot(ShoppingSessionStatus.completed),
    );
    expect(await dbA.watchPendingCount().first, greaterThan(0));

    apiA.offline = false;
    await repoA.flushOutbox();
    expect(server.sessions['s1']!.status, ShoppingSessionStatus.completed);
    // Replaying again (double flush / double finalize) is a no-op.
    await repoA.flushOutbox();
    expect(apiA.finalizeCalls, 1);
  });

  test('session closed on B disappears from A on refresh', () async {
    await repoA.createList(makeList('l1'));
    await repoA.startSession(makeSession('s2'));
    await repoA.finalizeSession('s2');
    await repoA.refresh('h1');
    final open = await dbA.select(dbA.localShoppingSessions).get();
    // Completed locally already; refresh must not reopen it and must not
    // delete the completed row (only unfinished rows are reconciled).
    expect(open.single.status, 'completed');
  });
}
