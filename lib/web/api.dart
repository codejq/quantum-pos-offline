import 'dart:convert';

import '../app_state.dart';
import '../booking.dart';
import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../reports_data.dart';
import '../send.dart' show smtpConfigured, smtpSend, waNumber;
import '../screens/sell.dart' show Cart, CartLine;
import '../strings.dart';
import '../zatca/service.dart';

/// A file to send back instead of JSON.
class ApiFile {
  final List<int> bytes;
  final String type;
  final String? name;
  const ApiFile(this.bytes, this.type, [this.name]);
}

/// A request the user can fix; [message] is shown on the page.
class ApiError implements Exception {
  final int code;
  final String message;
  ApiError(this.message, [this.code = 400]);
  @override
  String toString() => message;
}

/// The JSON API behind the web page: the same actions as the app's screens,
/// on the same database and with the same rules.
class Api {
  Api._();

  /// Settings the web page may change. The rest stay on the phone.
  static const settingKeys = [
    'store_name', 'store_phone', 'store_address', 'tax_number', 'currency', 'decimals', //
    'tax_mode', 'tax_rate', 'service_pct', 'max_discount', 'neg_stock', 'receipt_footer',
  ];

  static Future<Object?> handle(String method, String path, Map<String, String> q, Map<String, dynamic> b) async {
    switch ((method, path)) {
      case ('GET', '/api/meta'):
        return meta();
      case ('GET', '/api/home'):
        return _home();
      // ---- products
      case ('GET', '/api/products'):
        return [for (final p in await Db.products()) _product(p)];
      case ('GET', '/api/categories'):
        return await Db.categories();
      case ('POST', '/api/product/save'):
        return _saveProduct(b);
      case ('POST', '/api/product/delete'):
        await Db.deleteProduct(_int(b['id']));
        Db.productsChanged.value++;
        return {'ok': true};
      // ---- selling
      case ('POST', '/api/sale/quote'):
        return _totals(await _cart(b));
      case ('POST', '/api/sale'):
        return _sell(b);
      case ('GET', '/api/sales'):
        return [for (final s in await Db.sales(_range(q).$1, _range(q).$2)) _saleHead(s)];
      case ('GET', '/api/sale'):
        return _sale(_int(q['id']));
      case ('POST', '/api/sale/void'):
        return _void(_int(b['id']));
      case ('GET', '/api/sale/pdf'):
        return _pdf(_int(q['id']), a4: q['a4'] == '1');
      case ('POST', '/api/zatca/send'):
        return {'status': await Zatca.send(_int(b['id']))};
      // ---- customers and suppliers
      case ('GET', '/api/parties'):
        return [for (final p in await Db.parties(q['kind'] == 'S' ? 'S' : 'C')) _party(p)];
      case ('GET', '/api/party'):
        return _partyDetail(_int(q['id']));
      case ('POST', '/api/party/save'):
        return _saveParty(b);
      case ('POST', '/api/party/delete'):
        if (!await Db.deleteParty(_int(b['id']))) throw ApiError(tr('cannot_delete_balance'));
        return {'ok': true};
      case ('POST', '/api/party/payment'):
        return _payment(b);
      // ---- purchases
      case ('GET', '/api/purchases'):
        return [for (final p in await Db.purchases(_range(q).$1, _range(q).$2)) _purchaseHead(p)];
      case ('GET', '/api/purchase'):
        return _purchaseDetail(_int(q['id']));
      case ('POST', '/api/purchase'):
        return _purchase(b);
      // ---- expenses
      case ('GET', '/api/expenses'):
        return [for (final e in await Db.expenses(_range(q).$1, _range(q).$2)) _expense(e)];
      case ('POST', '/api/expense/save'):
        return _saveExpense(b);
      case ('POST', '/api/expense/delete'):
        await Db.deleteExpense(_int(b['id']));
        return {'ok': true};
      // ---- staff, commissions and appointments
      case ('GET', '/api/staff'):
        return [for (final st in await Db.staff()) _staff(st)];
      case ('POST', '/api/staff/save'):
        return _saveStaff(b);
      case ('POST', '/api/staff/delete'):
        await Db.deleteStaff(_int(b['id']));
        return {'ok': true};
      case ('GET', '/api/commissions'):
        return [
          for (final c in await Db.commissions(_range(q).$1, _range(q).$2))
            {'id': c.staffId, 'name': c.name, 'services': c.services, 'net': c.net, 'commission': c.commission},
        ];
      case ('GET', '/api/appointments'):
        return [for (final a in await Db.appointments(_range(q).$1, _range(q).$2)) _appointment(a)];
      case ('POST', '/api/appointment/save'):
        return _saveAppointment(b);
      case ('POST', '/api/appointment/status'):
        final status = '${b['status']}';
        if (!Appointment.statuses.contains(status)) throw ApiError(tr('invalid'));
        await Db.setAppointment(_int(b['id']), {'status': status});
        Db.appointmentsChanged.value++;
        return {'ok': true};
      case ('POST', '/api/appointment/delete'):
        await Db.deleteAppointment(_int(b['id']));
        Db.appointmentsChanged.value++;
        return {'ok': true};
      case ('POST', '/api/appointment/message'):
        return _appointmentMessage(b);
      case ('POST', '/api/appointment/email'):
        return _appointmentEmail(b);
      // ---- reports and settings
      case ('GET', '/api/report'):
        return _report(_range(q).$1, _range(q).$2);
      case ('GET', '/api/report/sections'):
        return [
          for (final s in await reportSections(_reportKind(q), _range(q).$1, _range(q).$2))
            [s.$1, [for (final r in s.$2) [r.$1, r.$2]]],
        ];
      case ('GET', '/api/report/pdf'):
        final kind = _reportKind(q);
        final (from, to) = _range(q);
        return ApiFile(await reportPdf(reportTitle(kind, from, to), await reportSections(kind, from, to)),
            'application/pdf', '$kind.pdf');
      case ('GET', '/api/settings'):
        return {for (final k in settingKeys) k: app.get(k)};
      case ('POST', '/api/settings'):
        return _saveSettings(b);
    }
    return null;
  }

  // ------------------------------------------------------------------ helpers

  static int _int(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? (throw ApiError(tr('invalid')));
  static int? _intOrNull(Object? v) => v == null || v == '' ? null : _int(v);
  static double _num(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}'.trim()) ?? 0;
  static String? _text(Object? v) {
    final s = '${v ?? ''}'.trim();
    return s.isEmpty ? null : s;
  }

  static String _reportKind(Map<String, String> q) {
    final kind = q['kind'] ?? '';
    if (kind != 'financial_summary' && !reportKinds.contains(kind)) throw ApiError(tr('not_found'), 404);
    return kind;
  }

  /// from/to as yyyy-mm-dd; to is inclusive here and exclusive in the database.
  static (DateTime, DateTime) _range(Map<String, String> q) {
    final now = DateTime.now();
    DateTime day(String? s, DateTime fallback) {
      final d = DateTime.tryParse(s ?? '');
      return d == null ? fallback : DateTime(d.year, d.month, d.day);
    }

    final from = day(q['from'], DateTime(now.year, now.month));
    final to = day(q['to'], DateTime(now.year, now.month, now.day));
    return (from, DateTime(to.year, to.month, to.day + 1));
  }

  static Map<String, Object?> meta() => {
        'lang': app.lang,
        'rtl': app.rtl,
        'store': app.storeName.isEmpty ? tr('app') : app.storeName,
        'currency': app.currency,
        'decimals': app.decimals,
        'taxMode': app.taxMode.name,
        'taxRate': app.taxRate,
        'servicePct': app.servicePct,
        'maxDiscount': app.maxDiscountPct,
        'negStock': app.allowNegativeStock,
        'phase2': app.zatcaPhase2,
        'bookings': app.bookingsOn,
        'smtp': smtpConfigured,
        'duration': app.defaultDuration,
        't': S.all(app.lang),
      };

  static Future<Map<String, Object?>> _home() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final r = await Db.report(today, today.add(const Duration(days: 1)));
    final low = await Db.products(lowOnly: true);
    return {'sales': r.sales, 'profit': r.gross, 'count': r.count, 'low': low.length};
  }

  static Future<ApiFile> _pdf(int id, {bool a4 = false}) async {
    final s = await Db.sale(id);
    if (s == null) throw ApiError(tr('not_found'), 404);
    return a4
        ? ApiFile(await invoiceA4Pdf(s), 'application/pdf', 'invoice-${s.id}-a4.pdf')
        : ApiFile(await receiptPdf(s), 'application/pdf', 'invoice-${s.id}.pdf');
  }

  static Future<Object> _payment(Map<String, dynamic> b) async {
    final amount = _num(b['amount']);
    if (amount == 0) throw ApiError('${tr('amount')}: ${tr('invalid')}');
    await Db.addPayment(_int(b['id']), amount, '${b['note'] ?? ''}'.trim());
    return {'ok': true};
  }

  static Future<Object> _purchaseDetail(int id) async {
    final p = await Db.purchase(id);
    if (p == null) throw ApiError(tr('not_found'), 404);
    return {
      ..._purchaseHead(p),
      'items': [for (final i in p.items) {'name': i.name, 'qty': i.qty, 'cost': i.cost, 'total': i.total}],
    };
  }

  static Future<Object> _saveSettings(Map<String, dynamic> b) async {
    const numbers = {'decimals', 'tax_rate', 'service_pct', 'max_discount'};
    for (final e in b.entries) {
      if (!settingKeys.contains(e.key)) continue;
      final v = '${e.value ?? ''}'.trim();
      if (numbers.contains(e.key) && v.isNotEmpty && double.tryParse(v) == null) {
        throw ApiError('${tr(e.key)}: ${tr('invalid')}');
      }
      if (e.key == 'tax_mode' && !TaxMode.values.any((m) => m.name == v)) continue;
      if (e.key == 'neg_stock' && v != '0' && v != '1') continue;
      await app.set(e.key, v);
    }
    return {'ok': true};
  }

  // ------------------------------------------------------------------ products

  static Map<String, Object?> _product(Product p) => {
        'id': p.id,
        'name': p.name,
        'barcode': p.barcode ?? '',
        'category': p.category ?? '',
        'price': p.price,
        'cost': p.cost,
        'stock': p.stock,
        'unit': p.unit ?? '',
        'lowStock': p.lowStock,
        'trackStock': p.trackStock,
        'low': p.isLow,
      };

  static Future<Object> _saveProduct(Map<String, dynamic> b) async {
    final name = _text(b['name']);
    if (name == null) throw ApiError('${tr('name')}: ${tr('required')}');
    final barcode = _text(b['barcode']);
    final id = _intOrNull(b['id']);
    if (barcode != null) {
      final other = await Db.productByBarcode(barcode);
      if (other != null && other.id != id) throw ApiError('${tr('barcode')}: ${other.name}');
    }
    final p = Product(
      id: id,
      name: name,
      barcode: barcode,
      category: _text(b['category']),
      price: _num(b['price']),
      cost: _num(b['cost']),
      stock: _num(b['stock']),
      unit: _text(b['unit']),
      lowStock: _num(b['lowStock']),
      trackStock: b['trackStock'] != false,
    );
    await Db.saveProduct(p);
    Db.productsChanged.value++;
    return _product(p);
  }

  // ------------------------------------------------------------------ selling

  /// Builds the cart the app would build, from product ids, so prices and
  /// costs come from the database unless the cashier changed a price.
  static Future<Cart> _cart(Map<String, dynamic> b) async {
    final products = {for (final p in await Db.products()) p.id!: p};
    final staff = {for (final st in await Db.staff()) st.id!: st};
    final cart = Cart();
    // Who did the work: per line, or one staff member for the whole sale.
    final saleStaff = staff[_intOrNull(b['staff'])];
    for (final l in (b['lines'] as List? ?? const [])) {
      final p = products[_int((l as Map)['id'])];
      final qty = _num(l['qty']);
      if (p == null || qty <= 0) continue;
      final line = CartLine(p, qty: qty, staff: staff[_intOrNull(l['staff'])] ?? saleStaff);
      if (l['price'] != null) line.price = _num(l['price']).clamp(0, double.infinity).toDouble();
      cart.lines.add(line);
    }
    cart.discountValue = _num(b['discount']).clamp(0, double.infinity).toDouble();
    cart.discountPct = b['pct'] == true;
    if (b['service'] != null) cart.servicePct = _num(b['service']).clamp(0, 100).toDouble();
    return cart;
  }

  static Map<String, Object?> _totals(Cart c) => {
        'subtotal': c.subtotal,
        'discount': c.discount,
        'service': c.service,
        'servicePct': c.servicePct,
        'tax': c.tax,
        'total': c.total,
      };

  static Future<Object> _sell(Map<String, dynamic> b) async {
    final cart = await _cart(b);
    if (cart.lines.isEmpty) throw ApiError(tr('cart_empty'));
    const methods = ['cash', 'card', 'transfer', 'credit'];
    final method = methods.contains(b['method']) ? b['method'] as String : 'cash';
    final customerId = _intOrNull(b['customer']);
    final customer = customerId == null ? null : await Db.party(customerId);
    final total = cart.total;
    final paid = b['paid'] == null || '${b['paid']}'.trim().isEmpty
        ? (method == 'credit' ? 0.0 : total)
        : _num(b['paid']);
    if (paid < total - 0.004 && customer == null) throw ApiError(tr('credit_needs_customer'));
    if (!app.allowNegativeStock) {
      for (final l in cart.lines) {
        if (l.product.trackStock && l.qty > l.product.stock) throw ApiError('${tr('stock_short')} ${l.product.name}');
      }
    }
    final sale = Sale(
      date: DateTime.now(),
      partyId: customer?.id,
      subtotal: cart.subtotal,
      discount: cart.discount,
      service: cart.service,
      tax: cart.tax,
      total: total,
      paid: paid > total ? total : r2(paid),
      method: method,
      note: _text(b['note']),
      items: [for (final l in cart.lines) l.toItem()],
    );
    final id = await Db.saveSale(sale);
    Db.productsChanged.value++;
    String? warning;
    if (app.zatcaPhase2) {
      try {
        final saved = await Db.sale(id);
        if (saved != null) await Zatca.sign(saved);
      } catch (e) {
        warning = 'ZATCA: $e';
      }
    }
    return {'id': id, 'change': paid > total ? r2(paid - total) : 0, 'warning': warning};
  }

  static Map<String, Object?> _saleHead(Sale s) => {
        'id': s.id,
        'date': s.date.toIso8601String(),
        'customer': s.partyName ?? '',
        'total': s.total,
        'paid': s.paid,
        'due': r2(s.due),
        'method': s.method,
        'voided': s.voided,
      };

  static Future<Object> _sale(int id) async {
    final s = await Db.sale(id);
    if (s == null) throw ApiError(tr('not_found'), 404);
    final docs = <Map<String, Object?>>[];
    for (final t in ['388', '381']) {
      final d = await Db.zatcaDoc(id, t);
      if (d != null) docs.add({'id': d['id'], 'type': t, 'status': d['status'], 'message': d['message'] ?? ''});
    }
    return {
      ..._saleHead(s),
      'subtotal': s.subtotal,
      'discount': s.discount,
      'service': s.service,
      'tax': s.tax,
      'note': s.note ?? '',
      'items': [for (final i in s.items) {'name': i.name, 'qty': i.qty, 'price': i.price, 'total': i.total}],
      'zatca': docs,
    };
  }

  static Future<Object> _void(int id) async {
    final before = await Db.sale(id);
    if (before == null) throw ApiError(tr('not_found'), 404);
    if (before.voided) return _sale(id);
    final signed = await Db.zatcaDoc(id, '388') != null;
    await Db.voidSale(id);
    Db.productsChanged.value++;
    // A signed invoice is cancelled with a credit note, as in the app.
    if (signed) {
      final s = await Db.sale(id);
      if (s != null) await Zatca.sign(s, type: '381');
    }
    return _sale(id);
  }

  // ------------------------------------------------------------------ parties

  static Map<String, Object?> _party(Party p) => {
        'id': p.id,
        'kind': p.kind,
        'name': p.name,
        'phone': p.phone ?? '',
        'email': p.email ?? '',
        'address': p.address ?? '',
        'note': p.note ?? '',
        'balance': p.balance,
      };

  static Future<Object> _partyDetail(int id) async {
    final p = await Db.party(id);
    if (p == null) throw ApiError(tr('not_found'), 404);
    final ledger = await Db.partyLedger(p);
    return {
      ..._party(p),
      'ledger': [
        for (final e in ledger)
          {
            'type': e['type'],
            'id': e['id'],
            'date': e['date'],
            'amount': e['amount'],
            'paid': e['paid'],
            'note': e['note'] ?? '',
          }
      ],
    };
  }

  static Future<Object> _saveParty(Map<String, dynamic> b) async {
    final name = _text(b['name']);
    if (name == null) throw ApiError('${tr('name')}: ${tr('required')}');
    final id = _intOrNull(b['id']);
    final old = id == null ? null : await Db.party(id);
    final p = Party(
      id: id,
      kind: old?.kind ?? (b['kind'] == 'S' ? 'S' : 'C'),
      name: name,
      phone: _text(b['phone']),
      email: _text(b['email']),
      address: _text(b['address']),
      note: _text(b['note']),
      balance: old?.balance ?? 0,
    );
    p.id = await Db.saveParty(p);
    return _party(p);
  }

  // ------------------------------------------------------------------ purchases

  static Map<String, Object?> _purchaseHead(Purchase p) => {
        'id': p.id,
        'date': p.date.toIso8601String(),
        'supplier': p.partyName ?? '',
        'total': p.total,
        'paid': p.paid,
        'due': r2(p.total - p.paid),
        'note': p.note ?? '',
      };

  static Future<Object> _purchase(Map<String, dynamic> b) async {
    final products = {for (final p in await Db.products()) p.id!: p};
    final items = <PurchaseItem>[];
    for (final l in (b['lines'] as List? ?? const [])) {
      final p = products[_int((l as Map)['id'])];
      final qty = _num(l['qty']);
      if (p == null || qty == 0) continue;
      items.add(PurchaseItem(productId: p.id, name: p.name, qty: qty, cost: _num(l['cost'])));
    }
    if (items.isEmpty) throw ApiError(tr('cart_empty'));
    final total = r2(items.fold(0.0, (a, i) => a + i.total));
    final supplierId = _intOrNull(b['supplier']);
    final paid = b['paid'] == null || '${b['paid']}'.trim().isEmpty ? total : _num(b['paid']);
    if (paid < total - 0.004 && supplierId == null) throw ApiError(tr('supplier'));
    final id = await Db.savePurchase(
      Purchase(
        date: DateTime.now(),
        partyId: supplierId,
        total: total,
        paid: paid > total ? total : r2(paid),
        note: _text(b['note']),
        items: items,
      ),
      updateCost: b['updateCost'] != false,
    );
    Db.productsChanged.value++;
    return {'id': id};
  }

  // ------------------------------------------------------------------ expenses

  static Map<String, Object?> _expense(Expense e) => {
        'id': e.id,
        'date': e.date.toIso8601String(),
        'category': e.category ?? '',
        'amount': e.amount,
        'note': e.note ?? '',
      };

  static Map<String, Object?> _staff(Staff st) =>
      {'id': st.id, 'name': st.name, 'phone': st.phone, 'commission': st.commission};

  static Future<Object> _saveStaff(Map<String, dynamic> b) async {
    final name = _text(b['name']) ?? (throw ApiError(tr('name')));
    final st = Staff(
      id: _intOrNull(b['id']),
      name: name,
      phone: _text(b['phone']),
      commission: _num(b['commission']).clamp(0, 100).toDouble(),
    );
    return {'id': await Db.saveStaff(st)};
  }

  static Map<String, Object?> _appointment(Appointment a) => {
        'id': a.id,
        'start': a.start.toIso8601String(),
        'minutes': a.minutes,
        'party': a.partyId,
        'name': a.name,
        'phone': a.phone,
        'email': a.email,
        'service': a.service,
        'staff': a.staffId,
        'staffName': a.staffName,
        'status': a.status,
        'note': a.note,
        'reminded': a.reminded,
      };

  /// Saves a booking. A clash with the staff member's other bookings is
  /// returned unsaved unless the page sends force: true.
  static Future<Object> _saveAppointment(Map<String, dynamic> b) async {
    final start = DateTime.tryParse('${b['start']}') ?? (throw ApiError(tr('time')));
    final id = _intOrNull(b['id']);
    final old = id == null ? null : await Db.appointment(id);
    final a = Appointment(
      id: id,
      start: start,
      minutes: _int(b['minutes'] ?? app.defaultDuration).clamp(5, 1440).toInt(),
      partyId: _intOrNull(b['party']),
      name: _text(b['name']) ?? (throw ApiError(tr('customer_name'))),
      phone: _text(b['phone']),
      email: _text(b['email']),
      service: _text(b['service']),
      staffId: _intOrNull(b['staff']),
      note: _text(b['note']),
      status: old?.status ?? 'booked',
      reminded: old?.reminded ?? false,
    );
    final clash = await Db.clash(a);
    if (clash != null && b['force'] != true) return {'clash': clash.staffName ?? ''};
    final saved = await Db.saveAppointment(a);
    Db.appointmentsChanged.value++;
    return {'id': saved};
  }

  /// The confirmation or reminder text and its WhatsApp link; a reminder is
  /// marked as sent.
  static Future<Object> _appointmentMessage(Map<String, dynamic> b) async {
    final a = await Db.appointment(_int(b['id'])) ?? (throw ApiError(tr('not_found'), 404));
    final reminder = b['kind'] == 'remind';
    final text = bookingMessage(a, reminder: reminder);
    if (reminder && !a.reminded) {
      await Db.setAppointment(a.id!, {'reminded': 1});
      Db.appointmentsChanged.value++;
    }
    final phone = a.phone ?? '';
    return {
      'text': text,
      'wa': phone.isEmpty ? null : 'https://wa.me/${waNumber(phone)}?text=${Uri.encodeComponent(text)}',
    };
  }

  static Future<Object> _appointmentEmail(Map<String, dynamic> b) async {
    final a = await Db.appointment(_int(b['id'])) ?? (throw ApiError(tr('not_found'), 404));
    if (!smtpConfigured) throw ApiError(tr('smtp_not_set'));
    final to = _text(b['to']) ?? a.email ?? (throw ApiError(tr('no_email')));
    if (!to.contains('@')) throw ApiError(tr('no_email'));
    try {
      await smtpSend(to: to, subject: bookingSubject(a), body: bookingMessage(a));
    } catch (e) {
      throw ApiError('${tr('send_failed')}: $e');
    }
    return {'ok': true};
  }

  static Future<Object> _saveExpense(Map<String, dynamic> b) async {
    final amount = _num(b['amount']);
    if (amount <= 0) throw ApiError('${tr('amount')}: ${tr('invalid')}');
    final now = DateTime.now();
    final d = DateTime.tryParse('${b['date'] ?? ''}');
    final e = Expense(
      id: _intOrNull(b['id']),
      date: d == null ? now : DateTime(d.year, d.month, d.day, now.hour, now.minute),
      category: _text(b['category']),
      amount: amount,
      note: _text(b['note']),
    );
    await Db.saveExpense(e);
    return {'ok': true};
  }

  // ------------------------------------------------------------------ reports

  static Future<Object> _report(DateTime from, DateTime to) async {
    final r = await Db.report(from, to);
    final (series, monthly) = await Db.series(from, to);
    return {
      'count': r.count,
      'sales': r.sales,
      'tax': r.tax,
      'discount': r.discount,
      'revenue': r.sales - r.tax,
      'collected': r.collected,
      'cogs': r.cogs,
      'gross': r.gross,
      'expenses': r.expenses,
      'net': r.net,
      'purchases': r.purchases,
      'receivable': r.receivable,
      'payable': r.payable,
      'stockCost': r.stockCost,
      'stockValue': r.stockValue,
      'top': [for (final t in r.top) {'name': t.$1, 'qty': t.$2, 'total': t.$3}],
      'expenseByCategory': [for (final e in r.expenseByCategory) {'name': e.$1, 'total': e.$2}],
      'series': [for (final s in series) {'date': s.$1.toIso8601String().substring(0, 10), 'total': s.$2}],
      'monthly': monthly,
    };
  }

  /// For the server: JSON from a request body, or an empty map.
  static Map<String, dynamic> decode(List<int> bytes) {
    if (bytes.isEmpty) return {};
    final j = jsonDecode(utf8.decode(bytes));
    return j is Map<String, dynamic> ? j : {};
  }
}
