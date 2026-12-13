import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'monthly_report.dart';
import 'monthly_report_export_rows.dart';

/// Minimal XLSX workbook using typed inline strings and numeric amount cells.
/// There are no formulas, external links, macros, user identifiers, or drafts.
class MonthlyReportXlsx {
  MonthlyReportXlsx(MonthlyReport report) {
    final source = MonthlyReportExportRows(report);
    filename = '${source.filenameStem}.xlsx';
    final worksheet = StringBuffer(
      '$_xml<worksheet xmlns="$_sheet"><sheetData>',
    );
    final rows = [MonthlyReportExportRows.headers, ...source.entries];
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      final index = i + 1;
      worksheet.write('<row r="$index">');
      for (var j = 0; j < row.length; j++) {
        final ref = '${String.fromCharCode(65 + j)}$index';
        final value = row[j];
        if (i > 0 &&
            j == 4 &&
            value.replaceAll(RegExp(r'[^0-9]'), '').length <= 15) {
          worksheet.write('<c r="$ref"><v>$value</v></c>');
        } else {
          worksheet.write(
            '<c r="$ref" t="inlineStr"><is><t xml:space="preserve">${_escape(value)}</t></is></c>',
          );
        }
      }
      worksheet.write('</row>');
    }
    worksheet.write('</sheetData></worksheet>');
    final archive = Archive();
    for (final part in _parts.entries) {
      archive.addFile(ArchiveFile.string(part.key, part.value));
    }
    archive.addFile(
      ArchiveFile.string('xl/worksheets/sheet1.xml', worksheet.toString()),
    );
    bytes = ZipEncoder().encodeBytes(archive);
  }

  late final String filename;
  late final Uint8List bytes;
  static const mimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
  static const _xml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  static const _sheet =
      'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  static const _rel =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  static const _pack =
      'http://schemas.openxmlformats.org/package/2006/relationships';
  static const _parts = {
    '[Content_Types].xml':
        '$_xml<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        '</Types>',
    '_rels/.rels':
        '$_xml<Relationships xmlns="$_pack"><Relationship Id="rId1" Type="$_rel/officeDocument" Target="xl/workbook.xml"/></Relationships>',
    'xl/workbook.xml':
        '$_xml<workbook xmlns="$_sheet" xmlns:r="$_rel"><sheets><sheet name="Monthly finance" sheetId="1" r:id="rId1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels':
        '$_xml<Relationships xmlns="$_pack"><Relationship Id="rId1" Type="$_rel/worksheet" Target="worksheets/sheet1.xml"/></Relationships>',
  };

  static String _escape(String value) => String.fromCharCodes(
    value.runes.where(
      (code) =>
          code == 9 ||
          code == 10 ||
          code == 13 ||
          (code >= 0x20 && code <= 0xD7FF) ||
          (code >= 0xE000 && code <= 0xFFFD) ||
          (code >= 0x10000 && code <= 0x10FFFF),
    ),
  ).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
}
