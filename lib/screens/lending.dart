import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';

const Color _red = Color(0xFFDC2626);

// ---------------------------------------------------------------------------
// Lending tab
// ---------------------------------------------------------------------------

class LendingScreen extends StatefulWidget {
  const LendingScreen({super.key});

  @override
  State<LendingScreen> createState() => _LendingScreenState();
}

class _LendingScreenState extends State<LendingScreen> {
  String _filter = 'active'; // active | lent | borrowed | settled

  bool _match(Loan l) {
    switch (_filter) {
      case 'lent':
        return l.isLent && !l.settled;
      case 'borrowed':
        return !l.isLent && !l.settled;
      case 'settled':
        return l.settled;
      default:
        return !l.settled;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStore.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final list = s.loans.where(_match).toList()
          ..sort((a, b) {
            if (a.overdue != b.overdue) return a.overdue ? -1 : 1;
            final ad = a.due ?? DateTime(2999);
            final bd = b.due ?? DateTime(2999);
            return ad.compareTo(bd);
          });

        // Net balance per person (active loans only).
        final byPerson = <String, double>{};
        for (final l in s.loans.where((l) => !l.settled)) {
          byPerson[l.person] = (byPerson[l.person] ?? 0) + (l.isLent ? l.outstanding : -l.outstanding);
        }
        final persons = byPerson.entries.toList()..sort((a, b) => b.value.abs().compareTo(a.value.abs()));
        final net = s.toReceive - s.toPay;

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 140),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Lending', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                  ),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AddLoanScreen()),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('New'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: cardBox(color: C.ink, radius: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Net position', style: TextStyle(fontSize: 12, color: C.mutedDark)),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${net >= 0 ? '+' : '−'} ${s.currency} ${money(net.abs())}',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: net >= 0 ? C.greenBright : C.orangeLight,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _tile('To receive', s.toReceive, C.greenBright),
                        const SizedBox(width: 8),
                        _tile('To pay', s.toPay, C.orangeLight),
                      ],
                    ),
                  ],
                ),
              ),
              if (persons.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text('By person', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 86,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: persons.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final e = persons[i];
                      final owesYou = e.value >= 0;
                      return Container(
                        width: 140,
                        padding: const EdgeInsets.all(12),
                        decoration: cardBox(radius: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(owesYou ? 'owes you' : 'you owe',
                                style: const TextStyle(fontSize: 11, color: C.muted)),
                            Text(money(e.value.abs()),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: owesYou ? C.green : C.orange,
                                )),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  for (final f in const [
                    ['active', 'Active'],
                    ['lent', 'I lent'],
                    ['borrowed', 'I borrowed'],
                    ['settled', 'Settled'],
                  ])
                    ChoiceChip(
                      label: Text(f[1]),
                      selected: _filter == f[0],
                      showCheckmark: false,
                      selectedColor: C.ink,
                      labelStyle: TextStyle(
                        color: _filter == f[0] ? Colors.white : C.ink,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _filter = f[0]),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (list.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: cardBox(radius: 14),
                  child: Text(
                    s.loans.isEmpty
                        ? 'No loans yet.\nTap New to record money you lent or borrowed.'
                        : 'Nothing here.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: C.muted, height: 1.5),
                  ),
                ),
              for (final l in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: LoanTile(
                    l,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => LoanDetailScreen(loanId: l.id)),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _tile(String label, double v, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: cardBox(color: C.ink2, radius: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: C.mutedDark)),
              const SizedBox(height: 2),
              Text(money(v), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      );
}

String dueLabel(Loan l) {
  if (l.settled) return 'Settled';
  final d = l.due;
  if (d == null) return 'No due date';
  final now = DateTime.now();
  final days = DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (days < 0) return 'Overdue ${-days}d';
  if (days == 0) return 'Due today';
  if (days == 1) return 'Due tomorrow';
  return 'Due ${DateFormat('d MMM').format(d)}';
}

class LoanTile extends StatelessWidget {
  final Loan l;
  final VoidCallback? onTap;
  const LoanTile(this.l, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = l.isLent ? C.green : C.orange;
    final frac = l.amount <= 0 ? 0.0 : (l.repaid / l.amount).clamp(0.0, 1.0).toDouble();
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: color.withValues(alpha: 0.12),
                    child: Text(
                      l.person.isEmpty ? '?' : l.person.characters.first.toUpperCase(),
                      style: TextStyle(color: color, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.person, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(height: 2),
                        Text(
                          '${l.isLent ? 'You lent' : 'You borrowed'} · ${dueLabel(l)}',
                          style: TextStyle(fontSize: 12, color: l.overdue ? _red : C.muted,
                              fontWeight: l.overdue ? FontWeight.w600 : FontWeight.w400),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(money(l.settled ? l.amount : l.outstanding),
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: l.settled ? C.muted : color)),
                      Text(l.settled ? 'total' : 'of ${money(l.amount)}',
                          style: const TextStyle(fontSize: 11, color: C.muted)),
                    ],
                  ),
                ],
              ),
              if (!l.settled && l.repaid > 0) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(value: frac, minHeight: 6, backgroundColor: C.soft, color: color),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Loan detail
// ---------------------------------------------------------------------------

class LoanDetailScreen extends StatelessWidget {
  final String loanId;
  const LoanDetailScreen({super.key, required this.loanId});

  Future<void> _repay(BuildContext context, Loan l) async {
    final ctrl = TextEditingController(text: money(l.outstanding));
    final amount = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.isLent ? 'Received from ${l.person}' : 'Paid to ${l.person}'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(prefixText: '${AppStore.instance.currency} ', labelText: 'Amount'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(double.tryParse(ctrl.text.replaceAll(',', '').trim())),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (amount == null || amount <= 0) return;
    AppStore.instance.addRepayment(l.id, Repayment(amount: amount, date: DateTime.now()));
  }

  String _reminder(Loan l) {
    final s = AppStore.instance;
    final due = l.due == null ? '' : ' (due ${DateFormat('d MMM').format(l.due!)})';
    return l.isLent
        ? 'Hi ${l.person}, a gentle reminder about the ${s.currency} ${money(l.outstanding)} still pending$due. Thanks!'
        : 'Hi ${l.person}, I still owe you ${s.currency} ${money(l.outstanding)}$due. Will settle soon.';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStore.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final l = s.loanById(loanId);
        if (l == null) {
          return Scaffold(appBar: AppBar(), body: const Center(child: Text('Loan deleted')));
        }
        final color = l.isLent ? C.green : C.orange;
        final frac = l.amount <= 0 ? 0.0 : (l.repaid / l.amount).clamp(0.0, 1.0).toDouble();
        return Scaffold(
          appBar: AppBar(
            title: Text(l.person),
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => AddLoanScreen(existing: l)),
                ),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete this loan?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                        FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete')),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    s.deleteLoan(l.id);
                    Navigator.of(context).pop();
                  }
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: cardBox(color: C.ink, radius: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.settled ? 'Settled' : (l.isLent ? '${l.person} owes you' : 'You owe ${l.person}'),
                      style: const TextStyle(fontSize: 13, color: C.mutedDark),
                    ),
                    const SizedBox(height: 4),
                    Text('${s.currency} ${money(l.outstanding)}',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                          color: l.settled ? Colors.white : (l.isLent ? C.greenBright : C.orangeLight),
                        )),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: frac, minHeight: 8, backgroundColor: C.ink3, color: color),
                    ),
                    const SizedBox(height: 8),
                    Text('${money(l.repaid)} of ${money(l.amount)} ${l.isLent ? 'received back' : 'paid back'}',
                        style: const TextStyle(fontSize: 12, color: C.mutedDark)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: cardBox(),
                child: Column(
                  children: [
                    _row(l.isLent ? 'Lent on' : 'Borrowed on', DateFormat('d MMM yyyy').format(l.date)),
                    const Divider(height: 1),
                    _row('Due', l.due == null ? '—' : DateFormat('d MMM yyyy').format(l.due!),
                        color: l.overdue ? _red : C.ink),
                    if (l.note.isNotEmpty) ...[
                      const Divider(height: 1),
                      _row('Note', l.note),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (!l.settled)
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: color, minimumSize: const Size(0, 48)),
                        onPressed: () => _repay(context, l),
                        icon: const Icon(Icons.payments_outlined, size: 18),
                        label: Text(l.isLent ? 'Record received' : 'Record paid'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: _reminder(l)));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Reminder copied — paste it in WhatsApp or SMS')),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Copy reminder'),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => s.updateLoan(l.copyWith(closed: !l.closed)),
                child: Text(l.closed ? 'Reopen loan' : 'Mark as fully settled'),
              ),
              const SizedBox(height: 8),
              const Text('History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: cardBox(),
                child: Column(
                  children: [
                    _row(DateFormat('d MMM yyyy').format(l.date), '${l.isLent ? 'Lent' : 'Borrowed'} ${money(l.amount)}'),
                    for (final r in l.repayments.reversed) ...[
                      const Divider(height: 1),
                      _row(DateFormat('d MMM yyyy').format(r.date),
                          '${l.isLent ? 'Received' : 'Paid'} ${money(r.amount)}',
                          color: color),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _row(String k, String v, {Color color = C.ink}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Text(k, style: const TextStyle(fontSize: 13, color: C.muted)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(v,
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color)),
            ),
          ],
        ),
      );
}

// ---------------------------------------------------------------------------
// Add / edit loan
// ---------------------------------------------------------------------------

class AddLoanScreen extends StatefulWidget {
  final Loan? existing;
  const AddLoanScreen({super.key, this.existing});

  @override
  State<AddLoanScreen> createState() => _AddLoanScreenState();
}

class _AddLoanScreenState extends State<AddLoanScreen> {
  late LoanDir _dir;
  late DateTime _date;
  DateTime? _due;
  final _person = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _dir = e?.dir ?? LoanDir.lent;
    _date = e?.date ?? DateTime.now();
    _due = e?.due;
    _person.text = e?.person ?? '';
    _amount.text = e == null ? '' : money(e.amount);
    _note.text = e?.note ?? '';
  }

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime initial) => showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(2015),
        lastDate: DateTime.now().add(const Duration(days: 3650)),
      );

  void _save() {
    final amount = double.tryParse(_amount.text.replaceAll(',', '').trim());
    final person = _person.text.trim();
    if (person.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a name and an amount')));
      return;
    }
    final s = AppStore.instance;
    final e = widget.existing;
    if (e == null) {
      s.addLoan(Loan(
        id: s.newId(),
        dir: _dir,
        person: person,
        amount: amount,
        date: _date,
        due: _due,
        note: _note.text.trim(),
      ));
    } else {
      s.updateLoan(e.copyWith(
        dir: _dir,
        person: person,
        amount: amount,
        date: _date,
        due: _due,
        clearDue: _due == null,
        note: _note.text.trim(),
      ));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStore.instance;
    final lent = _dir == LoanDir.lent;
    final color = lent ? C.green : C.orange;
    final people = s.people;
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'New loan' : 'Edit loan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          SegmentedButton<LoanDir>(
            segments: const [
              ButtonSegment(value: LoanDir.lent, label: Text('I lent'), icon: Icon(Icons.call_made)),
              ButtonSegment(value: LoanDir.borrowed, label: Text('I borrowed'), icon: Icon(Icons.call_received)),
            ],
            selected: {_dir},
            onSelectionChanged: (v) => setState(() => _dir = v.first),
          ),
          const SizedBox(height: 20),
          Text(lent ? 'Amount given' : 'Amount taken',
              textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 13)),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 40, fontWeight: FontWeight.w700, color: color),
            decoration: InputDecoration(
              border: InputBorder.none,
              prefixText: '${s.currency} ',
              hintText: (0).toStringAsFixed(s.decimals),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: cardBox(radius: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                TextField(
                  controller: _person,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: lent ? 'Lent to (name)' : 'Borrowed from (name)',
                    border: InputBorder.none,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Date', style: TextStyle(fontSize: 12, color: C.muted)),
                  subtitle: Text(DateFormat('d MMM yyyy').format(_date),
                      style: const TextStyle(fontSize: 15, color: C.ink)),
                  trailing: const Icon(Icons.calendar_today_outlined, size: 20),
                  onTap: () async {
                    final d = await _pick(_date);
                    if (d != null) setState(() => _date = d);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Due date (optional)', style: TextStyle(fontSize: 12, color: C.muted)),
                  subtitle: Text(_due == null ? 'Not set' : DateFormat('d MMM yyyy').format(_due!),
                      style: const TextStyle(fontSize: 15, color: C.ink)),
                  trailing: _due == null
                      ? const Icon(Icons.event_outlined, size: 20)
                      : IconButton(
                          tooltip: 'Clear due date',
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => setState(() => _due = null),
                        ),
                  onTap: () async {
                    final d = await _pick(_due ?? DateTime.now().add(const Duration(days: 30)));
                    if (d != null) setState(() => _due = d);
                  },
                ),
                const Divider(height: 1),
                TextField(
                  controller: _note,
                  decoration: const InputDecoration(labelText: 'Note', border: InputBorder.none),
                ),
              ],
            ),
          ),
          if (people.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in people.take(8))
                  ActionChip(label: Text(p), onPressed: () => setState(() => _person.text = p)),
              ],
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            height: 54,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: color,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: _save,
              child: const Text('Save', style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}
