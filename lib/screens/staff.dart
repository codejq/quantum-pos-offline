import 'package:flutter/material.dart';

import '../app_state.dart';
import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../widgets.dart';

/// A list to choose a staff member. The first entry (id == null) means "no
/// staff". Returns null when dismissed.
Future<Staff?> pickStaff(BuildContext context) async {
  final list = await Db.staff();
  if (!context.mounted) return null;
  return showModalBottomSheet<Staff>(
    context: context,
    builder: (ctx) => SafeArea(
      child: ListView(shrinkWrap: true, children: [
        ListTile(
          leading: const Icon(Icons.person_off_rounded),
          title: Text(tr('no_staff')),
          onTap: () => Navigator.pop(ctx, Staff(name: '')),
        ),
        for (final s in list)
          ListTile(
            leading: const Icon(Icons.badge_rounded),
            title: Text(s.name),
            subtitle: s.commission > 0 ? Text('${tr('commission')} ${app.number(s.commission)}%') : null,
            onTap: () => Navigator.pop(ctx, s),
          ),
        if (list.isEmpty)
          ListTile(
            leading: const Icon(Icons.person_add_alt_1_rounded),
            title: Text(tr('add_staff')),
            subtitle: Text(tr('no_staff_yet')),
            onTap: () async {
              final s = await editStaff(ctx, Staff(name: ''));
              if (s != null && ctx.mounted) Navigator.pop(ctx, s);
            },
          ),
      ]),
    ),
  );
}

/// Add or edit a staff member in a dialog; returns it once saved.
Future<Staff?> editStaff(BuildContext context, Staff st) async {
  final name = TextEditingController(text: st.name);
  final phone = TextEditingController(text: st.phone ?? '');
  final pct = TextEditingController(text: numText(st.commission));
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(st.id == null ? tr('add_staff') : st.name),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, autofocus: true, decoration: InputDecoration(labelText: tr('name'))),
        const SizedBox(height: 8),
        TextField(
          controller: phone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(labelText: tr('phone')),
        ),
        const SizedBox(height: 8),
        NumField(controller: pct, label: tr('commission_pct')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('cancel'))),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, name.text.trim().isNotEmpty),
          child: Text(tr('save')),
        ),
      ],
    ),
  );
  if (ok != true) return null;
  st
    ..name = name.text.trim()
    ..phone = phone.text.trim().isEmpty ? null : phone.text.trim()
    ..commission = (parseNum(pct.text) ?? 0).clamp(0, 100).toDouble();
  await Db.saveStaff(st);
  return st;
}

class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  List<Staff>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await Db.staff();
    if (mounted) setState(() => _items = items);
  }

  Future<void> _edit(Staff st) async {
    if (await editStaff(context, st) != null) _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: BlueBar(
        title: Text(tr('staff')),
        actions: [
          IconButton(
            tooltip: tr('commissions'),
            icon: const Icon(Icons.payments_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommissionsScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(Staff(name: '')),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(tr('add_staff')),
      ),
      body: items == null
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? Empty(icon: Icons.badge_rounded, message: tr('no_staff_yet'))
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final s = items[i];
                    return ListTile(
                      leading: CircleAvatar(child: Text(s.name.characters.first.toUpperCase())),
                      title: Text(s.name),
                      subtitle: Text([
                        if ((s.phone ?? '').isNotEmpty) s.phone!,
                        '${tr('commission')} ${app.number(s.commission)}%',
                      ].join('  ·  ')),
                      onTap: () => _edit(s),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          if (!await confirm(context, '${tr('delete')} ${s.name}?')) return;
                          await Db.deleteStaff(s.id!);
                          _load();
                        },
                      ),
                    );
                  },
                ),
    );
  }
}

/// Net sales and commission per staff member for a week, a month or any range.
class CommissionsScreen extends StatefulWidget {
  const CommissionsScreen({super.key});

  @override
  State<CommissionsScreen> createState() => _CommissionsScreenState();
}

class _CommissionsScreenState extends State<CommissionsScreen> {
  Period _period = Period.month();
  List<StaffCommission>? _rows;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await Db.commissions(_period.from, _period.to);
    if (mounted) setState(() => _rows = rows);
  }

  String get _range => '${app.date(_period.from)} - ${app.date(_period.to.subtract(const Duration(days: 1)))}';

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final cs = Theme.of(context).colorScheme;
    final totalNet = rows?.fold(0.0, (a, r) => a + r.net) ?? 0;
    final totalCom = rows?.fold(0.0, (a, r) => a + r.commission) ?? 0;
    return Scaffold(
      appBar: BlueBar(
        title: Text(tr('commissions')),
        actions: [
          if (rows != null && rows.isNotEmpty)
            IconButton(
              tooltip: 'PDF',
              icon: const Icon(Icons.picture_as_pdf_rounded),
              onPressed: () => sharePdfReport('${tr('commissions')} $_range', [
                for (final r in rows)
                  (r.name, [
                    (tr('services_count'), app.number(r.services)),
                    (tr('net_sales'), app.money(r.net)),
                    (tr('commission'), app.money(r.commission)),
                  ]),
                (tr('total'), [(tr('net_sales'), app.money(totalNet)), (tr('commission'), app.money(totalCom))]),
              ]),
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(tr('commissions_hint'), style: TextStyle(color: cs.outline, fontSize: 12)),
        ),
        Expanded(
          child: rows == null
              ? const Center(child: CircularProgressIndicator())
              : rows.isEmpty
                  ? Empty(icon: Icons.payments_rounded, message: tr('no_commissions'))
                  : ListView(padding: const EdgeInsets.all(12), children: [
                      for (final r in rows)
                        Card(
                          child: ListTile(
                            leading: CircleAvatar(child: Text(r.name.characters.first.toUpperCase())),
                            title: Text(r.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('${tr('services_count')}: ${app.number(r.services)}  ·  '
                                '${tr('net_sales')}: ${app.money(r.net)}'),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(tr('commission'), style: TextStyle(fontSize: 11, color: cs.outline)),
                                Text(app.money(r.commission),
                                    style: TextStyle(fontWeight: FontWeight.bold, color: cs.primary, fontSize: 16)),
                              ],
                            ),
                          ),
                        ),
                      Card(
                        color: cs.primaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(children: [
                            KV(tr('net_sales'), app.money(totalNet)),
                            KV(tr('commission'), app.money(totalCom), bold: true),
                          ]),
                        ),
                      ),
                    ]),
        ),
      ]),
    );
  }
}
