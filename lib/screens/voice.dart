import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models.dart';
import '../parsers.dart';
import '../store.dart';
import '../theme.dart';
import 'add.dart';

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});

  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> {
  final SpeechToText _stt = SpeechToText();
  bool _ready = false;
  bool _listening = false;
  bool _hasMalayalam = true;
  String _mode = 'auto'; // auto | ml | en
  String _text = '';
  String? _error;
  final List<double> _levels = List<double>.filled(28, 0.08, growable: true);

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _stt.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    final ok = await _stt.initialize(
      onStatus: (s) {
        if ((s == 'done' || s == 'notListening') && mounted) {
          setState(() => _listening = false);
        }
      },
      onError: (e) {
        if (mounted) {
          setState(() {
            _listening = false;
            if (_text.isEmpty) _error = 'Could not hear that (${e.errorMsg}). Tap the mic and try again.';
          });
        }
      },
    );
    var hasMl = true;
    if (ok) {
      final locales = await _stt.locales();
      if (locales.isNotEmpty) {
        hasMl = locales.any((l) => l.localeId.toLowerCase().startsWith('ml'));
      }
    }
    if (!mounted) return;
    setState(() {
      _ready = ok;
      _hasMalayalam = hasMl;
      if (!ok) _error = 'Speech recognition is not available. Allow the microphone and make sure the Google app is installed.';
    });
  }

  String get _localeId => _mode == 'en' ? 'en_IN' : 'ml_IN';

  Future<void> _toggle() async {
    if (_listening) {
      await _stt.stop();
      setState(() => _listening = false);
      return;
    }
    if (!_ready) {
      await _init();
      if (!_ready) return;
    }
    setState(() {
      _text = '';
      _error = null;
      _listening = true;
    });
    await _stt.listen(
      localeId: _localeId,
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 3),
      onResult: (r) {
        if (mounted) setState(() => _text = r.recognizedWords);
      },
      onSoundLevelChange: (level) {
        if (!mounted) return;
        setState(() {
          _levels.removeAt(0);
          _levels.add(((level + 2) / 12).clamp(0.08, 1.0).toDouble());
        });
      },
    );
  }

  Txn? _draft() {
    if (_text.trim().isEmpty) return null;
    final p = parseVoice(_text);
    final store = AppStore.instance;
    return Txn(
      id: store.newId(),
      type: p.type,
      amount: p.amount ?? 0,
      category: p.category,
      note: _text.trim().length > 60 ? '${_text.trim().substring(0, 60)}…' : _text.trim(),
      account: voiceAccount(_text, store.knownAccounts) ?? '',
      date: DateTime.now(),
      source: 'voice',
      raw: _text,
    );
  }

  Widget _chip(String id, String label) {
    final on = _mode == id;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: on,
        onSelected: _listening ? null : (_) => setState(() => _mode = id),
        selectedColor: Colors.white,
        backgroundColor: C.ink2,
        labelStyle: TextStyle(color: on ? C.ink : C.mutedDark, fontWeight: on ? FontWeight.w600 : FontWeight.w400),
        side: BorderSide.none,
        showCheckmark: false,
      ),
    );
  }

  Widget _field(String label, String value, {Color color = C.ink}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: C.muted)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final draft = _draft();
    final detected = _text.isEmpty ? null : (hasMalayalam(_text) ? 'മലയാളം detected' : 'English detected');
    return Scaffold(
      backgroundColor: C.ink,
      appBar: AppBar(
        backgroundColor: C.ink,
        foregroundColor: Colors.white,
        title: const Text('Say your expense'),
        actions: [
          IconButton(
            tooltip: 'Type instead',
            icon: const Icon(Icons.keyboard),
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const AddScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [_chip('auto', 'Auto'), _chip('ml', 'മലയാളം'), _chip('en', 'English')],
            ),
            if (_ready && !_hasMalayalam && _mode != 'en')
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: cardBox(color: C.orangeSoft, radius: 12),
                child: const Text(
                  'Malayalam voice is not installed on this phone. Install it in Google app › Settings › Voice › Languages › മലയാളം.',
                  style: TextStyle(fontSize: 12, color: C.ink),
                ),
              ),
            const SizedBox(height: 20),
            SizedBox(
              height: 64,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  for (final l in _levels)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      width: 4,
                      height: 6 + 54 * (_listening ? l : 0.08),
                      decoration: BoxDecoration(
                        color: _listening ? C.orange : C.ink3,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _listening ? 'Listening…' : (_text.isEmpty ? 'Tap the mic and speak, e.g. “ചായക്ക് 300 ബൈസ”' : 'Done'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: C.mutedDark, fontSize: 13),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: cardBox(color: C.ink2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('YOU SAID', style: TextStyle(fontSize: 11, color: C.mutedDark, letterSpacing: 0.6)),
                      const Spacer(),
                      if (detected != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: cardBox(radius: 10),
                          child: Text(detected, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: C.ink)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _text.isEmpty ? '—' : _text,
                    style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.5, fontWeight: FontWeight.w600),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: const TextStyle(color: C.orangeLight, fontSize: 12)),
                  ],
                ],
              ),
            ),
            if (draft != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: cardBox(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(draft.isIncome ? 'Understood as income' : 'Understood as expense',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: draft.isIncome ? C.green : C.teal)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _field('Amount', draft.amount > 0 ? '${store.currency} ${money(draft.amount)}' : 'Not heard',
                              color: draft.amount > 0 ? (draft.isIncome ? C.green : C.ink) : C.orange),
                        ),
                        Expanded(child: _field('Category', categoryById(draft.category).label)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _field('Card / account', draft.account.isEmpty ? '—' : draft.account),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: C.ink3),
                    minimumSize: const Size(96, 48),
                  ),
                  onPressed: draft == null
                      ? null
                      : () => Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => AddScreen(prefill: draft)),
                          ),
                  child: const Text('Edit'),
                ),
                SizedBox(
                  width: 80,
                  height: 80,
                  child: FloatingActionButton(
                    heroTag: 'mic-big',
                    backgroundColor: C.orange,
                    foregroundColor: Colors.white,
                    shape: const CircleBorder(),
                    onPressed: _toggle,
                    child: Icon(_listening ? Icons.stop_rounded : Icons.mic, size: 34),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: C.tealBright,
                    foregroundColor: C.ink,
                    minimumSize: const Size(96, 48),
                  ),
                  onPressed: (draft == null || draft.amount <= 0)
                      ? null
                      : () {
                          store.addTxn(draft);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Saved ${store.currency} ${money(draft.amount)}')),
                          );
                          Navigator.of(context).pop(true);
                        },
                  child: const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
