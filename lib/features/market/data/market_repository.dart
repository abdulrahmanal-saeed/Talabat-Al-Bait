import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import 'market_api.dart';
import 'market_models.dart';

/// Offline-first access to Market data. Reads come from Drift streams;
/// writes are applied locally first, then pushed to the server. A network
/// failure leaves an idempotent op in the outbox (same row id) instead of
/// losing the write.
class MarketRepository {
  MarketRepository(this._db, this._api);

  final AppDatabase _db;
  final MarketApi? _api; // null when the backend is disabled (local-only)

  // --- mapping -------------------------------------------------------------

  ShoppingList _listFromLocal(LocalShoppingList r) => ShoppingList(
    id: r.id,
    householdId: r.householdId,
    name: r.name,
    isArchived: r.isArchived,
    createdBy: r.createdBy,
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
  );

  LocalShoppingListsCompanion _listToLocal(ShoppingList l) =>
      LocalShoppingListsCompanion(
        id: Value(l.id),
        householdId: Value(l.householdId),
        name: Value(l.name),
        isArchived: Value(l.isArchived),
        createdBy: Value(l.createdBy),
        createdAt: Value(l.createdAt),
        updatedAt: Value(l.updatedAt),
      );

  ShoppingItem _itemFromLocal(LocalShoppingItem r) => ShoppingItem(
    id: r.id,
    householdId: r.householdId,
    listId: r.listId,
    productId: r.productId,
    recurringRuleId: r.recurringRuleId,
    name: r.name,
    category: r.category,
    quantity: r.quantity,
    unit: r.unit,
    brand: r.brand,
    store: r.store,
    estimatedPrice: r.estimatedPrice,
    actualPrice: r.actualPrice,
    notes: r.notes,
    priority: r.priority == 'urgent'
        ? ShoppingPriority.urgent
        : ShoppingPriority.normal,
    status: r.status == 'purchased'
        ? ShoppingItemStatus.purchased
        : ShoppingItemStatus.pending,
    sortOrder: r.sortOrder,
    requestedBy: r.requestedBy,
    purchasedBy: r.purchasedBy,
    purchasedAt: r.purchasedAt,
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
  );

  LocalShoppingItemsCompanion _itemToLocal(ShoppingItem i) =>
      LocalShoppingItemsCompanion(
        id: Value(i.id),
        householdId: Value(i.householdId),
        listId: Value(i.listId),
        productId: Value(i.productId),
        recurringRuleId: Value(i.recurringRuleId),
        name: Value(i.name),
        category: Value(i.category),
        quantity: Value(i.quantity),
        unit: Value(i.unit),
        brand: Value(i.brand),
        store: Value(i.store),
        estimatedPrice: Value(i.estimatedPrice),
        actualPrice: Value(i.actualPrice),
        notes: Value(i.notes),
        priority: Value(
          i.priority == ShoppingPriority.urgent ? 'urgent' : 'normal',
        ),
        status: Value(
          i.status == ShoppingItemStatus.purchased ? 'purchased' : 'pending',
        ),
        sortOrder: Value(i.sortOrder),
        requestedBy: Value(i.requestedBy),
        purchasedBy: Value(i.purchasedBy),
        purchasedAt: Value(i.purchasedAt),
        createdAt: Value(i.createdAt),
        updatedAt: Value(i.updatedAt),
      );

  Product _productFromLocal(LocalProduct r) => Product(
    id: r.id,
    householdId: r.householdId,
    name: r.name,
    category: r.category,
    defaultUnit: r.defaultUnit,
    brand: r.brand,
    store: r.store,
    estimatedPrice: r.estimatedPrice,
    lastPrice: r.lastPrice,
    barcode: r.barcode,
    imageUrl: r.imageUrl,
    timesPurchased: r.timesPurchased,
    createdBy: r.createdBy,
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
  );

  // --- streams ---------------------------------------------------------------

  Stream<List<ShoppingList>> watchLists(String householdId) {
    final q = _db.select(_db.localShoppingLists)
      ..where(
        (t) => t.householdId.equals(householdId) & t.deleted.equals(false),
      )
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return q.watch().map((rows) => [for (final r in rows) _listFromLocal(r)]);
  }

  Stream<List<ShoppingItem>> watchItems(String listId) {
    final q = _db.select(_db.localShoppingItems)
      ..where((t) => t.listId.equals(listId) & t.deleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    return q.watch().map((rows) => [for (final r in rows) _itemFromLocal(r)]);
  }

  Stream<List<Product>> watchProducts(String householdId) {
    final q = _db.select(_db.localProducts)
      ..where(
        (t) => t.householdId.equals(householdId) & t.deleted.equals(false),
      )
      ..orderBy([(t) => OrderingTerm.asc(t.nameLower)]);
    return q.watch().map(
      (rows) => [for (final r in rows) _productFromLocal(r)],
    );
  }

  RecurringRule _ruleFromLocal(LocalRecurringRule r) => RecurringRule(
    id: r.id,
    householdId: r.householdId,
    productId: r.productId,
    name: r.name,
    quantity: r.quantity,
    unit: r.unit,
    brand: r.brand,
    store: r.store,
    estimatedCost: r.estimatedCost,
    frequency: switch (r.frequency) {
      'interval' => RecurringFrequency.interval,
      'weekly' => RecurringFrequency.weekly,
      'weekdays' => RecurringFrequency.weekdays,
      'monthly' => RecurringFrequency.monthly,
      'specific_dates' => RecurringFrequency.specificDates,
      _ => RecurringFrequency.daily,
    },
    intervalDays: r.intervalDays,
    weekdays: r.weekdaysJson == null
        ? null
        : (jsonDecode(r.weekdaysJson!) as List).cast<int>(),
    specificDates: r.specificDatesJson == null
        ? null
        : (jsonDecode(r.specificDatesJson!) as List)
              .map((d) => DateTime.parse(d as String))
              .toList(),
    nextRunAt: r.nextRunAt,
    autoAdd: r.autoAdd,
    paused: r.paused,
    active: r.active,
    createdBy: r.createdBy,
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
  );

  LocalRecurringRulesCompanion _ruleToLocal(RecurringRule r) =>
      LocalRecurringRulesCompanion(
        id: Value(r.id),
        householdId: Value(r.householdId),
        productId: Value(r.productId),
        name: Value(r.name),
        quantity: Value(r.quantity),
        unit: Value(r.unit),
        brand: Value(r.brand),
        store: Value(r.store),
        estimatedCost: Value(r.estimatedCost),
        frequency: Value(switch (r.frequency) {
          RecurringFrequency.daily => 'daily',
          RecurringFrequency.interval => 'interval',
          RecurringFrequency.weekly => 'weekly',
          RecurringFrequency.weekdays => 'weekdays',
          RecurringFrequency.monthly => 'monthly',
          RecurringFrequency.specificDates => 'specific_dates',
        }),
        intervalDays: Value(r.intervalDays),
        weekdaysJson: Value(r.weekdays == null ? null : jsonEncode(r.weekdays)),
        specificDatesJson: Value(
          r.specificDates == null
              ? null
              : jsonEncode([
                  for (final d in r.specificDates!)
                    d.toIso8601String().substring(0, 10),
                ]),
        ),
        nextRunAt: Value(r.nextRunAt),
        autoAdd: Value(r.autoAdd),
        paused: Value(r.paused),
        active: Value(r.active),
        createdBy: Value(r.createdBy),
        createdAt: Value(r.createdAt),
        updatedAt: Value(r.updatedAt),
      );

  Stream<List<RecurringRule>> watchRecurringRules(String householdId) {
    final q = _db.select(_db.localRecurringRules)
      ..where(
        (t) =>
            t.householdId.equals(householdId) &
            t.deleted.equals(false) &
            t.active.equals(true),
      )
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return q.watch().map((rows) => [for (final r in rows) _ruleFromLocal(r)]);
  }

  // --- refresh from server -----------------------------------------------------

  Future<void> refresh(String householdId) async {
    final api = _api;
    if (api == null) return;
    final lists = await api.fetchLists(householdId);
    final products = await api.fetchProducts(householdId);
    await _db.batch((b) {
      for (final l in lists) {
        b.insert(
          _db.localShoppingLists,
          _listToLocal(l),
          mode: InsertMode.insertOrReplace,
        );
      }
      for (final p in products) {
        b.insert(
          _db.localProducts,
          LocalProductsCompanion(
            id: Value(p.id),
            householdId: Value(p.householdId),
            name: Value(p.name),
            nameLower: Value(p.name.toLowerCase()),
            category: Value(p.category),
            defaultUnit: Value(p.defaultUnit),
            brand: Value(p.brand),
            store: Value(p.store),
            estimatedPrice: Value(p.estimatedPrice),
            lastPrice: Value(p.lastPrice),
            barcode: Value(p.barcode),
            imageUrl: Value(p.imageUrl),
            timesPurchased: Value(p.timesPurchased),
            createdBy: Value(p.createdBy),
            createdAt: Value(p.createdAt),
            updatedAt: Value(p.updatedAt),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
    for (final l in lists) {
      final items = await api.fetchItems(householdId, l.id);
      await _db.batch((b) {
        for (final i in items) {
          b.insert(
            _db.localShoppingItems,
            _itemToLocal(i),
            mode: InsertMode.insertOrReplace,
          );
        }
      });
    }
    final session = await api.fetchActiveSession(householdId);
    if (session != null) {
      await _db
          .into(_db.localShoppingSessions)
          .insert(_sessionToLocal(session), mode: InsertMode.insertOrReplace);
    }
    final rules = await api.fetchRecurringRules(householdId);
    await _db.batch((b) {
      for (final r in rules) {
        b.insert(
          _db.localRecurringRules,
          _ruleToLocal(r),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  // --- shopping sessions (Shopping Mode) ------------------------------------------

  ShoppingSession _sessionFromLocal(LocalShoppingSession r) => ShoppingSession(
    id: r.id,
    householdId: r.householdId,
    listId: r.listId,
    store: r.store,
    tripBudget: r.tripBudget,
    status: switch (r.status) {
      'paused' => ShoppingSessionStatus.paused,
      'completed' => ShoppingSessionStatus.completed,
      _ => ShoppingSessionStatus.active,
    },
    actualTotal: r.actualTotal,
    receiptId: r.receiptId,
    startedBy: r.startedBy,
    startedAt: r.startedAt,
    endedAt: r.endedAt,
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
  );

  LocalShoppingSessionsCompanion _sessionToLocal(ShoppingSession s) =>
      LocalShoppingSessionsCompanion(
        id: Value(s.id),
        householdId: Value(s.householdId),
        listId: Value(s.listId),
        store: Value(s.store),
        tripBudget: Value(s.tripBudget),
        status: Value(switch (s.status) {
          ShoppingSessionStatus.active => 'active',
          ShoppingSessionStatus.paused => 'paused',
          ShoppingSessionStatus.completed => 'completed',
        }),
        actualTotal: Value(s.actualTotal),
        receiptId: Value(s.receiptId),
        startedBy: Value(s.startedBy),
        startedAt: Value(s.startedAt),
        endedAt: Value(s.endedAt),
        createdAt: Value(s.createdAt),
        updatedAt: Value(s.updatedAt),
      );

  /// The household's unfinished (active or paused) session, if any.
  Stream<ShoppingSession?> watchActiveSession(String householdId) {
    final q = _db.select(_db.localShoppingSessions)
      ..where(
        (t) =>
            t.householdId.equals(householdId) &
            t.status.isIn(['active', 'paused']),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
      ..limit(1);
    return q.watchSingleOrNull().map(
      (r) => r == null ? null : _sessionFromLocal(r),
    );
  }

  Future<void> startSession(ShoppingSession session) async {
    await _db
        .into(_db.localShoppingSessions)
        .insert(_sessionToLocal(session), mode: InsertMode.insertOrReplace);
    await _pushOrQueue(
      opId: 'session-insert-${session.id}',
      entity: 'shopping_session',
      action: 'insert',
      payload: {'id': session.id},
      remote: () => _api!.startSession(session),
    );
  }

  Future<void> setSessionStatus(
    ShoppingSession session,
    ShoppingSessionStatus status,
  ) async {
    final updated = ShoppingSession(
      id: session.id,
      householdId: session.householdId,
      listId: session.listId,
      store: session.store,
      tripBudget: session.tripBudget,
      status: status,
      actualTotal: session.actualTotal,
      receiptId: session.receiptId,
      startedBy: session.startedBy,
      startedAt: session.startedAt,
      endedAt: session.endedAt,
      createdAt: session.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    await (_db.update(
      _db.localShoppingSessions,
    )..where((t) => t.id.equals(session.id))).write(_sessionToLocal(updated));
    await _pushOrQueue(
      opId:
          'session-status-${session.id}-${updated.updatedAt.microsecondsSinceEpoch}',
      entity: 'shopping_session',
      action: 'status',
      payload: {'id': session.id},
      remote: () => _api!.setSessionStatus(session.id, status),
    );
  }

  /// Finalizes a session. Server RPC only (idempotent, receipt/inventory
  /// hooks land in Phases 5-6); needs connectivity.
  Future<void> finalizeSession(String sessionId) async {
    final api = _api;
    if (api == null) {
      throw const NetworkFailure();
    }
    await api.finalizeSession(sessionId);
    await (_db.update(
      _db.localShoppingSessions,
    )..where((t) => t.id.equals(sessionId))).write(
      LocalShoppingSessionsCompanion(
        status: const Value('completed'),
        endedAt: Value(DateTime.now().toUtc()),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  // --- recurring rules -----------------------------------------------------------

  Future<void> upsertRecurringRule(RecurringRule rule) async {
    await _db
        .into(_db.localRecurringRules)
        .insert(_ruleToLocal(rule), mode: InsertMode.insertOrReplace);
    await _pushOrQueue(
      opId: 'rule-upsert-${rule.id}-${rule.updatedAt.microsecondsSinceEpoch}',
      entity: 'recurring_rule',
      action: 'upsert',
      payload: {'id': rule.id},
      remote: () => _api!.upsertRecurringRule(rule),
    );
  }

  Future<void> setRecurringPaused(RecurringRule rule, bool paused) =>
      upsertRecurringRule(
        RecurringRule(
          id: rule.id,
          householdId: rule.householdId,
          productId: rule.productId,
          name: rule.name,
          category: rule.category,
          quantity: rule.quantity,
          unit: rule.unit,
          brand: rule.brand,
          store: rule.store,
          estimatedCost: rule.estimatedCost,
          frequency: rule.frequency,
          intervalDays: rule.intervalDays,
          weekdays: rule.weekdays,
          specificDates: rule.specificDates,
          nextRunAt: rule.nextRunAt,
          autoAdd: rule.autoAdd,
          paused: paused,
          active: rule.active,
          createdBy: rule.createdBy,
          createdAt: rule.createdAt,
          updatedAt: DateTime.now().toUtc(),
        ),
      );

  /// Cancels a rule: hidden locally (active=false) and deactivated remotely.
  Future<void> cancelRecurringRule(String ruleId) async {
    await (_db.update(_db.localRecurringRules)
          ..where((t) => t.id.equals(ruleId)))
        .write(const LocalRecurringRulesCompanion(active: Value(false)));
    await _pushOrQueue(
      opId: 'rule-cancel-$ruleId',
      entity: 'recurring_rule',
      action: 'cancel',
      payload: {'id': ruleId},
      remote: () => _api!.cancelRecurringRule(ruleId),
    );
  }

  /// Skips the next occurrence. Server RPC (needs the scheduler's view of
  /// next_run_at); queued as an op when offline.
  Future<void> skipRecurringOccurrence(String ruleId) async {
    await _pushOrQueue(
      opId:
          'rule-skip-$ruleId-${DateTime.now().toUtc().microsecondsSinceEpoch}',
      entity: 'recurring_rule',
      action: 'rpc_skip',
      payload: {'id': ruleId},
      remote: () => _api!.skipRecurringOccurrence(ruleId),
    );
  }

  // --- writes --------------------------------------------------------------------

  /// Runs [remote]; on a network failure records an idempotent outbox op so
  /// the write survives offline. Other failures propagate.
  Future<void> _pushOrQueue({
    required String opId,
    required String entity,
    required String action,
    required Map<String, dynamic> payload,
    required Future<void> Function() remote,
  }) async {
    final api = _api;
    if (api == null) {
      await _enqueue(
        opId: opId,
        entity: entity,
        action: action,
        payload: payload,
      );
      return;
    }
    try {
      await remote();
    } on NetworkFailure {
      await _enqueue(
        opId: opId,
        entity: entity,
        action: action,
        payload: payload,
      );
    }
  }

  Future<void> _enqueue({
    required String opId,
    required String entity,
    required String action,
    required Map<String, dynamic> payload,
  }) => _db.enqueue(
    opId: opId,
    entity: entity,
    action: action,
    payload: jsonEncode(payload),
  );

  Future<void> createList(ShoppingList list) async {
    await _db
        .into(_db.localShoppingLists)
        .insert(_listToLocal(list), mode: InsertMode.insertOrReplace);
    await _pushOrQueue(
      opId: 'list-insert-${list.id}',
      entity: 'shopping_list',
      action: 'insert',
      payload: {'id': list.id},
      remote: () => _api!.createList(list),
    );
  }

  Future<void> addItem(ShoppingItem item) async {
    await _db
        .into(_db.localShoppingItems)
        .insert(_itemToLocal(item), mode: InsertMode.insertOrReplace);
    await _pushOrQueue(
      opId: 'item-insert-${item.id}',
      entity: 'shopping_item',
      action: 'insert',
      payload: {'id': item.id},
      remote: () => _api!.insertItem(item),
    );
  }

  Future<void> updateItem(ShoppingItem item) async {
    final updated = item.copyWith(updatedAt: DateTime.now().toUtc());
    await (_db.update(
      _db.localShoppingItems,
    )..where((t) => t.id.equals(updated.id))).write(_itemToLocal(updated));
    await _pushOrQueue(
      opId:
          'item-update-${updated.id}-${updated.updatedAt.microsecondsSinceEpoch}',
      entity: 'shopping_item',
      action: 'update',
      payload: {'id': updated.id},
      remote: () => _api!.updateItem(updated),
    );
  }

  /// Soft-delete locally (tombstone for undo), hard-delete remotely.
  Future<void> deleteItem(String itemId) async {
    await (_db.update(_db.localShoppingItems)
          ..where((t) => t.id.equals(itemId)))
        .write(const LocalShoppingItemsCompanion(deleted: Value(true)));
    await _pushOrQueue(
      opId: 'item-delete-$itemId',
      entity: 'shopping_item',
      action: 'delete',
      payload: {'id': itemId},
      remote: () => _api!.deleteItem(itemId),
    );
  }

  /// Undo of [deleteItem]: restores the local row and re-pushes the insert.
  Future<void> restoreItem(ShoppingItem item) async {
    await (_db.update(_db.localShoppingItems)
          ..where((t) => t.id.equals(item.id)))
        .write(const LocalShoppingItemsCompanion(deleted: Value(false)));
    // A pending delete for this row would resurrect it server-side; drop it.
    await (_db.delete(
      _db.outbox,
    )..where((t) => t.opId.equals('item-delete-${item.id}'))).go();
    await _pushOrQueue(
      opId: 'item-restore-${item.id}',
      entity: 'shopping_item',
      action: 'insert',
      payload: {'id': item.id},
      remote: () => _api!.insertItem(item),
    );
  }

  /// Replays pending outbox ops oldest-first. Returns the number flushed.
  Future<int> flushOutbox() async {
    final api = _api;
    if (api == null) return 0;
    final ops =
        await (_db.select(_db.outbox)
              ..where((t) => t.status.isIn(['pending', 'failed']))
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    var flushed = 0;
    for (final op in ops) {
      try {
        await _replay(api, op);
        await (_db.delete(
          _db.outbox,
        )..where((t) => t.opId.equals(op.opId))).go();
        flushed++;
      } on NetworkFailure {
        break; // still offline; keep the rest for later
      } catch (e) {
        await (_db.update(
          _db.outbox,
        )..where((t) => t.opId.equals(op.opId))).write(
          OutboxCompanion(
            status: const Value('failed'),
            attempts: Value(op.attempts + 1),
            lastError: Value(e.toString()),
          ),
        );
      }
    }
    return flushed;
  }

  Future<void> _replay(MarketApi api, OutboxData op) async {
    final payload = jsonDecode(op.payload) as Map<String, dynamic>;
    final id = payload['id'] as String;
    switch ((op.entity, op.action)) {
      case ('shopping_item', 'insert'):
        final row = await (_db.select(
          _db.localShoppingItems,
        )..where((t) => t.id.equals(id))).getSingle();
        await api.insertItem(_itemFromLocal(row));
      case ('shopping_item', 'update'):
        final row = await (_db.select(
          _db.localShoppingItems,
        )..where((t) => t.id.equals(id))).getSingle();
        await api.updateItem(_itemFromLocal(row));
      case ('shopping_item', 'delete'):
        await api.deleteItem(id);
      case ('shopping_list', 'insert'):
        final row = await (_db.select(
          _db.localShoppingLists,
        )..where((t) => t.id.equals(id))).getSingle();
        await api.createList(_listFromLocal(row));
      case ('recurring_rule', 'upsert'):
        final row = await (_db.select(
          _db.localRecurringRules,
        )..where((t) => t.id.equals(id))).getSingle();
        await api.upsertRecurringRule(_ruleFromLocal(row));
      case ('recurring_rule', 'cancel'):
        await api.cancelRecurringRule(id);
      case ('recurring_rule', 'rpc_skip'):
        await api.skipRecurringOccurrence(id);
      case ('shopping_session', 'insert'):
        final row = await (_db.select(
          _db.localShoppingSessions,
        )..where((t) => t.id.equals(id))).getSingle();
        await api.startSession(_sessionFromLocal(row));
      case ('shopping_session', 'status'):
        final row = await (_db.select(
          _db.localShoppingSessions,
        )..where((t) => t.id.equals(id))).getSingle();
        await api.setSessionStatus(id, _sessionFromLocal(row).status);
      default:
        throw StateError('unknown outbox op ${op.entity}/${op.action}');
    }
  }
}
