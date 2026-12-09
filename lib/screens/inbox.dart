import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../capture_service.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  bool _scanning = false;
  bool _notifOn = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final v = await CaptureService.instance.notificationsEnabled();
    if (mounted) setState(() => _notifOn = v);
  }

  Future<void> _scan() async {
    setState(() => _scanning = true);
    final n = await CaptureService.instance.scanSms();
    if (!mounted) return;
    setState(() => _scanning = false);
    final msg = n < 0
        ? 'SMS permission denied. If it is greyed out: App info › ⋮ › Allow restricted settings.'
        : (n == 0 ? 'No new card transactions found' : 'Found $n new transaction${n == 1 ? '' : 's'}');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _toggleNotif(bool v) async {
    if (!v) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Turn off in Android Settings › Notifications › Device & app notifications'),
      ));
      return;
    }
    await CaptureService.instance.enableNotifications();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStore.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 140),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Captured for you', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                ),
                if (s.pending.length > 1)
                  TextButton(onPressed: s.approveAll, child: const Text('Add all')),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              decoration: cardBox(radius: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Capture sources', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Bank SMS', style: TextStyle(fontSize: 14)),
                            Text('Reads card & bank alerts (last 45 days)',
                                style: TextStyle(fontSize: 12, color: C.muted)),
                          ],
                        ),
                      ),
                      FilledButton.tonal(
                        onPressed: _scanning ? null : _scan,
                        child: _scanning
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Scan SMS'),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.only(right: 8),
                    title: const Text('Card app notifications', style: TextStyle(fontSize: 14)),
                    subtitle: const Text('Live capture from bank & wallet apps', style: TextStyle(fontSize: 12)),
                    value: _notifOn,
                    onChanged: _toggleNotif,
                  ),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.only(right: 8),
                    title: const Text('Auto-add without review', style: TextStyle(fontSize: 14)),
                    value: s.autoAdd,
                    onChanged: (v) => s.updateSettings(autoAdd: v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (s.pending.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Nothing to review. New bank SMS and card notifications will appear here.',
                    textAlign: TextAlign.center, style: TextStyle(color: C.muted, height: 1.5)),
              ),
            for (final t in s.pending) _PendingCard(t),
          ],
        ),
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  final Txn t;
  const _PendingCard(this.t);

  @override
  Widget build(BuildContext context) {
    final s = AppStore.instance;
    final cats = categoriesFor(t.type);
    final catIds = cats.map((c) => c.id).toList();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: cardBox(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(t.source == 'sms' ? Icons.sms_outlined : Icons.notifications_none, size: 16, color: C.teal),
              const SizedBox(width: 6),
              Text('${sourceLabel(t.source)} · ${DateFormat('d MMM, HH:mm').format(t.date)}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: C.teal)),
              const Spacer(),
              Text(t.isIncome ? 'Income' : 'Expense',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.isIncome ? C.green : C.orange)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: cardBox(color: C.soft, radius: 10),
            child: Text(t.raw, maxLines: 4, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontFamily: 'monospace', height: 1.4)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _kv('Amount', '${s.currency} ${money(t.amount)}')),
              Expanded(child: _kv('Card', t.account.isEmpty ? '—' : t.account)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _kv('Merchant', t.note)),
              Expanded(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: catIds.contains(t.category) ? t.category : catIds.last,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.label)),
                  ],
                  onChanged: (v) {
                    if (v != null) s.updatePending(t.copyWith(category: v));
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(onPressed: () => s.ignore(t.id), child: const Text('Ignore')),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: () => s.approve(t),
                  child: Text(t.isIncome ? 'Add income' : 'Add expense'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(k, style: const TextStyle(fontSize: 11, color: C.muted)),
          const SizedBox(height: 2),
          Text(v, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ],
      );
}
