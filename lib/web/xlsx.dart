import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Just enough of .xlsx for product lists: one sheet out, the first sheet in.

String _esc(String s) => s
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _colName(int i) {
  var s = '';
  for (var n = i + 1; n > 0; n = (n - 1) ~/ 26) {
    s = String.fromCharCode(65 + (n - 1) % 26) + s;
  }
  return s;
}

int _colIndex(String ref) {
  var n = 0;
  for (final c in ref.toUpperCase().codeUnits) {
    if (c < 65 || c > 90) break;
    n = n * 26 + (c - 64);
  }
  return n - 1;
}

/// A workbook with one sheet. Row 0 is a bold header. Numbers stay numbers;
/// everything else is text (so barcodes keep their leading zeros).
List<int> writeXlsx(String sheet, List<List<Object?>> rows) {
  // Excel limits sheet names to 31 characters and forbids []:*?/\ in them.
  var plain = sheet.replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ').trim();
  if (plain.isEmpty) plain = 'Sheet1';
  final name = _esc(plain.length <= 31 ? plain : plain.substring(0, 31));
  final width = rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
  final x = StringBuffer('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>');
  if (width > 0) x.write('<cols><col min="1" max="$width" width="18" customWidth="1"/></cols>');
  x.write('<sheetData>');
  for (var r = 0; r < rows.length; r++) {
    x.write('<row r="${r + 1}">');
    for (var c = 0; c < rows[r].length; c++) {
      final v = rows[r][c];
      final ref = '${_colName(c)}${r + 1}';
      final style = r == 0 ? ' s="1"' : '';
      if (v == null || v == '') continue;
      if (v is num && v.isFinite) {
        x.write('<c r="$ref"$style><v>$v</v></c>');
      } else {
        x.write('<c r="$ref" t="inlineStr"$style><is><t xml:space="preserve">${_esc('$v')}</t></is></c>');
      }
    }
    x.write('</row>');
  }
  x.write('</sheetData></worksheet>');

  const ct = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
      '</Types>';
  const rels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '</Relationships>';
  final wb = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<sheets><sheet name="$name" sheetId="1" r:id="rId1"/></sheets></workbook>';
  const wbRels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
      '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
      '</Relationships>';
  const styles = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
      '<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>'
      '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
      '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
      '<cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
      '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/></cellXfs>'
      '</styleSheet>';

  final a = Archive();
  void add(String path, String text) => a.addFile(ArchiveFile.bytes(path, utf8.encode(text)));
  add('[Content_Types].xml', ct);
  add('_rels/.rels', rels);
  add('xl/workbook.xml', wb);
  add('xl/_rels/workbook.xml.rels', wbRels);
  add('xl/styles.xml', styles);
  add('xl/worksheets/sheet1.xml', x.toString());
  return ZipEncoder().encodeBytes(a);
}

/// A whole number read as 6.28E+12 or 12.0 comes back as "6280000000000" / "12".
String _number(String v) {
  final d = double.tryParse(v);
  if (d == null || !d.isFinite) return v;
  if (d == d.truncateToDouble() && d.abs() < 1e15) return d.toInt().toString();
  return v;
}

String _at(List<String> list, int? i) => i != null && i >= 0 && i < list.length ? list[i] : '';

/// The first sheet as rows of text. Throws [FormatException] for a file that
/// is not a readable workbook.
List<List<String>> readXlsx(List<int> bytes) {
  final Archive a;
  try {
    a = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw const FormatException('not an xlsx file');
  }
  String? text(String path) {
    final f = a.findFile(path);
    return f == null ? null : utf8.decode(f.content, allowMalformed: true);
  }

  bool notPhonetic(XmlElement t) => t.ancestors.whereType<XmlElement>().every((e) => e.name.local != 'rPh');
  String joinT(XmlElement e) =>
      e.findAllElements('t', namespace: '*').where(notPhonetic).map((t) => t.innerText).join();

  final shared = <String>[];
  final ss = text('xl/sharedStrings.xml');
  if (ss != null) {
    for (final si in XmlDocument.parse(ss).findAllElements('si', namespace: '*')) {
      shared.add(joinT(si));
    }
  }

  // The first sheet in workbook order, through the workbook relationships.
  var sheetPath = 'xl/worksheets/sheet1.xml';
  final wb = text('xl/workbook.xml');
  final wbRels = text('xl/_rels/workbook.xml.rels');
  if (wb != null && wbRels != null) {
    final first = XmlDocument.parse(wb).findAllElements('sheet', namespace: '*').firstOrNull;
    final rid = first?.attributes.where((at) => at.name.local == 'id').firstOrNull?.value;
    for (final rel in XmlDocument.parse(wbRels).findAllElements('Relationship', namespace: '*')) {
      if (rel.getAttribute('Id') == rid) {
        final t = rel.getAttribute('Target') ?? '';
        sheetPath = t.startsWith('/') ? t.substring(1) : 'xl/$t';
      }
    }
  }
  final sheet = text(sheetPath) ?? text('xl/worksheets/sheet1.xml');
  if (sheet == null) throw const FormatException('no sheet');

  final out = <List<String>>[];
  for (final row in XmlDocument.parse(sheet).findAllElements('row', namespace: '*')) {
    final cells = <String>[];
    var next = 0;
    for (final c in row.findElements('c', namespace: '*')) {
      final ref = c.getAttribute('r');
      final col = ref == null ? next : _colIndex(ref);
      next = col + 1;
      final type = c.getAttribute('t') ?? 'n';
      final v = c.findElements('v', namespace: '*').firstOrNull?.innerText ?? '';
      final value = switch (type) {
        's' => _at(shared, int.tryParse(v)),
        'inlineStr' => c.findElements('is', namespace: '*').map(joinT).join(),
        'str' || 'b' => v,
        'e' => '',
        _ => _number(v),
      };
      while (cells.length < col) {
        cells.add('');
      }
      if (col >= 0) cells.add(value);
    }
    // Keep the row number: a gap in the sheet stays a gap here.
    final r = int.tryParse(row.getAttribute('r') ?? '');
    while (r != null && out.length < r - 1) {
      out.add(const []);
    }
    out.add(cells);
  }
  return out;
}

/// Comma, semicolon or tab separated text, as Excel saves "CSV".
List<List<String>> readCsv(List<int> bytes) {
  var s = utf8.decode(bytes, allowMalformed: true);
  if (s.startsWith('﻿')) s = s.substring(1);
  final firstLine = s.split('\n').first;
  final sep = [',', ';', '\t'].reduce((a, b) => b.allMatches(firstLine).length > a.allMatches(firstLine).length ? b : a);
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if (quoted) {
      if (ch == '"') {
        if (i + 1 < s.length && s[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        cell.write(ch);
      }
    } else if (ch == '"') {
      quoted = true;
    } else if (ch == sep) {
      row.add(cell.toString());
      cell.clear();
    } else if (ch == '\n' || ch == '\r') {
      if (ch == '\r' && i + 1 < s.length && s[i + 1] == '\n') i++;
      row.add(cell.toString());
      cell.clear();
      rows.add(row);
      row = <String>[];
    } else {
      cell.write(ch);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) {
    row.add(cell.toString());
    rows.add(row);
  }
  return rows;
}
