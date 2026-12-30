import '../../data/models/enums.dart';
import '../../data/models/exchange_rate.dart';

class CurrencyMath {
  /// Returns VES per 1 unit of reference USD/EUR rate source.
  static double vesPerUnit(RateSnapshot rates, RateSource source) {
    switch (source) {
      case RateSource.bcvUsd:
        return rates.bcvUsd;
      case RateSource.bcvEur:
        return rates.bcvEur;
      case RateSource.usdtP2p:
        return rates.usdtP2p;
      case RateSource.manual:
        return rates.manualRate > 0 ? rates.manualRate : rates.bcvUsd;
    }
  }

  /// Convert [amount] from [from] currency into Bolívares (VES).
  static double toVes(
    double amount,
    CurrencyCode from,
    RateSnapshot rates, {
    RateSource usdReference = RateSource.bcvUsd,
  }) {
    final ref = vesPerUnit(rates, usdReference);
    switch (from) {
      case CurrencyCode.ves:
        return amount;
      case CurrencyCode.usd:
        return amount * ref;
      case CurrencyCode.usdt:
        return amount * (rates.usdtP2p > 0 ? rates.usdtP2p : ref);
      case CurrencyCode.eur:
        return amount * (rates.bcvEur > 0 ? rates.bcvEur : ref * 1.07);
    }
  }

  /// Convert [amount] between any two supported currencies.
  static double convert(
    double amount,
    CurrencyCode from,
    CurrencyCode to,
    RateSnapshot rates, {
    RateSource usdReference = RateSource.bcvUsd,
  }) {
    if (from == to) return amount;
    final inVes = toVes(amount, from, rates, usdReference: usdReference);
    final ref = vesPerUnit(rates, usdReference);
    switch (to) {
      case CurrencyCode.ves:
        return inVes;
      case CurrencyCode.usd:
        return ref > 0 ? inVes / ref : 0;
      case CurrencyCode.usdt:
        final usdtRate = rates.usdtP2p > 0 ? rates.usdtP2p : ref;
        return usdtRate > 0 ? inVes / usdtRate : 0;
      case CurrencyCode.eur:
        final eurRate = rates.bcvEur > 0 ? rates.bcvEur : ref * 1.07;
        return eurRate > 0 ? inVes / eurRate : 0;
    }
  }

  /// Computes purchasing-power loss in USD for a given VES balance between [oldRate] and [newRate].
  static double vesLossUsd({
    required double vesBalance,
    required double oldRate,
    required double newRate,
  }) {
    if (vesBalance <= 0 || oldRate <= 0 || newRate <= 0) return 0;
    final thenUsd = vesBalance / oldRate;
    final nowUsd = vesBalance / newRate;
    return thenUsd - nowUsd;
  }

  /// Computes percentage devaluation between [oldRate] and [newRate].
  static double devaluationPercent({
    required double oldRate,
    required double newRate,
  }) {
    if (oldRate <= 0 || newRate <= 0) return 0;
    return ((newRate - oldRate) / oldRate) * 100;
  }

  /// Venezuela IGTF tax (3%) on foreign-currency payments when enabled.
  static double igtfFor(double amount, CurrencyCode currency, bool enabled) {
    if (!enabled) return 0;
    if (currency == CurrencyCode.ves) return 0;
    return double.parse((amount * 0.03).toStringAsFixed(2));
  }

  /// Current active budget window start & end for monthly, biweekly (15 & end), or weekly.
  static ({DateTime start, DateTime end, String label}) periodWindow(
    BudgetPeriod period,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    switch (period) {
      case BudgetPeriod.weekly:
        final start = today.subtract(Duration(days: today.weekday - 1));
        final end = start.add(const Duration(days: 6, hours: 23, minutes: 59));
        return (start: start, end: end, label: 'Esta semana');
      case BudgetPeriod.biweekly:
        if (today.day <= 15) {
          return (
            start: DateTime(today.year, today.month, 1),
            end: DateTime(today.year, today.month, 15, 23, 59, 59),
            label: '1ra quincena (1–15)',
          );
        }
        final lastDay = DateTime(today.year, today.month + 1, 0).day;
        return (
          start: DateTime(today.year, today.month, 16),
          end: DateTime(today.year, today.month, lastDay, 23, 59, 59),
          label: '2da quincena (16–$lastDay)',
        );
      case BudgetPeriod.monthly:
        final lastDay = DateTime(today.year, today.month + 1, 0).day;
        return (
          start: DateTime(today.year, today.month, 1),
          end: DateTime(today.year, today.month, lastDay, 23, 59, 59),
          label: 'Este mes',
        );
    }
  }
}
