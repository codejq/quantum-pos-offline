import 'package:flutter/material.dart';

import '../app_state.dart';
import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../widgets.dart';
import 'staff.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  Period _period = Period.month();
  Report? _r;
  List<(DateTime, double)> _series = [];
  bool _monthly = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await Db.report(_period.from, _period.to);
    final s = await Db.series(_period.from, _period.to);
    if (mounted) {
      setState(() {
        _r = r;
        _series = s.$1;
        _monthly = s.$2;
      });
    }
  }

  String get _range =>
      '${app.date(_period.from)} - ${app.date(_period.to.subtract(const Duration(days: 1)))}';

  /// The report as (title, rows) sections, shared by the screen and the PDF.
  List<(String, List<(String, String)>)> _sections(Report r) => [
        (tr('sales'), [
          (tr('invoices_count'), '${r.count}'),
          (tr('sales'), app.money(r.sales)),
          (tr('discount'), app.money(r.discount)),
          (tr('tax'), app.money(r.tax)),
          (tr('revenue'), app.money(r.sales - r.tax)),
          (tr('collected'), app.money(r.collected)),
        ]),
        (tr('profit'), [
          (tr('revenue'), app.money(r.sales - r.tax)),
          (tr('cogs'), '- ${app.money(r.cogs)}'),
          (tr('gross_profit'), app.money(r.gross)),
          (tr('expenses'), '- ${app.money(r.expenses)}'),
          (tr('net_profit'), app.money(r.net)),
        ]),
        (tr('purchases'), [(tr('purchases'), app.money(r.purchases))]),
        (tr('balance'), [
          (tr('receivable'), app.money(r.receivable)),
          (tr('payable'), app.money(r.payable)),
          (tr('stock_cost'), app.money(r.stockCost)),
          (tr('stock_value'), app.money(r.stockValue)),
        ]),
        if (r.top.isNotEmpty)
          (tr('top_products'), [for (final t in r.top) ('${t.$1} (${app.number(t.$2)})', app.money(t.$3))]),
        if (r.expenseByCategory.isNotEmpty)
          (tr('expenses_by_cat'), [for (final e in r.expenseByCategory) (e.$1, app.money(e.$2))]),
      ];

  @override
  Widget build(BuildContext context) {
    final r = _r;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: BlueBar(
        title: Text(tr('reports')),
        actions: [
          if (app.bookingsOn)
            IconButton(
              tooltip: tr('commissions'),
              icon: const Icon(Icons.payments_rounded),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommissionsScreen())),
            ),
          if (r != null)
            IconButton(
              tooltip: 'PDF',
              icon: const Icon(Icons.picture_as_pdf_rounded),
              onPressed: () => sharePdfReport('${tr('reports')} $_range', _sections(r)),
            ),
        ],
      ),
      body: Column(children: [
        PeriodBar(
          value: _period,
          onChanged: (p) {
            setState(() => _period = p);
            _load();
          },
        ),
        Expanded(
          child: r == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.all(12), children: [
                  Row(children: [
                    Expanded(child: _Big(tr('sales'), app.money(r.sales), cs.primary)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _Big(tr('net_profit'), app.money(r.net), r.net >= 0 ? Colors.green.shade700 : cs.error)),
                  ]),
                  if (_series.length > 1)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Icon(Icons.bar_chart_rounded, color: cs.primary),
                            const SizedBox(width: 6),
                            Text(tr(_monthly ? 'sales_by_month' : 'sales_by_day'),
                                style: Theme.of(context).textTheme.titleSmall),
                          ]),
                          const SizedBox(height: 10),
                          SizedBox(height: 140, child: SalesBars(_series, monthly: _monthly)),
                        ]),
                      ),
                    ),
                  for (final s in _sections(r))
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Text(s.$1, style: Theme.of(context).textTheme.titleMedium),
                          const Divider(),
                          for (final row in s.$2) KV(row.$1, row.$2),
                        ]),
                      ),
                    ),
                ]),
        ),
      ]),
    );
  }
}

class _Big extends StatelessWidget {
  const _Big(this.label, this.value, this.color);
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            Text(label),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
            ),
          ]),
        ),
      );
}
