import 'package:flutter/material.dart';

import '../app_state.dart';
import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../send.dart';
import '../widgets.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  Period _period = Period.today();
  List<Sale> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await Db.sales(_period.from, _period.to);
    if (mounted) setState(() => _items = items);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final total = _items.where((s) => !s.voided).fold<double>(0, (a, s) => a + s.total);
    return Scaffold(
      appBar: BlueBar(title: Text(tr('invoices'))),
      body: Column(children: [
        PeriodBar(
          value: _period,
          onChanged: (p) {
            setState(() => _period = p);
            _load();
          },
        ),
        ListTile(
          dense: true,
          title: Text('${tr('invoices_count')}: ${_items.where((s) => !s.voided).length}'),
          trailing: Text(app.money(total), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        const Divider(height: 1),
        Expanded(
          child: _items.isEmpty
              ? const Empty(icon: Icons.receipt_long_rounded)
              : ListView.separated(
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final s = _items[i];
                    return ListTile(
                      leading: CircleAvatar(child: Text('${s.id}', style: const TextStyle(fontSize: 12))),
                      title: Text(s.partyName ?? tr('walk_in')),
                      subtitle: Text('${app.dateTime(s.date)} • ${tr(s.method)}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(app.money(s.total),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                decoration: s.voided ? TextDecoration.lineThrough : null,
                              )),
                          if (s.voided)
                            Text(tr('voided'), style: TextStyle(color: cs.error, fontSize: 12))
                          else if (s.due > 0.004)
                            Text('${tr('due')}: ${app.money(s.due)}', style: TextStyle(color: cs.error, fontSize: 12)),
                        ],
                      ),
                      onTap: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceScreen(id: s.id!)));
                        _load();
                      },
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({super.key, required this.id, this.change = 0, this.justSold = false});
  final int id;
  final double change;
  final bool justSold;

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  Sale? _s;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final first = _s == null;
    final s = await Db.sale(widget.id);
    if (mounted) setState(() => _s = s);
    if (first && s != null && widget.justSold && app.autoPrint) printReceipt(s);
  }

  Future<void> _void() async {
    if (!await confirm(context, tr('void_confirm'))) return;
    await Db.voidSale(widget.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: BlueBar(
        title: Text('${tr('invoice')} #${widget.id}'),
        actions: [
          if (s != null && !s.voided)
            PopupMenuButton<String>(
              onSelected: (_) => _void(),
              itemBuilder: (_) => [PopupMenuItem(value: 'void', child: Text(tr('void')))],
            ),
        ],
      ),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              if (widget.justSold) ...[
                Icon(Icons.check_circle_rounded, size: 64, color: Colors.green.shade700),
                Text(tr('sale_saved'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
                if (widget.change > 0.004)
                  Text('${tr('change')}: ${app.money(widget.change)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green.shade800)),
                const SizedBox(height: 12),
              ],
              if (s.voided)
                Card(
                  color: cs.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(tr('voided'), textAlign: TextAlign.center, style: TextStyle(color: cs.onErrorContainer)),
                  ),
                ),
              KV(tr('date'), app.dateTime(s.date)),
              KV(tr('customer'), s.partyName ?? tr('walk_in')),
              KV(tr('method'), tr(s.method)),
              if ((s.note ?? '').isNotEmpty) KV(tr('note'), s.note!),
              const Divider(),
              for (final it in s.items)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(it.name),
                  subtitle: Text('${app.number(it.qty)} × ${app.money(it.price)}'),
                  trailing: Text(app.money(it.total)),
                ),
              const Divider(),
              KV(tr('subtotal'), app.money(s.subtotal)),
              if (s.discount > 0) KV(tr('discount'), '- ${app.money(s.discount)}'),
              if (s.tax > 0) KV(tr('tax'), app.money(s.tax)),
              KV(tr('total'), app.money(s.total), bold: true),
              KV(tr('paid'), app.money(s.paid)),
              if (s.due > 0.004) KV(tr('due'), app.money(s.due), bold: true, color: cs.error),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                      onPressed: () => printReceipt(s), icon: const Icon(Icons.print_rounded), label: Text(tr('print'))),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                      onPressed: () => showSendSheet(context, s), icon: const Icon(Icons.send_rounded), label: Text(tr('send'))),
                ),
              ]),
              if (widget.justSold) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                  icon: const Icon(Icons.add_shopping_cart_rounded),
                  label: Text(tr('new_sale')),
                ),
              ],
            ]),
    );
  }
}
