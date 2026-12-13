import 'finance_records.dart';

/// Compares January through the selected month against the same months one
/// year earlier. Rows without confirmed purchases are unknown, not zero.
class AnnualComparison {
  AnnualComparison(
    FinanceSnapshot snapshot,
    DateTime through,
    String currency,
  ) {
    final totals = <(int, int), int>{};
    final adjustments = <String, int>{};
    for (final record in snapshot.records) {
      if (record.entity != FinanceEntity.adjustment) continue;
      final id = record.details['expense_id'] as String;
      adjustments.update(
        id,
        (sum) => sum + record.amountMinor,
        ifAbsent: () => record.amountMinor,
      );
    }
    for (final record in snapshot.records) {
      if (record.entity != FinanceEntity.expense ||
          record.details['currency'] != currency) {
        continue;
      }
      final date = DateTime.tryParse(record.details['purchased_on'] as String);
      if (date == null ||
          date.month > through.month ||
          (date.year != through.year && date.year != through.year - 1)) {
        continue;
      }
      final net = record.amountMinor + (adjustments[record.id] ?? 0);
      totals.update(
        (date.year, date.month),
        (sum) => sum + net,
        ifAbsent: () => net,
      );
    }
    months = List.unmodifiable([
      for (var month = 1; month <= through.month; month++)
        (
          month: month,
          current: totals[(through.year, month)],
          prior: totals[(through.year - 1, month)],
        ),
    ]);
  }

  late final List<({int month, int? current, int? prior})> months;
}
