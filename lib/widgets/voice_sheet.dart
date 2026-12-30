import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/brand_catalog.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/alerts_engine.dart';
import '../core/utils/currency_math.dart';
import '../core/utils/formatters.dart';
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

  const _ParsedVoice({
    required this.type,
    required this.amount,
    required this.account,
    required this.categoryId,
    required this.categoryName,
    this.merchantId,
    required this.title,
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
  bool _listening = true;
  String _phrase = '';
  _ParsedVoice? _parsed;
  final _textCtrl = TextEditingController();

  static const _samples = [
    'Gasté 5000 en Banesco en mercado',
    'Pagué 15 en Farmatodo con Zinli',
    'Me entraron 250 en Binance por freelance',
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
    super.dispose();
  }

  _ParsedVoice? _parse(String input) {
    final lower = input.toLowerCase();
    final numMatch = RegExp(r'(\d+(?:[.,]\d{1,2})?)').firstMatch(input);
    if (numMatch == null) return null;
    final rawAmt = numMatch.group(1)!.replaceAll(',', '.');
    final amt = double.tryParse(rawAmt) ?? 0;
    if (amt <= 0) return null;

    final isIncome = lower.contains('entraron') ||
        lower.contains('cobré') ||
        lower.contains('cobre') ||
        lower.contains('recibí') ||
        lower.contains('recibi') ||
        lower.contains('sueldo') ||
        lower.contains('pagaron');

    final data = ref.read(appStateProvider);
    Account account = data.accounts.first;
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

    String catId = isIncome ? 'cat_freelance' : 'cat_market';
    if (lower.contains('farmacia') || lower.contains('farmatodo') || lower.contains('salud')) {
      catId = 'cat_health';
    } else if (lower.contains('netflix') || lower.contains('spotify') || lower.contains('servicio')) {
      catId = 'cat_services';
    } else if (lower.contains('comida') || lower.contains('almuerzo') || lower.contains('cafe') || lower.contains('café')) {
      catId = 'cat_food';
    } else if (lower.contains('uber') || lower.contains('taxi') || lower.contains('transporte')) {
      catId = 'cat_transport';
    } else if (lower.contains('sueldo') || lower.contains('quincena')) {
      catId = 'cat_salary';
    } else if (lower.contains('remesa')) {
      catId = 'cat_remittance';
    }

    final cat = data.categories.firstWhere(
      (c) => c.id == catId,
      orElse: () => data.categories.first,
    );

    return _ParsedVoice(
      type: isIncome ? TxType.income : TxType.expense,
      amount: amt,
      account: account,
      categoryId: cat.id,
      categoryName: cat.name,
      merchantId: merchantId,
      title: matchedMerchant != null && merchantId != null
          ? matchedMerchant.name
          : cat.name,
    );
  }

  void _applyPhrase(String phrase) {
    setState(() {
      _phrase = phrase;
      _listening = false;
      _parsed = _parse(phrase);
    });
  }

  Future<void> _save() async {
    final p = _parsed;
    if (p == null) return;
    final data = ref.read(appStateProvider);
    final rateSrc = p.account.currency == CurrencyCode.usdt
        ? RateSource.usdtP2p
        : data.defaultRateSource;
    final tx = MoneyTransaction(
      id: _uuid.v4(),
      type: p.type,
      title: p.title,
      note: 'Dictado: $_phrase',
      accountId: p.account.id,
      categoryId: p.categoryId,
      merchantId: p.merchantId,
      amount: p.amount,
      currency: p.account.currency,
      rateSource: rateSrc,
      rateUsed: CurrencyMath.vesPerUnit(data.rates, rateSrc),
      date: DateTime.now(),
    );
    await ref.read(appStateProvider.notifier).addTransaction(tx);
    if (p.type == TxType.expense) {
      final alerts = AlertsEngine.evaluate(ref.read(appStateProvider), justAdded: tx);
      if (alerts.isNotEmpty) widget.onAlert?.call(alerts.first);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Dictar por voz',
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
          const SizedBox(height: 6),
          if (_listening || _parsed == null) ...[
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) {
                final s = 1.0 + (_pulse.value * 0.14);
                return Transform.scale(
                  scale: s,
                  child: Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8B6EFF), Color(0xFF6D4AFF)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: EpColors.violet.withValues(alpha: 0.45),
                          blurRadius: 28,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.mic_rounded, color: Colors.white, size: 36),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            Text(
              'Di algo como "Gasté 5000 en Banesco en mercado"',
              textAlign: TextAlign.center,
              style: TextStyle(color: EpColors.muted(context), fontSize: 13.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _textCtrl,
              onSubmitted: (v) {
                if (v.trim().isNotEmpty) _applyPhrase(v.trim());
              },
              decoration: InputDecoration(
                hintText: 'O escribe la frase aquí…',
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
              children: _samples
                  .map(
                    (s) => ActionChip(
                      label: Text(s, style: const TextStyle(fontSize: 12)),
                      onPressed: () => _applyPhrase(s),
                    ),
                  )
                  .toList(),
            ),
          ] else ...[
            Text(
              '"$_phrase"',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontStyle: FontStyle.italic,
                color: EpColors.muted(context),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: EpColors.card2(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: EpColors.line(context)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      _parsed!.merchantId != null
                          ? BrandLogo(brandId: _parsed!.merchantId, size: 42, radius: 12)
                          : const CategoryIconBox(iconKey: 'market', color: EpColors.green, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _parsed!.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                                color: EpColors.text(context),
                              ),
                            ),
                            Text(
                              _parsed!.type == TxType.income ? 'Ingreso' : 'Gasto',
                              style: TextStyle(fontSize: 12.5, color: EpColors.muted(context)),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${_parsed!.type == TxType.income ? '+' : '-'}${MoneyFormat.format(_parsed!.amount, _parsed!.account.currency)}',
                        style: tabular(TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: _parsed!.type == TxType.income
                              ? EpColors.incomeColor(context)
                              : EpColors.text(context),
                        )),
                      ),
                    ],
                  ),
                  Divider(height: 22, color: EpColors.line(context)),
                  Row(
                    children: [
                      Text('Cuenta', style: TextStyle(color: EpColors.muted(context), fontSize: 13)),
                      const Spacer(),
                      BrandLogo(
                        brandId: _parsed!.account.brandId,
                        fallbackName: _parsed!.account.name,
                        size: 22,
                        radius: 6,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_parsed!.account.name} · ${_parsed!.account.currency.code}',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: EpColors.text(context)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      final p = _parsed!;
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
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _save,
                    child: Text(_parsed!.type == TxType.income ? 'Guardar ingreso' : 'Guardar gasto'),
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: () => setState(() {
                _parsed = null;
                _listening = true;
              }),
              child: Text('Dictar otro', style: TextStyle(color: EpColors.muted(context))),
            ),
          ],
        ],
      ),
    );
  }
}
