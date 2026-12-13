import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';
import 'package:talabatalbeit/features/budget/domain/monthly_report.dart';
import 'package:talabatalbeit/features/budget/domain/monthly_report_xlsx.dart';

void main() {
  test('writes an XLSX with numeric amounts and inert text cells', () {
    final file = MonthlyReportXlsx(
      MonthlyReport(
        const FinanceSnapshot(
          records: [
            FinanceRecord(FinanceEntity.expense, 'not included', 112, {
              'category': '=2+2 سوق <x>&',
              'purchased_on': '2027-01-10',
              'currency': 'AED',
            }),
          ],
          pendingPurchases: [
            {'label': 'private draft'},
          ],
        ),
        DateTime(2027, 1),
        'AED',
      ),
    );
    expect(file.filename, 'talabat-finance-2027-01-AED.xlsx');
    final archive = ZipDecoder().decodeBytes(file.bytes, verify: true);
    expect(
      archive.files.map((file) => file.name),
      containsAll([
        '[Content_Types].xml',
        '_rels/.rels',
        'xl/workbook.xml',
        'xl/_rels/workbook.xml.rels',
        'xl/worksheets/sheet1.xml',
      ]),
    );
    final sheet = utf8.decode(
      archive.findFile('xl/worksheets/sheet1.xml')!.content,
    );
    expect(sheet, contains('<c r="E2"><v>1.12</v></c>'));
    expect(
      sheet,
      contains(
        't="inlineStr"><is><t xml:space="preserve">=2+2 سوق &lt;x&gt;&amp;',
      ),
    );
    expect(sheet, isNot(contains('<f>')));
    expect(sheet, isNot(contains('not included')));
    expect(sheet, isNot(contains('private draft')));
    final dir = Platform.environment['TALABAT_XLSX_RENDER_DIR'];
    if (dir != null) {
      File('$dir/talabat-finance-fixture.xlsx').writeAsBytesSync(file.bytes);
    }
  });
}
