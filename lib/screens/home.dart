import 'package:flutter/material.dart';

import '../app_state.dart';
import '../db.dart';
import '../models.dart';
import '../widgets.dart';
import 'expenses.dart';
import 'invoices.dart';
import 'parties.dart';
import 'products.dart';
import 'purchases.dart';
import 'reports.dart';
import 'sell.dart';
import 'settings.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Report? _today;
  List<(DateTime, double)> _week = [];
  int _low = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = Period.today();
    final r = await Db.report(p.from, p.to);
    final w = await Db.daily(7);
    final low = await Db.products(lowOnly: true);
    if (!mounted) return;
    setState(() {
      _today = r;
      _week = w;
      _low = low.length;
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tiles = <(IconData, String, Widget)>[
      (Icons.point_of_sale, 'sell', const SellScreen()),
      (Icons.inventory_2_outlined, 'products', const ProductsScreen()),
      (Icons.receipt_long_outlined, 'invoices', const InvoicesScreen()),
      (Icons.people_alt_outlined, 'customers', const PartiesScreen(kind: 'C')),
      (Icons.local_shipping_outlined, 'suppliers', const PartiesScreen(kind: 'S')),
      (Icons.shopping_bag_outlined, 'purchases', const PurchasesScreen()),
      (Icons.payments_outlined, 'expenses', const ExpensesScreen()),
      (Icons.bar_chart, 'reports', const ReportsScreen()),
      (Icons.settings_outlined, 'settings', const SettingsScreen()),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(app.storeName.isEmpty ? tr('app') : app.storeName)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(const SellScreen()),
        icon: const Icon(Icons.add_shopping_cart),
        label: Text(tr('new_sale')),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
          children: [
            Row(children: [
              Expanded(child: _Stat(tr('today_sales'), app.money(_today?.sales ?? 0), Icons.trending_up, cs.primary)),
              const SizedBox(width: 8),
              Expanded(child: _Stat(tr('today_profit'), app.money(_today?.gross ?? 0), Icons.savings_outlined, Colors.green.shade700)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _Stat(tr('invoices_count'), '${_today?.count ?? 0}', Icons.receipt_outlined, cs.tertiary)),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: () => _open(const ProductsScreen(lowOnly: true)),
                  child: _Stat(tr('low_stock'), '$_low', Icons.warning_amber_rounded,
                      _low > 0 ? Colors.orange.shade800 : cs.outline),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            if (_week.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('last_7_days'), style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    SizedBox(height: 120, child: _Bars(_week)),
                  ]),
                ),
              ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: MediaQuery.sizeOf(context).width > 600 ? 5 : 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (final t in tiles)
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _open(t.$3),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(t.$1, size: 34, color: cs.primary),
                        const SizedBox(height: 6),
                        Text(tr(t.$2), textAlign: TextAlign.center),
                      ]),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.icon, this.color);
  final String label, value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// A small bar chart of daily sales.
class _Bars extends StatelessWidget {
  const _Bars(this.data);
  final List<(DateTime, double)> data;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final max = data.map((e) => e.$2).fold<double>(0, (a, b) => b > a ? b : a);
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (final d in data)
        Expanded(
          child: Tooltip(
            message: app.money(d.$2),
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Flexible(
                child: FractionallySizedBox(
                  heightFactor: max == 0 ? 0.02 : (d.$2 / max).clamp(0.02, 1.0),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(4)),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text('${d.$1.day}', style: Theme.of(context).textTheme.labelSmall),
            ]),
          ),
        ),
    ]);
  }
}
