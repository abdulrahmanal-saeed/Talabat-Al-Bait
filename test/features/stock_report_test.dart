import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/inventory/domain/inventory_records.dart';
import 'package:talabatalbeit/features/inventory/domain/stock_report.dart';

void main() {
  test('counts positive batches by calendar date, not quantity or number of products', () {
    final summary = StockReport(
      const InventorySnapshot(
        [],
        [
          InventoryBatch('past', 'same', 2000, '2027-01-29', 1),
          InventoryBatch('today', 'same', 1500, '2027-01-30', 1),
          InventoryBatch('edge', 'same', 200, '2027-02-06', 1),
          InventoryBatch('later', 'same', 1000, '2027-02-07', 1),
          InventoryBatch('unknown', 'same', 1000, null, 1),
          InventoryBatch('depleted', 'same', 0, '2027-02-01', 1),
        ],
        [],
        initialSyncComplete: true,
      ),
      DateTime(2027, 1, 30, 23, 59),
    );
    expect(summary.past, 1);
    expect(summary.due, 2);
    expect(summary.noDate, 1);
  });
}
