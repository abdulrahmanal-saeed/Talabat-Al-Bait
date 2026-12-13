import 'monthly_report.dart';
import 'monthly_report_export_rows.dart';

/// Portable summary only. No receipt details, identifiers, or member names.
class MonthlyReportCsv {
  MonthlyReportCsv(MonthlyReport report) {
    final source = MonthlyReportExportRows(report);
    filename = '${source.filenameStem}.csv';
    final rows = [
      MonthlyReportExportRows.headers,
      for (final row in source.entries)
        [
          ...row.take(3),
          if (row[2] == 'summary') row[3] else _safeLabel(row[3]),
          ...row.skip(4),
        ],
    ];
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
