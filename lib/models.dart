import 'package:flutter/material.dart';

enum TxnType { expense, income }

class Category {
  final String id;
  final String label;
  final IconData icon;
  final Color color;
  const Category(this.id, this.label, this.icon, this.color);
}

const List<Category> expenseCategories = [
  Category('food', 'Food', Icons.restaurant, Color(0xFFEA580C)),
  Category('groceries', 'Groceries', Icons.shopping_basket, Color(0xFF0F766E)),
  Category('transport', 'Transport', Icons.directions_car, Color(0xFF6366F1)),
  Category('fuel', 'Fuel', Icons.local_gas_station, Color(0xFF0891B2)),
  Category('bills', 'Bills', Icons.receipt_long, Color(0xFF7C3AED)),
  Category('shopping', 'Shopping', Icons.shopping_bag, Color(0xFFDB2777)),
  Category('health', 'Health', Icons.favorite, Color(0xFFDC2626)),
  Category('other', 'Other', Icons.more_horiz, Color(0xFF78716C)),
];

const List<Category> incomeCategories = [
  Category('salary', 'Salary', Icons.work, Color(0xFF15803D)),
  Category('freelance', 'Freelance', Icons.laptop, Color(0xFF0F766E)),
  Category('business', 'Business', Icons.storefront, Color(0xFF6366F1)),
  Category('rent_in', 'Rent in', Icons.home, Color(0xFF0891B2)),
  Category('cashback', 'Cashback', Icons.local_offer, Color(0xFFDB2777)),
  Category('refund', 'Refund', Icons.undo, Color(0xFF7C3AED)),
  Category('gift', 'Gift', Icons.card_giftcard, Color(0xFFEA580C)),
  Category('other_in', 'Other', Icons.add_circle_outline, Color(0xFF78716C)),
];

Category categoryById(String id) {
  for (final c in expenseCategories) {
    if (c.id == id) return c;
  }
  for (final c in incomeCategories) {
    if (c.id == id) return c;
  }
  return expenseCategories.last;
}

List<Category> categoriesFor(TxnType type) =>
    type == TxnType.income ? incomeCategories : expenseCategories;

class Txn {
  final String id;
  final TxnType type;
  final double amount;
  final String category;
  final String note;
  final String account;
  final DateTime date;

  /// manual, sms, notification, voice
  final String source;

  /// Original SMS / notification / voice text.
  final String raw;

  const Txn({
    required this.id,
    required this.type,
    required this.amount,
    required this.category,
    this.note = '',
    this.account = '',
    required this.date,
    this.source = 'manual',
    this.raw = '',
  });

  bool get isIncome => type == TxnType.income;

  Txn copyWith({
    TxnType? type,
    double? amount,
    String? category,
    String? note,
    String? account,
    DateTime? date,
  }) =>
      Txn(
        id: id,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        category: category ?? this.category,
        note: note ?? this.note,
        account: account ?? this.account,
        date: date ?? this.date,
        source: source,
        raw: raw,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'category': category,
        'note': note,
        'account': account,
        'date': date.millisecondsSinceEpoch,
        'source': source,
        'raw': raw,
      };

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
        id: j['id'] as String,
        type: j['type'] == 'income' ? TxnType.income : TxnType.expense,
        amount: (j['amount'] as num).toDouble(),
        category: (j['category'] as String?) ?? 'other',
        note: (j['note'] as String?) ?? '',
        account: (j['account'] as String?) ?? '',
        date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int),
        source: (j['source'] as String?) ?? 'manual',
        raw: (j['raw'] as String?) ?? '',
      );
}
