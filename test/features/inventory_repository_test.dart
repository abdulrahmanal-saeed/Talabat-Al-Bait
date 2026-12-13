import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/errors/app_failure.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_api.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_repository.dart';
import 'package:talabatalbeit/features/inventory/domain/inventory_records.dart';

class _Server implements InventoryApi {
  final feed = <InventoryChange>[];
  final calls = <InventoryJson>[];
  final applied = <String>{};
  bool offline = false;
  bool loseResponse = false;
  bool stale = false;

  @override
  Future<void> submit(String function, InventoryJson parameters) async {
    if (offline) throw const NetworkFailure();
    calls.add({...parameters});
    if (stale) throw const BackendFailure('stale');
    if (!applied.add(parameters['p_operation'] as String)) return;
    final payload = parameters['p_item'] as InventoryJson;
    feed.add(
      InventoryChange(feed.length + 1, 'item', payload['id'] as String, {
        ...payload,
        'household_id': parameters['p_household'],
      }),
    );
    if (loseResponse) {
      loseResponse = false;
      throw const NetworkFailure();
    }
  }

  @override
  Future<List<InventoryChange>> changes(String household, int after) async {
    if (offline) throw const NetworkFailure();
    return feed.where((change) => change.id > after).take(1).toList();
  }

  @override
  Future<List<InventoryMovement>> movements(
    String household,
    String item,
  ) async => [];
}

void main() {
  test('Drift v5 adds inventory without changing saved finance rows', () async {
    final temp = await Directory.systemTemp.createTemp('inventory-migration');
    addTearDown(() => temp.delete(recursive: true));
    final file = File('${temp.path}/v4.sqlite');
    final previous = sqlite3.open(file.path);
    previous.execute("""
      create table local_finance_records (
        household_id text not null, entity text not null, record_id text not null,
        minor integer not null, details text not null,
        primary key (household_id, entity, record_id)
      );
      insert into local_finance_records values ('home','expense','r1',4237,'{}');
      pragma user_version=4;
      """);
    previous.close();
    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await db.select(db.localInventoryRecords).get(), isEmpty);
    expect((await db.select(db.localFinanceRecords).getSingle()).minor, 4237);
  });

  test('quantities are exact and accept Arabic digits without rounding', () {
    expect(parseThousandths('٩٩٩٩٩٩٩٩٩٫٩٩٩'), 999999999999);
    expect(parseThousandths('۰٫۰۱'), 10);
    expect(parseThousandths('1.0001'), isNull);
    expect(parseThousandths('1,000'), isNull);
    expect(formatThousandths(-1250), '-1.25');
  });

  test(
    'offline restart and a lost acknowledgement replay the same request',
    () async {
      final temp = await Directory.systemTemp.createTemp('inventory-restart');
      addTearDown(() => temp.delete(recursive: true));
      final file = File('${temp.path}/inventory.sqlite');
      final api = _Server()..offline = true;
      var db = AppDatabase(NativeDatabase(file));
      var repo = InventoryRepository(db, api, 'home', 'actor');
      await repo.addItem('Rice', 'kg');
      expect(await repo.sync(), isFalse);
      final original = (await repo.watch().first).pending.single;
      expect((await repo.watch().first).items, isEmpty);
      repo.dispose();
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);
      repo = InventoryRepository(db, api, 'home', 'actor');
      expect((await repo.watch().first).pending.single.id, original.id);
      api
        ..offline = false
        ..loseResponse = true;
      expect(await repo.sync(), isFalse);
      expect((await repo.watch().first).pending.single.id, original.id);
      expect(await repo.sync(), isTrue);
      final confirmed = await repo.watch().first;
      expect(confirmed.pending, isEmpty);
      expect(confirmed.items.single.name, 'Rice');
      expect(confirmed.initialSyncComplete, isTrue);
      expect(api.applied, {original.id});
      expect(api.calls, hasLength(2));
      expect(api.calls.first, api.calls.last);
    },
  );

  test('verified rejection can be dismissed, unknown writes cannot', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final api = _Server()..stale = true;
    final repo = InventoryRepository(db, api, 'home', 'actor');
    await repo.correct(
      const InventoryBatch('batch', 'item', 1000, null, 1),
      500,
      null,
    );
    final draft = (await repo.watch().first).pending.single;
    await expectLater(
      repo.dismissRejected(draft.id),
      throwsA(isA<StorageFailure>()),
    );
    expect(await repo.sync(), isFalse);
    expect((await repo.watch().first).pending.single.rejection, 'stale');
    expect(await repo.sync(), isFalse);
    expect(api.calls, hasLength(1));
    await repo.dismissRejected(draft.id);
    expect((await repo.watch().first).pending, isEmpty);
  });

  test(
    'a different actor or household cannot see or submit a queued draft',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final api = _Server();
      final repo = InventoryRepository(db, api, 'home', 'actor');
      await repo.addItem('Rice', 'kg');
      for (final (house, actor) in [('home', 'other'), ('other', 'actor')]) {
        final other = InventoryRepository(db, api, house, actor);
        expect((await other.watch().first).pending, isEmpty);
        expect(await other.sync(), isTrue);
      }
      expect(api.calls, isEmpty);
      expect((await repo.watch().first).pending, hasLength(1));
    },
  );
}
