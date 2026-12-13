import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ids.dart';
import '../domain/inventory_records.dart';
import 'inventory_api.dart';

class InventoryRepository {
  InventoryRepository(this._db, this._api, this.household, this.actor);

  final AppDatabase _db;
  final InventoryApi _api;
  final String household;
  final String actor;
  bool _disposed = false;
  Future<bool>? _working;

  void dispose() => _disposed = true;

  static const _outboxWhere = '''entity = 'inventory'
    and status in ('pending', 'needs_attention')
    and json_extract(payload, '\$.household') = ?
    and json_extract(payload, '\$.actor') = ?''';

  Stream<InventorySnapshot> watch() => _db
      .customSelect(
        '''
    select entity, record_id, details, '' as action, null as rejection
    from local_inventory_records where household_id = ?
    union all
    select entity, op_id, payload, action, last_error from outbox where $_outboxWhere
    union all
    select 'synced', '', '{}', '', null from sync_cursors where entity = ?
    ''',
        variables: [
          Variable.withString(household),
          Variable.withString(household),
          Variable.withString(actor),
          Variable.withString('inventory:$household'),
        ],
        readsFrom: {_db.localInventoryRecords, _db.outbox, _db.syncCursors},
      )
      .watch()
      .map((rows) {
        final items = <InventoryItem>[];
        final batches = <InventoryBatch>[];
        final pending = <InventoryPending>[];
        for (final row in rows) {
          final data = jsonDecode(row.read<String>('details')) as InventoryJson;
          switch (row.read<String>('entity')) {
            case 'item':
              items.add(InventoryItem.fromJson(data));
            case 'batch':
              batches.add(InventoryBatch.fromJson(data));
            case 'inventory':
              pending.add(
                InventoryPending(
                  row.read<String>('record_id'),
                  row.read<String>('action'),
                  data['parameters'] as InventoryJson,
                  row.readNullable<String>('rejection'),
                ),
              );
          }
        }
        items.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        batches.sort(
          (a, b) =>
              (a.expiry ?? '9999-12-31').compareTo(b.expiry ?? '9999-12-31'),
        );
        return InventorySnapshot(
          items,
          batches,
          pending,
          initialSyncComplete: rows.any(
            (r) => r.read<String>('entity') == 'synced',
          ),
        );
      });

  Future<void> addItem(
    String name,
    String unit, {
    int? lowStockThreshold,
    String? storagePlace,
    String? customPlace,
    String? stockNote,
  }) => _enqueue('upsert_inventory_item', {
    'p_item': {
      'id': newId(),
      'name': name.trim(),
      'unit': unit,
      'storage_place': ?storagePlace,
      'custom_place': ?customPlace,
      'stock_note': ?stockNote,
      'low_stock_threshold': lowStockThreshold == null
          ? null
          : formatThousandths(lowStockThreshold),
    },
  });

  Future<void> editItem(
    InventoryItem item,
    String name,
    int? lowStockThreshold, {
    (String?, String?)? location,
    String? stockNote,
  }) => _enqueue('upsert_inventory_item', {
    'p_item': {
      'id': item.id,
      'name': name.trim(),
      'unit': item.unit,
      if (location != null && location != item.location) ...{
        'storage_place': location.$1,
        'custom_place': location.$2,
      },
      if (stockNote != null && stockNote != (item.stockNote ?? ''))
        'stock_note': stockNote,
      'low_stock_threshold': lowStockThreshold == null
          ? null
          : formatThousandths(lowStockThreshold),
    },
  });

  Future<List<InventoryMovement>?> movements(String item) async {
    if (_disposed) return null;
    try {
      final rows = await _api.movements(household, item);
      return _disposed ? null : rows;
    } catch (_) {
      return null;
    }
  }

  Future<void> addBatch(String itemId, int quantity, String? expiry) =>
      _enqueue('add_inventory_batch', {
        'p_batch': {
          'id': newId(),
          'item_id': itemId,
          'quantity': formatThousandths(quantity),
          'expires_on': expiry,
        },
      });

  Future<void> importReceiptLine(
    String receipt,
    int line,
    InventoryItem item,
    int quantity,
    String? expiry,
  ) => _enqueue('import_receipt_line_stock', {
    'p_receipt': receipt,
    'p_line': line,
    'p_item': item.id,
    'p_unit': item.unit,
    'p_quantity': formatThousandths(quantity),
    'p_expires_on': expiry,
  });

  Future<void> consume(InventoryBatch batch, int quantity) =>
      _enqueue('consume_inventory', {
        'p_item': batch.item,
        'p_batch': batch.id,
        'p_quantity': formatThousandths(quantity),
      });

  Future<void> discard(InventoryBatch batch) => _enqueue(
    'discard_inventory_batch',
    {'p_batch': batch.id, 'p_expected_revision': batch.revision},
  );

  Future<void> correct(InventoryBatch batch, int delta, String? expiry) =>
      _enqueue('correct_inventory_batch', {
        'p_batch': batch.id,
        'p_expected_revision': batch.revision,
        if (delta != 0) 'p_delta': formatThousandths(delta),
        if (expiry != batch.expiry && expiry != null) 'p_expires_on': expiry,
        if (expiry != batch.expiry && expiry == null) 'p_clear_expiry': true,
      });

  Future<void> _enqueue(String action, InventoryJson parameters) async {
    if (_disposed) throw const StorageFailure();
    await _db.enqueue(
      opId: newId(),
      entity: 'inventory',
      action: action,
      payload: jsonEncode({
        'household': household,
        'actor': actor,
        'parameters': parameters,
      }),
    );
  }

  Future<void> dismissRejected(String operation) async {
    if (_disposed) throw const StorageFailure();
    final removed = await _db.customUpdate(
      '''update outbox set status = 'cancelled'
      where op_id = ? and status = 'needs_attention' and $_outboxWhere''',
      variables: [
        Variable.withString(operation),
        Variable.withString(household),
        Variable.withString(actor),
      ],
      updates: {_db.outbox},
    );
    if (removed != 1) throw const StorageFailure();
  }

  Future<bool> sync() async {
    if (_disposed) return false;
    if (_working case final work?) return work;
    final work = _sync();
    _working = work;
    try {
      return await work;
    } finally {
      _working = null;
    }
  }

  Future<bool> _sync() async {
    try {
      final rows = await _db
          .customSelect(
            '''select op_id, action, payload, status
          from outbox where $_outboxWhere order by rowid''',
            variables: [
              Variable.withString(household),
              Variable.withString(actor),
            ],
          )
          .get();
      final acknowledged = <String>[];
      var healthy = true;
      for (final row in rows) {
        if (_disposed) return false;
        if (row.read<String>('status') == 'needs_attention') {
          healthy = false;
          break;
        }
        final id = row.read<String>('op_id');
        final body = jsonDecode(row.read<String>('payload')) as InventoryJson;
        try {
          await _api.submit(row.read<String>('action'), {
            ...body['parameters'] as InventoryJson,
            'p_household': household,
            'p_operation': id,
          });
          acknowledged.add(id);
        } on BackendFailure catch (error) {
          if (_disposed) return false;
          await (_db.update(_db.outbox)..where((r) => r.opId.equals(id))).write(
            OutboxCompanion(
              status: const Value('needs_attention'),
              lastError: Value(error.code),
            ),
          );
          healthy = false;
          break;
        }
      }
      if (!await _pull()) return false;
      if (acknowledged.isNotEmpty && !_disposed) {
        await (_db.delete(
          _db.outbox,
        )..where((r) => r.opId.isIn(acknowledged))).go();
      }
      return healthy && !_disposed;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _pull() async {
    final key = 'inventory:$household';
    final saved = await (_db.select(
      _db.syncCursors,
    )..where((r) => r.entity.equals(key))).getSingleOrNull();
    var cursor = int.tryParse(saved?.cursor ?? '') ?? 0;
    while (!_disposed) {
      final page = await _api.changes(household, cursor);
      if (_disposed) return false;
      if (page.isEmpty) {
        if (saved == null && cursor == 0) {
          await _db
              .into(_db.syncCursors)
              .insertOnConflictUpdate(
                SyncCursorsCompanion.insert(entity: key, cursor: '0'),
              );
        }
        return true;
      }
      await _db.transaction(() async {
        for (final change in page) {
          if (change.id <= cursor ||
              change.details['household_id'] != household ||
              change.details['id'] != change.recordId) {
            throw StateError('Invalid inventory change');
          }
          switch (change.entity) {
            case 'item':
              InventoryItem.fromJson(change.details);
            case 'batch':
              InventoryBatch.fromJson(change.details);
            default:
              throw StateError('Unknown inventory change');
          }
          await _db
              .into(_db.localInventoryRecords)
              .insertOnConflictUpdate(
                LocalInventoryRecordsCompanion.insert(
                  householdId: household,
                  entity: change.entity,
                  recordId: change.recordId,
                  details: jsonEncode(change.details),
                ),
              );
          cursor = change.id;
        }
        await _db
            .into(_db.syncCursors)
            .insertOnConflictUpdate(
              SyncCursorsCompanion.insert(entity: key, cursor: '$cursor'),
            );
      });
    }
    return false;
  }
}
