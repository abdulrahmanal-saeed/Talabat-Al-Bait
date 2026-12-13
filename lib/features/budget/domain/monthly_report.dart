import 'finance_records.dart';

/// A read-only view of the confirmed ledger already available on this device.
/// Amounts from different currencies and drafts never enter the same summary.
class MonthlyReport {
  MonthlyReport(FinanceSnapshot snapshot, this.month, this.currency) {
    final ledger = snapshot.month(month, currency);
    final previous = snapshot.month(
      DateTime(month.year, month.month - 1),
      currency,
    );
    expenseCount = ledger.expenses.length;
    spentMinor = ledger.spending().minor;
    previousMinor = previous.expenses.isEmpty
        ? null
        : previous.spending().minor;
    limitMinor = ledger.budgets
        .where((row) => row.details['category'] == '')
        .firstOrNull
        ?.amountMinor;
    final categories = <String?, int>{};
    for (final expense in ledger.expenses) {
      final label = expense.details['category'] as String?;
      categories.update(
        label == '' ? null : label,
        (total) => total + ledger.effectiveMinor(expense),
        ifAbsent: () => ledger.effectiveMinor(expense),
      );
    }
    byCategory = Map.unmodifiable(
      Map.fromEntries(
        categories.entries.toList()..sort((a, b) {
          final bySpend = b.value.compareTo(a.value);
          return bySpend != 0 ? bySpend : (a.key ?? '').compareTo(b.key ?? '');
        }),
      ),
    );
  }

  final DateTime month;
  final String currency;
  late final int expenseCount;
  late final int spentMinor;
  late final int? previousMinor;
  late final int? limitMinor;
  late final Map<String?, int> byCategory;

  int? get remainingMinor =>
      limitMinor == null ? null : limitMinor! - spentMinor;
  int? get previousDifferenceMinor => previousMinor == null || expenseCount == 0
      ? null
      : spentMinor - previousMinor!;
}
