import '../../../core/money/money.dart';
import 'monthly_report.dart';

class MonthlyReportExportRows {
  MonthlyReportExportRows(MonthlyReport report) {
    final month =
        '${report.month.year.toString().padLeft(4, '0')}-'
        '${report.month.month.toString().padLeft(2, '0')}';
    final currency = report.currency;
    final currencyCode = RegExp(r'^[A-Z]{3}$').hasMatch(currency)
        ? currency
        : 'report';
    filenameStem = 'talabat-finance-$month-$currencyCode';
    final rows = <List<String>>[];
    void amount(String section, String label, int? minor) {
      if (minor == null) return;
      rows.add([
        month,
        currencyCode,
        section,
        label,
        Money.fromMinor(minor, currency: currency).toDecimalString(),
        'confirmed_synced_records_may_be_incomplete',
      ]);
    }

    amount('summary', 'confirmed_spending', report.spentMinor);
    amount('summary', 'saved_budget', report.limitMinor);
    amount('summary', 'remaining_budget', report.remainingMinor);
    amount('summary', 'previous_month_spending', report.previousMinor);
    amount(
      'summary',
      'change_from_previous_month',
      report.previousDifferenceMinor,
    );
    for (final row in report.byCategory.entries) {
      amount('category', row.key ?? '', row.value);
    }
    for (final row in report.byStore.entries) {
      amount('receipt_store', row.key ?? '', row.value);
    }
    entries = List.unmodifiable(rows.map(List<String>.unmodifiable));
  }
  static const headers = [
    'month',
    'currency',
    'section',
    'label',
    'amount',
    'data_scope',
  ];
  late final String filenameStem;
  late final List<List<String>> entries;
}
