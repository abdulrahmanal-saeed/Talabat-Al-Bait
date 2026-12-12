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
  final payloads = <FinanceJson>[];
  final feed = <FinanceChange>[];
  bool offline = false;
  bool loseAcknowledgement = false;
  bool reject = false;
  String? rejectedLabel;

  @override
  Future<void> submit(String function, FinanceJson parameters) async {
    if (offline) throw const NetworkFailure();
    final operation = parameters['p_operation'] as String;
    requests.add(operation);
    payloads.add(parameters);
    final data = parameters['p_purchase'] as FinanceJson;
    if (reject || data['label'] == rejectedLabel) {
      throw const BackendFailure('finance_rejected_conflict');
    }
    if (!applied.add(operation)) return;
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
  test('without a configured backend expenses never enter the queue', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = FinanceRepository(db, null, 'device_local', 'device_local');
    expect(repo.supportsWrites, isFalse);
    await expectLater(
      repo.addPurchase(
        amount: Money.parse('1.00'),
        date: DateTime(2026, 12),
        label: 'Test',
      ),
      throwsA(isA<ValidationFailure>()),
    );
    expect(await db.select(db.outbox).get(), isEmpty);
  });

  test(
    'cancelling a rejected draft preserves it and unblocks unrelated purchases',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final server = _FinanceServer()..rejectedLabel = 'Rejected';
      final repo = FinanceRepository(db, server, 'household', 'actor');
      final month = DateTime(2026, 12);
      await repo.addPurchase(
        amount: Money.parse('99.00'),
        date: month,
        label: 'Rejected',
      );
      await repo.addPurchase(
        amount: Money.parse('2.00'),
        date: month,
        label: 'Groceries',
      );
      expect(await repo.sync(), isFalse);
      final operation = (await repo.watch().first).rejectedOperation!;
      final otherActor = FinanceRepository(db, server, 'household', 'other');
      await expectLater(
        otherActor.cancelRejected(operation),
        throwsA(isA<StorageFailure>()),
      );
      await repo.cancelRejected(operation);
      expect(await repo.sync(), isTrue);
      final saved = await repo.watch().first;
      expect(saved.month(month, 'AED').spending().minor, 200);
      expect(saved.pending, 0);
      final archived = await db.select(db.outbox).getSingle();
      expect(archived.opId, operation);
      expect(archived.status, 'cancelled');
      expect(archived.payload, contains('Rejected'));
    },
  );

  test(
    'a retried expense with lost acknowledgement cannot be cancelled',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final server = _FinanceServer()..reject = true;
      final repo = FinanceRepository(db, server, 'household', 'actor');
      final month = DateTime(2026, 12);
      await repo.addPurchase(
        amount: Money.parse('2.00'),
        date: month,
        label: 'Groceries',
      );
      expect(await repo.sync(), isFalse);
      final operation = (await repo.watch().first).rejectedOperation!;
      server
        ..reject = false
        ..loseAcknowledgement = true;
      expect(await repo.sync(retryRejected: true), isFalse);
      expect((await repo.watch().first).rejectedOperation, isNull);
      await expectLater(
        repo.cancelRejected(operation),
        throwsA(isA<StorageFailure>()),
      );
      expect(await repo.sync(), isTrue);
      expect(server.requests, [operation, operation, operation]);
      expect(server.feed, hasLength(1));
    },
  );
  test('checkout waits for Market, survives restart, and replays the same receipt and operation', () async {
    final temp = await Directory.systemTemp.createTemp('checkout_retry');
    addTearDown(() => temp.delete(recursive: true));
    final file = File('${temp.path}/checkout.sqlite');
    final server = _FinanceServer();
    var dependenciesReady = false;
    var refreshes = 0;
    var db = AppDatabase(NativeDatabase(file));
    FinanceRepository open(AppDatabase database) => FinanceRepository(
      database,
      server,
      'home',
      'actor',
      prepareCheckout: () async => dependenciesReady,
      refreshCheckout: () async {
        refreshes++;
      },
    );
    var repository = open(db);
    final date = DateTime(2026, 12, 13);
    Future<void> queue() => repository.checkout(
      sessionId: 'trip',
      amount: Money.parseLocalized('٤٢٫٣٧'),
      date: date,
      label: 'Groceries',
      receipt: {'store': 'Market', 'items': <FinanceJson>[]},
    );
    await Future.wait([queue(), queue()]);
    expect((await db.select(db.outbox).get()).length, 1);
    expect((await repository.watch().first).checkouts, {
      'trip': CheckoutSyncState.pending,
    });
    expect(await repository.sync(), isFalse);
    expect(server.requests, isEmpty);
    repository.dispose();
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    repository = open(db);
    dependenciesReady = true;
    server.loseAcknowledgement = true;
    expect(await repository.sync(), isFalse);
    expect(refreshes, 0);
    await queue();
    expect(await repository.sync(), isTrue);
    expect(refreshes, 1);
    expect(server.applied, hasLength(1));
    expect(server.payloads, hasLength(2));
    final sent = server.payloads.first;
    expect(server.payloads.last, sent);
    expect(sent['p_finalize_session'], true);
    expect(sent['p_shopping_session_id'], 'trip');
    expect(sent['p_purchase_key'], 'trip');
    expect((sent['p_purchase'] as FinanceJson)['amount'], '42.37');
    expect((sent['p_receipt'] as FinanceJson)['id'], isNotEmpty);
    expect((await repository.watch().first).checkouts, isEmpty);
    expect(
      (await repository.watch().first).month(date, 'AED').spending().minor,
      4237,
    );
  });

  test(
    'separate phones derive the same receipt ID for the same session',
    () async {
      final payloads = <FinanceJson>[];
      for (final actor in ['one', 'two']) {
        final db = AppDatabase(NativeDatabase.memory());
        final server = _FinanceServer();
        final repo = FinanceRepository(
          db,
          server,
          'home',
          actor,
          prepareCheckout: () async => true,
        );
        await repo.checkout(
          sessionId: 'trip',
          amount: Money.parse('2.00'),
          date: DateTime(2026, 12, 13),
          label: 'Groceries',
          receipt: {'store': 'Market'},
        );
        expect(await repo.sync(), isTrue);
        payloads.add(server.payloads.single);
        await db.close();
      }
      expect(payloads.first['p_receipt'], payloads.last['p_receipt']);
      expect(
        payloads.first['p_operation'],
        isNot(payloads.last['p_operation']),
      );
    },
  );

  test('receipt-first checkout submits the selected receipt ID without recreating its metadata', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final server = _FinanceServer();
    final repo = FinanceRepository(
      db,
      server,
      'home',
      'actor',
      prepareCheckout: () async => true,
    );
    await repo.checkout(
      sessionId: 'trip',
      amount: Money.parse('2.00'),
      date: DateTime(2026, 12, 13),
      label: 'Groceries',
      existingReceiptId: 'existing',
    );
    expect(await repo.sync(), isTrue);
    expect(server.payloads.single['p_receipt'], {'id': 'existing'});
  });
  test('receipt correction persists its original revision and request through reconnect and lost ack', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final server = _ReceiptServer()..offline = true;
    var repo = FinanceRepository(db, server, 'home', 'actor');
    await repo.correctReceipt(
      receiptId: 'receipt',
      expectedRevision: 0,
      store: ' Updated ',
      receiptDate: DateTime(2027, 1, 1),
      reason: 'Printed date',
    );
    expect(await repo.sync(), false);
    repo.dispose();
    repo = FinanceRepository(db, server, 'home', 'actor');
    server
      ..offline = false
      ..loseAck = true;
    expect(await repo.sync(), false);
    expect((await repo.watch().first).issue, isNull);
    expect(await repo.sync(), true);
    expect(server.requests, hasLength(2));
    expect(server.requests.last, server.requests.first);
    expect(server.requests.first['p_expected_revision'], 0);
    expect(server.requests.first['p_store'], 'Updated');
    expect(server.requests.first['p_receipt_date'], '2027-01-01');
    expect(server.applied, hasLength(1));
    expect((await repo.watch().first).records.single.amountMinor, 4237);
  });

  test('a stale correction exposes the attempted change and current receipt without changing totals', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final server = _ReceiptServer()..revision = 1;
    server.feed.add(
      const FinanceChange(
        1,
        FinanceRecord(FinanceEntity.expense, 'confirmed', 4237, {
          'label': 'Confirmed groceries',
          'currency': 'AED',
          'purchased_on': '2026-12-13',
        }),
      ),
    );
    final repo = FinanceRepository(db, server, 'home', 'actor');
    await repo.correctReceipt(
      receiptId: 'receipt',
      expectedRevision: 0,
      store: 'Draft',
      receiptDate: DateTime(2026, 12, 13),
      reason: 'Check date',
    );
    expect(await repo.sync(), false);
    final snapshot = await repo.watch().first;
    final issue = snapshot.issue!;
    expect(issue.reason, 'finance_rejected_stale_receipt');
    expect(issue.action, 'correct_receipt_metadata');
    expect(issue.parameters['p_store'], 'Draft');
    expect(server.applied, isEmpty);
    final period = DateTime(2026, 12);
    expect(snapshot.month(period, 'AED').spending().minor, 4237);
    await repo.cancelRejected(issue.id);
    final after = await repo.watch().first;
    expect(after.issue, isNull);
    expect(after.records.single.id, 'confirmed');
    expect(after.month(period, 'AED').spending().minor, 4237);
    expect((await db.select(db.outbox).getSingle()).status, 'cancelled');
  });
}

class _ReceiptServer implements FinanceApi {
  bool offline = false;
  bool loseAck = false;
  int revision = 0;
  final applied = <String>{};
  final requests = <FinanceJson>[];
  final feed = <FinanceChange>[];

  @override
  Future<void> submit(String function, FinanceJson parameters) async {
    if (offline) throw const NetworkFailure();
    expect(function, 'correct_receipt_metadata');
    requests.add(parameters);
    final id = parameters['p_operation'] as String;
    if (applied.contains(id)) return;
    if (parameters['p_expected_revision'] != revision) {
      throw const BackendFailure('finance_rejected_stale_receipt');
    }
    applied.add(id);
    revision++;
    feed.add(
      FinanceChange(
        revision,
        FinanceRecord(FinanceEntity.receipt, 'receipt', 4237, {
          'store': parameters['p_store'],
          'receipt_date': parameters['p_receipt_date'],
          'metadata_revision': revision,
        }),
      ),
    );
    if (loseAck) throw const NetworkFailure();
  }

  @override
  Future<List<FinanceChange>> changes(String household, int after) async =>
      feed.where((item) => item.id > after).toList();
}
