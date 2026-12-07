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
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Each module gets its own colour so the grid is easy to scan.
    final tiles = <(IconData, Color, String, Widget)>[
      (Icons.point_of_sale_rounded, const Color(0xFF1565C0), 'sell', const SellScreen()),
      (Icons.inventory_2_rounded, const Color(0xFF00897B), 'products', const ProductsScreen()),
      (Icons.receipt_long_rounded, const Color(0xFF5E35B1), 'invoices', const InvoicesScreen()),
      (Icons.groups_rounded, const Color(0xFF0288D1), 'customers', const PartiesScreen(kind: 'C')),
      (Icons.local_shipping_rounded, const Color(0xFF6D4C41), 'suppliers', const PartiesScreen(kind: 'S')),
      (Icons.shopping_cart_checkout_rounded, const Color(0xFFEF6C00), 'purchases', const PurchasesScreen()),
      (Icons.account_balance_wallet_rounded, const Color(0xFFD81B60), 'expenses', const ExpensesScreen()),
      (Icons.insights_rounded, const Color(0xFF2E7D32), 'reports', const ReportsScreen()),
      (Icons.tune_rounded, const Color(0xFF546E7A), 'settings', const SettingsScreen()),
    ];
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(const SellScreen()),
        icon: const Icon(Icons.add_shopping_cart_rounded),
        label: Text(tr('new_sale')),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            // Gradient header with the store name and today's figures.
            Container(
              decoration: const BoxDecoration(
                gradient: blueGradient,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 16, 16, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const IconBadge(Icons.storefront_rounded, Color(0xFF64B5F6), size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(app.storeName.isEmpty ? tr('app') : app.storeName,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: app.lang == 'ar' ? 24 : 20,
                              fontFamily: app.lang == 'ar' ? 'Lalezar' : null,
                              fontWeight: app.lang == 'ar' ? FontWeight.normal : FontWeight.bold)),
                      Text(app.date(DateTime.now()), style: const TextStyle(color: Colors.white70)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: _Stat(tr('today_sales'), app.money(_today?.sales ?? 0), Icons.trending_up_rounded)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _Stat(tr('today_profit'), app.money(_today?.gross ?? 0), Icons.savings_rounded)),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                      child: _Stat(tr('invoices_count'), '${_today?.count ?? 0}', Icons.receipt_rounded)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _open(const ProductsScreen(lowOnly: true)),
                      child: _Stat(tr('low_stock'), '$_low', Icons.warning_amber_rounded,
                          alert: _low > 0),
                    ),
                  ),
                ]),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(children: [
                if (_week.isNotEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Icon(Icons.bar_chart_rounded, color: cs.primary),
                          const SizedBox(width: 6),
                          Text(tr('last_7_days'), style: Theme.of(context).textTheme.titleSmall),
                        ]),
                        const SizedBox(height: 10),
                        SizedBox(height: 120, child: _Bars(_week)),
                      ]),
                    ),
                  ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: MediaQuery.sizeOf(context).width > 600 ? 5 : 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  children: [
                    for (final t in tiles)
                      Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _open(t.$4),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            IconBadge(t.$1, t.$2, size: 52),
                            const SizedBox(height: 8),
                            Text(tr(t.$3),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                          ]),
                        ),
                      ),
                  ],
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

/// A frosted card on the blue header.
class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.icon, {this.alert = false});
  final String label, value;
  final IconData icon;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(children: [
        Icon(icon, color: alert ? const Color(0xFFFFB74D) : Colors.white, size: 28),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: alert ? const Color(0xFFFFB74D) : Colors.white)),
            ),
          ]),
        ),
      ]),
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
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Color(0xFF1565C0), Color(0xFF64B5F6)],
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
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
