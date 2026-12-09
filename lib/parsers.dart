import 'models.dart';

class ParsedTxn {
  final TxnType type;
  final double? amount;
  final String? merchant;
  final String? account;
  final String category;
  const ParsedTxn({
    required this.type,
    this.amount,
    this.merchant,
    this.account,
    required this.category,
  });
}

final RegExp _malayalam = RegExp('[ഀ-ൿ]');
bool hasMalayalam(String s) => _malayalam.hasMatch(s);

// ---------------------------------------------------------------------------
// Bank SMS / card-app notification parsing
// ---------------------------------------------------------------------------

const String _cur =
    r'(?:\b(?:OMR|RO|R\.O\.|INR|Rs\.?|AED|SAR|BHD|BD|QAR|QR|KWD|KD|USD)|₹|\$)';
final RegExp _amtBefore = RegExp(
    _cur + r'\s*([0-9][0-9,]*(?:\.[0-9]+)?)',
    caseSensitive: false);
final RegExp _amtAfter = RegExp(
    r'([0-9][0-9,]*(?:\.[0-9]+)?)\s*(?:OMR|RO|INR|AED|SAR|BHD|QAR|KWD|USD)\b',
    caseSensitive: false);
final RegExp _debitRe = RegExp(
    r'\b(debited|spent|used|purchase|purchased|paid|payment of|withdrawn|withdrawal|txn of|transaction of|charged)\b',
    caseSensitive: false);
final RegExp _creditRe = RegExp(
    r'\b(credited|received|deposited|refund|refunded|cashback|salary)\b',
    caseSensitive: false);
final RegExp _skipRe = RegExp(
    r'\b(otp|one time password|verification code|password|declined|failed)\b',
    caseSensitive: false);
final RegExp _cardRe = RegExp(
    r'(?:ending(?:\s+(?:with|in))?|card\s*(?:no\.?)?|a/c(?:\s*no\.?)?|acct|account)\s*(?:[x*•.]+\s*)?([0-9]{3,4})\b',
    caseSensitive: false);
final RegExp _maskedRe =
    RegExp(r'[x*•]{2,}\s*([0-9]{3,4})\b', caseSensitive: false);
final RegExp _merchantRe = RegExp(
    r"\b(?:at|towards|@|merchant)\s*:?\s+([A-Za-z0-9][A-Za-z0-9 &'._/-]{1,40}?)(?=\s+(?:on|via|ref|avl|avail|available|using|for|dated|with|txn)\b|[.,;]|$)",
    caseSensitive: false);
final RegExp _brandRe =
    RegExp(r'\b(visa|master ?card|amex|rupay)\b', caseSensitive: false);

ParsedTxn? parseBankMessage(String text) {
  final t = text.replaceAll('\n', ' ');
  if (_skipRe.hasMatch(t)) return null;
  final isDebit = _debitRe.hasMatch(t);
  final isCredit = _creditRe.hasMatch(t);
  if (!isDebit && !isCredit) return null;

  final m = _amtBefore.firstMatch(t) ?? _amtAfter.firstMatch(t);
  if (m == null) return null;
  final amount = double.tryParse(m.group(1)!.replaceAll(',', ''));
  if (amount == null || amount <= 0) return null;

  final type = isDebit ? TxnType.expense : TxnType.income;

  String? account;
  final cm = _cardRe.firstMatch(t) ?? _maskedRe.firstMatch(t);
  if (cm != null) {
    account = '••${cm.group(1)}';
    final b = _brandRe.firstMatch(t);
    if (b != null) account = '${_titleCase(b.group(1)!)} $account';
  }

  String? merchant;
  final mm = _merchantRe.firstMatch(t);
  if (mm != null) merchant = _titleCase(mm.group(1)!.trim());

  return ParsedTxn(
    type: type,
    amount: amount,
    merchant: merchant,
    account: account,
    category: guessCategory('$t ${merchant ?? ''}', type),
  );
}

String _titleCase(String s) => s
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .map((w) => w.length == 1
        ? w.toUpperCase()
        : w[0].toUpperCase() + w.substring(1).toLowerCase())
    .join(' ');

// ---------------------------------------------------------------------------
// Category guessing (English + Malayalam keywords)
// ---------------------------------------------------------------------------

const Map<String, List<String>> _expenseKeywords = {
  'food': [
    'restaurant', 'cafe', 'coffee', 'tea ', 'hotel', 'kitchen', 'food',
    'pizza', 'burger', 'shawarma', 'juice', 'bakery', 'lunch', 'dinner',
    'breakfast', 'ചായ', 'കാപ്പി', 'ഭക്ഷണം', 'ഊണ്', 'ഹോട്ടൽ', 'കടി',
    'ബിരിയാണി', 'പൊറോട്ട',
  ],
  'groceries': [
    'hypermarket', 'supermarket', 'grocery', 'mart', 'market', 'lulu',
    'ലുലു', 'പലചരക്ക്', 'സാധനം', 'പച്ചക്കറി', 'മീൻ', 'പാൽ',
  ],
  'fuel': ['fuel', 'petrol', 'diesel', 'shell', 'oman oil', 'al maha',
      'പെട്രോൾ', 'ഡീസൽ'],
  'transport': ['taxi', 'uber', 'careem', 'bus ', 'metro', 'parking', 'toll',
      'ടാക്സി', 'ബസ്', 'ഓട്ടോ'],
  'bills': ['bill', 'electricity', 'water', 'telecom', 'mobile', 'recharge',
      'internet', 'rent', 'ബിൽ', 'കറന്റ്', 'റീചാർജ്', 'വാടക'],
  'shopping': ['amazon', 'store', 'mall', 'shop', 'fashion', 'electronics',
      'ഷോപ്പിംഗ്', 'തുണി', 'ഡ്രസ്'],
  'health': ['pharmacy', 'hospital', 'clinic', 'medical', 'doctor', 'മരുന്ന്',
      'ആശുപത്രി', 'ഡോക്ടർ'],
};

const Map<String, List<String>> _incomeKeywords = {
  'salary': ['salary', 'payroll', 'ശമ്പളം'],
  'refund': ['refund', 'reversal', 'reversed', 'റീഫണ്ട്'],
  'cashback': ['cashback', 'reward', 'ക്യാഷ്ബാക്ക്'],
  'freelance': ['freelance', 'project', 'client'],
  'rent_in': ['rent received', 'വാടക കിട്ടി'],
  'gift': ['gift', 'സമ്മാനം'],
};

String guessCategory(String text, TxnType type) {
  final l = '${text.toLowerCase()} ';
  final map = type == TxnType.income ? _incomeKeywords : _expenseKeywords;
  for (final e in map.entries) {
    for (final k in e.value) {
      if (l.contains(k)) return e.key;
    }
  }
  return type == TxnType.income ? 'other_in' : 'other';
}

// ---------------------------------------------------------------------------
// Voice parsing (Malayalam + English)
// ---------------------------------------------------------------------------

const Map<String, int> _mlWords = {
  'ഒന്ന്': 1, 'ഒരു': 1, 'ഒന്നു': 1,
  'രണ്ട്': 2, 'രണ്ടു': 2,
  'മൂന്ന്': 3, 'മൂന്നു': 3,
  'നാല്': 4, 'നാലു': 4,
  'അഞ്ച്': 5, 'അഞ്ചു': 5,
  'ആറ്': 6, 'ആറു': 6,
  'ഏഴ്': 7, 'ഏഴു': 7,
  'എട്ട്': 8, 'എട്ടു': 8,
  'ഒമ്പത്': 9, 'ഒൻപത്': 9,
  'പത്ത്': 10, 'പത്തു': 10,
  'ഇരുപത്': 20, 'മുപ്പത്': 30, 'നാല്പത്': 40, 'നാൽപത്': 40,
  'അമ്പത്': 50, 'അൻപത്': 50, 'അറുപത്': 60, 'എഴുപത്': 70,
  'എൺപത്': 80, 'തൊണ്ണൂറ്': 90,
  'നൂറ്': 100, 'നൂറു': 100, 'ഇരുന്നൂറ്': 200, 'മുന്നൂറ്': 300,
  'നാനൂറ്': 400, 'അഞ്ഞൂറ്': 500, 'അറുന്നൂറ്': 600, 'എഴുന്നൂറ്': 700,
  'എണ്ണൂറ്': 800, 'തൊള്ളായിരം': 900, 'ആയിരം': 1000,
};

// Inflected/compound stems, e.g. നൂറ്റി (100-and), ആയിരത്തി (1000-and).
const Map<String, int> _mlStems = {
  'ഇരുന്നൂറ്റ': 200, 'മുന്നൂറ്റ': 300, 'നാനൂറ്റ': 400, 'അഞ്ഞൂറ്റ': 500,
  'നൂറ്റ': 100, 'ആയിരത്ത': 1000,
};

// Tens that join with a unit in one word, e.g. ഇരുപത്തിയഞ്ച് = 25.
const Map<String, int> _mlTens = {
  'ഇരുപത്ത': 20, 'മുപ്പത്ത': 30, 'നാല്പത്ത': 40, 'നാൽപ്പത്ത': 40,
  'നാൽപത്ത': 40, 'അമ്പത്ത': 50, 'അൻപത്ത': 50, 'അറുപത്ത': 60,
  'എഴുപത്ത': 70, 'എൺപത്ത': 80, 'തൊണ്ണൂറ്റ': 90,
};
const Map<String, int> _mlUnits = {
  'ഒന്ന': 1, 'രണ്ട': 2, 'മൂന്ന': 3, 'നാല': 4, 'അഞ്ച': 5, 'ആറ': 6,
  'ഏഴ': 7, 'എട്ട': 8, 'ഒമ്പത': 9, 'ഒൻപത': 9,
};

const Map<String, int> _enWords = {
  'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6,
  'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10, 'eleven': 11, 'twelve': 12,
  'fifteen': 15, 'twenty': 20, 'thirty': 30, 'forty': 40, 'fifty': 50,
  'sixty': 60, 'seventy': 70, 'eighty': 80, 'ninety': 90, 'hundred': 100,
  'thousand': 1000,
};

const List<String> _rialWords = ['riyal', 'rial', 'റിയാൽ', 'റിയാല്', 'റിയാൾ', 'omr', 'r.o'];
const List<String> _baisaWords = ['baisa', 'baiza', 'ബൈസ', 'പൈസ'];
const List<String> _incomeVoiceWords = [
  'salary', 'received', 'income', 'credited', 'got ',
  'ശമ്പളം', 'കിട്ടി', 'വരുമാനം', 'ലഭിച്ചു',
];

int? _wordValue(String w) {
  final lw = w.toLowerCase();
  final exact = _mlWords[lw] ?? _enWords[lw];
  if (exact != null) return exact;
  for (final e in _mlTens.entries) {
    if (lw.startsWith(e.key)) {
      final rest = lw.substring(e.key.length);
      for (final u in _mlUnits.entries) {
        if (rest.contains(u.key)) return e.value + u.value;
      }
      return e.value;
    }
  }
  for (final e in _mlStems.entries) {
    if (lw.startsWith(e.key)) return e.value;
  }
  return null;
}

double? _segmentValue(String seg, {bool last = false}) {
  final digits = RegExp(r'[0-9][0-9,]*(?:\.[0-9]+)?').allMatches(seg).toList();
  if (digits.isNotEmpty) {
    final m = last ? digits.last : digits.first;
    return double.tryParse(m.group(0)!.replaceAll(',', ''));
  }
  final tokens = seg.split(RegExp(r'[\s,.;:!?]+')).where((w) => w.isNotEmpty);
  double total = 0;
  double current = 0;
  var any = false;
  for (final t in tokens) {
    final v = _wordValue(t);
    if (v == null) continue;
    any = true;
    if (v == 1000) {
      total += (current == 0 ? 1 : current) * 1000;
      current = 0;
    } else if (v == 100 && current > 0 && current < 10) {
      current *= 100;
    } else {
      current += v;
    }
  }
  return any ? total + current : null;
}

(int, int)? _findAny(String text, List<String> words) {
  (int, int)? best;
  for (final w in words) {
    final i = text.indexOf(w);
    if (i >= 0 && (best == null || i < best.$1)) best = (i, w.length);
  }
  return best;
}

String _lastWords(String s, int n) {
  final parts = s.trim().split(RegExp(r'\s+'));
  return parts.length <= n ? parts.join(' ') : parts.sublist(parts.length - n).join(' ');
}

String? voiceAccount(String text, List<String> known) {
  final l = text.toLowerCase();
  String? brand;
  if (l.contains('visa') || l.contains('വിസ')) brand = 'visa';
  if (l.contains('master') || l.contains('മാസ്റ്റർ')) brand = 'master';
  if (l.contains('cash') || l.contains('കാഷ്') || l.contains('ക്യാഷ്') || l.contains('പണമായി')) {
    return 'Cash';
  }
  if (brand == null) return null;
  for (final k in known) {
    if (k.toLowerCase().contains(brand)) return k;
  }
  return brand == 'visa' ? 'Visa' : 'Mastercard';
}

ParsedTxn parseVoice(String text) {
  final lower = text.toLowerCase();
  final type = _incomeVoiceWords.any(lower.contains) ? TxnType.income : TxnType.expense;

  double? amount;
  final rial = _findAny(lower, _rialWords);
  final baisa = _findAny(lower, _baisaWords);
  if (rial != null) {
    final r = _segmentValue(_lastWords(lower.substring(0, rial.$1), 4), last: true) ?? 0;
    double b = 0;
    if (baisa != null && baisa.$1 > rial.$1) {
      b = _segmentValue(lower.substring(rial.$1 + rial.$2, baisa.$1)) ?? 0;
    }
    amount = r + b / 1000;
  } else if (baisa != null) {
    final v = _segmentValue(_lastWords(lower.substring(0, baisa.$1), 4), last: true);
    if (v != null) amount = v / 1000;
  }
  if (amount == null || amount == 0) amount = _segmentValue(lower);

  return ParsedTxn(
    type: type,
    amount: amount,
    category: guessCategory(text, type),
  );
}
