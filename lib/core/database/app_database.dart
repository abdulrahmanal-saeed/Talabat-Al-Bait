import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Durable queue of local writes waiting to reach the server.
/// `opId` is the idempotency key sent with every retry.
class Outbox extends Table {
  TextColumn get opId => text()();
  TextColumn get entity => text()();
  TextColumn get action => text()(); // insert | update | delete | rpc
  TextColumn get payload => text()(); // JSON
  TextColumn get status => text().withDefault(
    const Constant('pending'),
  )(); // pending|failed|needs_attention
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get nextAttemptAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column> get primaryKey => {opId};
}

/// Pull cursor per entity. Phase 2 uses a server-assigned monotonic change id
/// (not a timestamp) so concurrent transactions cannot be missed.
class SyncCursors extends Table {
  TextColumn get entity => text()();
  TextColumn get cursor => text()();

  @override
  Set<Column> get primaryKey => {entity};
}

/// Who owns this local database file. Used to refuse reuse across accounts.
class LocalScope extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Outbox, SyncCursors, LocalScope])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<int> enqueue({
    required String opId,
    required String entity,
    required String action,
    required String payload,
    DateTime? now,
  }) => into(outbox).insert(
    OutboxCompanion.insert(
      opId: opId,
      entity: entity,
      action: action,
      payload: payload,
      createdAt: now ?? DateTime.now().toUtc(),
    ),
    mode: InsertMode.insertOrIgnore, // same opId twice = one row
  );

  Stream<int> watchPendingCount() {
    final count = outbox.opId.count();
    final q = selectOnly(outbox)
      ..addColumns([count])
      ..where(outbox.status.isIn(['pending', 'failed', 'needs_attention']));
    return q.map((r) => r.read(count) ?? 0).watchSingle();
  }

  /// Binds this file to one account+household; throws if it belongs to another.
  Future<void> bindScope(String scope) async {
    final existing = await (select(
      localScope,
    )..where((t) => t.key.equals('scope'))).getSingleOrNull();
    if (existing == null) {
      await into(localScope)
          .insert(LocalScopeCompanion.insert(key: 'scope', value: scope));
    } else if (existing.value != scope) {
      throw StateError('Local database belongs to a different scope');
    }
  }
}

String _safe(String scope) => scope.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');

/// Opens the on-disk database for a scope (account+household). The file name
/// is derived from the scope so data of different accounts never share a file.
Future<AppDatabase> openScopedDatabase(String scope) async {
  final dir = await getApplicationSupportDirectory();
  final file = File(p.join(dir.path, 'talabat_${_safe(scope)}.sqlite'));
  final db = AppDatabase(NativeDatabase.createInBackground(file));
  await db.bindScope(scope);
  return db;
}

/// Deletes a scope's database file (logout, revoked membership, account removal).
Future<void> wipeScopedDatabase(String scope) async {
  final dir = await getApplicationSupportDirectory();
  for (final suffix in ['', '-wal', '-shm', '-journal']) {
    final f = File(p.join(dir.path, 'talabat_${_safe(scope)}.sqlite$suffix'));
    if (await f.exists()) await f.delete();
  }
}
