import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/errors/app_failure.dart';
import 'package:talabatalbeit/core/money/money.dart';
import 'package:talabatalbeit/features/budget/data/finance_api.dart';
import 'package:talabatalbeit/features/budget/data/finance_repository.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';

class _FinanceServer implements FinanceApi {
  final applied = <String>{};
  final requests = <String>[];
  final feed = <FinanceChange>[];
  bool offline = false;
  bool loseAcknowledgement = false;

  @override
  Future<void> submit(String function, FinanceJson parameters) async {
    if (offline) throw const NetworkFailure();
    final operation = parameters['p_operation'] as String;
    requests.add(operation);
    if (!applied.add(operation)) return;
    final data = parameters['p_purchase'] as FinanceJson;
    final amount = Money.parse(data['amount'] as String);
    feed.add(
      FinanceChange(
        feed.length + 1,
        FinanceRecord(FinanceEntity.expense, operation, amount.minor, {
          ...data,
          'purchase_key': parameters['p_purchase_key'],
        }),
      ),
    );
    if (loseAcknowledgement) {
      loseAcknowledgement = false;
      throw const NetworkFailure();
    }
  }

  @override
  Future<List<FinanceChange>> changes(String household, int after) async {
    if (offline) throw const NetworkFailure();
    return feed.where((change) => change.id > after).take(1).toList();
  }
}

void main() {
  test(
    'Drift v4 creates the ledger cache without removing v3 food rows',
    () async {
      final temp = await Directory.systemTemp.createTemp('finance_migration');
      addTearDown(() => temp.delete(recursive: true));
      final file = File('${temp.path}/v3.sqlite');
      final previous = sqlite3.open(file.path);
      previous.execute('''
      create table local_food_records (
        household_id text not null, entity text not null, record_id text not null,
        payload text not null, primary key (household_id, entity, record_id)
      );
      insert into local_food_records values ('home','entry','idea','{}');
      pragma user_version=3;
    ''');
      previous.close();
      final db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);
      expect(await db.select(db.localFinanceRecords).get(), isEmpty);
      expect(
        (await db.select(db.localFoodRecords).getSingle()).recordId,
        'idea',
      );
    },
  );

  test(
    'Arabic and Western amounts enter the exact same integer representation',
    () {
      expect(Money.parseLocalized('١٢٣٫٤٥').minor, 12345);
      expect(Money.parseLocalized('۱۲۳,۴۵').minor, 12345);
      expect(Money.parseLocalized('-0.09').minor, -9);
      expect(() => Money.parseLocalized('١٫٢٣٤'), throwsFormatException);
    },
  );

  test('monthly spending excludes future days and other currencies and adds only audited deltas', () {
    const snapshot = FinanceSnapshot(
      records: [
        FinanceRecord(FinanceEntity.expense, 'today', 10010, {
          'currency': 'AED',
          'category': 'groceries',
          'purchased_on': '2026-12-31',
        }),
        FinanceRecord(FinanceEntity.adjustment, 'refund', -2025, {
          'expense_id': 'today',
        }),
        FinanceRecord(FinanceEntity.adjustment, 'correction', 15, {
          'expense_id': 'today',
        }),
        FinanceRecord(FinanceEntity.expense, 'later', 900, {
          'currency': 'AED',
          'category': 'groceries',
          'purchased_on': '2027-01-01',
        }),
        FinanceRecord(FinanceEntity.expense, 'different currency', 508, {
          'currency': 'USD',
          'purchased_on': '2026-12-01',
        }),
      ],
    );
    final month = snapshot.month(DateTime(2026, 12), 'AED');
    expect(month.spending().minor, 8000);
    expect(month.spending('groceries').minor, 8000);
    expect(snapshot.month(DateTime(2026, 12), 'USD').spending().minor, 508);
    expect(snapshot.records.first.amountMinor, 10010);
  });

  test('a pending expense survives a restart and lost ack without inflating spending', () async {
    final temp = await Directory.systemTemp.createTemp('finance_test');
    addTearDown(() => temp.delete(recursive: true));
    final file = File('${temp.path}/finance.sqlite');
    final server = _FinanceServer()..offline = true;
    var db = AppDatabase(NativeDatabase(file));
    var repository = FinanceRepository(db, server, 'household', 'actor');
    final month = DateTime(2026, 12);
    await repository.addPurchase(
      amount: Money.parseLocalized('١٠٫٢٥'),
      date: month,
      label: 'Groceries',
    );
    expect(await repository.sync(), isFalse);
    final pending = await repository.watch().first;
    expect(pending.pendingPurchases.single['amount'], '10.25');
    expect(pending.month(month, 'AED').spending().minor, 0);
    final operation = (await db.select(db.outbox).getSingle()).opId;
    repository.dispose();
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    repository = FinanceRepository(db, server, 'household', 'actor');
    expect((await repository.watch().first).pending, 1);
    expect(
      await FinanceRepository(
        db,
        server,
        'household',
        'different actor',
      ).watch().first,
      isA<FinanceSnapshot>().having(
        (snapshot) => snapshot.pending,
        'pending',
        0,
      ),
    );
    server
      ..offline = false
      ..loseAcknowledgement = true;
    expect(await repository.sync(), isFalse);
    expect(await repository.sync(), isTrue);
    expect(server.requests, [operation, operation]);
    final confirmed = await repository.watch().first;
    expect(confirmed.pendingPurchases, isEmpty);
    expect(confirmed.month(month, 'AED').spending().minor, 1025);
    expect((await db.select(db.localFinanceRecords).getSingle()).minor, 1025);
  });
}
