import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:quantum_pos/models.dart';
import 'package:quantum_pos/receipt.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // In the app, Flutter's localizations load the date formats.
  setUpAll(() => initializeDateFormatting());

  // No id and no customer: the PDF is built without touching the database.
  Sale sale(int lines) => Sale(
        date: DateTime(2026, 12, 7, 10, 30),
        subtotal: 100,
        discount: 5,
        tax: 14.25,
        total: 109.25,
        paid: 100,
        note: 'Deliver after 5 pm',
        items: [
          for (var i = 0; i < lines; i++)
            SaleItem(name: 'Item ${i + 1} — قهوة عربية', qty: 2, price: 10, cost: 6),
        ],
      );

  bool isPdf(List<int> b) => latin1.decode(b.sublist(0, 5)) == '%PDF-';

  // The receipt paper is unset in tests, so this is the roll receipt.
  test('A4 invoice and the receipt both build', () async {
    expect(isPdf(await invoiceA4Pdf(sale(3))), isTrue);
    expect(isPdf(await receiptPdf(sale(3))), isTrue);
  });

  // 120 lines need several pages: MultiPage throws if a row cannot be placed.
  test('A long A4 invoice builds', () async {
    final many = await invoiceA4Pdf(sale(120));
    expect(isPdf(many), isTrue);
    expect(many.length, greaterThan((await invoiceA4Pdf(sale(3))).length));
  });
}
