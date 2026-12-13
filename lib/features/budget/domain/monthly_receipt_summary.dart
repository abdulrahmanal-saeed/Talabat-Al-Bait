import 'finance_records.dart';

/// Counts recorded receipts independent of the expense's accounting date.
class MonthlyReceiptSummary {
  MonthlyReceiptSummary(
    FinanceSnapshot snapshot,
    DateTime month,
    String currency,
  ) {
    var receipts = 0;
    var lines = 0;
    final prefix = financeDate(month).substring(0, 7);
    for (final row in snapshot.records) {
      if (row.entity != FinanceEntity.receipt ||
          row.details['currency'] != currency) {
        continue;
      }
      final date = row.details['receipt_date'] ?? row.details['purchased_on'];
      if (date is! String || !date.startsWith('$prefix-')) continue;
      receipts++;
      final items = row.details['items'];
      if (items is List) lines += items.length;
    }
    receiptCount = receipts;
    lineCount = lines;
  }

  late final int receiptCount;
  late final int lineCount;
}
