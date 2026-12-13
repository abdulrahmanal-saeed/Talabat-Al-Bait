import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/ids.dart';

typedef TaskJson = Map<String, dynamic>;

class HouseholdTask {
  const HouseholdTask(
    this.id,
    this.title,
    this.revision,
    this.completed, {
    this.description,
    this.notes,
    this.category,
    this.priority,
    this.assignees = const [],
    this.dueOn,
    this.dueTime,
    this.repeatRule,
    this.repeatDays,
  });
  factory HouseholdTask.fromJson(TaskJson json) => HouseholdTask(
    json['id'] as String,
    json['title'] as String,
    json['revision'] as int,
    json['completed_at'] != null,
    description: json['description'] as String?,
    notes: json['notes'] as String?,
    category: json['category'] as String?,
    priority: json['priority'] as String?,
    dueOn: json['due_on'] as String?,
    repeatRule: json['repeat_rule'] as String?,
    repeatDays: json['repeat_days'] as int?,
    dueTime: (json['due_time'] as String?)?.substring(0, 5),
    assignees: (json['assignees'] as List?)?.cast<String>() ?? const [],
  );
  final String id;
  final String title;
  final int revision;
  final bool completed;
  final String? description, notes, category, priority;
  final List<String> assignees;
  final String? dueOn, dueTime, repeatRule;
  final int? repeatDays;
}

typedef PendingTask = ({
  String op,
  String id,
  String? title,
  String? rejection,
});
typedef TaskSnapshot = ({
  List<HouseholdTask> tasks,
  List<PendingTask> pending,
  bool synced,
});

abstract interface class TaskApi {
  Future<void> submit(TaskJson request);
  Future<List<TaskJson>> changes(String household, int after);
}

class SupabaseTaskApi implements TaskApi, TaskHistoryApi {
  const SupabaseTaskApi(this.client);
  final SupabaseClient client;
  @override
  Future<void> submit(TaskJson request) async {
    final params = {...request};
    if (params['p_action'] == 'edit') {
      params.remove('p_action');
      await client.rpc('edit_household_task', params: params);
    } else {
      await client.rpc('apply_household_task', params: params);
    }
  }

  @override
  Future<List<TaskHistoryEntry>> history(String household, String id) async {
    final rows = await client.rpc<List<dynamic>>(
      'household_task_history',
      params: {'p_household': household, 'p_task': id},
    );
    return [
      for (final row in rows.cast<TaskJson>())
        (
          completed: row['kind'] == 'complete',
          at: DateTime.parse(row['recorded_at'] as String),
          actor: row['actor_id'] as String?,
        ),
    ];
  }

  @override
  Future<List<TaskJson>> changes(String household, int after) => client
      .from('household_task_changes')
      .select('id,task_id,payload')
      .eq('household_id', household)
      .gt('id', after)
      .order('id', ascending: true)
      .limit(100);
}

typedef TaskHistoryEntry = ({bool completed, DateTime at, String? actor});

abstract interface class TaskHistoryApi {
  Future<List<TaskHistoryEntry>> history(String household, String id);
}

class TaskRepository {
  TaskRepository(this.db, this.api, this.household, this.actor);
  final AppDatabase db;
  final TaskApi api;
  final String household;
  final String actor;
  bool _disposed = false;
  Future<bool>? _syncing;
  void dispose() => _disposed = true;

  String get _cursor => 'tasks:$household';
  static const _scope = '''entity = 'household_task'
      and status in ('pending', 'needs_attention')
      and json_extract(payload, '\$.household') = ?
      and json_extract(payload, '\$.actor') = ?''';
  List<Variable<String>> get _scopeVars => [
    Variable(household),
    Variable(actor),
  ];

  Stream<TaskSnapshot> watch() => db
      .customSelect(
        '''
    select 'task' as kind, record_id as id, details as body, null as rejection
      from local_task_records where household_id = ?
    union all
    select 'pending', op_id, payload, last_error from outbox where $_scope
    union all
    select 'synced', '', '{}', null from sync_cursors where entity = ?
    ''',
        variables: [Variable(household), ..._scopeVars, Variable(_cursor)],
        readsFrom: {db.localTaskRecords, db.outbox, db.syncCursors},
      )
      .watch()
      .map((rows) {
        final tasks = <HouseholdTask>[];
        final pending = <PendingTask>[];
        var synced = false;
        for (final row in rows) {
          final body = jsonDecode(row.read<String>('body')) as TaskJson;
          switch (row.read<String>('kind')) {
            case 'task':
              tasks.add(HouseholdTask.fromJson(body));
            case 'pending':
              final request = body['request'] as TaskJson;
              pending.add((
                op: row.read<String>('id'),
                id: request['p_task'] as String,
                title: request['p_title'] as String?,
                rejection: row.readNullable<String>('rejection'),
              ));
            case 'synced':
              synced = true;
          }
        }
        tasks.sort((a, b) {
          if (a.completed != b.completed) return a.completed ? 1 : -1;
          final byTitle = a.title.toLowerCase().compareTo(
            b.title.toLowerCase(),
          );
          return byTitle == 0 ? a.id.compareTo(b.id) : byTitle;
        });
        return (tasks: tasks, pending: pending, synced: synced);
      });

  Future<List<TaskHistoryEntry>?> history(String id) async {
    if (_disposed) return null;
    final reader = api;
    if (reader is! TaskHistoryApi) return null;
    try {
      final rows = await (reader as TaskHistoryApi).history(household, id);
      return _disposed ? null : rows;
    } catch (_) {
      return null;
    }
  }

  Future<void> create(String title) {
    final value = title.trim();
    if (value.isEmpty || value.runes.length > 120) {
      throw ArgumentError('Invalid title');
    }
    return _enqueue({
      'p_task': newId(),
      'p_action': 'create',
      'p_title': value,
    });
  }

  Future<void> edit(HouseholdTask task, TaskJson details) => _enqueue({
    'p_task': task.id,
    'p_action': 'edit',
    'p_revision': task.revision,
    'p_details': details,
  });

  Future<void> toggle(HouseholdTask task) => _enqueue({
    'p_task': task.id,
    'p_action': task.completed ? 'reopen' : 'complete',
    'p_revision': task.revision,
  });

  Future<void> _enqueue(TaskJson request) async {
    if (_disposed) throw StateError('Task scope changed');
    await db.enqueue(
      opId: newId(),
      entity: 'household_task',
      action: request['p_action'] as String,
      payload: jsonEncode({
        'household': household,
        'actor': actor,
        'request': request,
      }),
    );
  }

  Future<void> dismiss(String op) async {
    if (_disposed) throw StateError('Task scope changed');
    final count = await db.customUpdate(
      '''update outbox set status = 'cancelled'
        where op_id = ? and status = 'needs_attention' and $_scope''',
      variables: [Variable(op), ..._scopeVars],
      updates: {db.outbox},
    );
    if (count != 1) throw StateError('No rejected task change');
  }

  Future<bool> sync() async {
    if (_disposed) return false;
    if (_syncing case final run?) return run;
    final run = _sync();
    _syncing = run;
    try {
      return await run;
    } finally {
      _syncing = null;
    }
  }

  Future<bool> _sync() async {
    try {
      final rows = await db
          .customSelect(
            'select op_id, payload, status from outbox where $_scope order by rowid',
            variables: _scopeVars,
          )
          .get();
      final accepted = <String>[];
      var allSent = true;
      for (final row in rows) {
        if (_disposed) return false;
        if (row.read<String>('status') == 'needs_attention') {
          allSent = false;
          continue;
        }
        final op = row.read<String>('op_id');
        final payload = jsonDecode(row.read<String>('payload')) as TaskJson;
        try {
          await api.submit({
            'p_household': household,
            'p_operation': op,
            ...payload['request'] as TaskJson,
          });
          accepted.add(op);
        } on PostgrestException catch (e) {
          if (_disposed) return false;
          if (!([
            '40001',
            '22023',
            '23505',
            '23514',
            '22007',
            '22008',
            '42501',
          ].contains(e.code))) {
            rethrow;
          }
          await (db.update(db.outbox)..where((r) => r.opId.equals(op))).write(
            OutboxCompanion(
              status: const Value('needs_attention'),
              lastError: Value(e.code),
            ),
          );
          allSent = false;
        }
      }
      if (!await _pull()) return false;
      if (!_disposed && accepted.isNotEmpty) {
        await (db.delete(db.outbox)..where((r) => r.opId.isIn(accepted))).go();
      }
      return allSent && !_disposed;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _pull() async {
    final saved = await (db.select(
      db.syncCursors,
    )..where((r) => r.entity.equals(_cursor))).getSingleOrNull();
    var cursor = int.tryParse(saved?.cursor ?? '') ?? 0;
    while (!_disposed) {
      final page = await api.changes(household, cursor);
      if (_disposed) return false;
      await db.transaction(() async {
        for (final change in page) {
          final id = change['id'] as int;
          final payload = change['payload'] as TaskJson;
          final task = HouseholdTask.fromJson(payload);
          if (id <= cursor ||
              payload['household_id'] != household ||
              change['task_id'] != task.id) {
            throw StateError('Task change does not match scope or sequence');
          }
          await db
              .into(db.localTaskRecords)
              .insertOnConflictUpdate(
                LocalTaskRecordsCompanion.insert(
                  householdId: household,
                  recordId: task.id,
                  details: jsonEncode(payload),
                ),
              );
          cursor = id;
        }
        if (page.isNotEmpty || saved == null) {
          await db
              .into(db.syncCursors)
              .insertOnConflictUpdate(
                SyncCursorsCompanion.insert(entity: _cursor, cursor: '$cursor'),
              );
        }
      });
      if (page.isEmpty) return !_disposed;
    }
    return false;
  }
}
