import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:uuid/uuid.dart';

import '../core/services/tinyasr_bridge.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/alerts_engine.dart';
import '../core/utils/currency_math.dart';
import '../core/utils/formatters.dart';
import '../core/utils/voice_parser.dart';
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
  List<ParsedVoiceItem> _items = [];
  VoiceMemory _memory = VoiceMemory();
  int? _accountPickerIdx;
  int? _categoryPickerIdx;
  final _textCtrl = TextEditingController();

  bool get _useTinyAsr => kIsWeb && TinyAsrBridge.isSupported();

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    VoiceMemory.load().then((m) {
      if (mounted) _memory = m;
    });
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

  void _applyPhrase(String phrase) {
    final data = ref.read(appStateProvider);
    final parsedList = VoiceParser.parsePhrase(
      phrase,
      accounts: data.accounts,
      categories: data.categories,
      history: data.transactions,
      memory: _memory,
    );
    setState(() {
      _phrase = phrase;
      _userRecording = false;
      _engineListening = false;
      _finishingTinyAsr = false;
      _downloadProgress = null;
      _accountPickerIdx = null;
      _categoryPickerIdx = null;
      _items = parsedList;
      if (parsedList.isEmpty) {
        _micHint = 'No detecté un monto en "$phrase". Incluye una cantidad.';
      }
    });
  }

  void _setItemType(ParsedVoiceItem p, TxType newType, {bool remember = true}) {
    final data = ref.read(appStateProvider);
    final isIncome = newType == TxType.income;
    final currentMatches = data.categories.any((c) => c.id == p.categoryId && c.isIncome == isIncome);
    if (!currentMatches) {
      final fallback = data.categories.firstWhere(
        (c) => c.isIncome == isIncome && c.id != 'cat_transfer',
        orElse: () => data.categories.first,
      );
      p.categoryId = fallback.id;
      p.categoryName = fallback.name;
    }
    setState(() {
      p.type = newType;
      p.needsTypeClarification = false;
    });
    if (remember && p.intentKeyPhrase != null) {
      _memory.learnIntent(p.intentKeyPhrase!, newType, categoryId: p.categoryId);
    }
  }

  void _setItemAccount(ParsedVoiceItem p, Account acc, {bool learnFuzzy = false}) {
    final spoken = p.fuzzyAccountSpoken;
    setState(() {
      p.account = acc;
      p.fuzzyAccountSpoken = null;
      p.needsAccountClarification = false;
      _accountPickerIdx = null;
    });
    if (learnFuzzy && spoken != null) {
      _memory.learnAccount(spoken, acc.id);
    }
  }

  void _setItemCategory(ParsedVoiceItem p, String catId, String catName) {
    setState(() {
      p.categoryId = catId;
      p.categoryName = catName;
      _categoryPickerIdx = null;
    });
    if (p.intentKeyPhrase != null) {
      _memory.learnIntent(p.intentKeyPhrase!, p.type, categoryId: catId);
    }
  }

  void _confirmFuzzyMerchant(ParsedVoiceItem p) {
    final spoken = p.fuzzyMerchantSpoken;
    final brandId = p.merchantId;
    setState(() => p.fuzzyMerchantSpoken = null);
    if (spoken != null && brandId != null) {
      _memory.learnMerchant(spoken, brandId);
    }
  }

  void _rejectFuzzyMerchant(ParsedVoiceItem p) {
    setState(() {
      p.merchantId = null;
      p.fuzzyMerchantSpoken = null;
      p.title = p.categoryName;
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
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (ctx, i) => _buildResultCard(ctx, i, _items[i]),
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
                _accountPickerIdx = null;
                _categoryPickerIdx = null;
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

  Widget _buildResultCard(BuildContext context, int i, ParsedVoiceItem p) {
    final data = ref.read(appStateProvider);
    final isIncome = p.type == TxType.income;
    final showAccounts = _accountPickerIdx == i;
    final showCategories = _categoryPickerIdx == i;
    final borderColor = !p.selected
        ? EpColors.line(context)
        : (p.hasDoubt ? EpColors.amber.withValues(alpha: 0.7) : EpColors.accent(context));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: EpColors.card2(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: p.hasDoubt ? 1.2 : 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_items.length > 1)
                SizedBox(
                  width: 30,
                  height: 30,
                  child: Checkbox(
                    value: p.selected,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (v) => setState(() => p.selected = v ?? false),
                  ),
                ),
              if (_items.length > 1) const SizedBox(width: 4),
              p.merchantId != null
                  ? BrandLogo(brandId: p.merchantId, size: 38, radius: 11)
                  : CategoryIconBox(
                      iconKey: isIncome ? 'freelance' : 'market',
                      color: isIncome ? EpColors.green : EpColors.violet,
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
                    if (_items.length > 1)
                      Text(
                        '«${p.raw}»',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: EpColors.muted(context)),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${isIncome ? '+' : '-'}${MoneyFormat.format(p.amount, p.account.currency)}',
                style: tabular(TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: isIncome ? EpColors.incomeColor(context) : EpColors.text(context),
                )),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // 1-tap inline quick-edit pills: Tipo · Cuenta · Categoría
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _inlinePill(
                context,
                label: isIncome ? 'Ingreso' : 'Gasto',
                icon: isIncome ? Icons.south_west_rounded : Icons.north_east_rounded,
                tint: isIncome ? EpColors.green : EpColors.violet,
                onTap: () => _setItemType(
                  p,
                  isIncome ? TxType.expense : TxType.income,
                ),
              ),
              _inlinePill(
                context,
                label: '${p.account.name} (${p.account.currency.code})',
                icon: showAccounts ? Icons.expand_less_rounded : Icons.account_balance_wallet_outlined,
                active: showAccounts,
                onTap: () => setState(() {
                  _accountPickerIdx = showAccounts ? null : i;
                  _categoryPickerIdx = null;
                }),
              ),
              _inlinePill(
                context,
                label: p.categoryName,
                icon: showCategories ? Icons.expand_less_rounded : Icons.category_outlined,
                active: showCategories,
                onTap: () => setState(() {
                  _categoryPickerIdx = showCategories ? null : i;
                  _accountPickerIdx = null;
                }),
              ),
            ],
          ),
          if (showAccounts) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: data.accounts.map((acc) {
                final picked = acc.id == p.account.id;
                return _miniChip(
                  context,
                  label: '${acc.name} · ${acc.currency.code}',
                  selected: picked,
                  onTap: () => _setItemAccount(p, acc, learnFuzzy: true),
                );
              }).toList(),
            ),
          ],
          if (showCategories) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: data.categories
                  .where((c) => c.isIncome == isIncome && c.id != 'cat_transfer')
                  .map((c) {
                    final picked = c.id == p.categoryId;
                    return _miniChip(
                      context,
                      label: c.name,
                      selected: picked,
                      onTap: () => _setItemCategory(p, c.id, c.name),
                    );
                  })
                  .toList(),
            ),
          ],
          if (p.hasDoubt) ...[
            const SizedBox(height: 10),
            _buildDoubtBox(context, i, p),
          ],
        ],
      ),
    );
  }

  Widget _buildDoubtBox(BuildContext context, int i, ParsedVoiceItem p) {
    final data = ref.read(appStateProvider);
    final rows = <Widget>[];

    if (p.fuzzyMerchantSpoken != null && p.merchantId != null) {
      rows.add(
        Row(
          children: [
            Expanded(
              child: Text(
                'Escuché «${p.fuzzyMerchantSpoken}» — ¿es ${p.title}?',
                style: TextStyle(fontSize: 12, color: EpColors.text(context), fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 6),
            _miniChip(
              context,
              label: 'Sí',
              selected: true,
              onTap: () => _confirmFuzzyMerchant(p),
            ),
            const SizedBox(width: 4),
            _miniChip(
              context,
              label: 'No',
              onTap: () => _rejectFuzzyMerchant(p),
            ),
          ],
        ),
      );
    }

    if (p.fuzzyAccountSpoken != null) {
      rows.add(
        Row(
          children: [
            Expanded(
              child: Text(
                'Escuché «${p.fuzzyAccountSpoken}» — ¿cuenta ${p.account.name}?',
                style: TextStyle(fontSize: 12, color: EpColors.text(context), fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 6),
            _miniChip(
              context,
              label: 'Sí',
              selected: true,
              onTap: () => _setItemAccount(p, p.account, learnFuzzy: true),
            ),
            const SizedBox(width: 4),
            _miniChip(
              context,
              label: 'Otra',
              onTap: () => setState(() {
                p.fuzzyAccountSpoken = null;
                _accountPickerIdx = i;
              }),
            ),
          ],
        ),
      );
    }

    if (p.needsTypeClarification) {
      rows.add(
        Row(
          children: [
            Expanded(
              child: Text(
                '¿Fue gasto o ingreso?',
                style: TextStyle(fontSize: 12, color: EpColors.text(context), fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 6),
            _miniChip(
              context,
              label: 'Gasto',
              selected: p.type == TxType.expense,
              onTap: () => _setItemType(p, TxType.expense),
            ),
            const SizedBox(width: 4),
            _miniChip(
              context,
              label: 'Ingreso',
              selected: p.type == TxType.income,
              onTap: () => _setItemType(p, TxType.income),
            ),
          ],
        ),
      );
    }

    if (p.needsAccountClarification) {
      rows.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿En qué cuenta / moneda?',
              style: TextStyle(fontSize: 12, color: EpColors.text(context), fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: data.accounts.take(5).map((acc) {
                return _miniChip(
                  context,
                  label: '${acc.name} (${acc.currency.code})',
                  selected: acc.id == p.account.id,
                  onTap: () => _setItemAccount(p, acc),
                );
              }).toList(),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: EpColors.amber.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EpColors.amber.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var idx = 0; idx < rows.length; idx++) ...[
            if (idx > 0) const SizedBox(height: 8),
            rows[idx],
          ],
        ],
      ),
    );
  }

  Widget _inlinePill(
    BuildContext context, {
    required String label,
    required IconData icon,
    Color? tint,
    bool active = false,
    required VoidCallback onTap,
  }) {
    final c = tint ?? (active ? EpColors.accent(context) : EpColors.muted(context));
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: (tint != null || active)
              ? c.withValues(alpha: 0.14)
              : EpColors.card(context),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: (tint != null || active)
                ? c.withValues(alpha: 0.45)
                : EpColors.line(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: c),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: tint != null ? c : EpColors.text(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniChip(
    BuildContext context, {
    required String label,
    bool selected = false,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? EpColors.violet : EpColors.card(context),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? EpColors.violet : EpColors.line(context),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : EpColors.text(context),
          ),
        ),
      ),
    );
  }
}
