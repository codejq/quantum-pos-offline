import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_pos/web/products_io.dart';
import 'package:quantum_pos/web/server.dart';
import 'package:quantum_pos/web/xlsx.dart';

void main() {
  test('xlsx round trip keeps text, numbers and leading zeros', () {
    final bytes = writeXlsx('Products', [
      ['ID', 'Name', 'Barcode', 'Sale price'],
      [1, 'Tea <green> & "mint"', '0012345', 12.5],
      [2, 'قهوة عربية', '6281234567890', 30],
      [],
      [3, 'Sugar', null, 4.25],
    ]);
    // Every part a spreadsheet app needs is there and is well-formed XML.
    final zip = ZipDecoder().decodeBytes(bytes);
    for (final f in ['[Content_Types].xml', 'xl/workbook.xml', 'xl/worksheets/sheet1.xml', 'xl/styles.xml']) {
      expect(zip.findFile(f), isNotNull, reason: f);
    }
    final rows = readXlsx(bytes);
    expect(rows[0], ['ID', 'Name', 'Barcode', 'Sale price']);
    expect(rows[1], ['1', 'Tea <green> & "mint"', '0012345', '12.5']);
    expect(rows[2], ['2', 'قهوة عربية', '6281234567890', '30']);
    expect(rows[3], isEmpty);
    expect(rows[4], ['3', 'Sugar', '', '4.25']);
  });

  test('xlsx from a spreadsheet app: shared strings and number barcodes', () {
    final a = Archive();
    void add(String n, String s) => a.addFile(ArchiveFile.bytes(n, utf8.encode(s)));
    add('xl/workbook.xml',
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="A" sheetId="1" r:id="rId7"/></sheets></workbook>');
    add('xl/_rels/workbook.xml.rels',
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId7" Type="x" Target="worksheets/data.xml"/></Relationships>');
    add('xl/sharedStrings.xml',
        '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><si><t>Name</t></si><si><t>Barcode</t></si><si><r><t>Ri</t></r><r><t>ce</t></r><rPh><t>x</t></rPh></si></sst>');
    add('xl/worksheets/data.xml',
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>'
            '<row r="1"><c r="A1" t="s"><v>0</v></c><c r="B1" t="s"><v>1</v></c></row>'
            '<row r="3"><c r="A3" t="s"><v>2</v></c><c r="C3"><v>6.28123456789E+12</v></c></row>'
            '</sheetData></worksheet>');
    final rows = readXlsx(ZipEncoder().encodeBytes(a));
    expect(rows, [
      ['Name', 'Barcode'],
      <String>[],
      ['Rice', '', '6281234567890'],
    ]);
  });

  test('not a workbook', () {
    expect(() => readXlsx([0x50, 0x4b, 1, 2, 3]), throwsFormatException);
  });

  test('csv with quotes, semicolons and a BOM', () {
    final rows = readCsv(utf8.encode('﻿Name;Price\r\n"Tea; ""green""";12,5\nCoffee;3\n'));
    expect(rows, [
      ['Name', 'Price'],
      ['Tea; "green"', '12,5'],
      ['Coffee', '3'],
    ]);
  });

  test('numbers in several notations', () {
    expect(parseNum('12.5'), 12.5);
    expect(parseNum('12,5'), 12.5);
    expect(parseNum('1,234'), 1234);
    expect(parseNum('1,234,567.5'), 1234567.5);
    expect(parseNum('1 234,50'), 1234.5);
    expect(parseNum('١٢٫٥'), 12.5);
    expect(parseNum('abc'), isNull);
  });

  test('web server needs the PIN and the X-QP header', () async {
    await WebServer.start();
    addTearDown(WebServer.stop);
    final base = 'http://127.0.0.1:${WebServer.port}';
    final c = HttpClient();
    addTearDown(c.close);

    Future<(int, String, List<Cookie>)> call(String method, String path,
        {Map<String, String> headers = const {}, String? body, Cookie? cookie}) async {
      final q = await c.openUrl(method, Uri.parse('$base$path'));
      headers.forEach(q.headers.set);
      if (cookie != null) q.cookies.add(cookie);
      if (body != null) q.write(body);
      final r = await q.close();
      return (r.statusCode, await utf8.decodeStream(r), r.cookies);
    }

    final page = await call('GET', '/');
    expect(page.$1, 200);
    expect(page.$2, contains('<html'));
    expect(page.$2, isNot(contains('__META__')));
    expect(page.$2, contains('views.sell'));

    expect((await call('GET', '/api/products')).$1, 401);
    expect((await call('GET', '/api/backup')).$1, 401);
    final pin = jsonEncode({'pin': WebServer.pin});
    expect((await call('POST', '/api/login', body: pin)).$1, 403, reason: 'no X-QP header');
    final wrong = await call('POST', '/api/login', headers: {'X-QP': '1'}, body: '{"pin":"000000"}');
    expect(wrong.$1, 403);
    expect(wrong.$2, contains('web_bad_pin'));

    final ok = await call('POST', '/api/login', headers: {'X-QP': '1'}, body: pin);
    expect(ok.$1, 200);
    final session = ok.$3.singleWhere((k) => k.name == 'qp_session');
    expect(session.httpOnly, isTrue);

    // Signed in: the request gets past the check (no database in tests, so not 401).
    expect((await call('GET', '/api/nothing', cookie: Cookie('qp_session', session.value))).$1, 404);
    expect((await call('POST', '/api/logout', headers: {'X-QP': '1'}, cookie: Cookie('qp_session', session.value))).$1, 200);
    expect((await call('GET', '/api/nothing', cookie: Cookie('qp_session', session.value))).$1, 401);
  });
}
