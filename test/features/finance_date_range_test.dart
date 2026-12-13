import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/budget/domain/finance_date_range.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';

FinanceRecord expense(
  String id,
  String date,
  int amount, {
  String currency = 'AED',
}) => FinanceRecord(FinanceEntity.expense, id, amount, {
  'purchased_on': date,
  'currency': currency,
});

void main() {
  test(
    'inclusive cross-month range groups by original date, exact net currency',
    () {
      final snapshot = FinanceSnapshot(
        records: [
          expense('first', '2026-12-31', 1000),
          expense('another', '2026-12-31', 200),
          expense('last', '2027-01-02', 400),
          expense('before', '2026-12-30', 1300),
          expense('after', '2027-01-03', 1300),
          expense('fx', '2027-01-01', 900, currency: 'USD'),
          const FinanceRecord(FinanceEntity.adjustment, 'adj', -400, {
            'expense_id': 'last',
            'created_at': '2027-02-02',
          }),
        ],
        pendingPurchases: const [
          {'amount': '9500'},
        ],
      );
      final report = FinanceDateSummary(
        snapshot,
        DateTime(2026, 12, 31),
        DateTime(2027, 1, 2),
        'AED',
      );
      expect(report.expenseCount, 3);
      expect(report.netMinor, 1200);
      expect(report.recordedDays.map((r) => (r.day.day, r.minor)), [
        (31, 1200),
        (2, 0),
      ]);
    },
  );

  test('rejects inverted bounds and preserves no-data range as empty', () {
    final start = DateTime(2027, 1, 1);
    expect(
      () => FinanceDateSummary(
        const FinanceSnapshot(),
        start,
        DateTime(2026, 12, 31),
        'AED',
      ),
      throwsArgumentError,
    );
    expect(
      FinanceDateSummary(
        const FinanceSnapshot(),
        start,
        start,
        'AED',
      ).recordedDays,
      isEmpty,
    );
  });
}
