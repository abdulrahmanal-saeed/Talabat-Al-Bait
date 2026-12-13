import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ids.dart';
import '../domain/food_models.dart';
import 'food_api.dart';

typedef _Replica = Map<(String, String), FoodJson>;

/// Food writes overlay the last confirmed Drift replica until their server
/// changes have been pulled. A crash between submit and pull replays the
/// same durable operation UUID.
class FoodRepository {
  FoodRepository(this._db, this._api, this.household, this.actor);

  static const _entity = 'food';
  final AppDatabase _db;
  final FoodApi? _api;
  final String household;
  final String actor;
  bool _disposed = false;
  Future<bool>? _syncing;

  void dispose() => _disposed = true;

  Selectable<QueryRow> _view() => _db.customSelect(
    '''
    select entity, record_id, payload, 0 as queue_position, '' as status, null as last_error
    from local_food_records where household_id = ?
    union all
    select entity, op_id, payload, rowid, status, last_error from outbox where entity = ?
    order by queue_position
    ''',
    variables: [
      Variable.withString(household),
      const Variable<String>(_entity),
    ],
    readsFrom: {_db.localFoodRecords, _db.outbox},
  );

  Stream<FoodSnapshot> watch() => _view().watch().map(_snapshot);

  /// Server-confirmed meal records only. Do not apply local draft projections.
  Stream<List<PlannedMeal>> watchConfirmedMeals() => _db
      .customSelect(
        "select payload from local_food_records where household_id = ? and entity = 'meal'",
        variables: [Variable.withString(household)],
        readsFrom: {_db.localFoodRecords},
      )
      .watch()
      .map(
        (rows) => [
          for (final row in rows)
            PlannedMeal.fromJson(
              jsonDecode(row.read<String>('payload')) as FoodJson,
            ),
        ],
      );

  Stream<Map<String, FoodEntry>> watchConfirmedEntries() => _db
      .customSelect(
        "select payload from local_food_records where household_id = ? and entity = 'entry'",
        variables: [Variable.withString(household)],
        readsFrom: {_db.localFoodRecords},
      )
      .watch()
      .map(
        (rows) => {
          for (final row in rows.map(
            (row) => FoodEntry.fromJson(
              jsonDecode(row.read<String>('payload')) as FoodJson,
            ),
          ))
            row.id: row,
        },
      );

  /// Only the signed-in member's confirmed favorite IDs. Other member
  /// preferences, votes, and pending edits never enter the report.
  Stream<Set<String>> watchConfirmedFavoriteIds() => _db
      .customSelect(
        r"""
        select payload from local_food_records
        where household_id = ? and entity = 'preference'
          and json_extract(payload, '$.user_id') = ?
          and json_type(payload, '$.favorite') = 'true'
        """,
        variables: [Variable.withString(household), Variable.withString(actor)],
        readsFrom: {_db.localFoodRecords},
      )
      .watch()
      .map(
        (rows) => Set.unmodifiable({
          for (final row in rows)
            (jsonDecode(row.read<String>('payload')) as FoodJson)['entry_id']
                as String,
        }),
      );

  FoodSnapshot _snapshot(List<QueryRow> rows) {
    final state = <(String, String), FoodJson>{};
    var pending = 0;
    var failed = false;
    String? rejectedOperation;
    for (final row in rows) {
      final type = row.read<String>('entity');
      final data = jsonDecode(row.read<String>('payload')) as FoodJson;
      if (type != _entity) {
        state[(type, row.read<String>('record_id'))] = data;
      } else if (_owns(data)) {
        _project(state, data['action'] as String, data['data'] as FoodJson);
        pending++;
        failed |= row.read<String>('status') == 'failed';
        if (row.read<String>('status') == 'failed' &&
            row
                    .readNullable<String>('last_error')
                    ?.startsWith('food_rejected_') ==
                true) {
          rejectedOperation ??= row.read<String>('record_id');
        }
      }
    }
    return FoodSnapshot(
      entries: {
        for (final record in state.entries)
          if (record.key.$1 == 'entry')
            record.key.$2: FoodEntry.fromJson(record.value),
      },
      preferences: [
        for (final record in state.entries)
          if (record.key.$1 == 'preference')
            FoodPreference.fromJson(record.value),
      ],
      meals: [
        for (final record in state.entries)
          if (record.key.$1 == 'meal') PlannedMeal.fromJson(record.value),
      ],
      pending: pending,
      syncFailed: failed,
      rejectedOperation: rejectedOperation,
    );
  }

  bool _owns(FoodJson command) =>
      command['household'] == household && command['actor'] == actor;

  (String, String) _project(_Replica state, String action, FoodJson data) {
    final id = data['id'] as String;
    switch (action) {
      case 'entry.create':
        final key = ('entry', id);
        state.putIfAbsent(key, () => data);
        return key;
      case 'entry.update':
        final key = ('entry', id);
        final previous = state[key];
        if (previous != null) state[key] = {...previous, ...data};
        return key;
      case 'preference.set':
        final key = ('preference', '$id:$actor');
        state[key] = {
          'entry_id': id,
          'user_id': actor,
          'favorite': false,
          'voted': false,
          ...?state[key],
          data['field'] as String: data['value'],
        };
        return key;
      case 'meal.schedule':
        final key = ('meal', id);
        state.putIfAbsent(key, () => data);
        return key;
      case 'meal.cook':
        final key = ('meal', id);
        final previous = state[key];
        if (previous != null && previous['cooked_at'] == null) {
          state[key] = {...previous, 'cooked_at': data['cooked_at']};
        }
        return key;
      case 'meal.remove':
        final key = ('meal', id);
        if (state[key]?['cooked_at'] == null) state.remove(key);
        return key;
      default:
        throw StateError('Unknown Food action');
    }
  }

  Future<void> save(FoodEntry entry, {FoodEntry? previous}) {
    if (previous == null) return _write('entry.create', entry.toJson());
    final patch = entry.patchSince(previous);
    if (patch.length == 1) return Future<void>.value();
    return _write('entry.update', patch);
  }

  Future<void> setFavorite(String id, bool value) =>
      _write('preference.set', {'id': id, 'field': 'favorite', 'value': value});

  Future<void> setVote(String id, bool value) =>
      _write('preference.set', {'id': id, 'field': 'voted', 'value': value});

  FoodJson _scheduled(String entry, DateTime day, String slot) {
    final date = foodCalendarDate(day);
    final label = slot.trim();
    // Two offline devices can select the same meal and slot independently.
    // A stable row ID keeps later queued cook/remove commands aligned.
    final id = const Uuid().v5(
      Namespace.url.value,
      jsonEncode(['talabat/food/meal', household, entry, date, label]),
    );
    return {'id': id, 'entry_id': entry, 'meal_day': date, 'slot': label};
  }

  Future<void> schedule(String entry, DateTime day, String slot) =>
      _write('meal.schedule', _scheduled(entry, day, slot));

  Future<void> reuseWeek(
    List<PlannedMeal> source,
    DateTime week,
    List<PlannedMeal> target,
  ) => _db.transaction(() async {
    final scheduled = {
      for (final meal in target) (meal.entryId, meal.day.weekday, meal.slot),
    };
    for (final meal in source) {
      if (!scheduled.add((meal.entryId, meal.day.weekday, meal.slot))) continue;
      final day = week.add(Duration(days: meal.day.weekday - DateTime.monday));
      await _write('meal.schedule', _scheduled(meal.entryId, day, meal.slot));
    }
  });

  Future<void> markCooked(String id) => _write('meal.cook', {
    'id': id,
    'cooked_at': DateTime.now().toUtc().toIso8601String(),
  });

  Future<void> removeMeal(String id) => _write('meal.remove', {'id': id});

  Future<void> _write(String action, FoodJson data) async {
    if (_disposed) throw const StorageFailure();
    if (_api != null) {
      await _db.enqueue(
        opId: newId(),
        entity: _entity,
        action: action,
        payload: jsonEncode({
          'household': household,
          'actor': actor,
          'action': action,
          'data': data,
        }),
      );
      return;
    }
    await _db.transaction(() async {
      final rows = await (_db.select(
        _db.localFoodRecords,
      )..where((r) => r.householdId.equals(household))).get();
      final local = {
        for (final row in rows)
          (row.entity, row.recordId): jsonDecode(row.payload) as FoodJson,
      };
      final (entity, id) = _project(local, action, data);
      await _store(entity, id, local[(entity, id)]);
    });
  }

  Future<void> _store(String entity, String id, FoodJson? payload) async {
    final table = _db.localFoodRecords;
    if (payload == null) {
      await (_db.delete(table)..where(
            (r) =>
                r.householdId.equals(household) &
                r.entity.equals(entity) &
                r.recordId.equals(id),
          ))
          .go();
      return;
    }
    await _db
        .into(table)
        .insertOnConflictUpdate(
          LocalFoodRecordsCompanion.insert(
            householdId: household,
            entity: entity,
            recordId: id,
            payload: jsonEncode(payload),
          ),
        );
  }

  /// Discard only a server-confirmed rejection. An uncertain outcome must
  /// replay the unchanged command and UUID first. Never delete confirmed data.
  Future<void> discardRejected(String operation) async {
    while (_syncing != null) {
      await _syncing;
    }
    if (_disposed) throw const StorageFailure();
    final work = _discardRejected(operation);
    _syncing = work.then((_) => false, onError: (Object _) => false);
    try {
      await work;
    } finally {
      _syncing = null;
    }
  }

  Future<bool> _discardRejected(String operation) => _db.transaction(() async {
    final rows = await _db
        .customSelect(
          'select op_id, payload, status, last_error from outbox where entity = ? order by rowid',
          variables: [const Variable<String>(_entity)],
          readsFrom: {_db.outbox},
        )
        .get();
    final owned = [
      for (final row in rows)
        if (_owns(jsonDecode(row.read<String>('payload')) as FoodJson)) row,
    ];
    final index = owned.indexWhere(
      (row) => row.read<String>('op_id') == operation,
    );
    if (index < 0 || _disposed) throw const StorageFailure();
    final rejected = owned[index];
    if (rejected.read<String>('status') != 'failed' ||
        rejected
                .readNullable<String>('last_error')
                ?.startsWith('food_rejected_') !=
            true) {
      throw const StorageFailure();
    }
    final command = jsonDecode(rejected.read<String>('payload')) as FoodJson;
    final action = command['action'];
    final data = command['data'] as FoodJson;
    final id = data['id'];
    final ids = <String>[operation];
    final mealIds = <Object?>{if (action == 'meal.schedule') id};
    for (final row in owned.skip(index + 1)) {
      final next = jsonDecode(row.read<String>('payload')) as FoodJson;
      final nextData = next['data'] as FoodJson;
      final nextAction = next['action'] as String;
      final dependsOnEntry =
          action == 'entry.create' &&
          ((nextAction == 'entry.update' || nextAction == 'preference.set') &&
                  nextData['id'] == id ||
              nextAction == 'meal.schedule' && nextData['entry_id'] == id);
      final dependsOnMeal =
          (nextAction == 'meal.cook' || nextAction == 'meal.remove') &&
          mealIds.contains(nextData['id']);
      if (!dependsOnEntry && !dependsOnMeal) continue;
      if (nextAction == 'meal.schedule') mealIds.add(nextData['id']);
      ids.add(row.read<String>('op_id'));
    }
    if (_disposed) throw const StorageFailure();
    await (_db.delete(_db.outbox)..where((row) => row.opId.isIn(ids))).go();
    return true;
  });

  Future<bool> sync({bool retryFailed = false}) async {
    final api = _api;
    if (api == null || _disposed) return true;
    if (_syncing case final active?) return active;
    final work = _synchronize(api, retryFailed: retryFailed);
    _syncing = work;
    try {
      return await work;
    } finally {
      _syncing = null;
    }
  }

  Future<bool> _synchronize(FoodApi api, {required bool retryFailed}) async {
    final accepted = <String>[];
    var healthy = true;
    try {
      final rows = await _db
          .customSelect(
            "select op_id, payload, status from outbox where entity = ? and status in ('pending', 'failed') order by rowid",
            variables: [const Variable<String>(_entity)],
            readsFrom: {_db.outbox},
          )
          .get();
      for (final row in rows) {
        if (_disposed) return false;
        final command = jsonDecode(row.read<String>('payload')) as FoodJson;
        if (!_owns(command)) continue;
        if (!retryFailed && row.read<String>('status') == 'failed') {
          healthy = false;
          break;
        }
        final operation = row.read<String>('op_id');
        if (row.read<String>('status') == 'failed') {
          // A retry can now succeed and lose its acknowledgement. Remove the
          // old rejection before sending, even if the process stops mid-call.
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
          await api.apply(
            household,
            operation,
            command['action'] as String,
            command['data'] as FoodJson,
          );
          accepted.add(operation);
        } on BackendFailure catch (error) {
          if (_disposed) return false;
          await (_db.update(
            _db.outbox,
          )..where((r) => r.opId.equals(operation))).write(
            OutboxCompanion(
              status: const Value('failed'),
              lastError: Value(error.code),
            ),
          );
          healthy = false;
          break;
        }
      }
      if (!await _pull(api)) return false;
      if (accepted.isNotEmpty && !_disposed) {
        await (_db.delete(
          _db.outbox,
        )..where((r) => r.opId.isIn(accepted))).go();
      }
      return healthy;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _pull(FoodApi api) async {
    final cursorKey = 'food:$household';
    final current = await (_db.select(
      _db.syncCursors,
    )..where((r) => r.entity.equals(cursorKey))).getSingleOrNull();
    var cursor = int.tryParse(current?.cursor ?? '') ?? 0;
    while (!_disposed) {
      final page = await api.changes(household, cursor);
      if (_disposed) return false;
      if (page.isEmpty) return true;
      await _db.transaction(() async {
        for (final change in page) {
          if (change.cursor <= cursor) {
            throw StateError('Food change IDs must be ordered');
          }
          await _store(change.entity, change.recordId, change.payload);
          cursor = change.cursor;
        }
        await _db
            .into(_db.syncCursors)
            .insertOnConflictUpdate(
              SyncCursorsCompanion.insert(entity: cursorKey, cursor: '$cursor'),
            );
      });
    }
    return false;
  }
}
