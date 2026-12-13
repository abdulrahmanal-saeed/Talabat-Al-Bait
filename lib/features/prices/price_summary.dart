/// Summary of the exact displayed rates for one product, currency and unit.
/// The server returns rows latest first and rates rounded to minor units.
class PriceSummary {
  PriceSummary._({
    required this.count,
    required this.latest,
    required this.low,
    required this.high,
    required this.average,
    required this.lowStore,
  });

  static PriceSummary? fromRows(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) return null;
    final latest = BigInt.parse(rows.first['normalized_minor'] as String);
    var low = latest;
    var high = latest;
    var sum = BigInt.zero;
    final lowStores = <String?>{};
    for (final row in rows) {
      final rate = BigInt.parse(row['normalized_minor'] as String);
      sum += rate;
      if (rate > high) high = rate;
      if (rate < low) {
        low = rate;
        lowStores.clear();
      }
      if (rate == low) {
        final store = (row['store'] as String?)?.trim();
        lowStores.add(store == null || store.isEmpty ? null : store);
      }
    }
    final count = BigInt.from(rows.length);
    return PriceSummary._(
      count: rows.length,
      latest: latest,
      low: low,
      high: high,
      average: (sum * BigInt.two + count) ~/ (count * BigInt.two),
      // Do not name one winner when prices tied or the store is unknown.
      lowStore: lowStores.length == 1 ? lowStores.single : null,
    );
  }

  final int count;
  final BigInt latest;
  final BigInt low;
  final BigInt high;
  final BigInt average;
  final String? lowStore;
}
