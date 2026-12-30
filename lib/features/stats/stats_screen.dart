import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/alerts_engine.dart';
import '../../core/utils/currency_math.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/enums.dart';
import '../../providers/app_state.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/common_widgets.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  String _period = 'month'; // week | month | all
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final cur = data.displayCurrency;
    final now = DateTime.now();
    final cutoff = switch (_period) {
      'week' => now.subtract(const Duration(days: 7)),
      'month' => DateTime(now.year, now.month, 1),
      _ => DateTime(2000),
    };

    double income = 0;
    double expense = 0;
    final byCat = <String, double>{};
    final byMerchant = <String, ({String name, String? id, double total})>{};

    for (final tx in data.transactions) {
      if (tx.date.isBefore(cutoff) || tx.type == TxType.transfer) continue;
      final v = CurrencyMath.convert(
        tx.totalWithExtras,
        tx.currency,
        cur,
        data.rates,
        usdReference: data.defaultRateSource,
      );
      if (tx.type == TxType.income) {
        income += v;
      } else {
        expense += v;
        byCat[tx.categoryId] = (byCat[tx.categoryId] ?? 0) + v;
        final key = tx.merchantId ?? tx.title;
        final prev = byMerchant[key];
        byMerchant[key] = (
          name: prev?.name ?? tx.title,
          id: tx.merchantId,
          total: (prev?.total ?? 0) + v,
        );
      }
    }

    final balance = income - expense;
    final savingsPct = income > 0 ? ((balance / income) * 100).round().clamp(0, 100) : 0;
    final sortedCats = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final sortedMerchants = byMerchant.values.toList()..sort((a, b) => b.total.compareTo(a.total));
    final alerts = AlertsEngine.evaluate(data);

    // 7-day bars
    final weekDays = List.generate(7, (i) {
      final d = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
      double sum = 0;
      for (final tx in data.transactions) {
        if (tx.type != TxType.expense) continue;
        if (tx.date.year == d.year && tx.date.month == d.month && tx.date.day == d.day) {
          sum += CurrencyMath.convert(
            tx.totalWithExtras,
            tx.currency,
            cur,
            data.rates,
            usdReference: data.defaultRateSource,
          );
        }
      }
      return (day: d, total: sum);
    });
    final maxDay = weekDays.fold<double>(1, (m, e) => e.total > m ? e.total : m);

    final dark = Theme.of(context).brightness == Brightness.dark;

    // Dynamic tips based on actual usage
    final tips = <({IconData icon, String title, String text, Color color})>[];
    if (savingsPct >= 40 && income > 0) {
      tips.add((
        icon: Icons.trending_up_rounded,
        title: 'Buen ritmo de ahorro',
        text: 'Estás reservando $savingsPct% de tus ingresos en este período.',
        color: EpColors.green,
      ));
    }
    if (sortedCats.isNotEmpty) {
      final topCat = notifier.categoryById(sortedCats.first.key);
      final pct = expense > 0 ? ((sortedCats.first.value / expense) * 100).round() : 0;
      tips.add((
        icon: Icons.pie_chart_outline_rounded,
        title: 'Mayor gasto: ${topCat.name}',
        text: 'Representa el $pct% de lo que gastaste. Define un tope para tener más control.',
        color: Color(topCat.colorValue),
      ));
    }
    final vesShare = data.accounts
        .where((a) => a.currency == CurrencyCode.ves && a.balance > 0)
        .fold<double>(0, (s, a) => s + CurrencyMath.convert(a.balance, a.currency, cur, data.rates, usdReference: data.defaultRateSource));
    final totalBalance = notifier.netWorthIn(cur);
    if (totalBalance > 0 && (vesShare / totalBalance) > 0.35) {
      tips.add((
        icon: Icons.currency_exchange_rounded,
        title: 'Exposición alta en bolívares',
        text: 'Más del ${((vesShare / totalBalance) * 100).round()}% de tu saldo está en Bs. Evalúa protegerlo en USD o USDT.',
        color: EpColors.amber,
      ));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estadísticas'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () {
                final next = switch (cur) {
                  CurrencyCode.usd => CurrencyCode.ves,
                  CurrencyCode.ves => CurrencyCode.usdt,
                  CurrencyCode.usdt => CurrencyCode.eur,
                  CurrencyCode.eur => CurrencyCode.usd,
                };
                notifier.setDisplayCurrency(next);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: EpColors.card(context),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: EpColors.line(context)),
                ),
                child: Text(
                  '${cur.code} ▾',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: EpColors.text(context)),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
        children: [
          // Period segmented control
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: EpColors.card(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: EpColors.line(context)),
            ),
            child: Row(
              children: [
                _periodTab('week', '7 días'),
                _periodTab('month', 'Este mes'),
                _periodTab('all', 'Todo'),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Summary card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: EpColors.line(context)),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: dark
                    ? [const Color(0xFF281B57), EpColors.darkCard]
                    : [const Color(0xFFEBE6FF), Colors.white],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Balance del período', style: TextStyle(fontSize: 13, color: EpColors.muted(context))),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: EpColors.incomeColor(context).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'Ahorro $savingsPct%',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: EpColors.incomeColor(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  Formatters.money(balance, cur, showSign: true, hidden: data.hideBalances),
                  style: tabular(TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.1,
                    color: EpColors.text(context),
                  )),
                ),
                const SizedBox(height: 14),
                _BarRow(
                  label: 'Ingresos',
                  value: Formatters.money(income, cur, hidden: data.hideBalances),
                  ratio: (income + expense) > 0 ? income / (income + expense) : 0,
                  color: EpColors.incomeColor(context),
                ),
                const SizedBox(height: 10),
                _BarRow(
                  label: 'Gastos',
                  value: Formatters.money(expense, cur, hidden: data.hideBalances),
                  ratio: (income + expense) > 0 ? expense / (income + expense) : 0,
                  color: EpColors.accent(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Category donut chart
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: EpColors.card(context),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: EpColors.line(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gastos por categoría',
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: EpColors.text(context)),
                ),
                const SizedBox(height: 16),
                if (sortedCats.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text('Aún no hay gastos en este período.', style: TextStyle(color: EpColors.muted(context))),
                    ),
                  )
                else ...[
                  SizedBox(
                    height: 190,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            centerSpaceRadius: 56,
                            sectionsSpace: 3,
                            pieTouchData: PieTouchData(
                              touchCallback: (_, res) {
                                setState(() {
                                  _touchedIndex = res?.touchedSection?.touchedSectionIndex ?? -1;
                                });
                              },
                            ),
                            sections: List.generate(sortedCats.length, (i) {
                              final entry = sortedCats[i];
                              final cat = notifier.categoryById(entry.key);
                              final touched = i == _touchedIndex;
                              return PieChartSectionData(
                                value: entry.value,
                                color: Color(cat.colorValue),
                                radius: touched ? 32 : 25,
                                showTitle: false,
                              );
                            }),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _touchedIndex >= 0 && _touchedIndex < sortedCats.length
                                  ? notifier.categoryById(sortedCats[_touchedIndex].key).name
                                  : 'Total',
                              style: TextStyle(fontSize: 12, color: EpColors.muted(context)),
                            ),
                            Text(
                              Formatters.money(
                                _touchedIndex >= 0 && _touchedIndex < sortedCats.length
                                    ? sortedCats[_touchedIndex].value
                                    : expense,
                                cur,
                                hidden: data.hideBalances,
                              ),
                              style: tabular(TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: EpColors.text(context),
                              )),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...sortedCats.map((entry) {
                    final cat = notifier.categoryById(entry.key);
                    final pct = expense > 0 ? ((entry.value / expense) * 100).round() : 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          CategoryIconBox(iconKey: cat.iconKey, color: Color(cat.colorValue), size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(cat.name, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: EpColors.text(context))),
                                    ),
                                    Text(
                                      Formatters.money(entry.value, cur, hidden: data.hideBalances),
                                      style: tabular(TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: EpColors.text(context))),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: expense > 0 ? entry.value / expense : 0,
                                    minHeight: 5,
                                    backgroundColor: EpColors.card2(context),
                                    valueColor: AlwaysStoppedAnimation(Color(cat.colorValue)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 34,
                            child: Text(
                              '$pct%',
                              textAlign: TextAlign.right,
                              style: tabular(TextStyle(fontSize: 12, color: EpColors.muted(context))),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),

          // Alertas y límites
          if (alerts.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: EpColors.card(context),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: EpColors.line(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Alertas y límites', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: EpColors.text(context))),
                  const SizedBox(height: 12),
                  ...alerts.map((a) {
                    final color = a.severity == AlertSeverity.critical
                        ? EpColors.dangerColor(context)
                        : a.severity == AlertSeverity.warning
                            ? EpColors.warnColor(context)
                            : EpColors.accent(context);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, size: 18, color: color),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: EpColors.text(context))),
                                Text(a.detail, style: TextStyle(fontSize: 12, color: EpColors.muted(context))),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],

          // Consejos para ti
          if (tips.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: EpColors.card(context),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: EpColors.line(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Consejos para ti', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: EpColors.text(context))),
                  const SizedBox(height: 12),
                  ...tips.map((t) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: t.color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(t.icon, color: t.color, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: EpColors.text(context))),
                                  const SizedBox(height: 2),
                                  Text(t.text, style: TextStyle(fontSize: 12.5, color: EpColors.muted(context))),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ],

          // 7-day bars
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: EpColors.card(context),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: EpColors.line(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Últimos 7 días', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: EpColors.text(context))),
                const SizedBox(height: 14),
                SizedBox(
                  height: 110,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: weekDays.map((w) {
                      final h = (w.total / maxDay).clamp(0.06, 1.0);
                      const letters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: h,
                                  child: Container(
                                    width: 22,
                                    decoration: BoxDecoration(
                                      color: w.total > 0
                                          ? EpColors.accent(context)
                                          : EpColors.card2(context),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              letters[w.day.weekday - 1],
                              style: TextStyle(fontSize: 11.5, color: EpColors.muted(context), fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          // Top merchants
          if (sortedMerchants.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: EpColors.card(context),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: EpColors.line(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Comercios frecuentes', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: EpColors.text(context))),
                  const SizedBox(height: 12),
                  ...sortedMerchants.take(5).map((m) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            BrandLogo(brandId: m.id, fallbackName: m.name, size: 36, radius: 10),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(m.name, style: TextStyle(fontWeight: FontWeight.w700, color: EpColors.text(context))),
                            ),
                            Text(
                              Formatters.money(m.total, cur, hidden: data.hideBalances),
                              style: tabular(TextStyle(fontWeight: FontWeight.w800, color: EpColors.text(context))),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _periodTab(String id, String label) {
    final active = _period == id;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _period = id),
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

class _BarRow extends StatelessWidget {
  final String label;
  final String value;
  final double ratio;
  final Color color;

  const _BarRow({
    required this.label,
    required this.value,
    required this.ratio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Text(label, style: TextStyle(fontSize: 12.5, color: EpColors.muted(context))),
            const Spacer(),
            Text(value, style: tabular(TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color))),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: EpColors.card2(context),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}
