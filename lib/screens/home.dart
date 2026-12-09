import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'add.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onOpenInbox;
  final VoidCallback onOpenReports;
  final VoidCallback onOpenLending;
  const HomeScreen({
    super.key,
    required this.onOpenInbox,
    required this.onOpenReports,
    required this.onOpenLending,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStore.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final now = DateTime.now();
        final today = dayStart(now);
        final spentToday = s.sum(TxnType.expense, today, today.add(const Duration(days: 1)));
        final ms = monthStart(now);
        final me = addMonths(ms, 1);
        final inc = s.sum(TxnType.income, ms, me);
        final exp = s.sum(TxnType.expense, ms, me);
        final diff = inc - exp;
        final ratio = s.dailyBudget <= 0 ? 0.0 : (spentToday / s.dailyBudget).clamp(0.0, 1.0).toDouble();
        final mon = DateFormat('MMM').format(now);

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 140),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(DateFormat('EEEE, d MMM').format(now),
                            style: const TextStyle(fontSize: 13, color: C.muted)),
                        const SizedBox(height: 2),
                        const Text("Today's spend",
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: 'Settings',
                    onPressed: () => showSettingsSheet(context),
                    icon: const Icon(Icons.tune),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: cardBox(color: C.ink, radius: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('Spent today', style: TextStyle(fontSize: 13, color: C.mutedDark)),
                        const Spacer(),
                        Text('Budget ${money(s.dailyBudget)}',
                            style: const TextStyle(fontSize: 12, color: C.mutedDark)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text('${s.currency} ${money(spentToday)}',
                        style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w700, color: Colors.white)),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 8,
                        backgroundColor: C.ink3,
                        color: ratio >= 1 ? C.orange : C.tealBright,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _Mini(label: 'Income · $mon', value: '+${money(inc)}', color: C.greenBright, onTap: onOpenReports),
                        const SizedBox(width: 8),
                        _Mini(label: 'Expense · $mon', value: '−${money(exp)}', color: C.orangeLight, onTap: onOpenReports),
                        const SizedBox(width: 8),
                        _Mini(
                          label: 'Difference',
                          value: '${diff >= 0 ? '+' : '−'}${money(diff.abs())}',
                          color: Colors.white,
                          onTap: onOpenReports,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (s.pending.isNotEmpty) ...[
                const SizedBox(height: 16),
                Material(
                  color: C.orangeSoft,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: Color(0xFFF6D3AE)),
                  ),
                  child: ListTile(
                    onTap: onOpenInbox,
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: cardBox(color: C.orange, radius: 10),
                      child: const Icon(Icons.sms_outlined, color: Colors.white, size: 20),
                    ),
                    title: Text('${s.pending.length} new from SMS & notifications',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Tap to review and confirm', style: TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
              ],
              if (s.toReceive > 0 || s.toPay > 0) ...[
                const SizedBox(height: 12),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: onOpenLending,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: cardBox(color: const Color(0xFFEEF5F4), radius: 10),
                            child: const Icon(Icons.handshake_outlined, color: C.teal, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Lending', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                const SizedBox(height: 2),
                                Text.rich(
                                  TextSpan(
                                    style: const TextStyle(fontSize: 12, color: C.muted),
                                    children: [
                                      const TextSpan(text: 'To receive '),
                                      TextSpan(
                                        text: money(s.toReceive),
                                        style: const TextStyle(color: C.green, fontWeight: FontWeight.w600),
                                      ),
                                      const TextSpan(text: '  ·  To pay '),
                                      TextSpan(
                                        text: money(s.toPay),
                                        style: const TextStyle(color: C.orange, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              const Text('Recent', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              if (s.txns.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: cardBox(radius: 14),
                  child: const Text(
                    'No entries yet.\nTap + to add, the mic to speak, or open Inbox to scan bank SMS.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: C.muted, height: 1.5),
                  ),
                ),
              for (final t in s.txns.take(40))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Dismissible(
                    key: ValueKey(t.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: cardBox(color: const Color(0xFFDC2626), radius: 14),
                      child: const Icon(Icons.delete_outline, color: Colors.white),
                    ),
                    onDismissed: (_) => s.deleteTxn(t.id),
                    child: TxnTile(
                      t,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => AddScreen(existing: t)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Mini extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;
  const _Mini({required this.label, required this.value, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: C.ink2,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: C.mutedDark)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void showSettingsSheet(BuildContext context) {
  final s = AppStore.instance;
  final currency = TextEditingController(text: s.currency);
  final budget = TextEditingController(text: money(s.dailyBudget));
  var decimals = s.decimals;
  var autoAdd = s.autoAdd;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Settings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: currency,
                    decoration: const InputDecoration(labelText: 'Currency (e.g. OMR, INR, AED)'),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<int>(
                  value: decimals,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('0 dp')),
                    DropdownMenuItem(value: 2, child: Text('2 dp')),
                    DropdownMenuItem(value: 3, child: Text('3 dp')),
                  ],
                  onChanged: (v) => setSheet(() => decimals = v ?? 3),
                ),
              ],
            ),
            TextField(
              controller: budget,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Daily budget'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto-add captured SMS / notifications'),
              subtitle: const Text('Skip the review step'),
              value: autoAdd,
              onChanged: (v) => setSheet(() => autoAdd = v),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () {
                s.updateSettings(
                  currency: currency.text,
                  decimals: decimals,
                  dailyBudget: double.tryParse(budget.text.trim()),
                  autoAdd: autoAdd,
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    ),
  );
}
