import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../widgets.dart';
import 'appointments.dart';
import 'expenses.dart';
import 'invoices.dart';
import 'parties.dart';
import 'products.dart';
import 'purchases.dart';
import 'reports.dart';
import 'sell.dart';
import 'settings.dart';
import 'staff.dart';
import 'web.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    // Settings may have changed which tiles show.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Each module gets its own colour so the grid is easy to scan.
    final tiles = <(IconData, Color, String, Widget)>[
      (Icons.point_of_sale_rounded, const Color(0xFF1565C0), 'sell', const SellScreen()),
      if (app.bookingsOn) ...[
        (Icons.event_available_rounded, const Color(0xFF7B1FA2), 'appointments', const AppointmentsScreen()),
        (Icons.badge_rounded, const Color(0xFF455A64), 'staff', const StaffScreen()),
      ],
      (Icons.inventory_2_rounded, const Color(0xFF00897B), 'products', const ProductsScreen()),
      (Icons.receipt_long_rounded, const Color(0xFF5E35B1), 'invoices', const InvoicesScreen()),
      (Icons.groups_rounded, const Color(0xFF0288D1), 'customers', const PartiesScreen(kind: 'C')),
      (Icons.local_shipping_rounded, const Color(0xFF6D4C41), 'suppliers', const PartiesScreen(kind: 'S')),
      (Icons.shopping_cart_checkout_rounded, const Color(0xFFEF6C00), 'purchases', const PurchasesScreen()),
      (Icons.account_balance_wallet_rounded, const Color(0xFFD81B60), 'expenses', const ExpensesScreen()),
      (Icons.insights_rounded, const Color(0xFF2E7D32), 'reports', const ReportsScreen()),
      (Icons.computer_rounded, const Color(0xFF00838F), 'web', const WebScreen()),
      (Icons.tune_rounded, const Color(0xFF546E7A), 'settings', const SettingsScreen()),
    ];
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(const SellScreen()),
        icon: const Icon(Icons.add_shopping_cart_rounded),
        label: Text(tr('new_sale')),
      ),
      body: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            // Gradient header with the store name and date.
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
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(children: [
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
                const SizedBox(height: 12),
                const UpgradeBanner(),
              ]),
            ),
          ],
        ),
    );
  }
}

/// A small link to Quantum Billing for stores that outgrow this app.
class UpgradeBanner extends StatelessWidget {
  const UpgradeBanner({super.key});

  static String get url =>
      app.lang == 'ar' ? 'https://www.quantum-billing.com/ar/' : 'https://www.quantum-billing.com/en';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            Icon(Icons.rocket_launch_rounded, color: cs.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(tr('upgrade_banner'),
                  style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w600, fontSize: 13)),
            ),
            Icon(app.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: cs.primary),
          ]),
        ),
      ),
    );
  }
}
