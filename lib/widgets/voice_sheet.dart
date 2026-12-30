import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:uuid/uuid.dart';

import '../core/constants/brand_catalog.dart';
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
  bool _isRecording = false;
  bool _bulkMode = false;
  String _micHint = 'Toca el micrófono o escribe lo que gastaste';
  String _phrase = '';
  List<_ParsedVoice> _items = [];
  final _textCtrl = TextEditingController();

  static const _singleSamples = [
    'Gasté 5000 en Banesco en mercado',
    'Pagué 15 en Farmatodo con Zinli',
    'Me entraron 250 en Binance por freelance',
  ];

  static const _bulkSamples = [
    'Gasté 15 en Farmatodo con Zinli, 8 en café y 25 en gasolina',
    'Pagué 5000 en Banesco mercado; 7,99 en Netflix con Zinli y me entraron 200 en Binance freelance',
  ];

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
    _pulse.dispose();
    _textCtrl.dispose();
    try {
      _speech.stop();
    } catch (_) {}
    super.dispose();
  }

  bool _retriedFallbackLocale = false;

  String _friendlySpeechError(String raw) {
    final code = raw.toLowerCase();
    if (code.contains('no-speech') || code.contains('no_match') || code.contains('speech_timeout')) {
      return 'No escuché nada. Habla más cerca del micrófono e inténtalo de nuevo.';
    }
    if (code.contains('not-allowed') || code.contains('permission')) {
      return 'El navegador bloqueó el micrófono. Permite el acceso en el candado de la barra y recarga.';
    }
    if (code.contains('audio-capture') || code.contains('audio_error')) {
      return 'No se pudo capturar audio. Revisa que otra app no esté usando tu micrófono.';
    }
    if (code.contains('network')) {
      return 'Se necesita conexión estable para transcribir la voz en este navegador.';
    }
    if (code.contains('language')) {
      return 'El idioma de voz no está disponible en este navegador.';
    }
    if (code.contains('service-not-allowed') || code.contains('not supported') || code.contains('not_supported')) {
      return 'Este navegador no soporta dictado por voz. Prueba en Chrome o escribe la frase.';
    }
    if (code.contains('aborted')) {
      return 'Dictado cancelado. Toca el micrófono para intentar de nuevo.';
    }
    if (code.contains('busy')) {
      return 'El micrófono está ocupado. Espera un segundo y vuelve a tocar.';
    }
    return 'Error de voz ($raw). Puedes reintentar o escribir la frase.';
  }

  Future<void> _startListening({String? localeOverride}) async {
    final locale = localeOverride ?? (kIsWeb ? 'es-VE' : 'es_VE');
    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        localeId: locale,
        partialResults: true,
        cancelOnError: false,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
      ),
      onResult: (result) {
        if (!mounted) return;
        final words = result.recognizedWords.trim();
        if (words.isNotEmpty) {
          setState(() {
            _textCtrl.text = words;
            _micHint = _bulkMode
                ? 'Escuchando… toca el botón rojo cuando termines'
                : 'Escuchando…';
          });
        }
        if (!_bulkMode && result.finalResult && words.isNotEmpty) {
          _applyPhrase(words);
        }
      },
    );
  }

  Future<void> _toggleMic() async {
    if (_isRecording) {
      await _speech.stop();
      final text = _textCtrl.text.trim();
      setState(() {
        _isRecording = false;
        _micHint = 'Listo para revisar o volver a dictar';
      });
      if (text.isNotEmpty) {
        _applyPhrase(text);
      }
      return;
    }

    _retriedFallbackLocale = false;
    try {
      if (!_speechReady) {
        _speechReady = await _speech.initialize(
          onStatus: (status) {
            if (!mounted) return;
            if (status == 'done' || status == 'notListening') {
              setState(() => _isRecording = false);
              if (_textCtrl.text.trim().isNotEmpty && _items.isEmpty) {
                _applyPhrase(_textCtrl.text.trim());
              }
            }
          },
          onError: (err) async {
            if (!mounted) return;
            final msg = err.errorMsg;
            if (msg.toLowerCase().contains('language') && !_retriedFallbackLocale) {
              _retriedFallbackLocale = true;
              try {
                await _startListening(localeOverride: kIsWeb ? 'es-ES' : 'es_ES');
                return;
              } catch (_) {}
            }
            setState(() {
              _isRecording = false;
              _micHint = _friendlySpeechError(msg);
            });
          },
        );
      }

      if (!_speechReady) {
        setState(() {
          _micHint = 'Este navegador no habilitó el reconocimiento de voz. Prueba en Chrome o escribe la frase.';
        });
        return;
      }

      setState(() {
        _isRecording = true;
        _micHint = 'Escuchando… habla ahora y toca para terminar';
      });
      await _startListening();
    } catch (e) {
      setState(() {
        _isRecording = false;
        _micHint = _friendlySpeechError(e.toString());
      });
    }
  }

  /// Splits bulk phrases by comma, semicolon, newline, or Spanish " y " before a verb/number.
  List<String> _splitClauses(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return const [];
    final parts = cleaned
        .split(RegExp(r'\s*[;\n]+\s*|\s*,\s*(?=(?:y\s+)?(?:gast|pag|compr|entr|cobr|recib|\d))|\s+y\s+(?=(?:gast|pag|compr|entr|cobr|recib|me\s+entr|\d))', caseSensitive: false))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.length > 1) return parts;
    return [cleaned];
  }

  _ParsedVoice? _parseClause(String input, Account? fallbackAccount) {
    final lower = input.toLowerCase();
    final numMatch = RegExp(r'(\d+(?:[.,]\d{1,2})?)').firstMatch(input);
    if (numMatch == null) return null;
    final rawAmt = numMatch.group(1)!.replaceAll(',', '.');
    final amt = double.tryParse(rawAmt) ?? 0;
    if (amt <= 0) return null;

    final isIncome = lower.contains('entraron') ||
        lower.contains('entró') ||
        lower.contains('cobré') ||
        lower.contains('cobre') ||
        lower.contains('recibí') ||
        lower.contains('recibi') ||
        lower.contains('sueldo') ||
        lower.contains('quincena') ||
        lower.contains('pagaron');

    final data = ref.read(appStateProvider);
    Account account = fallbackAccount ?? data.accounts.first;
    for (final a in data.accounts) {
      if (lower.contains(a.name.toLowerCase())) {
        account = a;
        break;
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

    final type = isIncome ? TxType.income : TxType.expense;
    final suggestedCatId = SmartCategorizer.suggestCategory(
      text: input,
      type: type,
      categories: data.categories,
      history: data.transactions,
      merchantId: merchantId,
    );
    final cat = data.categories.firstWhere(
      (c) => c.id == suggestedCatId,
      orElse: () => data.categories.firstWhere(
        (c) => c.isIncome == isIncome && c.id != 'cat_transfer',
        orElse: () => data.categories.first,
      ),
    );

    // Build a clean short title when there's no exact merchant match
    var title = matchedMerchant != null && merchantId != null
        ? matchedMerchant.name
        : cat.name;
    if (merchantId == null) {
      final afterEn = RegExp(r'\ben\s+([a-záéíóúñ\s]{3,22})$', caseSensitive: false)
          .firstMatch(input.trim());
      if (afterEn != null) {
        final cand = afterEn.group(1)!.trim();
        if (!data.accounts.any((a) => a.name.toLowerCase() == cand.toLowerCase())) {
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
    for (final c in clauses) {
      final p = _parseClause(c, lastAccount);
      if (p != null) {
        parsedList.add(p);
        lastAccount = p.account;
      }
    }
    setState(() {
      _phrase = phrase;
      _isRecording = false;
      _items = parsedList;
      if (parsedList.length > 1) _bulkMode = true;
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
    final samples = _bulkMode ? _bulkSamples : _singleSamples;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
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
                  _bulkMode ? 'Dictado masivo' : 'Dictar por voz',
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
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: EpColors.card2(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _modeTab(false, 'Un movimiento'),
                  _modeTab(true, 'Varios a la vez'),
                ],
              ),
            ),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: _toggleMic,
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (_, _) {
                  final s = _isRecording ? 1.0 + (_pulse.value * 0.16) : 1.0;
                  return Transform.scale(
                    scale: s,
                    child: Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: _isRecording
                              ? const [Color(0xFFF87171), Color(0xFFEF4444)]
                              : const [Color(0xFF8B6EFF), Color(0xFF6D4AFF)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (_isRecording ? EpColors.red : EpColors.violet)
                                .withValues(alpha: 0.45),
                            blurRadius: 28,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _micHint,
              textAlign: TextAlign.center,
              style: TextStyle(color: EpColors.muted(context), fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _textCtrl,
              maxLines: _bulkMode ? 3 : 1,
              onSubmitted: (v) {
                if (v.trim().isNotEmpty) _applyPhrase(v.trim());
              },
              decoration: InputDecoration(
                hintText: _bulkMode
                    ? 'Separa por comas: "15 Farmatodo, 8 café, 25 gasolina"'
                    : 'Ej. "Gasté 5000 en Banesco en mercado"',
                suffixIcon: IconButton(
                  icon: Icon(Icons.arrow_forward_rounded, color: EpColors.accent(context)),
                  onPressed: () {
                    if (_textCtrl.text.trim().isNotEmpty) {
                      _applyPhrase(_textCtrl.text.trim());
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: samples
                  .map(
                    (s) => ActionChip(
                      label: Text(s, style: const TextStyle(fontSize: 12)),
                      onPressed: () => _applyPhrase(s),
                    ),
                  )
                  .toList(),
            ),
          ] else ...[
            const SizedBox(height: 4),
            Text(
              '"$_phrase"',
              textAlign: TextAlign.center,
              maxLines: 2,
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
                            : const CategoryIconBox(iconKey: 'market', color: EpColors.green, size: 38),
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
                _textCtrl.clear();
              }),
              child: Text('Dictar otro', style: TextStyle(color: EpColors.muted(context))),
            ),
          ],
        ],
      ),
    );
  }

  Widget _modeTab(bool bulk, String label) {
    final active = _bulkMode == bulk;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _bulkMode = bulk),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? EpColors.accent(context) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : EpColors.muted(context),
            ),
          ),
        ),
      ),
    );
  }
}
