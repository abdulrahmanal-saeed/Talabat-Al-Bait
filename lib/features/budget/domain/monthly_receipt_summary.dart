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
    final shops = <String, int>{};
    final products = <String, int>{};
    final prefix = financeDate(month).substring(0, 7);
    for (final row in snapshot.records) {
      if (row.entity != FinanceEntity.receipt ||
          row.details['currency'] != currency) {
        continue;
      }
      final date = row.details['receipt_date'] ?? row.details['purchased_on'];
      if (date is! String || !date.startsWith('$prefix-')) continue;
      receipts++;
      if (_name(row.details['store']) case final String store) {
        shops.update(store, (count) => count + 1, ifAbsent: () => 1);
      }
      final items = row.details['items'];
      if (items is List) {
        lines += items.length;
        final distinct = {
          for (final line in items)
            if (line case {'name': final Object? name})
              if (_name(name) case final String product) product,
        };
        for (final name in distinct) {
          products.update(name, (count) => count + 1, ifAbsent: () => 1);
        }
      }
    }
    receiptCount = receipts;
    lineCount = lines;
    storeFrequency = _ordered(shops);
    productFrequency = _ordered(products);
  }

  static String? _name(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  static List<MapEntry<String, int>> _ordered(Map<String, int> counts) =>
      List.unmodifiable(
        counts.entries.toList()..sort((a, b) {
          final count = b.value.compareTo(a.value);
          return count == 0 ? a.key.compareTo(b.key) : count;
        }),
      );

  late final List<MapEntry<String, int>> storeFrequency;
  late final List<MapEntry<String, int>> productFrequency;
  late final int receiptCount;
  late final int lineCount;

  /// Distinct recorded labels, not catalog identities or quantities.
  int get namedProductCount => productFrequency.length;
}
