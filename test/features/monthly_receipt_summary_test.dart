import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';
import 'package:talabatalbeit/features/budget/domain/monthly_receipt_summary.dart';

void main() {
  test('counts synchronized receipts by corrected date and currency, and counts lines not units', () {
    const data = FinanceSnapshot(
      records: [
        FinanceRecord(FinanceEntity.receipt, 'a', 1000, {
          'purchased_on': '2026-12-31',
          'receipt_date': '2027-01-01',
          'currency': 'AED',
          'items': [
            {'quantity': '10'},
            {'quantity': '1.5'},
          ],
        }),
        FinanceRecord(FinanceEntity.receipt, 'b', 1000, {
          'purchased_on': '2027-01-31',
          'currency': 'AED',
          'items': [],
        }),
        FinanceRecord(FinanceEntity.receipt, 'c', 1000, {
          'purchased_on': '2027-01-31',
          'receipt_date': '2027-02-01',
          'currency': 'AED',
          'items': [
            {'quantity': '1'},
          ],
        }),
        FinanceRecord(FinanceEntity.receipt, 'd', 500, {
          'purchased_on': '2027-01-31',
          'currency': 'USD',
          'items': [
            {'quantity': '1'},
          ],
        }),
        FinanceRecord(FinanceEntity.expense, 'e', 1000, {
          'purchased_on': '2027-01-02',
          'currency': 'AED',
        }),
      ],
      pendingPurchases: [
        {
          'receipt': {
            'items': [
              {'quantity': '10'},
            ],
          },
        },
      ],
    );
    final jan = MonthlyReceiptSummary(data, DateTime(2027, 1), 'AED');
    expect(jan.receiptCount, 2);
    expect(jan.lineCount, 2);
    expect(jan.namedProductCount, 0);
    final feb = MonthlyReceiptSummary(data, DateTime(2027, 2), 'AED');
    expect(feb.receiptCount, 1);
    expect(feb.lineCount, 1);
    final dec = MonthlyReceiptSummary(data, DateTime(2026, 12), 'AED');
    expect(dec.receiptCount, 0);
    expect(dec.lineCount, 0);
  });
  test('counts distinct names per confirmed receipt and never sums units', () {
    final summary = MonthlyReceiptSummary(
      const FinanceSnapshot(
        records: [
          FinanceRecord(FinanceEntity.receipt, '1', 100, {
            'purchased_on': '2027-01-01',
            'currency': 'AED',
            'store': ' Store A  ',
            'items': [
              {'name': '  Rice  bag', 'quantity': '10'},
              {'name': 'Rice bag', 'quantity': '1'},
              {'name': 'Tea'},
              {'name': ' '},
            ],
          }),
          FinanceRecord(FinanceEntity.receipt, '2', 100, {
            'purchased_on': '2027-01-02',
            'currency': 'AED',
            'store': 'Store A',
            'items': [
              {'name': 'Rice bag'},
            ],
          }),
          FinanceRecord(FinanceEntity.receipt, '3', 100, {
            'purchased_on': '2027-01-03',
            'currency': 'USD',
            'store': 'Other',
            'items': [
              {'name': 'USD rice'},
            ],
          }),
          FinanceRecord(FinanceEntity.receipt, '4', 100, {
            'purchased_on': '2027-01-03',
            'receipt_date': '2027-02-03',
            'currency': 'AED',
            'store': 'Later',
            'items': [
              {'name': 'February rice'},
            ],
          }),
        ],
      ),
      DateTime(2027, 1),
      'AED',
    );
    expect(summary.productFrequency.map((row) => (row.key, row.value)), [
      ('Rice bag', 2),
      ('Tea', 1),
    ]);
    expect(summary.storeFrequency.map((row) => (row.key, row.value)), [
      ('Store A', 2),
    ]);
    expect(summary.lineCount, 5);
    expect(summary.namedProductCount, 2);
  });
}
