import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'voice.dart';

class AddScreen extends StatefulWidget {
  final TxnType initialType;

  /// Edit an existing saved transaction.
  final Txn? existing;

  /// Prefill from voice or a captured message (saved as new).
  final Txn? prefill;

  const AddScreen({super.key, this.initialType = TxnType.expense, this.existing, this.prefill});

  @override
  State<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends State<AddScreen> {
  late TxnType _type;
  late String _category;
  late DateTime _date;
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _account = TextEditingController();

  @override
  void initState() {
    super.initState();
    final src = widget.existing ?? widget.prefill;
    _type = src?.type ?? widget.initialType;
    _category = src?.category ?? (_type == TxnType.income ? 'salary' : 'food');
    _date = src?.date ?? DateTime.now();
    if (src != null && src.amount > 0) _amount.text = money(src.amount);
    _note.text = src?.note ?? '';
    _account.text = src?.account ?? '';
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _account.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_date));
    setState(() {
      _date = DateTime(d.year, d.month, d.day, t?.hour ?? _date.hour, t?.minute ?? _date.minute);
    });
  }

  void _save() {
    final amount = double.tryParse(_amount.text.replaceAll(',', '').trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter an amount')));
      return;
    }
    final store = AppStore.instance;
    final base = widget.existing ?? widget.prefill;
    final t = Txn(
      id: widget.existing?.id ?? store.newId(),
      type: _type,
      amount: amount,
      category: _category,
      note: _note.text.trim(),
      account: _account.text.trim(),
      date: _date,
      source: base?.source ?? 'manual',
      raw: base?.raw ?? '',
    );
    if (widget.existing != null) {
      store.updateTxn(t);
    } else {
      store.addTxn(t);
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final isIncome = _type == TxnType.income;
    final accent = isIncome ? C.green : C.ink;
    final accounts = store.knownAccounts;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing != null ? 'Edit entry' : (isIncome ? 'Add income' : 'Add expense')),
        actions: [
          if (widget.existing == null)
            IconButton(
              tooltip: 'Use voice',
              icon: const Icon(Icons.mic, color: C.orange),
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const VoiceScreen()),
              ),
            ),
          if (widget.existing != null)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () {
                store.deleteTxn(widget.existing!.id);
                Navigator.of(context).pop(true);
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          SegmentedButton<TxnType>(
            segments: const [
              ButtonSegment(value: TxnType.expense, label: Text('Expense'), icon: Icon(Icons.north_east)),
              ButtonSegment(value: TxnType.income, label: Text('Income'), icon: Icon(Icons.south_west)),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() {
              _type = s.first;
              _category = _type == TxnType.income ? 'salary' : 'food';
            }),
          ),
          const SizedBox(height: 20),
          Text(isIncome ? 'Amount received' : 'Amount',
              textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 13)),
          TextField(
            controller: _amount,
            autofocus: widget.existing == null && widget.prefill == null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 40, fontWeight: FontWeight.w700, color: isIncome ? C.green : C.ink),
            decoration: InputDecoration(
              border: InputBorder.none,
              prefixText: '${store.currency} ',
              hintText: (0).toStringAsFixed(store.decimals),
            ),
          ),
          const SizedBox(height: 16),
          Text(isIncome ? 'Source' : 'Category', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          CategoryGrid(type: _type, selected: _category, onPick: (id) => setState(() => _category = id)),
          const SizedBox(height: 16),
          Container(
            decoration: cardBox(radius: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                TextField(
                  controller: _note,
                  decoration: InputDecoration(
                    labelText: isIncome ? 'From / note' : 'Merchant / note',
                    border: InputBorder.none,
                  ),
                ),
                const Divider(height: 1),
                TextField(
                  controller: _account,
                  decoration: InputDecoration(
                    labelText: isIncome ? 'Received in (account)' : 'Paid with (card / cash)',
                    border: InputBorder.none,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Date', style: TextStyle(fontSize: 12, color: C.muted)),
                  subtitle: Text(DateFormat('d MMM yyyy, HH:mm').format(_date),
                      style: const TextStyle(fontSize: 15, color: C.ink)),
                  trailing: const Icon(Icons.calendar_today_outlined, size: 20),
                  onTap: _pickDate,
                ),
              ],
            ),
          ),
          if (accounts.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in [...accounts.take(6), 'Cash'])
                  ActionChip(label: Text(a), onPressed: () => setState(() => _account.text = a)),
              ],
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            height: 54,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: _save,
              child: Text(isIncome ? 'Save income' : 'Save expense', style: const TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}
