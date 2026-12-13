import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/budget/domain/annual_comparison.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';

FinanceRecord _expense(
  String id,
  int amount,
  String date, [
  String currency = 'AED',
]) => FinanceRecord(FinanceEntity.expense, id, amount, {
  'purchased_on': date,
  'currency': currency,
});

void main() {
  test(
    'pairs equal calendar months, distinguishes absent and confirmed zero',
    () {
      final result = AnnualComparison(
        FinanceSnapshot(
          records: [
            _expense('current', 1001, '2027-01-01'),
            _expense('current-2', 50, '2027-01-01'),
            _expense('prior', 50, '2026-01-31'),
            _expense('prior-feb', 784, '2026-02-01'),
            _expense('foreign', 650, '2027-02-03', 'USD'),
            _expense('future-month', 500, '2027-03-03'),
            _expense('earlier-year', 600, '2025-01-11'),
            const FinanceRecord(FinanceEntity.adjustment, 'refund', -50, {
              'expense_id': 'prior',
            }),
          ],
          pendingPurchases: const [
            {'amount': '9999'},
          ],
        ),
        DateTime(2027, 2),
        'AED',
      );
      expect(result.months, [
        (month: 1, current: 1051, prior: 0),
        (month: 2, current: null, prior: 784),
      ]);
    },
  );
}
