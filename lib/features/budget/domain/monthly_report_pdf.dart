import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../l10n/app_localizations.dart';
import 'monthly_report.dart';
import 'monthly_report_export_rows.dart';

class MonthlyReportPdf {
  const MonthlyReportPdf(this.filename, this.bytes);

  static Future<MonthlyReportPdf> build(
    MonthlyReport report,
    AppLocalizations l,
    ByteData fontData, {
    required String monthLabel,
  }) async {
    final data = MonthlyReportExportRows(report);
    final rtl = l.localeName.startsWith('ar');
    final font = pw.Font.ttf(fontData);
    final document = pw.Document(title: l.monthReportTitle);
    final summaryLabels = {
      'confirmed_spending': l.budgetMonthlySpend,
      'saved_budget': l.budgetLimit,
      'remaining_budget': l.budgetRemaining,
      'previous_month_spending': l.monthReportPrevious,
      'change_from_previous_month': l.monthReportChange,
    };
    String label(List<String> row) => switch (row[2]) {
      'summary' => summaryLabels[row[3]]!,
      'category' => row[3].isEmpty ? l.monthReportUncategorized : row[3],
      _ => row[3].isEmpty ? l.monthReportUnknownStore : row[3],
    };
    final direction = rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;
    final entries = <pw.Widget>[
      pw.Text(l.monthReportTitle, style: const pw.TextStyle(fontSize: 21)),
      pw.SizedBox(height: 6),
      pw.Text(monthLabel),
      pw.Text(report.currency, textDirection: pw.TextDirection.ltr),
      pw.SizedBox(height: 8),
      pw.Text(l.monthReportCache),
      for (final section in ['summary', 'category', 'receipt_store']) ...[
        if (section != 'summary' &&
            data.entries.any((r) => r[2] == section)) ...[
          pw.SizedBox(height: 12),
          pw.Text(
            section == 'category'
                ? l.monthReportCategories
                : l.monthReportStores,
            style: const pw.TextStyle(fontSize: 15),
          ),
        ],
        for (final row in data.entries.where((r) => r[2] == section))
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.grey300, width: .4),
              ),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(child: pw.Text(label(row))),
                pw.SizedBox(width: 12),
                pw.Text(row[4], textDirection: pw.TextDirection.ltr),
              ],
            ),
          ),
      ],
    ];
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: font),
        textDirection: direction,
        maxPages: 500,
        margin: const pw.EdgeInsets.all(36),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.center,
          child: pw.Text(
            '${context.pageNumber} / ${context.pagesCount}',
            textDirection: pw.TextDirection.ltr,
          ),
        ),
        build: (_) => entries,
      ),
    );
    return MonthlyReportPdf('${data.filenameStem}.pdf', await document.save());
  }

  final String filename;
  final Uint8List bytes;
}
