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
    final stores = <String?, int>{};
    final categories = <String?, int>{};
    final recorders = <String?, int>{};
    final storeByReceipt = {
      for (final record in snapshot.records)
        if (record.entity == FinanceEntity.receipt &&
            record.details['currency'] == currency)
          record.id: _nonempty(record.details['store']),
    };
    for (final expense in ledger.expenses) {
      final net = ledger.effectiveMinor(expense);
      _add(categories, _nonempty(expense.details['category']), net);
      _add(stores, storeByReceipt[expense.details['receipt_id']], net);
      _add(recorders, _nonempty(expense.details['created_by']), net);
    }
    byCategory = _sorted(categories);
    byStore = _sorted(stores);
    byRecorder = _sorted(recorders);
  }

  static String? _nonempty(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static void _add(Map<String?, int> groups, String? key, int minor) =>
      groups.update(key, (total) => total + minor, ifAbsent: () => minor);

  static Map<String?, int> _sorted(Map<String?, int> groups) =>
      Map.unmodifiable(
        Map.fromEntries(
          groups.entries.toList()..sort((a, b) {
            final bySpend = b.value.compareTo(a.value);
            return bySpend != 0
                ? bySpend
                : (a.key ?? '').compareTo(b.key ?? '');
          }),
        ),
      );

  final DateTime month;
  final String currency;
  late final int expenseCount;
  late final int spentMinor;
  late final int? previousMinor;
  late final int? limitMinor;
  late final Map<String?, int> byCategory;
  late final Map<String?, int> byStore;
  late final Map<String?, int> byRecorder;

  /// Integer percent, rounded to nearest whole percent, ties away from zero.
  /// Do not turn a missing ledger or absent limit into 0%.
  BigInt? get utilizationPercent {
    final limit = limitMinor;
    if (expenseCount == 0 || limit == null || limit <= 0) return null;
    final divisor = BigInt.from(limit);
    final scaled = BigInt.from(spentMinor).abs() * BigInt.from(100);
    final rounded = (scaled + divisor ~/ BigInt.two) ~/ divisor;
    return spentMinor < 0 ? -rounded : rounded;
  }

  int? get remainingMinor =>
      limitMinor == null ? null : limitMinor! - spentMinor;
  int? get previousDifferenceMinor => previousMinor == null || expenseCount == 0
      ? null
      : spentMinor - previousMinor!;
}
