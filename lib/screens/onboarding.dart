import 'package:flutter/material.dart';

import '../app_state.dart';
import '../db.dart';
import '../models.dart';
import '../strings.dart';
import '../widgets.dart';
import 'home.dart';
import 'settings.dart' show activities;

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _name = TextEditingController();
  final _currency = TextEditingController(text: app.currency);
  bool _sample = true;
  String _activity = 'retail';

  Future<void> _start() async {
    await app.set('store_name', _name.text.trim());
    await app.set('currency', _currency.text.trim().isEmpty ? app.currency : _currency.text.trim());
    await app.set('activity', _activity);
    if (_sample) await _addSamples();
    await app.set('onboarded', '1');
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  Future<void> _addSamples() async {
    final ar = app.rtl;
    final items = [
      (ar ? 'ماء ٣٣٠ مل' : 'Water 330 ml', ar ? 'مشروبات' : 'Drinks', 1.0, 0.5, '6281000000017'),
      (ar ? 'عصير برتقال' : 'Orange juice', ar ? 'مشروبات' : 'Drinks', 3.5, 2.0, '6281000000024'),
      (ar ? 'خبز' : 'Bread', ar ? 'مخبوزات' : 'Bakery', 2.0, 1.2, null),
      (ar ? 'حليب ١ لتر' : 'Milk 1 L', ar ? 'ألبان' : 'Dairy', 6.0, 4.5, '6281000000031'),
      (ar ? 'رز ٥ كجم' : 'Rice 5 kg', ar ? 'مواد غذائية' : 'Grocery', 35.0, 28.0, null),
      (ar ? 'شاي' : 'Tea', ar ? 'مواد غذائية' : 'Grocery', 12.0, 8.0, null),
    ];
    for (final i in items) {
      await Db.saveProduct(
          Product(name: i.$1, category: i.$2, price: i.$3, cost: i.$4, barcode: i.$5, stock: 50, lowStock: 5));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const SizedBox(height: 24),
          const Center(child: IconBadge(Icons.shopping_bag_rounded, Color(0xFF1565C0), size: 96)),
          const SizedBox(height: 12),
          Text(tr('welcome'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
          Text(tr('tagline'), textAlign: TextAlign.center, style: TextStyle(color: cs.primary)),
          const SizedBox(height: 8),
          Text(tr('welcome_text'), textAlign: TextAlign.center),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            initialValue: app.lang,
            decoration: InputDecoration(labelText: tr('language'), prefixIcon: const Icon(Icons.language_rounded)),
            items: [for (final e in S.names.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
            onChanged: (v) async {
              if (v == null) return;
              await app.set('lang', v);
              _currency.text = app.currency;
              setState(() {});
            },
          ),
          const SizedBox(height: 16),
          TextField(controller: _name, decoration: InputDecoration(labelText: tr('store_name'))),
          const SizedBox(height: 12),
          TextField(controller: _currency, decoration: InputDecoration(labelText: tr('currency'))),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _activity,
            decoration: InputDecoration(labelText: tr('activity'), prefixIcon: const Icon(Icons.category_rounded)),
            items: [for (final a in activities) DropdownMenuItem(value: a, child: Text(tr('activity_$a')))],
            onChanged: (v) => setState(() => _activity = v ?? _activity),
          ),
          const SizedBox(height: 4),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _sample,
            title: Text(tr('sample_data')),
            onChanged: (v) => setState(() => _sample = v),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _start, child: Padding(padding: const EdgeInsets.all(12), child: Text(tr('start')))),
        ]),
      ),
    );
  }
}
