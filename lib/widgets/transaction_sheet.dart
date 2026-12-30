import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import '../features/settings/categories_screen.dart';
import '../providers/app_state.dart';
import 'brand_logo.dart';
import 'common_widgets.dart';
import 'voice_sheet.dart';

const _uuid = Uuid();

Future<void> showTransactionSheet(
  BuildContext context, {
  TxType initialType = TxType.expense,
  int initialStep = 0,
  String? preselectedAccountId,
  String? preselectedCategoryId,
  String? preselectedMerchantId,
  double? preselectedAmount,
  String? preselectedTitle,
  void Function(SpendingAlert alert)? onAlert,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _TransactionWizardSheet(
      initialType: initialType,
      initialStep: initialStep,
      preselectedAccountId: preselectedAccountId,
      preselectedCategoryId: preselectedCategoryId,
      preselectedMerchantId: preselectedMerchantId,
      preselectedAmount: preselectedAmount,
      preselectedTitle: preselectedTitle,
      onAlert: onAlert,
    ),
  );
}

class _TransactionWizardSheet extends ConsumerStatefulWidget {
  final TxType initialType;
  final int initialStep;
  final String? preselectedAccountId;
  final String? preselectedCategoryId;
  final String? preselectedMerchantId;
  final double? preselectedAmount;
  final String? preselectedTitle;
  final void Function(SpendingAlert alert)? onAlert;

  const _TransactionWizardSheet({
    required this.initialType,
    required this.initialStep,
    this.preselectedAccountId,
    this.preselectedCategoryId,
    this.preselectedMerchantId,
    this.preselectedAmount,
    this.preselectedTitle,
    this.onAlert,
  });

  @override
  ConsumerState<_TransactionWizardSheet> createState() =>
      _TransactionWizardSheetState();
}

class _TransactionWizardSheetState
    extends ConsumerState<_TransactionWizardSheet> {
  late TxType _type;
  late int _step; // 0-based
  String? _accountId;
  String? _toAccountId;
  int _cents = 0;
  int _receiveCents = 0;
  String? _categoryId;
  String? _merchantId;
  final _titleCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _feeCtrl = TextEditingController();
  bool _applyIgtf = false;
  bool _showExtras = false;
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _step = widget.initialStep;
    final data = ref.read(appStateProvider);
    _accountId = widget.preselectedAccountId ??
        (data.accounts.isNotEmpty ? data.accounts.first.id : null);
    if (data.accounts.length > 1) {
      _toAccountId = data.accounts
          .firstWhere(
            (a) => a.id != _accountId,
            orElse: () => data.accounts.first,
          )
          .id;
    }
    _categoryId = widget.preselectedCategoryId ??
        (_type == TxType.income ? 'cat_freelance' : 'cat_market');
    _merchantId = widget.preselectedMerchantId;
    if (widget.preselectedAmount != null && widget.preselectedAmount! > 0) {
      _cents = (widget.preselectedAmount! * 100).round();
    }
    if (widget.preselectedTitle != null) {
      _titleCtrl.text = widget.preselectedTitle!;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    _feeCtrl.dispose();
    super.dispose();
  }

  int get _totalSteps => switch (_type) {
        TxType.expense => 4,
        TxType.income => 3,
        TxType.transfer => 2,
      };

  Account? _findAccount(List<Account> list, String? id) {
    if (id == null) return null;
    for (final a in list) {
      if (a.id == id) return a;
    }
    return null;
  }

  void _pushDigit(String d) {
    setState(() {
      if (_cents > 99999999) return;
      if (d == '00') {
        _cents = (_cents * 100).clamp(0, 9999999999);
      } else {
        _cents = (_cents * 10 + int.parse(d)).clamp(0, 9999999999);
      }
      _syncP2pReceive();
    });
  }

  void _popDigit() {
    setState(() {
      _cents = _cents ~/ 10;
      _syncP2pReceive();
    });
  }

  void _syncP2pReceive() {
    if (_type != TxType.transfer) return;
    final data = ref.read(appStateProvider);
    final from = _findAccount(data.accounts, _accountId);
    final to = _findAccount(data.accounts, _toAccountId);
    if (from == null || to == null) return;
    final sendAmt = _cents / 100.0;
    final rateSrc = (from.currency == CurrencyCode.usdt ||
            to.currency == CurrencyCode.usdt)
        ? RateSource.usdtP2p
        : RateSource.bcvUsd;
    final recv = CurrencyMath.convert(
      sendAmt,
      from.currency,
      to.currency,
      data.rates,
      usdReference: rateSrc,
    );
    _receiveCents = (recv * 100).round();
  }

  void _switchType(TxType next) {
    setState(() {
      _type = next;
      _step = 0;
      if (next == TxType.income) _categoryId = 'cat_freelance';
      if (next == TxType.expense) _categoryId = 'cat_market';
      _syncP2pReceive();
    });
  }

  Future<void> _save() async {
    final data = ref.read(appStateProvider);
    final acc = _findAccount(data.accounts, _accountId);
    if (acc == null || _cents <= 0) return;

    final amount = _cents / 100.0;
    final fee = double.tryParse(_feeCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final igtf = (_applyIgtf && acc.currency == CurrencyCode.usd)
        ? double.parse((amount * 0.03).toStringAsFixed(2))
        : 0.0;
    final rateSrc = acc.currency == CurrencyCode.usdt
        ? RateSource.usdtP2p
        : data.defaultRateSource;
    final rateUsed = CurrencyMath.vesPerUnit(data.rates, rateSrc);

    final toAcc = _findAccount(data.accounts, _toAccountId);
    final catName = data.categories
        .firstWhere(
          (c) => c.id == _categoryId,
          orElse: () => data.categories.first,
        )
        .name;
    final title = _titleCtrl.text.trim().isNotEmpty
        ? _titleCtrl.text.trim()
        : (_type == TxType.transfer
            ? '${acc.name} → ${toAcc?.name ?? ''}'
            : catName);

    final tx = MoneyTransaction(
      id: _uuid.v4(),
      type: _type,
      title: title,
      note: _noteCtrl.text.trim(),
      accountId: acc.id,
      toAccountId: _type == TxType.transfer ? _toAccountId : null,
      receivedAmount:
          _type == TxType.transfer ? (_receiveCents / 100.0) : null,
      receivedCurrency: _type == TxType.transfer ? toAcc?.currency : null,
      categoryId: _type == TxType.transfer ? 'cat_transfer' : (_categoryId ?? 'cat_market'),
      merchantId: _merchantId,
      amount: amount,
      currency: acc.currency,
      rateSource: rateSrc,
      rateUsed: rateUsed,
      feeAmount: fee,
      igtfAmount: igtf,
      date: _date,
    );

    await ref.read(appStateProvider.notifier).addTransaction(tx);

    // Evaluate spending alert banner after saving an expense
    if (_type == TxType.expense) {
      final updated = ref.read(appStateProvider);
      final alerts = AlertsEngine.evaluate(updated, justAdded: tx);
      if (alerts.isNotEmpty) {
        widget.onAlert?.call(alerts.first);
      }
    }

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appStateProvider);
    final acc = _findAccount(data.accounts, _accountId);
    final titleLabel = switch (_type) {
      TxType.expense => 'Nuevo gasto',
      TxType.income => 'Nuevo ingreso',
      TxType.transfer => 'Cambio / P2P',
    };

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: BoxDecoration(
        color: EpColors.card(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: EpColors.line(context)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: EpColors.muted(context).withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 14, 10),
            child: Row(
              children: [
                if (_step > 0)
                  _CircleBtn(
                    icon: Icons.chevron_left_rounded,
                    onTap: () => setState(() => _step--),
                  )
                else
                  const SizedBox(width: 34),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    titleLabel,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: EpColors.text(context),
                    ),
                  ),
                ),
                // Progress pills
                Row(
                  children: List.generate(_totalSteps, (i) {
                    final active = i == _step;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.only(right: 4),
                      width: active ? 18 : 7,
                      height: 6,
                      decoration: BoxDecoration(
                        color: active
                            ? EpColors.accent(context)
                            : EpColors.accent(context).withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    );
                  }),
                ),
                const SizedBox(width: 6),
                _CircleBtn(
                  icon: Icons.mic_rounded,
                  iconColor: EpColors.accent(context),
                  onTap: () {
                    Navigator.of(context).pop();
                    showVoiceSheet(context, onAlert: widget.onAlert);
                  },
                ),
                const SizedBox(width: 6),
                _CircleBtn(
                  icon: Icons.close_rounded,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          // Type pills only on Step 0
          if (_step == 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: EpColors.card2(context),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    _typeTab(TxType.expense, 'Gasto'),
                    _typeTab(TxType.income, 'Ingreso'),
                    _typeTab(TxType.transfer, 'P2P'),
                  ],
                ),
              ),
            ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _buildCurrentStep(context, acc),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeTab(TxType t, String label) {
    final active = _type == t;
    return Expanded(
      child: GestureDetector(
        onTap: () => _switchType(t),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? EpColors.accent(context) : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : EpColors.muted(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStep(BuildContext context, Account? acc) {
    if (_type == TxType.transfer) {
      return _step == 0 ? _buildP2pAccounts(context) : _buildP2pAmount(context);
    }
    if (_step == 0) return _buildAccountStep(context);
    if (_step == 1) return _buildAmountStep(context, acc);
    if (_type == TxType.income) return _buildIncomeFinishStep(context, acc);
    return _step == 2
        ? _buildCategoryStep(context)
        : _buildExpenseFinishStep(context, acc);
  }

  Widget _buildAccountStep(BuildContext context) {
    final accounts = ref.read(appStateProvider).accounts;
    return Column(
      key: const ValueKey('step_acc'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _type == TxType.expense ? '¿Desde qué cuenta pagaste?' : '¿Dónde entró el dinero?',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: EpColors.muted(context),
          ),
        ),
        const SizedBox(height: 12),
        ...accounts.map((a) {
          final selected = a.id == _accountId;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                setState(() {
                  _accountId = a.id;
                  _step = 1;
                });
              },
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: EpColors.card2(context),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selected
                        ? EpColors.accent(context)
                        : EpColors.line(context),
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    BrandLogo(
                      brandId: a.brandId,
                      fallbackName: a.name,
                      size: 42,
                      radius: 12,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: EpColors.text(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${a.currency.code} · ${MoneyFormat.format(a.balance, a.currency)}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: EpColors.muted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: EpColors.muted(context),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAmountStep(BuildContext context, Account? acc) {
    final data = ref.read(appStateProvider);
    final currency = acc?.currency ?? CurrencyCode.usd;
    final amount = _cents / 100.0;
    final eqCurrency =
        currency == CurrencyCode.ves ? CurrencyCode.usd : CurrencyCode.ves;
    final eq = CurrencyMath.convert(
      amount,
      currency,
      eqCurrency,
      data.rates,
      usdReference: currency == CurrencyCode.usdt
          ? RateSource.usdtP2p
          : data.defaultRateSource,
    );

    return Column(
      key: const ValueKey('step_amt'),
      children: [
        if (acc != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: EpColors.card2(context),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: EpColors.line(context)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandLogo(brandId: acc.brandId, fallbackName: acc.name, size: 22, radius: 7),
                const SizedBox(width: 8),
                Text(
                  '${acc.name} · ${currency.code}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: EpColors.text(context),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        Text(
          MoneyFormat.format(amount, currency),
          style: tabular(TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.4,
            color: EpColors.text(context),
          )),
        ),
        const SizedBox(height: 6),
        Text(
          '≈ ${MoneyFormat.format(eq, eqCurrency)}',
          style: tabular(TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: EpColors.muted(context),
          )),
        ),
        const SizedBox(height: 20),
        _buildKeypad(context),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _cents > 0 ? () => setState(() => _step = 2) : null,
            child: const Text('Continuar'),
          ),
        ),
      ],
    );
  }

  Widget _buildKeypad(BuildContext context) {
    final keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['00', '0', '⌫'],
    ];
    return Column(
      children: keys.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: row.map((k) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Material(
                    color: EpColors.card2(context),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => k == '⌫' ? _popDigit() : _pushDigit(k),
                      child: Container(
                        height: 56,
                        alignment: Alignment.center,
                        child: k == '⌫'
                            ? Icon(Icons.backspace_outlined,
                                size: 22, color: EpColors.text(context))
                            : Text(
                                k,
                                style: tabular(TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: EpColors.text(context),
                                )),
                              ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategoryStep(BuildContext context) {
    final cats = ref
        .watch(appStateProvider)
        .categories
        .where((c) => !c.isIncome && c.id != 'cat_transfer')
        .toList();

    return Column(
      key: const ValueKey('step_cat'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Elige una categoría',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: EpColors.muted(context),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                final created = await showCategoryEditorSheet(context, ref);
                if (created != null && mounted) {
                  setState(() {
                    _categoryId = created.id;
                    _step = 3;
                  });
                }
              },
              icon: Icon(Icons.add_rounded, size: 17, color: EpColors.accent(context)),
              label: Text(
                'Nueva',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: EpColors.accent(context),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.05,
          ),
          itemCount: cats.length,
          itemBuilder: (ctx, i) {
            final c = cats[i];
            final selected = c.id == _categoryId;
            return InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                setState(() {
                  _categoryId = c.id;
                  _step = 3;
                });
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: EpColors.card2(context),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selected
                        ? Color(c.colorValue)
                        : EpColors.line(context),
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CategoryIconBox(
                      iconKey: c.iconKey,
                      color: Color(c.colorValue),
                      size: 38,
                    ),
                    const SizedBox(height: 7),
                    Text(
                      c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: EpColors.text(context),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildExpenseFinishStep(BuildContext context, Account? acc) {
    final data = ref.read(appStateProvider);
    final cat = data.categories.firstWhere(
      (c) => c.id == _categoryId,
      orElse: () => data.categories.first,
    );
    final suggestions = BrandCatalog.merchantsForCategory(cat.id);
    final currency = acc?.currency ?? CurrencyCode.usd;

    return Column(
      key: const ValueKey('step_finish'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Summary card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: EpColors.card2(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: EpColors.line(context)),
          ),
          child: Row(
            children: [
              _merchantId != null
                  ? BrandLogo(brandId: _merchantId, size: 42, radius: 12)
                  : CategoryIconBox(
                      iconKey: cat.iconKey,
                      color: Color(cat.colorValue),
                      size: 42,
                    ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${acc?.name ?? ''} · ${cat.name}',
                      style: TextStyle(fontSize: 12.5, color: EpColors.muted(context)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      MoneyFormat.format(_cents / 100.0, currency),
                      style: tabular(TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: EpColors.text(context),
                      )),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _step = 1),
                child: Text(
                  'Cambiar',
                  style: TextStyle(
                    color: EpColors.accent(context),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Tienda o servicio (opcional)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: EpColors.muted(context),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: suggestions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final m = suggestions[i];
              final sel = _merchantId == m.id;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _merchantId = sel ? null : m.id;
                    if (!sel) _titleCtrl.text = m.name;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 72,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
                  decoration: BoxDecoration(
                    color: EpColors.card2(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: sel
                          ? EpColors.accent(context)
                          : EpColors.line(context),
                      width: sel ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      BrandLogo(brandId: m.id, size: 36, radius: 10),
                      const SizedBox(height: 5),
                      Text(
                        m.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: EpColors.text(context),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _titleCtrl,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Concepto (ej. Compra semanal)',
          ),
        ),
        Builder(
          builder: (ctx) {
            final suggestedId = SmartCategorizer.suggestCategory(
              text: _titleCtrl.text,
              type: _type,
              categories: data.categories,
              history: data.transactions,
              merchantId: _merchantId,
            );
            if (suggestedId == null || suggestedId == _categoryId) {
              return const SizedBox.shrink();
            }
            final sugCat = data.categories.firstWhere(
              (c) => c.id == suggestedId,
              orElse: () => cat,
            );
            return Padding(
              padding: const EdgeInsets.only(top: 10),
              child: GestureDetector(
                onTap: () => setState(() => _categoryId = sugCat.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Color(sugCat.colorValue).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Color(sugCat.colorValue).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        categoryIconData(sugCat.iconKey),
                        size: 16,
                        color: Color(sugCat.colorValue),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '¿Cambiar a ${sugCat.name}?',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: EpColors.text(ctx),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Aplicar',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(sugCat.colorValue),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton.icon(
            onPressed: () => setState(() => _showExtras = !_showExtras),
            icon: Icon(
              _showExtras ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              size: 18,
              color: EpColors.muted(context),
            ),
            label: Text(
              'Más detalles',
              style: TextStyle(
                color: EpColors.muted(context),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ),
        if (_showExtras) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2022),
                      lastDate: DateTime.now().add(const Duration(days: 30)),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(MoneyFormat.shortDate(_date)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _feeCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    hintText: 'Comisión (${currency.symbol})',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(hintText: 'Nota opcional'),
          ),
          if (currency == CurrencyCode.usd)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Aplicar IGTF 3%'),
              value: _applyIgtf,
              onChanged: (v) => setState(() => _applyIgtf = v),
            ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _save,
            child: const Text('Guardar gasto'),
          ),
        ),
      ],
    );
  }

  Widget _buildIncomeFinishStep(BuildContext context, Account? acc) {
    final cats = ref
        .read(appStateProvider)
        .categories
        .where((c) => c.isIncome)
        .toList();
    return Column(
      key: const ValueKey('step_in_finish'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '¿De dónde vino el ingreso?',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: EpColors.muted(context),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: cats.map((c) {
            final sel = _categoryId == c.id;
            return ChoiceChip(
              label: Text(c.name),
              selected: sel,
              onSelected: (_) => setState(() => _categoryId = c.id),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _titleCtrl,
          decoration: const InputDecoration(
            hintText: 'Concepto (ej. Pago cliente diseño)',
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _save,
            child: Text(
              'Guardar ingreso · ${MoneyFormat.format(_cents / 100.0, acc?.currency ?? CurrencyCode.usd)}',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildP2pAccounts(BuildContext context) {
    final accounts = ref.read(appStateProvider).accounts;
    return Column(
      key: const ValueKey('p2p_acc'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sale de', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: EpColors.muted(context))),
        const SizedBox(height: 8),
        SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: accounts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final a = accounts[i];
              final sel = a.id == _accountId;
              return _accChip(a, sel, () {
                setState(() {
                  _accountId = a.id;
                  if (_toAccountId == a.id && accounts.length > 1) {
                    _toAccountId = accounts.firstWhere((x) => x.id != a.id).id;
                  }
                  _syncP2pReceive();
                });
              });
            },
          ),
        ),
        const SizedBox(height: 16),
        Text('Entra en', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: EpColors.muted(context))),
        const SizedBox(height: 8),
        SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: accounts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final a = accounts[i];
              final disabled = a.id == _accountId;
              final sel = a.id == _toAccountId;
              return Opacity(
                opacity: disabled ? 0.35 : 1,
                child: _accChip(a, sel, disabled ? () {} : () {
                  setState(() {
                    _toAccountId = a.id;
                    _syncP2pReceive();
                  });
                }),
              );
            },
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _accountId != null && _toAccountId != null && _accountId != _toAccountId
                ? () => setState(() => _step = 1)
                : null,
            child: const Text('Continuar'),
          ),
        ),
      ],
    );
  }

  Widget _accChip(Account a, bool sel, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 86,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: EpColors.card2(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: sel ? EpColors.accent(context) : EpColors.line(context),
            width: sel ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BrandLogo(brandId: a.brandId, fallbackName: a.name, size: 32, radius: 9),
            const SizedBox(height: 5),
            Text(
              a.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: EpColors.text(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildP2pAmount(BuildContext context) {
    final data = ref.read(appStateProvider);
    final from = _findAccount(data.accounts, _accountId);
    final to = _findAccount(data.accounts, _toAccountId);
    if (from == null || to == null) return const SizedBox.shrink();

    return Column(
      key: const ValueKey('p2p_amt'),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BrandLogo(brandId: from.brandId, fallbackName: from.name, size: 32, radius: 9),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Icon(Icons.arrow_forward_rounded, color: EpColors.accent(context)),
            ),
            BrandLogo(brandId: to.brandId, fallbackName: to.name, size: 32, radius: 9),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Envías ${MoneyFormat.format(_cents / 100.0, from.currency)}',
          style: tabular(TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: EpColors.text(context),
          )),
        ),
        const SizedBox(height: 6),
        Text(
          'Recibes ≈ ${MoneyFormat.format(_receiveCents / 100.0, to.currency)}',
          style: tabular(TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: EpColors.incomeColor(context),
          )),
        ),
        const SizedBox(height: 18),
        _buildKeypad(context),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _cents > 0 ? _save : null,
            child: const Text('Confirmar cambio'),
          ),
        ),
      ],
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final VoidCallback onTap;

  const _CircleBtn({required this.icon, this.iconColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: EpColors.card2(context),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 18, color: iconColor ?? EpColors.text(context)),
        ),
      ),
    );
  }
}
