import '../../data/database/seed_data.dart';
import '../../data/models/enums.dart';
import '../../data/models/transaction.dart';
import 'currency_math.dart';

enum AlertSeverity { critical, warning, info }

class SpendingAlert {
  final String id;
  final AlertSeverity severity;
  final String title;
  final String detail;
  final String categoryId;
  final double ratio;
  final String actionRoute; // 'stats' | 'plan' | 'budgets'

  const SpendingAlert({
    required this.id,
    required this.severity,
    required this.title,
    required this.detail,
    this.categoryId = '',
    this.ratio = 0,
    this.actionRoute = 'stats',
  });
}

class IncomeBaselines {
  final double avgMonthlyUsd;
  final double avgWeeklyUsd;
  final double spentThisWeekUsd;
  final double spentThisMonthUsd;
  final double incomeThisMonthUsd;

  const IncomeBaselines({
    required this.avgMonthlyUsd,
    required this.avgWeeklyUsd,
    required this.spentThisWeekUsd,
    required this.spentThisMonthUsd,
    required this.incomeThisMonthUsd,
  });
}

/// Smart spending alert engine matching the approved Easy Pocket prototype.
/// Detects:
/// 1) Out-of-budget spending (category without a budget cap)
/// 2) Budget thresholds (user threshold 70/80/90% and >=100%)
/// 3) Weekly & monthly pace exceeding average income
/// 4) Single high-value consumption (>=35% / >=75% of weekly average)
class AlertsEngine {
  static double toUsd(MoneyTransaction tx, AppData data) {
    return CurrencyMath.convert(
      tx.totalWithExtras,
      tx.currency,
      CurrencyCode.usd,
      data.rates,
      usdReference: data.defaultRateSource,
    );
  }

  static IncomeBaselines computeBaselines(AppData data, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final weekStart = ref.subtract(const Duration(days: 7));
    final monthStart = DateTime(ref.year, ref.month, 1);

    final monthlyIncomes = <String, double>{};
    double spentWeek = 0;
    double spentMonth = 0;
    double incomeMonth = 0;

    for (final tx in data.transactions) {
      if (tx.type == TxType.transfer) continue;
      final usd = toUsd(tx, data);
      if (tx.type == TxType.income) {
        final key = '${tx.date.year}-${tx.date.month}';
        monthlyIncomes[key] = (monthlyIncomes[key] ?? 0) + usd;
        if (!tx.date.isBefore(monthStart)) incomeMonth += usd;
      } else if (tx.type == TxType.expense) {
        if (!tx.date.isBefore(weekStart)) spentWeek += usd;
        if (!tx.date.isBefore(monthStart)) spentMonth += usd;
      }
    }

    final avgMonthly = monthlyIncomes.isEmpty
        ? 0.0
        : monthlyIncomes.values.reduce((a, b) => a + b) / monthlyIncomes.length;
    final avgWeekly = avgMonthly > 0 ? avgMonthly / 4.33 : 0.0;

    return IncomeBaselines(
      avgMonthlyUsd: avgMonthly,
      avgWeeklyUsd: avgWeekly,
      spentThisWeekUsd: spentWeek,
      spentThisMonthUsd: spentMonth,
      incomeThisMonthUsd: incomeMonth,
    );
  }

  static List<SpendingAlert> evaluate(
    AppData data, {
    DateTime? now,
    MoneyTransaction? justAdded,
  }) {
    final alerts = <SpendingAlert>[];
    if (!data.alertsEnabled) return alerts;

    final ref = now ?? DateTime.now();
    final monthStart = DateTime(ref.year, ref.month, 1);
    final baselines = computeBaselines(data, now: ref);
    final threshold = data.alertThresholdPct.clamp(50, 95) / 100.0;

    // Group monthly spending by category
    final spentByCat = <String, double>{};
    for (final tx in data.transactions) {
      if (tx.type != TxType.expense || tx.date.isBefore(monthStart)) continue;
      spentByCat[tx.categoryId] = (spentByCat[tx.categoryId] ?? 0) + toUsd(tx, data);
    }

    final budgetedCats = {for (final b in data.budgets) b.categoryId};

    // 1. Budget threshold / exceeded checks
    if (data.alertOnBudget) {
      for (final b in data.budgets) {
        final limitUsd = CurrencyMath.convert(
          b.limitAmount,
          b.currency,
          CurrencyCode.usd,
          data.rates,
          usdReference: data.defaultRateSource,
        );
        if (limitUsd <= 0) continue;
        final used = spentByCat[b.categoryId] ?? 0;
        final ratio = used / limitUsd;
        if (ratio >= 1.0) {
          alerts.add(SpendingAlert(
            id: 'bud_over_${b.id}',
            severity: AlertSeverity.critical,
            title: 'Límite superado en ${b.name}',
            detail:
                'Llevas \$${used.toStringAsFixed(2)} de \$${limitUsd.toStringAsFixed(2)} (${(ratio * 100).round()}%).',
            categoryId: b.categoryId ?? '',
            ratio: ratio,
            actionRoute: 'plan',
          ));
        } else if (ratio >= threshold) {
          alerts.add(SpendingAlert(
            id: 'bud_warn_${b.id}',
            severity: AlertSeverity.warning,
            title: 'Cerca del límite en ${b.name}',
            detail:
                'Usaste ${(ratio * 100).round()}% de tu presupuesto (\$${used.toStringAsFixed(2)} / \$${limitUsd.toStringAsFixed(2)}).',
            categoryId: b.categoryId ?? '',
            ratio: ratio,
            actionRoute: 'plan',
          ));
        }
      }
    }

    // 2. Out-of-budget spending (category without a cap)
    if (data.alertOutOfBudget) {
      for (final entry in spentByCat.entries) {
        if (budgetedCats.contains(entry.key) || entry.value < 10) continue;
        final catName = data.categories
            .firstWhere(
              (c) => c.id == entry.key,
              orElse: () => data.categories.first,
            )
            .name;
        alerts.add(SpendingAlert(
          id: 'oob_${entry.key}',
          severity: AlertSeverity.info,
          title: 'Gasto sin presupuesto en $catName',
          detail:
              'Van \$${entry.value.toStringAsFixed(2)} este mes sin un límite asignado.',
          categoryId: entry.key,
          actionRoute: 'plan',
        ));
      }
    }

    // 3. Excess pace vs average income (weekly & monthly)
    if (data.alertOnPace && baselines.avgMonthlyUsd > 0) {
      final weekRatio = baselines.avgWeeklyUsd > 0
          ? baselines.spentThisWeekUsd / baselines.avgWeeklyUsd
          : 0.0;
      if (weekRatio >= 0.90) {
        alerts.add(SpendingAlert(
          id: 'pace_week',
          severity: weekRatio >= 1.0 ? AlertSeverity.critical : AlertSeverity.warning,
          title: weekRatio >= 1.0
              ? 'Gasto semanal supera tu ingreso'
              : 'Gasto semanal cerca de tu ingreso',
          detail:
              'Gasto semanal al ${(weekRatio * 100).round()}% de tu ingreso promedio semanal (\$${baselines.avgWeeklyUsd.toStringAsFixed(2)}).',
          ratio: weekRatio,
          actionRoute: 'stats',
        ));
      }

      final monthRatio = baselines.spentThisMonthUsd / baselines.avgMonthlyUsd;
      if (monthRatio >= 0.85) {
        alerts.add(SpendingAlert(
          id: 'pace_month',
          severity:
              monthRatio >= 1.0 ? AlertSeverity.critical : AlertSeverity.warning,
          title: monthRatio >= 1.0
              ? 'Gasto mensual por encima del ingreso'
              : 'Ritmo mensual elevado',
          detail:
              'Llevas ${(monthRatio * 100).round()}% de tu ingreso promedio mensual (\$${baselines.avgMonthlyUsd.toStringAsFixed(2)}).',
          ratio: monthRatio,
          actionRoute: 'stats',
        ));
      }
    }

    // 4. Single high consumption check
    if (justAdded != null &&
        justAdded.type == TxType.expense &&
        baselines.avgWeeklyUsd > 0) {
      final txUsd = toUsd(justAdded, data);
      final ratio = txUsd / baselines.avgWeeklyUsd;
      if (ratio >= 0.35) {
        alerts.add(SpendingAlert(
          id: 'high_tx_${justAdded.id}',
          severity: ratio >= 0.75 ? AlertSeverity.critical : AlertSeverity.warning,
          title: ratio >= 0.75
              ? 'Consumo muy alto registrado'
              : 'Consumo elevado registrado',
          detail:
              '${justAdded.title} representa ${(ratio * 100).round()}% de tu ingreso semanal promedio.',
          categoryId: justAdded.categoryId,
          ratio: ratio,
          actionRoute: 'stats',
        ));
      }
    }

    // Sort critical first, then warning, then info
    alerts.sort((a, b) => a.severity.index.compareTo(b.severity.index));
    return alerts;
  }
}
