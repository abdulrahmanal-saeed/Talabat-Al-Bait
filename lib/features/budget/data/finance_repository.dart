import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ids.dart';
import '../../../core/money/money.dart';
import '../domain/finance_records.dart';
import 'finance_api.dart';

class FinanceRepository {
  FinanceRepository(
    this._db,
    this._api,
    this.household,
    this.actor, {
    this.prepareCheckout,
    this.refreshCheckout,
  });

  final Future<bool> Function()? prepareCheckout;
  final Future<void> Function()? refreshCheckout;

  final AppDatabase _db;
  final FinanceApi? _api;
  final String household;
  final String actor;
  bool _disposed = false;
  Future<bool>? _working;

  bool get supportsWrites => _api != null;

  void dispose() => _disposed = true;

  Stream<FinanceSnapshot> watch() => _db
      .customSelect(
        '''
    select entity, record_id, minor, details, '' as status, null as last_error, '' as action
    from local_finance_records where household_id = ?
    union all
    select entity, op_id, 0, payload, status, last_error, action from outbox
    where entity = 'finance' and status in ('pending', 'needs_attention')
    ''',
        variables: [Variable.withString(household)],
        readsFrom: {_db.localFinanceRecords, _db.outbox},
      )
      .watch()
      .map((rows) {
        final records = <FinanceRecord>[];
        final drafts = <FinanceJson>[];
        final checkouts = <String, CheckoutSyncState>{};
        var pending = 0;
        var attention = false;
        var pendingOffers = 0;
        var rejectedOffers = 0;
        String? rejectedOperation;
        FinanceIssue? issue;
        for (final row in rows) {
          final type = row.read<String>('entity');
          final body = jsonDecode(row.read<String>('details')) as FinanceJson;
          if (type == 'finance') {
            if (!_owns(body)) continue;
            pending++;
            final rejected = row.read<String>('status') == 'needs_attention';
            attention |= rejected;
            if (row.read<String>('action') == 'save_manual_offer') {
              if (rejected) {
                rejectedOffers++;
              } else {
                pendingOffers++;
              }
            }
            final reason = row.readNullable<String>('last_error');
            final parameters = body['parameters'] as FinanceJson;
            if (rejected && reason?.startsWith('finance_rejected_') == true) {
              final id = row.read<String>('record_id');
              rejectedOperation ??= id;
              issue ??= FinanceIssue(
                id,
                row.read<String>('action'),
                reason!,
                parameters,
              );
            }
            if ((
                  parameters['p_finalize_session'],
                  parameters['p_shopping_session_id'],
                )
                case (true, final String session)) {
              checkouts[session] = rejected
                  ? CheckoutSyncState.needsAttention
                  : CheckoutSyncState.pending;
            }
            if (parameters['p_purchase'] case final FinanceJson purchase) {
              drafts.add({
                ...purchase,
                'purchase_key': parameters['p_purchase_key'],
              });
            }
          } else {
            records.add(
              FinanceRecord(
                FinanceEntity.values.byName(type),
                row.read<String>('record_id'),
                row.read<int>('minor'),
                body,
              ),
            );
          }
        }
        final confirmedKeys = {
          for (final record in records)
            if (record.entity == FinanceEntity.expense)
              record.details['purchase_key'],
        };
        return FinanceSnapshot(
          records: records,
          pendingPurchases: drafts
              .where((draft) => !confirmedKeys.contains(draft['purchase_key']))
              .toList(),
          pending: pending,
          needsAttention: attention,
          rejectedOperation: rejectedOperation,
          issue: issue,
          checkouts: checkouts,
          pendingOffers: pendingOffers,
          rejectedOffers: rejectedOffers,
        );
      });

  bool _owns(FinanceJson payload) =>
      payload['household'] == household && payload['actor'] == actor;

  Future<void> addPurchase({
    required Money amount,
    required DateTime date,
    required String label,
    String? category,
    FinanceJson? receipt,
    String? sessionId,
    bool finalizeSession = false,
  }) => _enqueue('reconcile_purchase', {
    'p_purchase_key': sessionId ?? newId(),
    'p_purchase': {
      'amount': amount.toDecimalString(),
      'currency': amount.currency,
      'purchased_on': financeDate(date),
      'label': label,
      'category': category,
    },
    if (receipt != null) 'p_receipt': {'id': newId(), ...receipt},
    'p_shopping_session_id': ?sessionId,
    if (finalizeSession) 'p_finalize_session': true,
  });

  /// A checkout is one Finance operation, never a separate Market finalize.
  /// Keep the first draft across taps/restart. A rejected draft must be
  /// explicitly cancelled before another can be queued for the same session.
  Future<void> checkout({
    required String sessionId,
    required Money amount,
    required DateTime date,
    required String label,
    String? category,
    FinanceJson? receipt,
    String? existingReceiptId,
  }) => _db.transaction(() async {
    if (_disposed ||
        !supportsWrites ||
        prepareCheckout == null ||
        sessionId.isEmpty ||
        amount.minor <= 0 ||
        amount.minor > 9999999999 ||
        (receipt != null && existingReceiptId != null)) {
      throw const ValidationFailure('invalid_checkout');
    }
    final rows = await _pendingOutbox();
    for (final row in rows) {
      final data = jsonDecode(row.read<String>('payload')) as FinanceJson;
      if (!_owns(data)) continue;
      final parameters = data['parameters'] as FinanceJson;
      if (parameters['p_finalize_session'] == true &&
          parameters['p_shopping_session_id'] == sessionId) {
        return;
      }
    }
    await _enqueue('reconcile_purchase', {
      'p_purchase_key': sessionId,
      'p_purchase': {
        'amount': amount.toDecimalString(),
        'currency': amount.currency,
        'purchased_on': financeDate(date),
        'label': label,
        'category': category,
      },
      if (existingReceiptId != null) 'p_receipt': {'id': existingReceiptId},
      if (receipt != null)
        'p_receipt': {
          ...receipt,
          'id': const Uuid().v5(
            Namespace.url.value,
            jsonEncode(['talabat/checkout/receipt', household, sessionId]),
          ),
        },
      'p_shopping_session_id': sessionId,
      'p_finalize_session': true,
    });
  });

  Future<void> correctReceipt({
    required String receiptId,
    required int expectedRevision,
    required String store,
    required DateTime receiptDate,
    required String reason,
  }) async {
    final why = reason.trim();
    if (receiptId.isEmpty ||
        expectedRevision < 0 ||
        store.trim().length > 120 ||
        why.isEmpty ||
        why.length > 300) {
      throw const ValidationFailure('invalid_receipt_metadata');
    }
    await _enqueue('correct_receipt_metadata', {
      'p_receipt': receiptId,
      'p_expected_revision': expectedRevision,
      'p_store': store.trim(),
      'p_receipt_date': financeDate(receiptDate),
      'p_reason': why,
    });
  }

  Future<void> saveManualOffer(FinanceJson offer) =>
      _enqueue('save_manual_offer', {'p_offer': offer});

  Future<void> recordReceiptLinePrice({
    required String receipt,
    required int line,
    required String product,
    required String packageSize,
    required String packageUnit,
  }) => _enqueue('record_receipt_line_price', {
    'p_receipt': receipt,
    'p_line': line,
    'p_product': product,
    'p_package_size': packageSize,
    'p_package_unit': packageUnit,
  });

  Future<void> adjust(
    String expenseId,
    String kind,
    Money amount,
    String reason,
  ) => _enqueue('record_expense_adjustment', {
    'p_expense': expenseId,
    'p_kind': kind,
    'p_amount': amount.toDecimalString(),
    'p_reason': reason,
  });

  Future<void> setLimit(DateTime month, Money limit, String? category) =>
      _enqueue('set_finance_budget', {
        'p_month': financeDate(month),
        'p_currency': limit.currency,
        'p_limit': limit.toDecimalString(),
        'p_category': category,
      });

  Future<void> _enqueue(String function, FinanceJson parameters) async {
    if (_disposed) throw const StorageFailure();
    if (!supportsWrites) throw const ValidationFailure('finance_unsupported');
    await _db.enqueue(
      opId: newId(),
      entity: 'finance',
      action: function,
      payload: jsonEncode({
        'household': household,
        'actor': actor,
        'parameters': parameters,
      }),
    );
  }

  /// Archive only a verified server rejection. The original request stays on
  /// this device, out of confirmed totals and out of the replay queue.
  Future<void> cancelRejected(String operation) async {
    while (_working != null) {
      await _working;
    }
    if (_disposed) throw const StorageFailure();
    final work = _cancelRejected(operation);
    _working = work.then((_) => false, onError: (Object _) => false);
    try {
      await work;
    } finally {
      _working = null;
    }
  }

  Future<void> _cancelRejected(String operation) => _db.transaction(() async {
    final target = _db.select(_db.outbox)
      ..where(
        (row) => row.entity.equals('finance') & row.opId.equals(operation),
      );
    final row = await target.getSingleOrNull();
    if (_disposed ||
        row == null ||
        row.status != 'needs_attention' ||
        row.lastError?.startsWith('finance_rejected_') != true ||
        !_owns(jsonDecode(row.payload) as FinanceJson)) {
      throw const StorageFailure();
    }
    await (_db.update(_db.outbox)..where((row) => row.opId.equals(operation)))
        .write(const OutboxCompanion(status: Value('cancelled')));
  });

  Future<bool> sync({bool retryRejected = false}) async {
    final api = _api;
    if (_disposed || api == null) return false;
    if (_working case final active?) return active;
    final work = _sync(api, retryRejected);
    _working = work;
    try {
      return await work;
    } finally {
      _working = null;
    }
  }

  Future<List<QueryRow>> _pendingOutbox() => _db
      .customSelect(
        "select op_id, action, payload, status from outbox where entity = 'finance' and status in ('pending', 'needs_attention') order by rowid",
        readsFrom: {_db.outbox},
      )
      .get();

  Future<bool> _sync(FinanceApi api, bool retryRejected) async {
    try {
      final pending = await _pendingOutbox();
      final acknowledged = <String>[];
      var settledCheckout = false;
      var healthy = true;
      for (final row in pending) {
        if (_disposed) return false;
        final data = jsonDecode(row.read<String>('payload')) as FinanceJson;
        if (!_owns(data)) continue;
        final operation = row.read<String>('op_id');
        if (!retryRejected && row.read<String>('status') == 'needs_attention') {
          healthy = false;
          break;
        }
        final parameters = data['parameters'] as FinanceJson;
        if (parameters['p_finalize_session'] == true &&
            (prepareCheckout == null || !await prepareCheckout!())) {
          healthy = false;
          break;
        }
        if (_disposed) return false;
        if (row.read<String>('status') == 'needs_attention') {
          await (_db.update(
            _db.outbox,
          )..where((r) => r.opId.equals(operation))).write(
            const OutboxCompanion(
              status: Value('pending'),
              lastError: Value(null),
            ),
          );
          if (_disposed) return false;
        }
        try {
          await api.submit(row.read<String>('action'), {
            'p_household': household,
            'p_operation': operation,
            ...parameters,
          });
          acknowledged.add(operation);
          settledCheckout |= parameters['p_finalize_session'] == true;
        } on BackendFailure catch (error) {
          if (_disposed) return false;
          await (_db.update(
            _db.outbox,
          )..where((r) => r.opId.equals(operation))).write(
            OutboxCompanion(
              status: const Value('needs_attention'),
              lastError: Value(error.code),
            ),
          );
          healthy = false;
          break;
        }
      }
      if (settledCheckout && !_disposed) await refreshCheckout?.call();
      if (!await _pull(api)) return false;
      if (acknowledged.isNotEmpty && !_disposed) {
        await (_db.delete(
          _db.outbox,
        )..where((r) => r.opId.isIn(acknowledged))).go();
      }
      return healthy;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _pull(FinanceApi api) async {
    final key = 'finance:$household';
    final saved = await (_db.select(
      _db.syncCursors,
    )..where((r) => r.entity.equals(key))).getSingleOrNull();
    var cursor = int.tryParse(saved?.cursor ?? '') ?? 0;
    while (!_disposed) {
      final page = await api.changes(household, cursor);
      if (_disposed) return false;
      if (page.isEmpty) return true;
      await _db.transaction(() async {
        for (final change in page) {
          if (change.id <= cursor) {
            throw StateError('Finance event IDs must be ordered');
          }
          final row = change.record;
          await _db
              .into(_db.localFinanceRecords)
              .insertOnConflictUpdate(
                LocalFinanceRecordsCompanion.insert(
                  householdId: household,
                  entity: row.entity.name,
                  recordId: row.id,
                  minor: row.amountMinor,
                  details: jsonEncode(row.details),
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
