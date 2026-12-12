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
  static const _marketEntities = [
    'shopping_item',
    'shopping_list',
    'recurring_rule',
    'shopping_session',
  ];

  // One operation at a time per scoped repository. A refresh cannot apply
  // a snapshot between a local write and its outbox insertion/ack.
  Future<void> _tail = Future<void>.value();

  Future<T> _serialize<T>(Future<T> Function() action) {
    final next = _tail.then((_) => action());
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  // --- mapping -------------------------------------------------------------

  ShoppingList listFromLocal(LocalShoppingList r) => ShoppingList(
    id: r.id,
    householdId: r.householdId,
    name: r.name,
    isArchived: r.isArchived,
    createdBy: r.createdBy,
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
  );

  LocalProductsCompanion _productToLocal(Product p) => LocalProductsCompanion(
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

  ShoppingItem itemFromLocal(LocalShoppingItem r) => ShoppingItem(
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
    return q.watch().map((rows) => [for (final r in rows) listFromLocal(r)]);
  }

  Stream<List<ShoppingItem>> watchItems(String listId) {
    final q = _db.select(_db.localShoppingItems)
      ..where((t) => t.listId.equals(listId) & t.deleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    return q.watch().map((rows) => [for (final r in rows) itemFromLocal(r)]);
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

  /// Ids with a pending local write per outbox entity. A dirty row must not
  /// be clobbered by server state nor removed by remote-delete
  /// reconciliation until its op replays (review round 2, points 5+9).
  Future<Map<String, Set<String>>> _dirtyIds() async {
    final ops =
        await (_db.select(_db.outbox)..where(
              (t) =>
                  t.entity.isIn(_marketEntities) &
                  t.status.isIn(['pending', 'failed']),
            ))
            .get();
    final dirty = <String, Set<String>>{};
    for (final op in ops) {
      final id = (jsonDecode(op.payload) as Map<String, dynamic>)['id'];
      if (id is String) dirty.putIfAbsent(op.entity, () => <String>{}).add(id);
    }
    return dirty;
  }

  bool _isDirty(Map<String, Set<String>> dirty, String entity, String id) =>
      dirty[entity]?.contains(id) ?? false;

  /// Pulls server state and reconciles it with local Drift state.
  ///
  /// Conflict strategy (review round 2, point 9, documented in
  /// docs/PHASE3_PLAN.md): server state wins for every row WITHOUT a pending
  /// local op; a row with a pending op keeps its local version until the op
  /// replays (local wins for that row, and the server accepts the write when
  /// the op reaches it). Remote deletes propagate as local hard-deletes
  /// except for dirty rows: a pending local delete tombstone survives the
  /// refresh, and a dirty update/insert survives until replayed.
  Future<void> refresh(String householdId) =>
      _serialize(() => _refreshUnlocked(householdId));

  Future<void> _refreshUnlocked(String householdId) async {
    final api = _api;
    if (api == null) return;
    try {
      await _refreshWith(api, householdId);
    } on NetworkFailure {
      // Dropped mid-pull: keep local state; the next refresh reconciles.
    }
  }

  Future<void> _refreshWith(MarketApi api, String householdId) async {
    final dirty = await _dirtyIds();

    Future<void> reconcile<T>({
      required String entity,
      required List<String> remoteIds,
      required List<T> localRows,
      required String Function(T) idOf,
      required Future<void> Function(String id) deleteLocal,
    }) async {
      final remote = remoteIds.toSet();
      for (final row in localRows) {
        final id = idOf(row);
        if (!remote.contains(id) && !_isDirty(dirty, entity, id)) {
          await deleteLocal(id);
        }
      }
    }

    final lists = await api.fetchLists(householdId);
    await _db.transaction(() async {
      for (final l in lists) {
        if (_isDirty(dirty, 'shopping_list', l.id)) continue;
        await _db
            .into(_db.localShoppingLists)
            .insert(_listToLocal(l), mode: InsertMode.insertOrReplace);
      }
      await reconcile<LocalShoppingList>(
        entity: 'shopping_list',
        remoteIds: lists.map((l) => l.id).toList(),
        localRows: await (_db.select(
          _db.localShoppingLists,
        )..where((t) => t.householdId.equals(householdId))).get(),
        idOf: (r) => r.id,
        deleteLocal: (id) => (_db.delete(
          _db.localShoppingLists,
        )..where((t) => t.id.equals(id))).go(),
      );
    });

    final products = await api.fetchProducts(householdId);
    await _db.transaction(() async {
      for (final p in products) {
        await _db
            .into(_db.localProducts)
            .insert(_productToLocal(p), mode: InsertMode.insertOrReplace);
      }
      await reconcile<LocalProduct>(
        entity: 'product',
        remoteIds: products.map((p) => p.id).toList(),
        localRows: await (_db.select(
          _db.localProducts,
        )..where((t) => t.householdId.equals(householdId))).get(),
        idOf: (r) => r.id,
        deleteLocal: (id) =>
            (_db.delete(_db.localProducts)..where((t) => t.id.equals(id))).go(),
      );
    });

    for (final l in lists) {
      final items = await api.fetchItems(householdId, l.id);
      await _db.transaction(() async {
        for (final i in items) {
          if (_isDirty(dirty, 'shopping_item', i.id)) continue;
          await _db
              .into(_db.localShoppingItems)
              .insert(_itemToLocal(i), mode: InsertMode.insertOrReplace);
        }
        await reconcile<LocalShoppingItem>(
          entity: 'shopping_item',
          remoteIds: items.map((i) => i.id).toList(),
          localRows: await (_db.select(
            _db.localShoppingItems,
          )..where((t) => t.listId.equals(l.id))).get(),
          idOf: (r) => r.id,
          deleteLocal: (id) => (_db.delete(
            _db.localShoppingItems,
          )..where((t) => t.id.equals(id))).go(),
        );
      });
    }

    final session = await api.fetchActiveSession(householdId);
    await _db.transaction(() async {
      if (session != null && !_isDirty(dirty, 'shopping_session', session.id)) {
        await _db
            .into(_db.localShoppingSessions)
            .insert(_sessionToLocal(session), mode: InsertMode.insertOrReplace);
      }
      // No active session remotely: any unfinished local session that is not
      // dirty was closed elsewhere (another device finalized it).
      if (session == null) {
        final localOpen =
            await (_db.select(_db.localShoppingSessions)..where(
                  (t) =>
                      t.householdId.equals(householdId) &
                      t.status.isIn(['active', 'paused']),
                ))
                .get();
        for (final row in localOpen) {
          if (_isDirty(dirty, 'shopping_session', row.id)) continue;
          await (_db.delete(
            _db.localShoppingSessions,
          )..where((t) => t.id.equals(row.id))).go();
        }
      }
    });

    final rules = await api.fetchRecurringRules(householdId);
    await _db.transaction(() async {
      for (final r in rules) {
        if (_isDirty(dirty, 'recurring_rule', r.id)) continue;
        await _db
            .into(_db.localRecurringRules)
            .insert(_ruleToLocal(r), mode: InsertMode.insertOrReplace);
      }
      await reconcile<LocalRecurringRule>(
        entity: 'recurring_rule',
        remoteIds: rules.map((r) => r.id).toList(),
        localRows: await (_db.select(
          _db.localRecurringRules,
        )..where((t) => t.householdId.equals(householdId))).get(),
        idOf: (r) => r.id,
        deleteLocal: (id) => (_db.delete(
          _db.localRecurringRules,
        )..where((t) => t.id.equals(id))).go(),
      );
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
    await _atomicWriteAndPush(
      opId: 'session-insert-${session.id}',
      entity: 'shopping_session',
      action: 'insert',
      payload: {'id': session.id},
      localWrite: () => _db
          .into(_db.localShoppingSessions)
          .insert(_sessionToLocal(session), mode: InsertMode.insertOrReplace),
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
    await _atomicWriteAndPush(
      opId:
          'session-status-${session.id}-${updated.updatedAt.microsecondsSinceEpoch}',
      entity: 'shopping_session',
      action: 'status',
      payload: {'id': session.id, 'status': status.name},
      localWrite: () => (_db.update(
        _db.localShoppingSessions,
      )..where((t) => t.id.equals(session.id))).write(_sessionToLocal(updated)),
      remote: () => _api!.setSessionStatus(session.id, status),
    );
  }

  /// Finalizes a session. Works offline (review round 2, point 10): the
  /// local session closes optimistically and a 'finalize' op queues; the
  /// server RPC is idempotent (a completed session cannot reopen and a
  /// repeated finalize is a no-op), so replay after a lost ack is safe.
  Future<void> finalizeSession(String sessionId) async {
    final now = DateTime.now().toUtc();
    await _atomicWriteAndPush(
      opId: 'session-finalize-$sessionId',
      entity: 'shopping_session',
      action: 'finalize',
      payload: {'id': sessionId},
      localWrite: () =>
          (_db.update(
            _db.localShoppingSessions,
          )..where((t) => t.id.equals(sessionId))).write(
            LocalShoppingSessionsCompanion(
              status: const Value('completed'),
              endedAt: Value(now),
              updatedAt: Value(now),
            ),
          ),
      remote: () => _api!.finalizeSession(sessionId),
    );
  }

  // --- recurring rules -----------------------------------------------------------

  Future<void> upsertRecurringRule(RecurringRule rule) async {
    await _atomicWriteAndPush(
      opId: 'rule-upsert-${rule.id}-${rule.updatedAt.microsecondsSinceEpoch}',
      entity: 'recurring_rule',
      action: 'upsert',
      payload: {'id': rule.id},
      localWrite: () => _db
          .into(_db.localRecurringRules)
          .insert(_ruleToLocal(rule), mode: InsertMode.insertOrReplace),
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
    await _atomicWriteAndPush(
      opId: 'rule-cancel-$ruleId',
      entity: 'recurring_rule',
      action: 'cancel',
      payload: {'id': ruleId},
      localWrite: () =>
          (_db.update(_db.localRecurringRules)
                ..where((t) => t.id.equals(ruleId)))
              .write(const LocalRecurringRulesCompanion(active: Value(false))),
      remote: () => _api!.cancelRecurringRule(ruleId),
    );
  }

  /// Skips the next occurrence. Server RPC (needs the scheduler's view of
  /// next_run_at); queued as an op when offline.
  Future<void> skipRecurringOccurrence(RecurringRule rule) async {
    final scheduledFor = rule.nextRunAt?.toUtc();
    if (scheduledFor == null) return;
    final occurrence = scheduledFor.toIso8601String();
    await _atomicWriteAndPush(
      opId: 'rule-skip-${rule.id}-$occurrence',
      entity: 'recurring_rule',
      action: 'rpc_skip',
      payload: {'id': rule.id, 'scheduled_for': occurrence},
      localWrite: () async {},
      remote: () => _api!.skipRecurringOccurrence(rule.id, scheduledFor),
    );
  }

  // --- writes --------------------------------------------------------------------

  /// Review round 2, point 4: the local row write and its outbox entry are
  /// ONE Drift transaction - they land together or not at all, so an
  /// interrupted write can never leave a local change with no queued op.
  /// The remote call runs after the transaction commits (never inside it);
  /// on success the queued op is dequeued, on a network failure it stays
  /// for flushOutbox. A crash between the remote call and the dequeue
  /// replays the op, so every replay must be idempotent (API upserts).
  Future<void> _atomicWriteAndPush({
    required String opId,
    required String entity,
    required String action,
    required Map<String, dynamic> payload,
    required Future<void> Function() localWrite,
    required Future<void> Function() remote,
  }) => _serialize(() async {
    await _db.transaction(() async {
      await localWrite();
      await _enqueue(
        opId: opId,
        entity: entity,
        action: action,
        payload: payload,
      );
    });
    final api = _api;
    if (api == null) return;
    final queued = await _pendingInOrder();
    if (queued.length != 1 || queued.single.opId != opId) {
      await _flushOutboxUnlocked();
      return;
    }
    try {
      await remote();
      await _dequeue(opId);
    } on NetworkFailure {
      // The queued op survives; flushOutbox replays it later.
    }
  });

  Future<void> _dequeue(String opId) =>
      (_db.delete(_db.outbox)..where((t) => t.opId.equals(opId))).go();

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
    await _atomicWriteAndPush(
      opId: 'list-insert-${list.id}',
      entity: 'shopping_list',
      action: 'insert',
      payload: {'id': list.id},
      localWrite: () => _db
          .into(_db.localShoppingLists)
          .insert(_listToLocal(list), mode: InsertMode.insertOrReplace),
      remote: () => _api!.createList(list),
    );
  }

  Future<void> archiveList(String id, bool archived) async {
    await _atomicWriteAndPush(
      opId: 'list-archive-$id-${DateTime.now().microsecondsSinceEpoch}',
      entity: 'shopping_list',
      action: 'archive',
      payload: {'id': id, 'archived': archived},
      localWrite: () =>
          (_db.update(_db.localShoppingLists)..where((t) => t.id.equals(id)))
              .write(LocalShoppingListsCompanion(isArchived: Value(archived))),
      remote: () => _api!.setListArchived(id, archived),
    );
  }

  /// Copy a list and its new pending items in one local transaction.
  /// The list's insert precedes every child insert in the durable outbox.
  Future<void> reuseList(ShoppingList list, List<ShoppingItem> items) =>
      _serialize(() async {
        await _db.transaction(() async {
          await _db.into(_db.localShoppingLists).insert(_listToLocal(list));
          await _enqueue(
            opId: 'list-insert-${list.id}',
            entity: 'shopping_list',
            action: 'insert',
            payload: {'id': list.id},
          );
          for (final item in items) {
            await _db.into(_db.localShoppingItems).insert(_itemToLocal(item));
            await _enqueue(
              opId: 'item-insert-${item.id}',
              entity: 'shopping_item',
              action: 'insert',
              payload: {'id': item.id},
            );
          }
        });
        await _flushOutboxUnlocked();
      });

  Future<void> addItem(ShoppingItem item) async {
    await _atomicWriteAndPush(
      opId: 'item-insert-${item.id}',
      entity: 'shopping_item',
      action: 'insert',
      payload: {'id': item.id},
      localWrite: () => _db
          .into(_db.localShoppingItems)
          .insert(_itemToLocal(item), mode: InsertMode.insertOrReplace),
      remote: () => _api!.insertItem(item),
    );
  }

  Map<String, dynamic> _editableItemFields(ShoppingItem i) => {
    'name': i.name,
    'category': i.category,
    'quantity': i.quantity,
    'unit': i.unit,
    'brand': i.brand,
    'store': i.store,
    'estimated_price': i.estimatedPrice,
    'actual_price': i.actualPrice,
    'notes': i.notes,
    'priority': i.priority.name,
    'status': i.status.name,
    'sort_order': i.sortOrder,
    'purchased_by': i.purchasedBy,
    'purchased_at': i.purchasedAt?.toUtc().toIso8601String(),
  };

  Future<void> updateItem(ShoppingItem item) async {
    final updated = item.copyWith(updatedAt: DateTime.now().toUtc());
    final opId =
        'item-update-${updated.id}-${updated.updatedAt.microsecondsSinceEpoch}';
    final patch = <String, dynamic>{};
    await _atomicWriteAndPush(
      opId: opId,
      entity: 'shopping_item',
      action: 'update',
      payload: {'id': updated.id, 'patch': patch},
      localWrite: () async {
        final before = await (_db.select(
          _db.localShoppingItems,
        )..where((t) => t.id.equals(updated.id))).getSingle();
        final previous = _editableItemFields(itemFromLocal(before));
        final next = _editableItemFields(updated);
        for (final entry in next.entries) {
          if (previous[entry.key] != entry.value) {
            patch[entry.key] = entry.value;
          }
        }
        await (_db.update(
          _db.localShoppingItems,
        )..where((t) => t.id.equals(updated.id))).write(_itemToLocal(updated));
      },
      remote: () => _api!.updateItem(updated, operationId: opId, patch: patch),
    );
  }

  /// Soft-delete locally (tombstone for undo), hard-delete remotely.
  Future<void> deleteItem(String itemId) async {
    await _atomicWriteAndPush(
      opId: 'item-delete-$itemId',
      entity: 'shopping_item',
      action: 'delete',
      payload: {'id': itemId},
      localWrite: () =>
          (_db.update(_db.localShoppingItems)
                ..where((t) => t.id.equals(itemId)))
              .write(const LocalShoppingItemsCompanion(deleted: Value(true))),
      remote: () => _api!.deleteItem(itemId),
    );
  }

  /// Undo of [deleteItem]: restores the local row and re-pushes the insert.
  Future<void> restoreItem(ShoppingItem item) async {
    await _atomicWriteAndPush(
      opId: 'item-restore-${item.id}',
      entity: 'shopping_item',
      action: 'insert',
      payload: {'id': item.id},
      localWrite: () async {
        await (_db.update(_db.localShoppingItems)
              ..where((t) => t.id.equals(item.id)))
            .write(const LocalShoppingItemsCompanion(deleted: Value(false)));
        // A pending delete for this row would resurrect it server-side
        // after the restore; drop it inside the same transaction.
        await _dequeue('item-delete-${item.id}');
      },
      remote: () => _api!.insertItem(item),
    );
  }

  /// Current number of queued outbox ops (pending or failed).
  Future<int> pendingOpsCount() async => (await _pendingInOrder()).length;

  /// Replays pending outbox ops oldest-first. Returns the number flushed.
  Future<int> flushOutbox() => _serialize(_flushOutboxUnlocked);

  /// Finance checkout must not overtake local Market changes, including the
  /// session insert. It calls this again before every settlement replay.
  Future<bool> prepareCheckout() => _serialize(() async {
    if (_api == null) return false;
    await _flushOutboxUnlocked();
    return (await _pendingInOrder()).isEmpty;
  });

  Future<List<OutboxData>> _pendingInOrder() =>
      (_db.select(_db.outbox)
            ..where(
              (t) =>
                  t.entity.isIn(_marketEntities) &
                  t.status.isIn(['pending', 'failed']),
            )
            ..orderBy([
              (_) => OrderingTerm.asc(const CustomExpression<int>('rowid')),
            ]))
          .get();

  Future<int> _flushOutboxUnlocked() async {
    final api = _api;
    if (api == null) return 0;
    final ops = await _pendingInOrder();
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
        break; // do not overtake a failed dependency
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
        await api.insertItem(itemFromLocal(row));
      case ('shopping_item', 'update'):
        final row = await (_db.select(
          _db.localShoppingItems,
        )..where((t) => t.id.equals(id))).getSingle();
        final patch = payload['patch'] as Map<String, dynamic>?;
        if (patch == null) {
          throw StateError('item edit missing its original patch');
        }
        await api.updateItem(
          itemFromLocal(row),
          operationId: op.opId,
          patch: patch,
        );
      case ('shopping_item', 'delete'):
        await api.deleteItem(id);
      case ('shopping_list', 'insert'):
        final row = await (_db.select(
          _db.localShoppingLists,
        )..where((t) => t.id.equals(id))).getSingle();
        await api.createList(listFromLocal(row));
      case ('shopping_list', 'archive'):
        await api.setListArchived(id, payload['archived'] as bool);
      case ('recurring_rule', 'upsert'):
        final row = await (_db.select(
          _db.localRecurringRules,
        )..where((t) => t.id.equals(id))).getSingle();
        await api.upsertRecurringRule(_ruleFromLocal(row));
      case ('recurring_rule', 'cancel'):
        await api.cancelRecurringRule(id);
      case ('recurring_rule', 'rpc_skip'):
        final occurrence = payload['scheduled_for'] as String?;
        if (occurrence == null) {
          throw StateError('skip operation missing scheduled occurrence');
        }
        await api.skipRecurringOccurrence(id, DateTime.parse(occurrence));
      case ('shopping_session', 'insert'):
        final row = await (_db.select(
          _db.localShoppingSessions,
        )..where((t) => t.id.equals(id))).getSingle();
        await api.startSession(_sessionFromLocal(row));
      case ('shopping_session', 'finalize'):
        await api.finalizeSession(id);
      case ('shopping_session', 'status'):
        final status = payload['status'] as String?;
        if (status == null) {
          throw StateError('session status operation missing status');
        }
        await api.setSessionStatus(
          id,
          ShoppingSessionStatus.values.byName(status),
        );
      default:
        throw StateError('unknown outbox op ${op.entity}/${op.action}');
    }
  }
}
