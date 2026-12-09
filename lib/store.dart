import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'parsers.dart';

class AppStore extends ChangeNotifier {
  AppStore._();
  static final AppStore instance = AppStore._();

  SharedPreferences? _prefs;
  final Random _rand = Random();

  List<Txn> txns = [];
  List<Txn> pending = [];
  List<Loan> loans = [];
  final List<String> _seen = [];

  String currency = 'OMR';
  int decimals = 3;
  double dailyBudget = 15;
  bool autoAdd = false;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _prefs = p;
    txns = _decode(p.getString('txns'));
    pending = _decode(p.getString('pending'));
    loans = _decodeLoans(p.getString('loans'));
    _seen
      ..clear()
      ..addAll(p.getStringList('seen') ?? const <String>[]);
    currency = p.getString('currency') ?? 'OMR';
    decimals = p.getInt('decimals') ?? 3;
    dailyBudget = p.getDouble('dailyBudget') ?? 15;
    autoAdd = p.getBool('autoAdd') ?? false;
    _sort();
  }

  List<Txn> _decode(String? s) {
    if (s == null || s.isEmpty) return [];
    try {
      final list = jsonDecode(s) as List<dynamic>;
      return list
          .map((e) => Txn.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  List<Loan> _decodeLoans(String? s) {
    if (s == null || s.isEmpty) return [];
    try {
      final list = jsonDecode(s) as List<dynamic>;
      return list
          .map((e) => Loan.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    while (_seen.length > 3000) {
      _seen.removeAt(0);
    }
    await p.setString('txns', jsonEncode(txns.map((t) => t.toJson()).toList()));
    await p.setString('pending', jsonEncode(pending.map((t) => t.toJson()).toList()));
    await p.setString('loans', jsonEncode(loans.map((l) => l.toJson()).toList()));
    await p.setStringList('seen', _seen);
    await p.setString('currency', currency);
    await p.setInt('decimals', decimals);
    await p.setDouble('dailyBudget', dailyBudget);
    await p.setBool('autoAdd', autoAdd);
  }

  void _changed() {
    _sort();
    _save();
    notifyListeners();
  }

  void _sort() {
    txns.sort((a, b) => b.date.compareTo(a.date));
    pending.sort((a, b) => b.date.compareTo(a.date));
    loans.sort((a, b) => b.date.compareTo(a.date));
  }

  // ---- money lending ----
  void addLoan(Loan l) {
    loans.add(l);
    _changed();
  }

  void updateLoan(Loan l) {
    final i = loans.indexWhere((x) => x.id == l.id);
    if (i >= 0) loans[i] = l;
    _changed();
  }

  void deleteLoan(String id) {
    loans.removeWhere((l) => l.id == id);
    _changed();
  }

  void addRepayment(String loanId, Repayment r) {
    final i = loans.indexWhere((x) => x.id == loanId);
    if (i < 0) return;
    loans[i] = loans[i].copyWith(repayments: [...loans[i].repayments, r]);
    _changed();
  }

  Loan? loanById(String id) {
    for (final l in loans) {
      if (l.id == id) return l;
    }
    return null;
  }

  double get toReceive => loans
      .where((l) => l.dir == LoanDir.lent)
      .fold<double>(0, (a, l) => a + l.outstanding);

  double get toPay => loans
      .where((l) => l.dir == LoanDir.borrowed)
      .fold<double>(0, (a, l) => a + l.outstanding);

  List<String> get people => {...loans.map((l) => l.person).where((p) => p.isNotEmpty)}.toList();

  String newId() =>
      '${DateTime.now().microsecondsSinceEpoch}${_rand.nextInt(1000)}';

  // ---- transactions ----
  void addTxn(Txn t) {
    txns.add(t);
    _changed();
  }

  void updateTxn(Txn t) {
    final i = txns.indexWhere((x) => x.id == t.id);
    if (i >= 0) txns[i] = t;
    _changed();
  }

  void deleteTxn(String id) {
    txns.removeWhere((t) => t.id == id);
    _changed();
  }

  // ---- captured (pending review) ----
  void updatePending(Txn t) {
    final i = pending.indexWhere((x) => x.id == t.id);
    if (i >= 0) pending[i] = t;
    _changed();
  }

  void approve(Txn t) {
    pending.removeWhere((x) => x.id == t.id);
    txns.add(t);
    _changed();
  }

  void ignore(String id) {
    pending.removeWhere((x) => x.id == id);
    _changed();
  }

  void approveAll() {
    txns.addAll(pending);
    pending.clear();
    _changed();
  }

  /// Parses a bank SMS / notification. Returns true if a transaction was captured.
  bool captureFromText(
    String text, {
    required String source,
    required DateTime date,
    required String key,
    String? sender,
  }) {
    if (_seen.contains(key)) return false;
    _seen.add(key);
    final p = parseBankMessage(text);
    if (p == null || p.amount == null) {
      _save();
      return false;
    }
    final amount = p.amount!;
    final dup = [...pending, ...txns].any((t) =>
        (t.source == 'sms' || t.source == 'notification') &&
        (t.amount - amount).abs() < 0.0005 &&
        t.date.difference(date).inMinutes.abs() < 10);
    if (dup) {
      _save();
      return false;
    }
    final t = Txn(
      id: newId(),
      type: p.type,
      amount: amount,
      category: p.category,
      note: p.merchant ?? (sender ?? 'Bank alert'),
      account: p.account ?? '',
      date: date,
      source: source,
      raw: text,
    );
    if (autoAdd) {
      txns.add(t);
    } else {
      pending.add(t);
    }
    _changed();
    return true;
  }

  void updateSettings({String? currency, int? decimals, double? dailyBudget, bool? autoAdd}) {
    if (currency != null && currency.trim().isNotEmpty) this.currency = currency.trim();
    if (decimals != null) this.decimals = decimals;
    if (dailyBudget != null) this.dailyBudget = dailyBudget;
    if (autoAdd != null) this.autoAdd = autoAdd;
    _changed();
  }

  // ---- queries ----
  List<Txn> inRange(DateTime from, DateTime to, {TxnType? type}) => txns
      .where((t) =>
          (type == null || t.type == type) &&
          !t.date.isBefore(from) &&
          t.date.isBefore(to))
      .toList();

  double sum(TxnType type, DateTime from, DateTime to) =>
      inRange(from, to, type: type).fold<double>(0, (a, t) => a + t.amount);

  List<String> get knownAccounts =>
      {...txns.map((t) => t.account).where((a) => a.isNotEmpty)}.toList();
}

String money(double v) => v.toStringAsFixed(AppStore.instance.decimals);
DateTime dayStart(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime monthStart(DateTime d) => DateTime(d.year, d.month);
DateTime addMonths(DateTime d, int n) => DateTime(d.year, d.month + n);
