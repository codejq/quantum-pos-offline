import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'app_state.dart';
import 'db.dart';
import 'models.dart';
import 'zatca.dart';

pw.Font? _font;

Future<pw.Font> _cairo() async => _font ??= pw.Font.ttf(await rootBundle.load('assets/fonts/Cairo.ttf'));

pw.Font? _titleFont;

/// Lalezar for Arabic headings, Cairo otherwise.
Future<pw.Font> _title() async => app.lang == 'ar'
    ? _titleFont ??= pw.Font.ttf(await rootBundle.load('assets/fonts/Lalezar-Regular.ttf'))
    : _cairo();

PdfPageFormat _format() {
  switch (app.paperSize) {
    case '58':
      return PdfPageFormat.roll57;
    case 'a4':
      return PdfPageFormat.a4;
    default:
      return PdfPageFormat.roll80;
  }
}

pw.MemoryImage? _logo() {
  if (app.logo.isEmpty) return null;
  try {
    return pw.MemoryImage(base64.decode(app.logo));
  } catch (_) {
    return null;
  }
}

/// Builds the sale receipt as a PDF sized for the chosen paper.
Future<Uint8List> receiptPdf(Sale s) async {
  final font = await _cairo();
  final title = await _title();
  final fmt = _format();
  final roll = app.paperSize != 'a4';
  final dir = app.rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;
  final small = pw.TextStyle(fontSize: roll ? 8 : 10);
  final bold = pw.TextStyle(fontSize: roll ? 9 : 11, fontWeight: pw.FontWeight.bold);
  final doc = pw.Document(theme: pw.ThemeData.withFont(base: font, bold: font));
  final logo = _logo();
  // Phase 2: the QR signed when the sale was saved; otherwise Phase 1.
  final signed = s.id == null || !app.zatcaEnabled ? null : await Db.zatcaDoc(s.id!, '388');
  final qr = signed?['qr'] as String? ??
      (app.zatcaEnabled ? zatcaQr(seller: app.storeName, vatNumber: app.taxNumber, sale: s) : null);

  pw.Widget row(String k, String v, {pw.TextStyle? st}) => pw.Row(children: [
        pw.Expanded(child: pw.Text(k, style: st ?? small)),
        pw.Text(v, style: st ?? small),
      ]);

  doc.addPage(pw.Page(
    pageFormat: roll ? fmt.copyWith(marginLeft: 6, marginRight: 6, marginTop: 8, marginBottom: 8) : fmt,
    textDirection: dir,
    build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      if (logo != null)
        pw.Center(
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 4),
            child: pw.Image(logo, height: roll ? 48 : 72, fit: pw.BoxFit.contain),
          ),
        ),
      pw.Text(app.storeName.isEmpty ? tr('app') : app.storeName,
          textAlign: pw.TextAlign.center, style: pw.TextStyle(font: title, fontSize: roll ? 14 : 20)),
      if (app.storeAddress.isNotEmpty) pw.Text(app.storeAddress, textAlign: pw.TextAlign.center, style: small),
      if (app.storePhone.isNotEmpty) pw.Text(app.storePhone, textAlign: pw.TextAlign.center, style: small),
      if (app.taxNumber.isNotEmpty)
        pw.Text('${tr('tax_number')}: ${app.taxNumber}', textAlign: pw.TextAlign.center, style: small),
      if (app.zatcaEnabled)
        pw.Text(tr('simplified_tax_invoice'), textAlign: pw.TextAlign.center, style: bold),
      pw.SizedBox(height: 6),
      row('${tr('invoice')} #${s.id}', app.dateTime(s.date)),
      if (s.partyName != null) row(tr('customer'), s.partyName!),
      if (s.voided) pw.Text(tr('voided'), textAlign: pw.TextAlign.center, style: bold),
      pw.Divider(thickness: 0.5),
      for (final it in s.items) ...[
        pw.Text(it.name, style: bold),
        row('${app.number(it.qty)} × ${app.money(it.price)}', app.money(it.total)),
      ],
      pw.Divider(thickness: 0.5),
      row(tr('subtotal'), app.money(s.subtotal)),
      if (s.discount > 0) row(tr('discount'), '- ${app.money(s.discount)}'),
      if (s.service > 0) row(tr('service'), app.money(s.service)),
      if (s.tax > 0) row(tr('tax'), app.money(s.tax)),
      row(tr('total'), app.money(s.total), st: pw.TextStyle(fontSize: roll ? 11 : 14, fontWeight: pw.FontWeight.bold)),
      row('${tr('paid')} (${tr(s.method)})', app.money(s.paid)),
      if (s.due > 0.004) row(tr('due'), app.money(s.due), st: bold),
      if (app.receiptFooter.isNotEmpty) ...[
        pw.SizedBox(height: 8),
        pw.Text(app.receiptFooter, textAlign: pw.TextAlign.center, style: small),
      ],
      pw.SizedBox(height: 6),
      if (qr != null)
        pw.Center(
          child: pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(),
            data: qr,
            // The signed Phase 2 code holds much more data: print it larger.
            width: signed != null ? (roll ? 130 : 160) : (roll ? 90 : 120),
            height: signed != null ? (roll ? 130 : 160) : (roll ? 90 : 120),
          ),
        )
      else
        pw.BarcodeWidget(
          barcode: pw.Barcode.code128(),
          data: 'INV${s.id}',
          height: 28,
          drawText: false,
        ),
    ]),
  ));
  return doc.save();
}

/// A generic A4 report: a title and sections of (label, value) rows.
Future<void> sharePdfReport(String title, List<(String, List<(String, String)>)> sections) async {
  final font = await _cairo();
  final titleFont = await _title();
  final doc = pw.Document(theme: pw.ThemeData.withFont(base: font, bold: font));
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    textDirection: app.rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
    header: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text(app.storeName.isEmpty ? tr('app') : app.storeName,
          style: pw.TextStyle(font: titleFont, fontSize: 18)),
      pw.Text(title, style: const pw.TextStyle(fontSize: 12)),
      pw.SizedBox(height: 8),
    ]),
    build: (_) => [
      for (final s in sections) ...[
        pw.Container(
          color: PdfColors.blue50,
          padding: const pw.EdgeInsets.all(4),
          child: pw.Text(s.$1, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ),
        for (final r in s.$2)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 4),
            child: pw.Row(children: [pw.Expanded(child: pw.Text(r.$1)), pw.Text(r.$2)]),
          ),
        pw.SizedBox(height: 10),
      ],
    ],
  ));
  await Printing.sharePdf(bytes: await doc.save(), filename: 'report.pdf');
}

Future<void> printReceipt(Sale s) async {
  final bytes = await receiptPdf(s);
  await Printing.layoutPdf(onLayout: (_) async => bytes, name: 'invoice-${s.id}', format: _format());
}

Future<void> shareReceipt(Sale s) async {
  await Printing.sharePdf(bytes: await receiptPdf(s), filename: 'invoice-${s.id}.pdf');
}
