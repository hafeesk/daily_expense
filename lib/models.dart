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

// ---------------------------------------------------------------------------
// Money lending
// ---------------------------------------------------------------------------

enum LoanDir { lent, borrowed }

class Repayment {
  final double amount;
  final DateTime date;
  const Repayment({required this.amount, required this.date});

  Map<String, dynamic> toJson() => {'amount': amount, 'date': date.millisecondsSinceEpoch};

  factory Repayment.fromJson(Map<String, dynamic> j) => Repayment(
        amount: (j['amount'] as num).toDouble(),
        date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int),
      );
}

class Loan {
  final String id;
  final LoanDir dir;
  final String person;
  final double amount;
  final DateTime date;
  final DateTime? due;
  final String note;
  final List<Repayment> repayments;
  final bool closed;

  const Loan({
    required this.id,
    required this.dir,
    required this.person,
    required this.amount,
    required this.date,
    this.due,
    this.note = '',
    this.repayments = const [],
    this.closed = false,
  });

  bool get isLent => dir == LoanDir.lent;
  double get repaid => repayments.fold<double>(0, (a, r) => a + r.amount);
  double get outstanding {
    if (closed) return 0;
    final v = amount - repaid;
    return v < 0 ? 0 : v;
  }

  bool get settled => closed || outstanding <= 0.0005;

  bool get overdue {
    final d = due;
    if (settled || d == null) return false;
    final now = DateTime.now();
    return d.isBefore(DateTime(now.year, now.month, now.day));
  }

  Loan copyWith({
    LoanDir? dir,
    String? person,
    double? amount,
    DateTime? date,
    DateTime? due,
    bool clearDue = false,
    String? note,
    List<Repayment>? repayments,
    bool? closed,
  }) =>
      Loan(
        id: id,
        dir: dir ?? this.dir,
        person: person ?? this.person,
        amount: amount ?? this.amount,
        date: date ?? this.date,
        due: clearDue ? null : (due ?? this.due),
        note: note ?? this.note,
        repayments: repayments ?? this.repayments,
        closed: closed ?? this.closed,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'dir': dir.name,
        'person': person,
        'amount': amount,
        'date': date.millisecondsSinceEpoch,
        'due': due?.millisecondsSinceEpoch,
        'note': note,
        'repayments': repayments.map((r) => r.toJson()).toList(),
        'closed': closed,
      };

  factory Loan.fromJson(Map<String, dynamic> j) => Loan(
        id: j['id'] as String,
        dir: j['dir'] == 'borrowed' ? LoanDir.borrowed : LoanDir.lent,
        person: (j['person'] as String?) ?? '',
        amount: (j['amount'] as num).toDouble(),
        date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int),
        due: j['due'] == null ? null : DateTime.fromMillisecondsSinceEpoch(j['due'] as int),
        note: (j['note'] as String?) ?? '',
        repayments: ((j['repayments'] as List<dynamic>?) ?? const [])
            .map((e) => Repayment.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        closed: (j['closed'] as bool?) ?? false,
      );
}
