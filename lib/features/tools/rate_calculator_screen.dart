import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/utils/currency_math.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/enums.dart';
import '../../providers/app_state.dart';
import '../../widgets/arithmetic_keypad.dart';

class RateCalculatorScreen extends ConsumerStatefulWidget {
  const RateCalculatorScreen({super.key});

  @override
  ConsumerState<RateCalculatorScreen> createState() =>
      _RateCalculatorScreenState();
}

class _RateCalculatorScreenState extends ConsumerState<RateCalculatorScreen> {
  String _expr = '10';
  CurrencyCode _from = CurrencyCode.usd;
  RateSource _rateSource = RateSource.bcvUsd;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final val = Formatters.evalExpression(_expr) ?? 0;

    final inVes = CurrencyMath.convert(
      val,
      _from,
      CurrencyCode.ves,
      data.rates,
      usdReference: _rateSource,
    );
    final inUsd = CurrencyMath.convert(
      val,
      _from,
      CurrencyCode.usd,
      data.rates,
      usdReference: _rateSource,
    );
    final inUsdt = CurrencyMath.convert(
      val,
      _from,
      CurrencyCode.usdt,
      data.rates,
      usdReference: _rateSource,
    );
    final inEur = CurrencyMath.convert(
      val,
      _from,
      CurrencyCode.eur,
      data.rates,
      usdReference: _rateSource,
    );

    final shareText =
        '${Formatters.money(val, _from)} (${_rateSource.shortLabel})\n'
        '• ${Formatters.money(inVes, CurrencyCode.ves)}\n'
        '• ${Formatters.money(inUsd, CurrencyCode.usd)} (ref. BCV/manual)\n'
        '• ${Formatters.money(inUsdt, CurrencyCode.usdt)} USDT\n'
        '• ${Formatters.money(inEur, CurrencyCode.eur)} EUR\n'
        'Calculado con Easy Pocket';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calculadora de tasas'),
        actions: [
          IconButton(
            tooltip: 'Copiar',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: shareText));
              notifier.pushCalcHistory(
                '${Formatters.money(val, _from)} = ${Formatters.money(inVes, CurrencyCode.ves)} (${_rateSource.shortLabel})',
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Conversión copiada.')),
              );
            },
          ),
          IconButton(
            tooltip: 'Compartir por WhatsApp',
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              notifier.pushCalcHistory(
                '${Formatters.money(val, _from)} = ${Formatters.money(inVes, CurrencyCode.ves)} (${_rateSource.shortLabel})',
              );
              SharePlus.instance.share(ShareParams(text: shareText));
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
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
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: CurrencyCode.values.map((c) {
                      final active = c == _from;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChoiceChip(
                            label: Text(c.code),
                            selected: active,
                            onSelected: (_) => setState(() => _from = c),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _expr.isEmpty ? '0' : _expr,
                    textAlign: TextAlign.right,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const Divider(height: 20),
                  _ResultRow('Bolívares (VES)', inVes, CurrencyCode.ves),
                  _ResultRow('Dólares (USD)', inUsd, CurrencyCode.usd),
                  _ResultRow('Tether (USDT)', inUsdt, CurrencyCode.usdt),
                  _ResultRow('Euros (EUR)', inEur, CurrencyCode.eur),
                  const SizedBox(height: 6),
                  Text(
                    'Brecha P2P vs BCV: ${Formatters.percent(data.rates.gapPercent)} · Tasa usada: ${Formatters.rate(CurrencyMath.vesPerUnit(data.rates, _rateSource))}\n'
                    'USD/EUR: ${(data.rates.bcvEur > 0 ? data.rates.bcvUsd / data.rates.bcvEur : 0).toStringAsFixed(3)} · 1 EUR = ${data.rates.eurToUsdRatio.toStringAsFixed(3)} USD',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ArithmeticKeypad(
            expression: _expr,
            onChanged: (v) => setState(() => _expr = v),
            onEquals: () {
              final r = Formatters.evalExpression(_expr);
              if (r != null && r > 0) {
                notifier.pushCalcHistory(
                  '${Formatters.money(r, _from)} = ${Formatters.money(CurrencyMath.convert(r, _from, CurrencyCode.ves, data.rates, usdReference: _rateSource), CurrencyCode.ves)} (${_rateSource.shortLabel})',
                );
              }
            },
          ),
          if (data.calcHistory.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Historial reciente',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                TextButton(
                  onPressed: notifier.clearCalcHistory,
                  child: const Text('Limpiar'),
                ),
              ],
            ),
            Card(
              child: Column(
                children: data.calcHistory
                    .take(8)
                    .map(
                      (h) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.history_rounded, size: 18),
                        title: Text(
                          h,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final double amount;
  final CurrencyCode currency;

  const _ResultRow(this.label, this.amount, this.currency);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13.5)),
          Text(
            Formatters.money(amount, currency),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
