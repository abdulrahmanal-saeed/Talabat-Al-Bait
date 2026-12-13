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

/// Local mirror of the household product catalog (Phase 3).
/// Rows created offline carry a client-generated uuid that the server
/// insert reuses, so outbox replay is idempotent.
class LocalProducts extends Table {
  TextColumn get id => text()();
  TextColumn get householdId => text()();
  TextColumn get name => text()();
  TextColumn get nameLower => text()();
  TextColumn get category => text().nullable()();
  TextColumn get defaultUnit => text().nullable()();
  TextColumn get brand => text().nullable()();
  TextColumn get store => text().nullable()();
  RealColumn get estimatedPrice => real().nullable()();
  RealColumn get lastPrice => real().nullable()();
  TextColumn get barcode => text().nullable()();
  TextColumn get imageUrl => text().nullable()();
  IntColumn get timesPurchased => integer().withDefault(const Constant(0))();
  TextColumn get createdBy => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local mirror of shopping lists.
class LocalShoppingLists extends Table {
  TextColumn get id => text()();
  TextColumn get householdId => text()();
  TextColumn get name => text()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  TextColumn get createdBy => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local mirror of shopping items.
class LocalShoppingItems extends Table {
  TextColumn get id => text()();
  TextColumn get householdId => text()();
  TextColumn get listId => text()();
  TextColumn get productId => text().nullable()();
  TextColumn get name => text()();
  RealColumn get quantity => real().withDefault(const Constant(1))();
  TextColumn get unit => text().nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get brand => text().nullable()();
  TextColumn get store => text().nullable()();
  RealColumn get estimatedPrice => real().nullable()();
  RealColumn get actualPrice => real().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get priority =>
      text().withDefault(const Constant('normal'))(); // normal | urgent
  TextColumn get status =>
      text().withDefault(const Constant('pending'))(); // pending | purchased
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get requestedBy => text()();
  TextColumn get purchasedBy => text().nullable()();
  DateTimeColumn get purchasedAt => dateTime().nullable()();
  TextColumn get recurringRuleId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local mirror of recurring shopping rules. The server worker owns
/// execution; the app only manages configuration.
class LocalRecurringRules extends Table {
  TextColumn get id => text()();
  TextColumn get householdId => text()();
  TextColumn get productId => text().nullable()();
  TextColumn get name => text()();
  RealColumn get quantity => real().withDefault(const Constant(1))();
  TextColumn get unit => text().nullable()();
  TextColumn get brand => text().nullable()();
  TextColumn get store => text().nullable()();
  RealColumn get estimatedCost => real().nullable()();
  TextColumn get frequency =>
      text()(); // daily|interval|weekly|weekdays|monthly|specific_dates
  IntColumn get intervalDays => integer().nullable()();
  TextColumn get weekdaysJson => text().nullable()(); // JSON int[]
  TextColumn get specificDatesJson => text().nullable()(); // JSON date[]
  DateTimeColumn get nextRunAt => dateTime().nullable()();
  BoolColumn get autoAdd => boolean().withDefault(const Constant(false))();
  BoolColumn get paused => boolean().withDefault(const Constant(false))();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  TextColumn get createdBy => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local mirror of shopping sessions (Shopping Mode).
class LocalShoppingSessions extends Table {
  TextColumn get id => text()();
  TextColumn get householdId => text()();
  TextColumn get listId => text().nullable()();
  TextColumn get store => text().nullable()();
  RealColumn get tripBudget => real().nullable()();
  TextColumn get status => text()(); // active | paused | completed
  RealColumn get actualTotal => real().withDefault(const Constant(0))();
  TextColumn get receiptId => text().nullable()();
  TextColumn get startedBy => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Server snapshots for Food. Pending commands remain in the shared outbox.
class LocalFoodRecords extends Table {
  TextColumn get householdId => text()();
  TextColumn get entity => text()();
  TextColumn get recordId => text()();
  TextColumn get payload => text()();

  @override
  Set<Column> get primaryKey => {householdId, entity, recordId};
}

class LocalFinanceRecords extends Table {
  TextColumn get householdId => text()();
  TextColumn get entity => text()();
  TextColumn get recordId => text()();
  IntColumn get minor => integer()();
  TextColumn get details => text()();

  @override
  Set<Column> get primaryKey => {householdId, entity, recordId};
}

class LocalInventoryRecords extends Table {
  TextColumn get householdId => text()();
  TextColumn get entity => text()();
  TextColumn get recordId => text()();
  TextColumn get details => text()();

  @override
  Set<Column> get primaryKey => {householdId, entity, recordId};
}

class LocalTaskRecords extends Table {
  TextColumn get householdId => text()();
  TextColumn get recordId => text()();
  TextColumn get details => text()();

  @override
  Set<Column> get primaryKey => {householdId, recordId};
}

@DriftDatabase(
  tables: [
    Outbox,
    SyncCursors,
    LocalScope,
    LocalProducts,
    LocalShoppingLists,
    LocalShoppingItems,
    LocalRecurringRules,
    LocalShoppingSessions,
    LocalFoodRecords,
    LocalFinanceRecords,
    LocalInventoryRecords,
    LocalTaskRecords,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(localProducts);
        await m.createTable(localShoppingLists);
        await m.createTable(localShoppingItems);
        await m.createTable(localRecurringRules);
        await m.createTable(localShoppingSessions);
      }
      if (from < 3) await m.createTable(localFoodRecords);
      if (from < 4) await m.createTable(localFinanceRecords);
      if (from < 5) await m.createTable(localInventoryRecords);
      if (from < 6) await m.createTable(localTaskRecords);
    },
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
