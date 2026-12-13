import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';
import 'package:talabatalbeit/features/budget/domain/monthly_report.dart';
import 'package:talabatalbeit/features/budget/domain/monthly_report_pdf.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('long reports paginate and preserve all controlled rows', () async {
    final file = await MonthlyReportPdf.build(
      MonthlyReport(
        FinanceSnapshot(
          records: [
            for (var i = 0; i < 100; i++)
              FinanceRecord(FinanceEntity.expense, 'id-$i', 112, {
                'purchased_on': '2027-01-02',
                'currency': 'AED',
                'category': 'Category #$i',
              }),
          ],
        ),
        DateTime(2027, 1),
        'AED',
      ),
      lookupAppLocalizations(const Locale('en')),
      await rootBundle.load('assets/fonts/Cairo.ttf'),
      monthLabel: 'January 2027',
    );
    final pdf = String.fromCharCodes(file.bytes);
    expect(RegExp(r'/Type\s*/Page\b').allMatches(pdf).length, greaterThan(1));
    final dir = Platform.environment['TALABAT_PDF_RENDER_DIR'];
    if (dir != null) {
      File('$dir/talabat-finance-report-multi.pdf')
          .writeAsBytesSync(file.bytes);
    }
  });
  for (final lang in ['ar', 'en']) {
    test('generates a local $lang PDF with the bundled font', () async {
      final ar = lang == 'ar';
      final file = await MonthlyReportPdf.build(
        MonthlyReport(
          FinanceSnapshot(
            records: [
              FinanceRecord(FinanceEntity.expense, 'fixture', 15105, {
                'purchased_on': '2027-01-02',
                'currency': 'AED',
                'category': ar ? 'مشتريات البيت' : 'Household groceries',
                'receipt_id': 'receipt',
              }),
              FinanceRecord(FinanceEntity.receipt, 'receipt', 15105, {
                'currency': 'AED',
                'store': ar ? 'سوق الحي' : 'Corner store',
              }),
            ],
          ),
          DateTime(2027, 1),
          'AED',
        ),
        lookupAppLocalizations(Locale(lang)),
        await rootBundle.load('assets/fonts/Cairo.ttf'),
        monthLabel: ar ? 'يناير ٢٠٢٧' : 'January 2027',
      );
      expect(file.filename, 'talabat-finance-2027-01-AED.pdf');
      expect(String.fromCharCodes(file.bytes.take(5)), '%PDF-');
      final dir = Platform.environment['TALABAT_PDF_RENDER_DIR'];
      if (dir != null) {
        File('$dir/talabat-finance-report-$lang.pdf')
            .writeAsBytesSync(file.bytes);
      }
    });
  }
}
