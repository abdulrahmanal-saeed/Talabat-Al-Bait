import 'finance_records.dart';

class FinanceDateSummary {
  FinanceDateSummary(
    FinanceSnapshot snapshot,
    DateTime first,
    DateTime last,
    String currency,
  ) {
    final start = financeDate(first);
    final end = financeDate(last);
    if (start.compareTo(end) > 0) throw ArgumentError('Inverted finance range');
    final adjustments = <String, int>{};
    for (final record in snapshot.records) {
      if (record.entity != FinanceEntity.adjustment) continue;
      if (record.details['expense_id'] case final String id) {
        adjustments.update(
          id,
          (old) => old + record.amountMinor,
          ifAbsent: () => record.amountMinor,
        );
      }
    }
    final days = <String, int>{};
    var confirmed = 0;
    for (final record in snapshot.records) {
      if (record.entity != FinanceEntity.expense ||
          record.details['currency'] != currency ||
          record.details['purchased_on'] is! String) {
        continue;
      }
      final day = record.details['purchased_on'] as String;
      if (day.compareTo(start) < 0 || day.compareTo(end) > 0) continue;
      confirmed++;
      final amount = record.amountMinor + (adjustments[record.id] ?? 0);
      days.update(day, (old) => old + amount, ifAbsent: () => amount);
    }
    expenseCount = confirmed;
    netMinor = days.values.fold(0, (old, sum) => old + sum);
    final labels = days.keys.toList()..sort();
    recordedDays = List.unmodifiable([
      for (final day in labels) (day: DateTime.parse(day), minor: days[day]!),
    ]);
  }

  late final int expenseCount;
  late final int netMinor;
  late final List<({DateTime day, int minor})> recordedDays;
}
