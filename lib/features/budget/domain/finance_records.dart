import '../../../core/money/money.dart';

typedef FinanceJson = Map<String, dynamic>;

enum FinanceEntity {
  expense('amount_minor'),
  adjustment('delta_minor'),
  receipt('total_minor'),
  budget('limit_minor');

  const FinanceEntity(this.amountField);
  final String amountField;
}

class FinanceRecord {
  const FinanceRecord(this.entity, this.id, this.amountMinor, this.details);

  final FinanceEntity entity;
  final String id;
  final int amountMinor;
  final FinanceJson details;
}

class MonthLedger {
  const MonthLedger(
    this.currency,
    this.expenses,
    this.adjustments,
    this.budgets,
  );

  final String currency;
  final List<FinanceRecord> expenses;
  final Map<String, int> adjustments;
  final List<FinanceRecord> budgets;

  int effectiveMinor(FinanceRecord expense) =>
      expense.amountMinor + (adjustments[expense.id] ?? 0);

  Money spending([String? category]) => Money.fromMinor(
    expenses
        .where(
          (expense) =>
              category == null || expense.details['category'] == category,
        )
        .fold(0, (sum, expense) => sum + effectiveMinor(expense)),
    currency: currency,
  );
}

class FinanceIssue {
  const FinanceIssue(this.id, this.action, this.reason, this.parameters);
  final String id;
  final String action;
  final String reason;
  final FinanceJson parameters;
}

enum CheckoutSyncState { pending, needsAttention }

class FinanceSnapshot {
  const FinanceSnapshot({
    this.records = const [],
    this.pendingPurchases = const [],
    this.pending = 0,
    this.needsAttention = false,
    this.rejectedOperation,
    this.issue,
    this.checkouts = const {},
    this.pendingOffers = 0,
    this.rejectedOffers = 0,
  });

  final List<FinanceRecord> records;
  final List<FinanceJson> pendingPurchases;
  final int pending;
  final bool needsAttention;
  final String? rejectedOperation;
  final FinanceIssue? issue;
  final Map<String, CheckoutSyncState> checkouts;
  final int pendingOffers;
  final int rejectedOffers;

  Set<String> get currencies => {
    for (final record in records)
      if (record.details['currency'] case final String currency) currency,
  };

  MonthLedger month(DateTime month, String currency) {
    final prefix = financeDate(month).substring(0, 7);
    final expenses =
        records
            .where(
              (record) =>
                  record.entity == FinanceEntity.expense &&
                  record.details['currency'] == currency &&
                  (record.details['purchased_on'] as String).startsWith(prefix),
            )
            .toList()
          ..sort(
            (a, b) => (b.details['purchased_on'] as String).compareTo(
              a.details['purchased_on'] as String,
            ),
          );
    final adjustments = <String, int>{};
    for (final row in records.where(
      (row) => row.entity == FinanceEntity.adjustment,
    )) {
      final expenseId = row.details['expense_id'] as String;
      adjustments.update(
        expenseId,
        (total) => total + row.amountMinor,
        ifAbsent: () => row.amountMinor,
      );
    }
    final budgets = records
        .where(
          (record) =>
              record.entity == FinanceEntity.budget &&
              record.details['currency'] == currency &&
              (record.details['month_start'] as String).startsWith(prefix),
        )
        .toList();
    return MonthLedger(currency, expenses, adjustments, budgets);
  }
}

String financeDate(DateTime day) => day.toIso8601String().substring(0, 10);
