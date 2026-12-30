import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/venezuela_presets.dart';
import '../core/utils/currency_math.dart';
import '../core/utils/formatters.dart';
import '../data/models/enums.dart';
import '../data/models/transaction.dart';
import '../providers/app_state.dart';
import 'arithmetic_keypad.dart';

Future<void> showTransactionSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => const _TransactionSheet(),
  );
}

class _TransactionSheet extends ConsumerStatefulWidget {
  const _TransactionSheet();

  @override
  ConsumerState<_TransactionSheet> createState() => _TransactionSheetState();
}

class _TransactionSheetState extends ConsumerState<_TransactionSheet> {
  static const _uuid = Uuid();
  TxType _type = TxType.expense;
  String _expr = '';
  late CurrencyCode _currency;
  late RateSource _rateSource;
  late String _accountId;
  String? _toAccountId;
  String _categoryId = 'cat_market';
  final _titleCtrl = TextEditingController();
  final _feeCtrl = TextEditingController();
  final _receivedCtrl = TextEditingController();
  final _manualRateCtrl = TextEditingController();
  bool _applyIgtf = false;
  bool _showAdvanced = false;
  bool _mixedPayment = false;
  String? _secondAccountId;
  final _firstSplitCtrl = TextEditingController();
  final _secondSplitCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final data = ref.read(appStateProvider);
    _rateSource = data.defaultRateSource;
    _currency = data.accounts.isNotEmpty
        ? data.accounts.first.currency
        : CurrencyCode.usd;
    _accountId = data.accounts.isNotEmpty ? data.accounts.first.id : '';
    if (data.accounts.length > 1) {
      _toAccountId = data.accounts[1].id;
      _secondAccountId = data.accounts[1].id;
    }
    _manualRateCtrl.text = data.rates.manualRate.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _feeCtrl.dispose();
    _receivedCtrl.dispose();
    _manualRateCtrl.dispose();
    _firstSplitCtrl.dispose();
    _secondSplitCtrl.dispose();
    super.dispose();
  }

  double get _resolvedAmount => Formatters.evalExpression(_expr) ?? 0;

  double _resolvedRate() {
    final rates = ref.read(appStateProvider).rates;
    if (_rateSource == RateSource.manual) {
      return double.tryParse(_manualRateCtrl.text.replaceAll(',', '.')) ??
          rates.manualRate;
    }
    return CurrencyMath.vesPerUnit(rates, _rateSource);
  }

  Future<void> _save() async {
    final amount = _resolvedAmount;
    if (amount <= 0 && !_mixedPayment) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un monto mayor a 0.')),
      );
      return;
    }
    if (_accountId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Crea primero una cuenta.')),
      );
      return;
    }

    final notifier = ref.read(appStateProvider.notifier);
    final data = ref.read(appStateProvider);
    final rate = _resolvedRate();
    final fee =
        double.tryParse(_feeCtrl.text.replaceAll(',', '.').trim()) ?? 0.0;
    final igtf = _type == TxType.expense
        ? CurrencyMath.igtfFor(amount, _currency, _applyIgtf)
        : 0.0;

    final splits = <PaymentSplit>[];
    var finalAmount = amount;
    if (_mixedPayment && _type == TxType.expense && _secondAccountId != null) {
      final a1 =
          double.tryParse(_firstSplitCtrl.text.replaceAll(',', '.')) ?? 0.0;
      final a2 =
          double.tryParse(_secondSplitCtrl.text.replaceAll(',', '.')) ?? 0.0;
      final acc1 = notifier.accountById(_accountId);
      final acc2 = notifier.accountById(_secondAccountId!);
      if (a1 <= 0 && a2 <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ingresa montos en el pago mixto.')),
        );
        return;
      }
      if (acc1 != null && a1 > 0) {
        splits.add(PaymentSplit(
          accountId: acc1.id,
          currency: acc1.currency,
          amount: a1,
        ));
      }
      if (acc2 != null && a2 > 0) {
        splits.add(PaymentSplit(
          accountId: acc2.id,
          currency: acc2.currency,
          amount: a2,
        ));
      }
      finalAmount = splits.fold<double>(
        0,
        (acc, s) =>
            acc +
            CurrencyMath.convert(
              s.amount,
              s.currency,
              _currency,
              data.rates,
              usdReference: _rateSource,
            ),
      );
    }

    final toAcc = _toAccountId != null ? notifier.accountById(_toAccountId!) : null;
    final receivedAmt = _type == TxType.transfer
        ? (double.tryParse(_receivedCtrl.text.replaceAll(',', '.')) ??
            CurrencyMath.convert(
              finalAmount,
              _currency,
              toAcc?.currency ?? _currency,
              data.rates,
              usdReference: _rateSource,
            ))
        : null;

    final cat = notifier.categoryById(
      _type == TxType.transfer ? 'cat_transfer' : _categoryId,
    );
    final title = _titleCtrl.text.trim().isEmpty
        ? (_type == TxType.transfer ? 'Cambio / Transferencia' : cat.name)
        : _titleCtrl.text.trim();

    final tx = MoneyTransaction(
      id: _uuid.v4(),
      type: _type,
      title: title,
      accountId: _accountId,
      toAccountId: _type == TxType.transfer ? _toAccountId : null,
      receivedAmount: receivedAmt,
      receivedCurrency: _type == TxType.transfer ? toAcc?.currency : null,
      categoryId: _type == TxType.transfer ? 'cat_transfer' : _categoryId,
      amount: double.parse(finalAmount.toStringAsFixed(2)),
      currency: _currency,
      rateSource: _rateSource,
      rateUsed: rate,
      feeAmount: fee,
      igtfAmount: igtf,
      date: DateTime.now(),
      mixedSplits: splits,
    );

    await notifier.addTransaction(tx);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appStateProvider);
    final cs = Theme.of(context).colorScheme;
    final categories = data.categories
        .where((c) => _type == TxType.income ? c.isIncome : !c.isIncome)
        .toList();
    if (_type != TxType.transfer &&
        categories.every((c) => c.id != _categoryId) &&
        categories.isNotEmpty) {
      _categoryId = categories.first.id;
    }

    final liveAmount = _resolvedAmount;
    final altCurrency =
        _currency == CurrencyCode.ves ? CurrencyCode.usd : CurrencyCode.ves;
    final liveRate = _resolvedRate();
    final previewAlt = liveAmount <= 0
        ? 0.0
        : _currency == CurrencyCode.ves
            ? (liveRate > 0 ? liveAmount / liveRate : 0.0)
            : (_currency == CurrencyCode.usdt
                ? liveAmount * data.rates.usdtP2p
                : liveAmount * liveRate);

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<TxType>(
              segments: const [
                ButtonSegment(value: TxType.expense, label: Text('Gasto')),
                ButtonSegment(value: TxType.income, label: Text('Ingreso')),
                ButtonSegment(
                  value: TxType.transfer,
                  label: Text('P2P / Transf.'),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() {
                _type = s.first;
                if (_type != TxType.expense) _mixedPayment = false;
              }),
            ),
            const SizedBox(height: 12),
            if (!_mixedPayment) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Wrap(
                          spacing: 6,
                          children: CurrencyCode.values.map((c) {
                            final selected = c == _currency;
                            return ChoiceChip(
                              label: Text(c.code),
                              selected: selected,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) => setState(() => _currency = c),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _expr.isEmpty ? '${_currency.symbol} 0,00' : _expr,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    Text(
                      '≈ ${Formatters.money(previewAlt, altCurrency)} (${_rateSource.shortLabel}: ${Formatters.rate(liveRate)})',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cs.onSurface.withValues(alpha: 0.65),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              ArithmeticKeypad(
                expression: _expr,
                onChanged: (v) => setState(() => _expr = v),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _firstSplitCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Monto 1'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _accountId,
                      decoration: const InputDecoration(labelText: 'Cuenta 1'),
                      items: data.accounts
                          .map((a) => DropdownMenuItem(
                                value: a.id,
                                child: Text('${a.name} (${a.currency.code})',
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _accountId = v ?? _accountId),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _secondSplitCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Monto 2'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _secondAccountId,
                      decoration: const InputDecoration(labelText: 'Cuenta 2'),
                      items: data.accounts
                          .map((a) => DropdownMenuItem(
                                value: a.id,
                                child: Text('${a.name} (${a.currency.code})',
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _secondAccountId = v),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Concepto (opcional)',
                hintText: 'Ej. Farmatodo, almuerzo, cambio P2P…',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 10),
            if (!_mixedPayment)
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _accountId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: _type == TxType.transfer
                            ? 'Desde cuenta'
                            : 'Cuenta',
                      ),
                      items: data.accounts
                          .map((a) => DropdownMenuItem(
                                value: a.id,
                                child: Text('${a.name} (${a.currency.code})',
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        final acc = data.accounts.firstWhere((a) => a.id == v);
                        setState(() {
                          _accountId = v;
                          _currency = acc.currency;
                        });
                      },
                    ),
                  ),
                  if (_type == TxType.transfer) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _toAccountId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Hacia'),
                        items: data.accounts
                            .map((a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text('${a.name} (${a.currency.code})',
                                      overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _toAccountId = v),
                      ),
                    ),
                  ],
                ],
              ),
            if (_type == TxType.transfer) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _receivedCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monto recibido (opcional, vacío = automático)',
                  prefixIcon: Icon(Icons.swap_horiz_rounded),
                ),
              ),
            ],
            if (_type != TxType.transfer) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final cat = categories[idx];
                    final selected = cat.id == _categoryId;
                    return FilterChip(
                      selected: selected,
                      avatar: Icon(
                        VenezuelaPresets.iconFromKey(cat.iconKey),
                        size: 16,
                        color: selected
                            ? cs.primary
                            : Color(cat.colorValue),
                      ),
                      label: Text(cat.name),
                      onSelected: (_) => setState(() => _categoryId = cat.id),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () => setState(() => _showAdvanced = !_showAdvanced),
              icon: Icon(
                _showAdvanced
                    ? Icons.expand_less_rounded
                    : Icons.tune_rounded,
                size: 18,
              ),
              label: const Text('Tasa, comisión, IGTF 3% y pago mixto'),
            ),
            if (_showAdvanced) ...[
              Wrap(
                spacing: 6,
                children: RateSource.values.map((s) {
                  return ChoiceChip(
                    label: Text(s.shortLabel),
                    selected: _rateSource == s,
                    onSelected: (_) => setState(() => _rateSource = s),
                  );
                }).toList(),
              ),
              if (_rateSource == RateSource.manual) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _manualRateCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Tasa manual (Bs. por 1 USD)',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
              const SizedBox(height: 8),
              TextField(
                controller: _feeCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Comisión bancaria (${_currency.code})',
                  hintText: 'Ej. Pago Móvil o fee P2P',
                ),
              ),
              if (_type == TxType.expense) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aplicar IGTF 3% (divisas)'),
                  value: _applyIgtf,
                  onChanged: (v) => setState(() => _applyIgtf = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pago mixto (2 cuentas/monedas)'),
                  value: _mixedPayment,
                  onChanged: (v) => setState(() => _mixedPayment = v),
                ),
              ],
            ],
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check_rounded),
              label: const Text('Guardar movimiento'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
