import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'models.dart';
import 'store.dart';
import 'theme.dart';

String sourceLabel(String s) {
  switch (s) {
    case 'sms':
      return 'SMS';
    case 'notification':
      return 'Notification';
    case 'voice':
      return 'Voice';
    default:
      return 'Manual';
  }
}

String signedMoney(Txn t) => '${t.isIncome ? '+' : '−'}${money(t.amount)}';

class TxnTile extends StatelessWidget {
  final Txn t;
  final VoidCallback? onTap;
  const TxnTile(this.t, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = categoryById(t.category);
    final meta = <String>[
      c.label,
      if (t.account.isNotEmpty) t.account,
      sourceLabel(t.source),
      DateFormat('d MMM, HH:mm').format(t.date),
    ].join(' · ');
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(c.icon, color: c.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.note.isEmpty ? c.label : t.note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: C.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                signedMoney(t),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: t.isIncome ? C.green : C.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CategoryGrid extends StatelessWidget {
  final TxnType type;
  final String selected;
  final ValueChanged<String> onPick;
  const CategoryGrid({super.key, required this.type, required this.selected, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final cats = categoriesFor(type);
    final accent = type == TxnType.income ? C.green : C.teal;
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.05,
      children: [
        for (final c in cats)
          Material(
            color: c.id == selected ? accent : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: c.id == selected ? accent : C.line),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onPick(c.id),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(c.icon, size: 22, color: c.id == selected ? Colors.white : c.color),
                  const SizedBox(height: 4),
                  Text(
                    c.label,
                    style: TextStyle(
                      fontSize: 11,
                      color: c.id == selected ? Colors.white : C.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
