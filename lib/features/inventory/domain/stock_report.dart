import 'inventory_records.dart';

/// This is a current stock snapshot, not a historical month-end inventory.
class StockReport {
  StockReport(InventorySnapshot data, DateTime localToday) {
    var expiring = 0;
    var expired = 0;
    var undated = 0;
    final day = DateTime.utc(localToday.year, localToday.month, localToday.day);
    final today = inventoryDate(day);
    final week = inventoryDate(day.add(const Duration(days: 7)));
    for (final batch in data.batches) {
      if (batch.quantity <= 0) continue;
      final expiry = batch.expiry;
      if (expiry == null) {
        undated++;
      } else if (expiry.compareTo(today) < 0) {
        expired++;
      } else if (expiry.compareTo(week) <= 0) {
        expiring++;
      }
    }
    due = expiring;
    past = expired;
    noDate = undated;
  }

  late final int due;
  late final int past;
  late final int noDate;
}
