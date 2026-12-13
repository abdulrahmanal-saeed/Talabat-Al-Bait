import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';
import 'package:talabatalbeit/features/budget/domain/monthly_report.dart';
import 'package:talabatalbeit/features/budget/domain/monthly_report_csv.dart';

void main() {
  test(
    'contains only totals, preserves UTF-8 labels and neutralizes formulas',
    () {
      final csv = MonthlyReportCsv(
        MonthlyReport(
          const FinanceSnapshot(
            records: [
              FinanceRecord(FinanceEntity.expense, 'secret-id', 112, {
                'category': 'سوق, "الخضار"',
                'purchased_on': '2027-01-10',
                'currency': 'AED',
                'receipt_id': 'secret-receipt',
              }),
              FinanceRecord(FinanceEntity.receipt, 'secret-receipt', 112, {
                'currency': 'AED',
                'store': '\t=1+1\n@bad',
              }),
            ],
            pendingPurchases: [
              {'label': 'secret draft'},
            ],
          ),
          DateTime(2027, 1),
          'AED',
        ),
      );
      expect(csv.filename, 'talabat-finance-2027-01-AED.csv');
      expect(csv.text, startsWith('\uFEFF"month","currency"'));
      expect(csv.text, contains('"summary","confirmed_spending","1.12"'));
      expect(csv.text, contains('"category","\'سوق, ""الخضار""","1.12"'));
      expect(csv.text, contains('"receipt_store","\'=1+1 @bad","1.12"'));
      expect(csv.text.split('\r\n'), hasLength(5));
      expect(csv.text, isNot(contains('secret')));
      expect(csv.text, isNot(contains('saved_budget')));
    },
  );
}
