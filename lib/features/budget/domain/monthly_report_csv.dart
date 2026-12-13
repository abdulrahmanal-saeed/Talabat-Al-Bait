import '../../../core/money/money.dart';
import 'monthly_report.dart';

/// Portable summary only. No receipt details, identifiers, or member names.
class MonthlyReportCsv {
  MonthlyReportCsv(MonthlyReport report) {
    final month =
        '${report.month.year.toString().padLeft(4, '0')}-'
        '${report.month.month.toString().padLeft(2, '0')}';
    final currency = report.currency;
    final currencyCode = RegExp(r'^[A-Z]{3}$').hasMatch(currency)
        ? currency
        : 'report';
    filename = 'talabat-finance-$month-$currencyCode.csv';
    final rows = <List<String>>[
      ['month', 'currency', 'section', 'label', 'amount', 'data_scope'],
    ];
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
      amount('category', _safeLabel(row.key ?? ''), row.value);
    }
    for (final row in report.byStore.entries) {
      amount('receipt_store', _safeLabel(row.key ?? ''), row.value);
    }
    // A BOM lets Excel recognize Arabic labels when opened directly.
    text =
        '\uFEFF${rows.map((row) => row.map(_quote).join(',')).join('\r\n')}\r\n';
  }

  late final String filename;
  late final String text;

  static String _quote(String cell) => '"${cell.replaceAll('"', '""')}"';

  // Quote field boundaries, and keep untrusted labels as text in spreadsheets
  // even when they begin with a formula marker or invisible leading characters.
  static String _safeLabel(String cell) {
    final flat = cell.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), ' ');
    return flat.isEmpty ? '' : "'$flat";
  }
}
