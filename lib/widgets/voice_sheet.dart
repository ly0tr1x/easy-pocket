import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:uuid/uuid.dart';

import '../core/constants/brand_catalog.dart';
import '../core/services/tinyasr_bridge.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/alerts_engine.dart';
import '../core/utils/currency_math.dart';
import '../core/utils/formatters.dart';
import '../core/utils/smart_categorizer.dart';
import '../data/models/account.dart';
import '../data/models/enums.dart';
import '../data/models/transaction.dart';
import '../providers/app_state.dart';
import 'brand_logo.dart';
import 'common_widgets.dart';
import 'transaction_sheet.dart';

const _uuid = Uuid();

Future<void> showVoiceSheet(
  BuildContext context, {
  void Function(SpendingAlert alert)? onAlert,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _VoiceSheet(onAlert: onAlert),
  );
}

class _ParsedVoice {
  final TxType type;
  final double amount;
  final Account account;
  final String categoryId;
  final String categoryName;
  final String? merchantId;
  final String title;
  final String raw;
  bool selected = true;

  _ParsedVoice({
    required this.type,
    required this.amount,
    required this.account,
    required this.categoryId,
    required this.categoryName,
    this.merchantId,
    required this.title,
    required this.raw,
  });
}

class _VoiceSheet extends ConsumerStatefulWidget {
  final void Function(SpendingAlert alert)? onAlert;

  const _VoiceSheet({this.onAlert});

  @override
  ConsumerState<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends ConsumerState<_VoiceSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechReady = false;
  bool _userRecording = false; // stays true until user taps Stop OR silence timer completes
  bool _engineListening = false;
  bool _restarting = false;
  bool _retriedLocale = false;
  bool _finishingTinyAsr = false;
  double? _downloadProgress; // non-null during one-time local Spanish voice download on Web
  double _soundLevel = 0.0; // normalized 0..1 for live voice ring
  Timer? _silenceTimer;
  Timer? _restartTimer;
  String _committedText = '';
  String _currentUtterance = '';
  String _lastTinyText = '';
  String _micHint = 'Toca el micrófono para dictar o escribe abajo';
  String _phrase = '';
  List<_ParsedVoice> _items = [];
  final _textCtrl = TextEditingController();

  bool get _useTinyAsr => kIsWeb && TinyAsrBridge.isSupported();

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _userRecording = false;
    _silenceTimer?.cancel();
    _restartTimer?.cancel();
    _pulse.dispose();
    _textCtrl.dispose();
    if (_useTinyAsr) {
      TinyAsrBridge.cancel();
    }
    try {
      _speech.stop();
    } catch (_) {}
    super.dispose();
  }

  String get _fullTranscript {
    final a = _committedText.trim();
    final b = _currentUtterance.trim();
    if (a.isEmpty) return b;
    if (b.isEmpty) return a;
    if (a.toLowerCase().endsWith(b.toLowerCase())) return a;
    return '$a, $b';
  }

  void _syncController() {
    final full = _fullTranscript;
    _textCtrl.text = full;
    _textCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: full.length),
    );
  }

  void _commitCurrentUtterance() {
    final cur = _currentUtterance.trim();
    if (cur.isEmpty) return;
    if (_committedText.trim().isEmpty) {
      _committedText = cur;
    } else if (!_committedText.trim().toLowerCase().endsWith(cur.toLowerCase())) {
      _committedText = '${_committedText.trim()}, $cur';
    }
    _currentUtterance = '';
    _syncController();
  }

  /// Smart silence sensor: waits 4.5s on Web (4s on mobile) after the last detected word before finalizing.
  /// Every new word or voice activity resets the countdown so brief pauses never cut you off.
  void _resetSilenceTimer() {
    _silenceTimer?.cancel();
    if (!_userRecording) return;
    if (_fullTranscript.trim().isEmpty) return;
    _silenceTimer = Timer(Duration(milliseconds: _useTinyAsr ? 4500 : 4000), () {
      if (!mounted || !_userRecording) return;
      _finishAndProcess();
    });
  }

  void _scheduleRestart() {
    if (!_userRecording || _restarting) return;
    _restarting = true;
    _restartTimer?.cancel();
    _restartTimer = Timer(const Duration(milliseconds: 140), () async {
      _restarting = false;
      if (!mounted || !_userRecording || _engineListening) return;
      try {
        await _startListening();
      } catch (_) {
        // Keep waiting silently; user can still tap Stop/Listo to process accumulated text.
      }
    });
  }

  Future<void> _finishAndProcess() async {
    _silenceTimer?.cancel();
    _restartTimer?.cancel();

    if (_useTinyAsr && (_engineListening || _userRecording) && _downloadProgress == null) {
      _userRecording = false;
      _finishingTinyAsr = true;
      if (mounted) {
        setState(() {
          _soundLevel = 0;
          _micHint = 'Afinando lo que dijiste…';
        });
      }
      TinyAsrBridge.stop();
      return;
    }

    _userRecording = false;
    _commitCurrentUtterance();
    try {
      await _speech.stop();
    } catch (_) {}
    final text = _textCtrl.text.trim();
    if (!mounted) return;
    setState(() {
      _engineListening = false;
      _soundLevel = 0;
      _micHint = text.isEmpty
          ? 'No se captó voz. Intenta de nuevo o escribe abajo.'
          : 'Listo para revisar';
    });
    if (text.isNotEmpty) {
      _applyPhrase(text);
    }
  }

  String _friendlySpeechError(String raw) {
    final code = raw.toLowerCase();
    if (code.contains('no-speech') || code.contains('no_match') || code.contains('speech_timeout')) {
      return 'Escuchando… habla cuando estés listo';
    }
    if (code.contains('not-allowed') || code.contains('permission')) {
      return 'El navegador bloqueó el micrófono. Permite el acceso en el candado de la barra.';
    }
    if (code.contains('audio-capture') || code.contains('audio_error')) {
      return 'No se pudo usar el micrófono. Verifica que no esté ocupado por otra app.';
    }
    if (code.contains('network')) {
      return 'Este navegador bloqueó el servicio de voz en la web. Prueba en Chrome o usa el micrófono de tu teclado abajo.';
    }
    if (code.contains('service-not-allowed') || code.contains('not supported') || code.contains('not_supported')) {
      return 'Este navegador no soporta dictado directo. Usa Chrome o el micrófono de tu teclado abajo.';
    }
    if (code.contains('aborted')) {
      return 'Dictado pausado. Toca el micrófono para continuar.';
    }
    if (code.contains('busy')) {
      return 'El micrófono está ocupado. Espera un momento y vuelve a tocar.';
    }
    return 'No se pudo transcribir ($raw). Puedes usar el micrófono de tu teclado abajo.';
  }

  Future<void> _startListening({String? localeOverride}) async {
    final locale = localeOverride ?? (kIsWeb ? 'es-US' : 'es_VE');
    _engineListening = true;
    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        localeId: locale,
        partialResults: !kIsWeb,
        cancelOnError: false,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
      ),
      onSoundLevelChange: (level) {
        if (!mounted || !_userRecording) return;
        final norm = ((level + 10) / 20).clamp(0.0, 1.0);
        setState(() => _soundLevel = norm);
        if (norm > 0.35 && _fullTranscript.trim().isNotEmpty) {
          _resetSilenceTimer();
        }
      },
      onResult: (result) {
        if (!mounted) return;
        final words = result.recognizedWords.trim();
        if (words.isEmpty) return;
        setState(() {
          _currentUtterance = words;
          _syncController();
          _micHint = 'Escuchando… sigue hablando o toca Listo';
        });
        _resetSilenceTimer();
        if (kIsWeb || result.finalResult) {
          _commitCurrentUtterance();
          if (_userRecording) {
            _scheduleRestart();
          }
        }
      },
    );
  }

  void _startTinyAsr() {
    _committedText = _textCtrl.text.trim();
    _currentUtterance = '';
    _lastTinyText = '';
    _finishingTinyAsr = false;
    _userRecording = true;

    setState(() {
      _downloadProgress = 0.02;
      _micHint = 'Preparando voz en español…';
    });

    TinyAsrBridge.start(
      onStatus: (state, message, progress) {
        if (!mounted) return;
        if (state == 'loading') {
          setState(() {
            _downloadProgress = progress.clamp(0.0, 1.0);
            _micHint = message;
          });
        } else if (state == 'listening') {
          setState(() {
            _downloadProgress = null;
            _engineListening = true;
            _micHint = 'Escuchando… habla con calma y toca Listo';
          });
        } else if (state == 'finishing') {
          setState(() {
            _finishingTinyAsr = true;
            _soundLevel = 0;
            _micHint = 'Afinando lo que dijiste…';
          });
        } else if (state == 'stopped') {
          setState(() {
            _finishingTinyAsr = false;
            _engineListening = false;
            _soundLevel = 0;
          });
        } else if (state == 'error') {
          _userRecording = false;
          _engineListening = false;
          _finishingTinyAsr = false;
          _downloadProgress = null;
          _silenceTimer?.cancel();
          setState(() {
            _soundLevel = 0;
            _micHint = _friendlySpeechError(message);
          });
        }
      },
      onTranscript: (text, isFinal) {
        if (!mounted) return;
        final clean = text.trim();
        if (clean.isNotEmpty) {
          final changed = clean != _lastTinyText;
          _lastTinyText = clean;
          setState(() {
            _currentUtterance = clean;
            _syncController();
            if (!isFinal) {
              _micHint = 'Escuchando… sigue hablando o toca Listo';
            }
          });
          if (!isFinal && changed && _userRecording) {
            _resetSilenceTimer();
          }
        }
        if (isFinal) {
          _silenceTimer?.cancel();
          _userRecording = false;
          _engineListening = false;
          _finishingTinyAsr = false;
          _commitCurrentUtterance();
          final finalFull = _textCtrl.text.trim();
          setState(() {
            _soundLevel = 0;
            _micHint = finalFull.isEmpty
                ? 'No se captó voz. Intenta de nuevo o escribe abajo.'
                : 'Listo para revisar';
          });
          if (finalFull.isNotEmpty) {
            _applyPhrase(finalFull);
          }
        }
      },
      onLevel: (level) {
        if (!mounted || !_userRecording || _downloadProgress != null) return;
        final clamped = level.clamp(0.0, 1.0);
        setState(() => _soundLevel = clamped);
        if (clamped > 0.22 && _fullTranscript.trim().isNotEmpty) {
          _resetSilenceTimer();
        }
      },
    );
  }

  Future<void> _toggleMic() async {
    if (_finishingTinyAsr) return;

    if (_downloadProgress != null) {
      TinyAsrBridge.cancel();
      _userRecording = false;
      _engineListening = false;
      setState(() {
        _downloadProgress = null;
        _soundLevel = 0;
        _micHint = 'Descarga cancelada. Toca el micrófono cuando quieras intentar de nuevo.';
      });
      return;
    }

    if (_userRecording) {
      await _finishAndProcess();
      return;
    }

    if (_useTinyAsr) {
      _startTinyAsr();
      return;
    }

    // Seed buffer with anything the user already typed so dictating appends cleanly
    _committedText = _textCtrl.text.trim();
    _currentUtterance = '';
    _retriedLocale = false;
    _userRecording = true;

    try {
      if (!_speechReady) {
        _speechReady = await _speech.initialize(
          onStatus: (status) {
            if (!mounted) return;
            if (status == 'listening') {
              setState(() => _engineListening = true);
              return;
            }
            if (status == 'done' || status == 'notListening' || status == 'doneNoResult') {
              _engineListening = false;
              _commitCurrentUtterance();
              if (_userRecording) {
                // Keep session alive seamlessly across brief pauses!
                _resetSilenceTimer();
                _scheduleRestart();
              } else {
                setState(() => _soundLevel = 0);
              }
            }
          },
          onError: (err) async {
            if (!mounted) return;
            _engineListening = false;
            final msg = err.errorMsg;
            final low = msg.toLowerCase();

            // Ignore transient no-speech pauses while the user is still dictating
            if (_userRecording &&
                (low.contains('no-speech') || low.contains('no_match') || low.contains('speech_timeout'))) {
              _commitCurrentUtterance();
              _resetSilenceTimer();
              _scheduleRestart();
              return;
            }

            if (low.contains('language') && !_retriedLocale) {
              _retriedLocale = true;
              try {
                await _startListening(localeOverride: kIsWeb ? 'es-ES' : 'es_ES');
                return;
              } catch (_) {}
            }

            _userRecording = false;
            _silenceTimer?.cancel();
            _restartTimer?.cancel();
            setState(() {
              _soundLevel = 0;
              _micHint = _friendlySpeechError(msg);
            });
          },
        );
      }

      if (!_speechReady) {
        _userRecording = false;
        setState(() {
          _micHint = 'Este navegador no habilitó el micrófono de voz. Usa el micrófono de tu teclado abajo.';
        });
        return;
      }

      setState(() {
        _micHint = 'Escuchando… habla con calma; se procesa al callarte o tocar Listo';
      });
      await _startListening();
    } catch (e) {
      _userRecording = false;
      _engineListening = false;
      _silenceTimer?.cancel();
      _restartTimer?.cancel();
      setState(() {
        _soundLevel = 0;
        _micHint = _friendlySpeechError(e.toString());
      });
    }
  }

  /// Smart parser for Venezuelan numbers: supports "5000", "5,000", "5.000", "5.000,50", "7,99", "12.50".
  double? _parseAmount(String rawToken) {
    var s = rawToken.trim();
    if (s.isEmpty) return null;
    final hasComma = s.contains(',');
    final hasDot = s.contains('.');
    if (hasComma && hasDot) {
      if (s.lastIndexOf(',') > s.lastIndexOf('.')) {
        s = s.replaceAll('.', '').replaceAll(',', '.');
      } else {
        s = s.replaceAll(',', '');
      }
    } else if (hasComma) {
      final parts = s.split(',');
      if (parts.length == 2 && parts[1].length == 3 && parts[0].isNotEmpty) {
        s = s.replaceAll(',', '');
      } else {
        s = s.replaceAll(',', '.');
      }
    } else if (hasDot) {
      final parts = s.split('.');
      if (parts.length == 2 && parts[1].length == 3 && parts[0].isNotEmpty) {
        s = s.replaceAll('.', '');
      }
    }
    final val = double.tryParse(s);
    return (val != null && val > 0) ? val : null;
  }

  /// Automatically splits a phrase into 1 or multiple movement clauses.
  List<String> _splitClauses(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return const [];
    final parts = cleaned
        .split(
          RegExp(
            r'\s*[;\n]+\s*'
            r'|\s*,\s*(?=(?:y\s+|también\s+|tambien\s+|además\s+|ademas\s+|luego\s+|después\s+|despues\s+)?(?:gast|pag|compr|entr|cobr|recib|me\s+entr|me\s+pag|transfer|envi|saqu|abon|deposit|otro\s+ingres|\$|\d))'
            r'|\s+(?:y|además|ademas|también|tambien|luego|después|despues)\s+(?=(?:gast|pag|compr|entr|cobr|recib|me\s+entr|me\s+pag|otro\s+ingres|\$|\d))',
            caseSensitive: false,
          ),
        )
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return parts.isNotEmpty ? parts : [cleaned];
  }

  _ParsedVoice? _parseClause(
    String input, {
    Account? fallbackAccount,
    TxType? fallbackType,
  }) {
    final lower = input.toLowerCase();
    final numMatch = RegExp(r'(\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)')
        .firstMatch(input);
    if (numMatch == null) return null;
    final amt = _parseAmount(numMatch.group(1)!);
    if (amt == null) return null;

    final hasIncomeWord = lower.contains('entraron') ||
        lower.contains('entró') ||
        lower.contains('entro') ||
        lower.contains('cobré') ||
        lower.contains('cobre') ||
        lower.contains('recibí') ||
        lower.contains('recibi') ||
        lower.contains('ingres') ||
        lower.contains('sueldo') ||
        lower.contains('quincena') ||
        lower.contains('pagaron') ||
        lower.contains('depositaron') ||
        lower.contains('me pag');
    final hasExpenseWord = lower.contains('gast') ||
        lower.contains('pagu') ||
        lower.contains('pague') ||
        lower.contains('compr') ||
        lower.contains('consum');

    final type = hasIncomeWord
        ? TxType.income
        : hasExpenseWord
            ? TxType.expense
            : (fallbackType ?? TxType.expense);

    final data = ref.read(appStateProvider);
    Account account = fallbackAccount ?? data.accounts.first;
    var matchedExplicitAccount = false;
    for (final a in data.accounts) {
      if (lower.contains(a.name.toLowerCase())) {
        account = a;
        matchedExplicitAccount = true;
        break;
      }
    }
    if (!matchedExplicitAccount) {
      if (lower.contains('bolívar') || lower.contains('bolivar') || RegExp(r'\bbs\.?\b').hasMatch(lower)) {
        account = data.accounts.firstWhere(
          (a) => a.currency == CurrencyCode.ves,
          orElse: () => account,
        );
      } else if (lower.contains('usdt') || lower.contains('binance')) {
        account = data.accounts.firstWhere(
          (a) => a.currency == CurrencyCode.usdt,
          orElse: () => account,
        );
      } else if (lower.contains('dólar') || lower.contains('dolar') || lower.contains('usd') || lower.contains('\$')) {
        account = data.accounts.firstWhere(
          (a) => a.currency == CurrencyCode.usd,
          orElse: () => account,
        );
      }
    }

    final matchedMerchant = BrandCatalog.matchByName(input);
    String? merchantId;
    if (matchedMerchant != null &&
        matchedMerchant.group != 've' &&
        matchedMerchant.group != 'pay' &&
        matchedMerchant.group != 'credit') {
      merchantId = matchedMerchant.id;
    }

    final suggestedCatId = SmartCategorizer.suggestCategory(
      text: input,
      type: type,
      categories: data.categories,
      history: data.transactions,
      merchantId: merchantId,
    );
    final isIncome = type == TxType.income;
    final cat = data.categories.firstWhere(
      (c) => c.id == suggestedCatId,
      orElse: () => data.categories.firstWhere(
        (c) => c.isIncome == isIncome && c.id != 'cat_transfer',
        orElse: () => data.categories.first,
      ),
    );

    var title = matchedMerchant != null && merchantId != null
        ? matchedMerchant.name
        : cat.name;
    if (merchantId == null) {
      final afterPrep = RegExp(
        r'\b(?:en|de|por)\s+([a-záéíóúñ][a-záéíóúñ0-9\s]{2,22})$',
        caseSensitive: false,
      ).firstMatch(input.trim());
      if (afterPrep != null) {
        final cand = afterPrep.group(1)!.trim();
        final isAcc = data.accounts.any((a) => cand.toLowerCase().contains(a.name.toLowerCase()));
        final isCur = ['dolar', 'dólar', 'bolivar', 'bolívar', 'usd', 'usdt', 'bs'].any(cand.toLowerCase().startsWith);
        if (!isAcc && !isCur) {
          title = '${cand[0].toUpperCase()}${cand.substring(1)}';
        }
      }
    }

    return _ParsedVoice(
      type: type,
      amount: amt,
      account: account,
      categoryId: cat.id,
      categoryName: cat.name,
      merchantId: merchantId,
      title: title,
      raw: input,
    );
  }

  void _applyPhrase(String phrase) {
    final clauses = _splitClauses(phrase);
    final parsedList = <_ParsedVoice>[];
    Account? lastAccount;
    TxType? lastType;
    for (final c in clauses) {
      final p = _parseClause(c, fallbackAccount: lastAccount, fallbackType: lastType);
      if (p != null) {
        parsedList.add(p);
        lastAccount = p.account;
        lastType = p.type;
      }
    }
    setState(() {
      _phrase = phrase;
      _userRecording = false;
      _engineListening = false;
      _items = parsedList;
      if (parsedList.isEmpty) {
        _micHint = 'No detecté un monto en "$phrase". Incluye una cantidad.';
      }
    });
  }

  Future<void> _saveSelected() async {
    final chosen = _items.where((i) => i.selected).toList();
    if (chosen.isEmpty) return;
    final data = ref.read(appStateProvider);
    final txs = chosen.map((p) {
      final rateSrc = p.account.currency == CurrencyCode.usdt
          ? RateSource.usdtP2p
          : data.defaultRateSource;
      return MoneyTransaction(
        id: _uuid.v4(),
        type: p.type,
        title: p.title,
        note: 'Dictado: ${p.raw}',
        accountId: p.account.id,
        categoryId: p.categoryId,
        merchantId: p.merchantId,
        amount: p.amount,
        currency: p.account.currency,
        rateSource: rateSrc,
        rateUsed: CurrencyMath.vesPerUnit(data.rates, rateSrc),
        date: DateTime.now(),
      );
    }).toList();

    await ref.read(appStateProvider.notifier).addTransactionsBulk(txs);
    final lastExpense = txs.where((t) => t.type == TxType.expense).lastOrNull;
    if (lastExpense != null) {
      final alerts = AlertsEngine.evaluate(
        ref.read(appStateProvider),
        justAdded: lastExpense,
      );
      if (alerts.isNotEmpty) widget.onAlert?.call(alerts.first);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = _items.where((i) => i.selected).length;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      decoration: BoxDecoration(
        color: EpColors.card(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: EpColors.line(context)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: EpColors.muted(context).withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  _items.length > 1 ? '${_items.length} movimientos detectados' : 'Dictar por voz',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: EpColors.text(context),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: EpColors.muted(context)),
              ),
            ],
          ),
          if (_items.isEmpty) ...[
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _toggleMic,
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (_, _) {
                  final active = _userRecording && _downloadProgress == null && !_finishingTinyAsr;
                  final levelBoost = active ? (_soundLevel * 0.14) : 0.0;
                  final s = active ? 1.02 + (_pulse.value * 0.08) + levelBoost : 1.0;
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      if (active)
                        Container(
                          width: 96 + (_pulse.value * 22) + (_soundLevel * 18),
                          height: 96 + (_pulse.value * 22) + (_soundLevel * 18),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: EpColors.red.withValues(alpha: 0.14),
                          ),
                        ),
                      Transform.scale(
                        scale: s,
                        child: Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: active
                                  ? const [Color(0xFFF87171), Color(0xFFEF4444)]
                                  : const [Color(0xFF8B6EFF), Color(0xFF6D4AFF)],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (active ? EpColors.red : EpColors.violet)
                                    .withValues(alpha: 0.45),
                                blurRadius: 28,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: (_downloadProgress != null || _finishingTinyAsr)
                              ? const Center(
                                  child: SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.8,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  ),
                                )
                              : Icon(
                                  active ? Icons.stop_rounded : Icons.mic_rounded,
                                  color: Colors.white,
                                  size: 36,
                                ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _micHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: (_userRecording || _finishingTinyAsr)
                    ? EpColors.text(context)
                    : EpColors.muted(context),
                fontWeight: (_userRecording || _finishingTinyAsr)
                    ? FontWeight.w600
                    : FontWeight.w400,
                fontSize: 13.2,
                height: 1.35,
              ),
            ),
            if (_downloadProgress != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: _downloadProgress! > 0.03 ? _downloadProgress : null,
                  minHeight: 6,
                  backgroundColor: EpColors.line(context),
                  valueColor: const AlwaysStoppedAnimation<Color>(EpColors.violet),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _textCtrl,
              minLines: 2,
              maxLines: 5,
              textInputAction: TextInputAction.send,
              onSubmitted: (v) {
                if (v.trim().isNotEmpty) {
                  _userRecording = false;
                  _downloadProgress = null;
                  _finishingTinyAsr = false;
                  _silenceTimer?.cancel();
                  _restartTimer?.cancel();
                  if (_useTinyAsr) TinyAsrBridge.cancel();
                  _applyPhrase(v.trim());
                }
              },
              decoration: InputDecoration(
                hintText: 'Escribe uno o varios movimientos aquí…',
                suffixIcon: IconButton(
                  tooltip: 'Procesar',
                  icon: Icon(Icons.arrow_forward_rounded, color: EpColors.accent(context)),
                  onPressed: () {
                    final v = _textCtrl.text.trim();
                    if (v.isNotEmpty) {
                      _userRecording = false;
                      _downloadProgress = null;
                      _finishingTinyAsr = false;
                      _silenceTimer?.cancel();
                      _restartTimer?.cancel();
                      if (_useTinyAsr) TinyAsrBridge.cancel();
                      _applyPhrase(v);
                    }
                  },
                ),
              ),
            ),
            if (_userRecording && _downloadProgress == null && _fullTranscript.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _finishAndProcess,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Listo, procesar ahora'),
                ),
              ),
            ],
          ] else ...[
            const SizedBox(height: 4),
            Text(
              '"$_phrase"',
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontStyle: FontStyle.italic,
                color: EpColors.muted(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) {
                  final p = _items[i];
                  return Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: EpColors.card2(context),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: p.selected ? EpColors.accent(context) : EpColors.line(context),
                      ),
                    ),
                    child: Row(
                      children: [
                        if (_items.length > 1)
                          Checkbox(
                            value: p.selected,
                            onChanged: (v) => setState(() => p.selected = v ?? false),
                          ),
                        p.merchantId != null
                            ? BrandLogo(brandId: p.merchantId, size: 38, radius: 11)
                            : CategoryIconBox(
                                iconKey: p.type == TxType.income ? 'freelance' : 'market',
                                color: p.type == TxType.income ? EpColors.green : EpColors.violet,
                                size: 38,
                              ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                  color: EpColors.text(context),
                                ),
                              ),
                              Text(
                                '${p.categoryName} · ${p.account.name} (${p.account.currency.code})',
                                style: TextStyle(fontSize: 12, color: EpColors.muted(context)),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${p.type == TxType.income ? '+' : '-'}${MoneyFormat.format(p.amount, p.account.currency)}',
                          style: tabular(TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: p.type == TxType.income
                                ? EpColors.incomeColor(context)
                                : EpColors.text(context),
                          )),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (_items.length == 1)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        final p = _items.first;
                        Navigator.of(context).pop();
                        showTransactionSheet(
                          context,
                          initialType: p.type,
                          initialStep: p.type == TxType.expense ? 3 : 2,
                          preselectedAccountId: p.account.id,
                          preselectedCategoryId: p.categoryId,
                          preselectedMerchantId: p.merchantId,
                          preselectedAmount: p.amount,
                          preselectedTitle: p.title,
                          onAlert: widget.onAlert,
                        );
                      },
                      child: const Text('Editar'),
                    ),
                  ),
                if (_items.length == 1) const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: selectedCount > 0 ? _saveSelected : null,
                    child: Text(
                      _items.length > 1
                          ? 'Guardar $selectedCount movimientos'
                          : (_items.first.type == TxType.income
                              ? 'Guardar ingreso'
                              : 'Guardar gasto'),
                    ),
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: () => setState(() {
                _items = [];
                _committedText = '';
                _currentUtterance = '';
                _textCtrl.clear();
                _micHint = 'Toca el micrófono para dictar o escribe abajo';
              }),
              child: Text('Dictar otro', style: TextStyle(color: EpColors.muted(context))),
            ),
          ],
        ],
      ),
    );
  }
}
