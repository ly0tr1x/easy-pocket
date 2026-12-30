import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/currency_math.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/enums.dart';
import '../../providers/app_state.dart';

class DevaluationScreen extends ConsumerWidget {
  const DevaluationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final vesBalance = notifier.totalVesBalance();
    final history = data.rateHistory;

    final startBcv = history.isNotEmpty ? history.first.bcvUsd : data.rates.bcvUsd;
    final startP2p = history.isNotEmpty ? history.first.usdtP2p : data.rates.usdtP2p;
    final bcvDeval = CurrencyMath.devaluationPercent(
      oldRate: startBcv,
      newRate: data.rates.bcvUsd,
    );
    final p2pDeval = CurrencyMath.devaluationPercent(
      oldRate: startP2p,
      newRate: data.rates.usdtP2p,
    );
    final lossBcv = CurrencyMath.vesLossUsd(
      vesBalance: vesBalance,
      oldRate: startBcv,
      newRate: data.rates.bcvUsd,
    );
    final lossP2p = CurrencyMath.vesLossUsd(
      vesBalance: vesBalance,
      oldRate: startP2p,
      newRate: data.rates.usdtP2p,
    );

    final bcvSpots = <FlSpot>[];
    final p2pSpots = <FlSpot>[];
    for (var i = 0; i < history.length; i++) {
      bcvSpots.add(FlSpot(i.toDouble(), history[i].bcvUsd));
      p2pSpots.add(FlSpot(i.toDouble(), history[i].usdtP2p));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Monitor de devaluación')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tus bolívares expuestos',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Formatters.money(
                      vesBalance,
                      CurrencyCode.ves,
                      hidden: data.hideBalances,
                    ),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricTile(
                          title: 'Pérdida (BCV)',
                          value:
                              '-${Formatters.money(lossBcv, CurrencyCode.usd, hidden: data.hideBalances)}',
                          sub: Formatters.percent(bcvDeval),
                          color: const Color(0xFFDC2626),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          title: 'Pérdida (USDT)',
                          value:
                              '-${Formatters.money(lossP2p, CurrencyCode.usd, hidden: data.hideBalances)}',
                          sub: Formatters.percent(p2pDeval),
                          color: const Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Evolución BCV vs USDT P2P (${history.length} días)',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 210,
                    child: history.length < 2
                        ? const Center(
                            child: Text(
                              'Actualiza las tasas durante varios días para ver la curva.',
                            ),
                          )
                        : LineChart(
                            LineChartData(
                              gridData: const FlGridData(show: true),
                              titlesData: const FlTitlesData(
                                topTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: false)),
                                rightTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: false)),
                                bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: false)),
                              ),
                              borderData: FlBorderData(show: false),
                              lineBarsData: [
                                LineChartBarData(
                                  spots: bcvSpots,
                                  isCurved: true,
                                  color: cs.primary,
                                  barWidth: 3,
                                  dotData: const FlDotData(show: false),
                                ),
                                LineChartBarData(
                                  spots: p2pSpots,
                                  isCurved: true,
                                  color: const Color(0xFFD97706),
                                  barWidth: 3,
                                  dotData: const FlDotData(show: false),
                                ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _LegendDot(color: cs.primary, label: 'BCV USD'),
                      const SizedBox(width: 18),
                      const _LegendDot(
                        color: Color(0xFFD97706),
                        label: 'USDT P2P',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb_outline_rounded,
                      color: Color(0xFFD97706)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Brecha actual entre USDT P2P y BCV: ${Formatters.percent(data.rates.gapPercent)}. Los cálculos se procesan 100% en tu teléfono.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurface.withValues(alpha: 0.78),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String title;
  final String value;
  final String sub;
  final Color color;

  const _MetricTile({
    required this.title,
    required this.value,
    required this.sub,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 11.5)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            'Tasa $sub',
            style: TextStyle(fontSize: 11, color: color.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
