import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';
import 'package:talabatalbeit/features/budget/domain/monthly_report.dart';

FinanceRecord expense(
  String id,
  int amount,
  String date, {
  String? category,
  String currency = 'AED',
}) => FinanceRecord(FinanceEntity.expense, id, amount, {
  'category': category,
  'purchased_on': date,
  'currency': currency,
});

void main() {
  test(
    'uses one currency and the expense month, including confirmed adjustments',
    () {
      final report = MonthlyReport(
        FinanceSnapshot(
          records: [
            expense('rice', 10001, '2027-01-11', category: 'Groceries'),
            expense('milk', 199, '2027-01-02', category: 'Groceries'),
            expense('home', 510, '2027-01-01'),
            expense('prior', 7000, '2026-12-31'),
            expense('foreign', 5000, '2027-01-01', currency: 'USD'),
            expense('later', 3000, '2027-02-01'),
            const FinanceRecord(FinanceEntity.adjustment, 'refund', -201, {
              'expense_id': 'rice',
              'created_at': '2027-03-02',
            }),
            const FinanceRecord(FinanceEntity.budget, 'total', 15000, {
              'currency': 'AED',
              'month_start': '2027-01-01',
              'category': '',
            }),
            const FinanceRecord(FinanceEntity.budget, 'category', 12000, {
              'currency': 'AED',
              'month_start': '2027-01-01',
              'category': 'Groceries',
            }),
          ],
          pendingPurchases: const [
            {'amount': '10000.00'},
          ],
        ),
        DateTime(2027, 1),
        'AED',
      );
      expect(report.expenseCount, 3);
      expect(report.spentMinor, 10509);
      expect(report.limitMinor, 15000);
      expect(report.remainingMinor, 4491);
      expect(report.previousMinor, 7000);
      expect(report.previousDifferenceMinor, 3509);
      expect(report.byCategory, {'Groceries': 9999, null: 510});
    },
  );

  test(
    'daily average counts calendar days, not purchases, using scoped net money',
    () {
      final records = FinanceSnapshot(
        records: [
          expense('one', 1100, '2028-02-01'),
          expense('two', 200, '2028-02-08'),
          expense('later', 1700, '2028-02-29'),
          expense('earlier', 5000, '2028-01-31'),
          expense('different', 6000, '2028-02-08', currency: 'USD'),
          const FinanceRecord(FinanceEntity.adjustment, 'refund', -100, {
            'expense_id': 'one',
          }),
        ],
      );
      final month = DateTime(2028, 2);
      MonthlyReport report(DateTime? today) =>
          MonthlyReport(records, month, 'AED', householdToday: today);
      expect(report(DateTime(2028, 2, 8)).dailyAverage, (minor: 150, days: 8));
      expect(report(DateTime(2028, 3, 1)).dailyAverage, (minor: 100, days: 29));
      expect(report(DateTime(2028, 1, 31)).dailyAverage, isNull);
      expect(report(null).dailyAverage, isNull);
    },
  );

  test('distinguishes no records from zero and rounds half a minor unit', () {
    final month = DateTime(2028, 1);
    final today = DateTime(2028, 1, 2);
    MonthlyReport report(List<FinanceRecord> records) => MonthlyReport(
      FinanceSnapshot(records: records),
      month,
      'AED',
      householdToday: today,
    );
    expect(report([expense('later', 1, '2028-01-03')]).dailyAverage, isNull);
    expect(report([expense('one', 0, '2028-01-01')]).dailyAverage, (
      minor: 0,
      days: 2,
    ));
    expect(report([expense('one', 1, '2028-01-01')]).dailyAverage, (
      minor: 1,
      days: 2,
    ));
    expect(report([expense('one', -1, '2028-01-01')]).dailyAverage, (
      minor: -1,
      days: 2,
    ));
  });

  test('keeps missing data separate from a confirmed zero', () {
    final date = DateTime(2027, 1);
    final empty = MonthlyReport(const FinanceSnapshot(), date, 'AED');
    expect(empty.expenseCount, 0);
    expect(empty.limitMinor, isNull);
    expect(empty.previousMinor, isNull);
    expect(empty.previousDifferenceMinor, isNull);
    expect(empty.byCategory, isEmpty);
    final refunded = MonthlyReport(
      FinanceSnapshot(
        records: [
          expense('prior', 1000, '2026-12-20'),
          const FinanceRecord(FinanceEntity.adjustment, 'refund', -1000, {
            'expense_id': 'prior',
          }),
          expense('new', 500, '2027-01-03', category: ''),
        ],
      ),
      date,
      'AED',
    );
    expect(refunded.previousMinor, 0);
    expect(refunded.previousDifferenceMinor, 500);
    expect(refunded.byCategory, {null: 500});
  });

  test(
    'attributes net amount to original recorder, never to refund writer',
    () {
      final report = MonthlyReport(
        const FinanceSnapshot(
          records: [
            FinanceRecord(FinanceEntity.expense, 'one', 1200, {
              'currency': 'AED',
              'purchased_on': '2027-01-04',
              'created_by': 'recorder',
            }),
            FinanceRecord(FinanceEntity.expense, 'two', 750, {
              'currency': 'AED',
              'purchased_on': '2027-01-10',
              'created_by': null,
            }),
            FinanceRecord(FinanceEntity.adjustment, 'three', -200, {
              'expense_id': 'one',
              'created_by': 'adjuster',
            }),
            FinanceRecord(FinanceEntity.expense, 'foreign', 500, {
              'currency': 'USD',
              'purchased_on': '2027-01-10',
              'created_by': 'another',
            }),
          ],
        ),
        DateTime(2027, 1),
        'AED',
      );
      expect(report.byRecorder, {'recorder': 1000, null: 750});
    },
  );
  test(
    'groups by confirmed receipt store without guessing, and rounds budget use',
    () {
      final report = MonthlyReport(
        const FinanceSnapshot(
          records: [
            FinanceRecord(FinanceEntity.expense, 'known', 15150, {
              'currency': 'AED',
              'purchased_on': '2027-01-02',
              'receipt_id': 'match',
            }),
            FinanceRecord(FinanceEntity.expense, 'missing', 100, {
              'currency': 'AED',
              'purchased_on': '2027-01-02',
              'receipt_id': 'other',
            }),
            FinanceRecord(FinanceEntity.receipt, 'match', 15150, {
              'currency': 'AED',
              'store': '  Corner store  ',
            }),
            FinanceRecord(FinanceEntity.receipt, 'other', 100, {
              'currency': 'USD',
              'store': 'Wrong currency',
            }),
            FinanceRecord(FinanceEntity.budget, 'limit', 10000, {
              'currency': 'AED',
              'month_start': '2027-01-01',
              'category': '',
            }),
          ],
        ),
        DateTime(2027, 1),
        'AED',
      );
      expect(report.byStore, {'Corner store': 15150, null: 100});
      expect(report.utilizationPercent, BigInt.from(153));
      expect(report.remainingMinor, -5250);
    },
  );
}
