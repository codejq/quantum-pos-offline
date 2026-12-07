import '../app_state.dart';
import '../db.dart';
import '../models.dart';
import '../strings.dart';
import 'xlsx.dart';

/// The columns of the products sheet, in order.
const productCols = ['id', 'name', 'barcode', 'category', 'price', 'cost', 'stock', 'unit', 'low_stock', 'track_stock'];

String _label(String k) => k == 'id' ? 'ID' : tr(k);

/// All active products as an .xlsx workbook. The file doubles as the import template.
Future<List<int>> exportProducts() async {
  final ps = await Db.products();
  return writeXlsx(tr('products'), [
    [for (final k in productCols) _label(k)],
    for (final p in ps)
      [p.id, p.name, p.barcode, p.category, p.price, p.cost, p.stock, p.unit, p.lowStock, p.trackStock ? 1 : 0],
  ]);
}

class ImportResult {
  int added = 0, updated = 0, skipped = 0;
  final errors = <String>[];
  Map<String, Object> toJson() => {'added': added, 'updated': updated, 'skipped': skipped, 'errors': errors};
}

/// Thrown for a file that cannot be imported at all; [key] is a string key.
class ImportError implements Exception {
  final String key;
  ImportError(this.key);
  @override
  String toString() => tr(key);
}

String _norm(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'[\s_\-]+'), ' ');

/// Which column holds which field. A header can be the key itself (price,
/// low_stock) or its label in any of the app's languages.
Map<String, int> _header(List<String> row) {
  final names = <String, String>{};
  for (final k in productCols) {
    names[_norm(k)] = k;
    for (final lang in S.langs) {
      names[_norm(S.t(lang, k))] = k;
    }
  }
  names['id'] = 'id';
  names['price'] = 'price';
  names['cost'] = 'cost';
  final out = <String, int>{};
  for (var i = 0; i < row.length; i++) {
    final k = names[_norm(row[i])];
    if (k != null) out.putIfAbsent(k, () => i);
  }
  return out;
}

/// "1 234,50", "١٢٫٥" and "6.2E+12" all read as numbers.
double? parseNum(String s) {
  var t = s.replaceAll(RegExp(r'[\s  ]'), '');
  t = t.replaceAllMapped(RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}');
  t = t.replaceAllMapped(RegExp('[۰-۹]'), (m) => '${m[0]!.codeUnitAt(0) - 0x6f0}');
  t = t.replaceAll('٫', '.').replaceAll('٬', '');
  if (t.contains(',') && !t.contains('.')) {
    // 12,5 is a decimal comma; 1,234 and 1,234,567 are thousands.
    final many = ','.allMatches(t).length > 1;
    t = many || RegExp(r',\d{3}$').hasMatch(t) ? t.replaceAll(',', '') : t.replaceAll(',', '.');
  } else {
    t = t.replaceAll(',', '');
  }
  return double.tryParse(t);
}

bool? _parseBool(String s) {
  const yes = {'1', 'yes', 'y', 'true', 'x', '✓', 'نعم', 'sí', 'si', 'oui', '是'};
  const no = {'0', 'no', 'n', 'false', 'لا', 'non', '否'};
  final t = s.trim().toLowerCase();
  if (yes.contains(t)) return true;
  if (no.contains(t)) return false;
  return null;
}

/// Imports products from an .xlsx or CSV file. A row whose ID or barcode
/// matches a product updates it; any other row adds a product. An empty
/// cell leaves that field as it was.
Future<ImportResult> importProducts(List<int> bytes) async {
  final isZip = bytes.length > 3 && bytes[0] == 0x50 && bytes[1] == 0x4b;
  final List<List<String>> rows;
  try {
    rows = isZip ? readXlsx(bytes) : readCsv(bytes);
  } on FormatException {
    throw ImportError('import_bad_file');
  }

  final start = rows.indexWhere((r) => r.any((c) => c.trim().isNotEmpty));
  if (start < 0) throw ImportError('import_bad_file');
  final cols = _header(rows[start]);
  if (!cols.containsKey('name')) throw ImportError('import_no_name');

  final existing = await Db.products();
  final byId = {for (final p in existing) p.id!: p};
  final byBarcode = {for (final p in existing) if ((p.barcode ?? '').isNotEmpty) p.barcode!: p};
  final res = ImportResult();
  void fail(int line, String msg) {
    res.skipped++;
    if (res.errors.length < 50) res.errors.add(msg.replaceAll('{n}', '$line'));
  }

  for (var r = start + 1; r < rows.length; r++) {
    final row = rows[r];
    final line = r + 1;
    String? cell(String k) {
      final i = cols[k];
      if (i == null || i >= row.length) return null;
      final v = row[i].trim();
      return v.isEmpty ? null : v;
    }

    if (row.every((c) => c.trim().isEmpty)) continue;
    final barcode = cell('barcode');
    final id = int.tryParse(cell('id') ?? '');
    final old = byId[id] ?? (barcode == null ? null : byBarcode[barcode]);
    final name = cell('name');
    if (name == null && old == null) {
      fail(line, tr('import_row_no_name'));
      continue;
    }

    final nums = <String, double>{};
    String? bad;
    for (final k in ['price', 'cost', 'stock', 'low_stock']) {
      final v = cell(k);
      if (v == null) continue;
      final n = parseNum(v);
      if (n == null) {
        bad = k;
        break;
      }
      nums[k] = n;
    }
    if (bad != null) {
      fail(line, tr('import_row_bad_number').replaceAll('{col}', tr(bad)));
      continue;
    }

    final p = old ?? Product(name: name!);
    if (name != null) p.name = name;
    if (barcode != null) p.barcode = barcode;
    p.category = cell('category') ?? p.category;
    p.unit = cell('unit') ?? p.unit;
    p.price = nums['price'] ?? p.price;
    p.cost = nums['cost'] ?? p.cost;
    p.stock = nums['stock'] ?? p.stock;
    p.lowStock = nums['low_stock'] ?? p.lowStock;
    p.trackStock = _parseBool(cell('track_stock') ?? '') ?? p.trackStock;
    try {
      await Db.saveProduct(p);
    } catch (e) {
      fail(line, '${tr('import_row_failed')} $e');
      continue;
    }
    if (old == null) {
      res.added++;
      byId[p.id!] = p;
    } else {
      res.updated++;
    }
    if ((p.barcode ?? '').isNotEmpty) byBarcode[p.barcode!] = p;
  }
  Db.productsChanged.value++;
  return res;
}
