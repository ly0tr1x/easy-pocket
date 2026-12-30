import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/alerts_engine.dart';
import '../../core/utils/currency_math.dart';
import '../../core/utils/formatters.dart';
import '../../data/database/seed_data.dart';
import '../../data/models/enums.dart';
import '../../data/models/transaction.dart';
import '../../providers/app_state.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/transaction_sheet.dart';
import '../../widgets/voice_sheet.dart';
import '../stats/stats_screen.dart';
import '../tools/rate_calculator_screen.dart';
import '../tools/shopping_list_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final void Function(int tabIndex) onNavigateTab;
  final void Function(SpendingAlert alert) onShowAlertBanner;

  const HomeScreen({
    super.key,
    required this.onNavigateTab,
    required this.onShowAlertBanner,
  });

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _filter = 'all'; // all | expense | income | transfer

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dt = DateTime(d.year, d.month, d.day);
    final diff = today.difference(dt).inDays;
    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';
    return Formatters.shortDate(d);
  }

  void _cycleCurrency() {
    final data = ref.read(appStateProvider);
    final next = switch (data.displayCurrency) {
      CurrencyCode.usd => CurrencyCode.ves,
      CurrencyCode.ves => CurrencyCode.usdt,
      CurrencyCode.usdt => CurrencyCode.eur,
      CurrencyCode.eur => CurrencyCode.usd,
    };
    ref.read(appStateProvider.notifier).setDisplayCurrency(next);
  }

  Future<void> _refreshRates() async {
    try {
      final msg = await ref.read(appStateProvider.notifier).refreshRates();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo actualizar la tasa ahora.')),
      );
    }
  }

  void _showRatesSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final rates = ref.watch(appStateProvider).rates;
          final usdEur = rates.bcvEur > 0 ? rates.bcvUsd / rates.bcvEur : 0.0;
          Widget row(String label, String value, Color accent) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: EpColors.card2(ctx),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: EpColors.line(ctx)),
                ),
                child: Row(
                  children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: EpColors.text(ctx))),
                    ),
                    Text(value, style: tabular(TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: EpColors.text(ctx)))),
                  ],
                ),
              );

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: EpColors.muted(ctx).withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Tasas del día', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: EpColors.text(ctx))),
                const SizedBox(height: 4),
                Text('Brecha P2P vs BCV: ${Formatters.percent(rates.gapPercent)}', style: TextStyle(fontSize: 12.5, color: EpColors.muted(ctx))),
                const SizedBox(height: 14),
                row('BCV Dólar', Formatters.rate(rates.bcvUsd), EpColors.green),
                row('BCV Euro', Formatters.rate(rates.bcvEur), EpColors.blue),
                row('USDT P2P', Formatters.rate(rates.usdtP2p), EpColors.amber),
                row('Cruce USD / EUR', '${usdEur.toStringAsFixed(3)} · 1 EUR = ${rates.eurToUsdRatio.toStringAsFixed(3)} USD', EpColors.violet),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _refreshRates();
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Actualizar'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const RateCalculatorScreen()),
                          );
                        },
                        icon: const Icon(Icons.calculate_rounded, size: 18),
                        label: const Text('Calculadora'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showAlertsSheet(BuildContext context, List<SpendingAlert> alerts) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: EpColors.muted(ctx).withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Alertas de gasto',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: EpColors.text(ctx)),
            ),
            const SizedBox(height: 4),
            Text(
              'Basadas en tus presupuestos y tu ingreso promedio.',
              style: TextStyle(fontSize: 13, color: EpColors.muted(ctx)),
            ),
            const SizedBox(height: 14),
            ...alerts.map((a) {
              final color = switch (a.severity) {
                AlertSeverity.critical => EpColors.dangerColor(ctx),
                AlertSeverity.warning => EpColors.warnColor(ctx),
                AlertSeverity.info => EpColors.accent(ctx),
              };
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      a.severity == AlertSeverity.critical
                          ? Icons.warning_amber_rounded
                          : Icons.notifications_active_outlined,
                      color: color,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: EpColors.text(ctx),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            a.detail,
                            style: TextStyle(fontSize: 12.5, color: EpColors.muted(ctx)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const StatsScreen()),
                  );
                },
                child: const Text('Ver estadísticas y consejos'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final net = notifier.netWorthIn(data.displayCurrency);
    final alerts = AlertsEngine.evaluate(data);

    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    double monthIncome = 0;
    double monthExpense = 0;
    for (final tx in data.transactions) {
      if (tx.date.isBefore(monthStart) || tx.type == TxType.transfer) continue;
      final val = CurrencyMath.convert(
        tx.totalWithExtras,
        tx.currency,
        data.displayCurrency,
        data.rates,
        usdReference: data.defaultRateSource,
      );
      if (tx.type == TxType.income) monthIncome += val;
      if (tx.type == TxType.expense) monthExpense += val;
    }

    // Available budget
    double totalBudget = 0;
    double spentBudget = 0;
    for (final b in data.budgets) {
      totalBudget += CurrencyMath.convert(
        b.limitAmount,
        b.currency,
        data.displayCurrency,
        data.rates,
        usdReference: data.defaultRateSource,
      );
      for (final tx in data.transactions) {
        if (tx.type != TxType.expense || tx.categoryId != b.categoryId || tx.date.isBefore(monthStart)) continue;
        spentBudget += CurrencyMath.convert(
          tx.totalWithExtras,
          tx.currency,
          data.displayCurrency,
          data.rates,
          usdReference: data.defaultRateSource,
        );
      }
    }
    final budgetLeft = (totalBudget - spentBudget).clamp(0.0, double.infinity);
    final budgetRatio = totalBudget > 0 ? (spentBudget / totalBudget).clamp(0.0, 1.0) : 0.0;

    // Upcoming BNPL installments
    final nextCuotas = <({String platform, String merchant, String label, String due, double amountUsd})>[];
    for (final p in data.casheaPlans) {
      final nd = p.nextDue;
      if (nd != null) {
        nextCuotas.add((
          platform: p.platform,
          merchant: p.merchant,
          label: nd.label,
          due: Formatters.shortDate(nd.dueDate),
          amountUsd: nd.amountUsd,
        ));
      }
    }

    // Filtered transactions grouped by date
    final filtered = data.transactions.where((tx) {
      if (_filter == 'expense') return tx.type == TxType.expense;
      if (_filter == 'income') return tx.type == TxType.income;
      if (_filter == 'transfer') return tx.type == TxType.transfer;
      return true;
    }).toList();

    final grouped = <String, List<MoneyTransaction>>{};
    for (final tx in filtered) {
      final label = _dayLabel(tx.date);
      grouped.putIfAbsent(label, () => []).add(tx);
    }

    final dark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hola', style: TextStyle(fontSize: 13, color: EpColors.muted(context))),
                    Text(
                      'Tu dinero hoy',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: EpColors.text(context),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Estadísticas y consejos',
                style: IconButton.styleFrom(
                  backgroundColor: EpColors.card(context),
                  side: BorderSide(color: EpColors.line(context)),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const StatsScreen()),
                  );
                },
                icon: Icon(Icons.bar_chart_rounded, color: EpColors.accent(context), size: 20),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showRatesSheet(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: EpColors.card(context),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: EpColors.line(context)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: EpColors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'BCV ${data.rates.bcvUsd.toStringAsFixed(2).replaceAll('.', ',')}',
                        style: tabular(TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: EpColors.text(context),
                        )),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Hero balance card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: EpColors.line(context)),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: dark
                    ? [const Color(0xFF281B57), EpColors.darkCard, EpColors.darkCard]
                    : [const Color(0xFFEBE6FF), Colors.white, Colors.white],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Balance total',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: EpColors.muted(context),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: notifier.toggleHideBalances,
                      child: Icon(
                        data.hideBalances
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 16,
                        color: EpColors.muted(context),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _cycleCurrency,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(
                          color: dark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.black.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${data.displayCurrency.code} ▾',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: EpColors.text(context),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  Formatters.money(net, data.displayCurrency, hidden: data.hideBalances),
                  style: tabular(TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.4,
                    color: EpColors.text(context),
                  )),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _QuickAction(
                      icon: Icons.add_rounded,
                      label: 'Anotar',
                      primary: true,
                      onTap: () => showTransactionSheet(
                        context,
                        onAlert: widget.onShowAlertBanner,
                      ),
                    ),
                    _QuickAction(
                      icon: Icons.mic_rounded,
                      label: 'Voz',
                      tint: EpColors.accent(context),
                      onTap: () => showVoiceSheet(
                        context,
                        onAlert: widget.onShowAlertBanner,
                      ),
                    ),
                    _QuickAction(
                      icon: Icons.swap_horiz_rounded,
                      label: 'P2P',
                      onTap: () => showTransactionSheet(
                        context,
                        initialType: TxType.transfer,
                      ),
                    ),
                    _QuickAction(
                      icon: Icons.shopping_cart_outlined,
                      label: 'Mercado',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ShoppingListScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Month income / expense KPIs
          Row(
            children: [
              Expanded(
                child: _KpiTile(
                  label: 'Ingresos del mes',
                  value: Formatters.money(
                    monthIncome,
                    data.displayCurrency,
                    hidden: data.hideBalances,
                    showSign: true,
                  ),
                  valueColor: EpColors.incomeColor(context),
                  active: _filter == 'income',
                  onTap: () => setState(() => _filter = _filter == 'income' ? 'all' : 'income'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiTile(
                  label: 'Gastos del mes',
                  value: '-${Formatters.money(monthExpense, data.displayCurrency, hidden: data.hideBalances)}',
                  valueColor: EpColors.text(context),
                  active: _filter == 'expense',
                  onTap: () => setState(() => _filter = _filter == 'expense' ? 'all' : 'expense'),
                ),
              ),
            ],
          ),

          // Smart spending alert strip (only visible when alerts exist)
          if (alerts.isNotEmpty) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => _showAlertsSheet(context, alerts),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: EpColors.dangerColor(context).withValues(alpha: dark ? 0.14 : 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: EpColors.dangerColor(context).withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: EpColors.dangerColor(context).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.warning_amber_rounded,
                        color: EpColors.dangerColor(context),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alerts.length == 1
                                ? '1 alerta activa'
                                : '${alerts.length} alertas activas',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: EpColors.text(context),
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            alerts.first.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: EpColors.muted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: EpColors.dangerColor(context)),
                  ],
                ),
              ),
            ),
          ],

          // Available budget card
          if (totalBudget > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: EpColors.card(context),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: EpColors.line(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Disponible para gastar',
                        style: TextStyle(fontSize: 13, color: EpColors.muted(context)),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => widget.onNavigateTab(2),
                        child: Text(
                          'Presupuestos ›',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: EpColors.accent(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    Formatters.money(budgetLeft, data.displayCurrency, hidden: data.hideBalances),
                    style: tabular(TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: EpColors.text(context),
                    )),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: budgetRatio,
                      minHeight: 7,
                      backgroundColor: EpColors.card2(context),
                      valueColor: AlwaysStoppedAnimation(
                        budgetRatio >= 0.9 ? EpColors.dangerColor(context) : EpColors.accent(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Upcoming BNPL installments (Cashea / Krece / Ubii)
          if (nextCuotas.isNotEmpty) ...[
            const SizedBox(height: 18),
            SectionHeader(
              title: 'Próximas cuotas',
              actionLabel: 'Ver todas',
              onAction: () => widget.onNavigateTab(2),
            ),
            const SizedBox(height: 8),
            ...nextCuotas.take(2).map(
                  (c) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: EpColors.card(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: EpColors.line(context)),
                    ),
                    child: Row(
                      children: [
                        BrandLogo(brandId: c.platform, size: 42, radius: 12),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${c.platform[0].toUpperCase()}${c.platform.substring(1)} · ${c.merchant}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  color: EpColors.text(context),
                                ),
                              ),
                              Text(
                                '${c.label} · vence ${c.due}',
                                style: TextStyle(fontSize: 12, color: EpColors.muted(context)),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          Formatters.money(c.amountUsd, CurrencyCode.usd, hidden: data.hideBalances),
                          style: tabular(TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: EpColors.text(context),
                          )),
                        ),
                      ],
                    ),
                  ),
                ),
          ],

          // Organized Movements section with filter pills + grouped by date
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Movimientos',
            actionLabel: filtered.isEmpty ? null : '${filtered.length}',
            onAction: filtered.isEmpty ? null : () {},
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip('all', 'Todo'),
                _filterChip('expense', 'Gastos'),
                _filterChip('income', 'Ingresos'),
                _filterChip('transfer', 'P2P'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            EmptyStateCard(
              icon: Icons.receipt_long_rounded,
              title: 'Sin movimientos aquí',
              subtitle: 'Toca + para registrar un gasto, ingreso o cambio P2P.',
              actionLabel: 'Anotar ahora',
              onAction: () => showTransactionSheet(context, onAlert: widget.onShowAlertBanner),
            )
          else
            ...grouped.entries.map((entry) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 8, left: 4),
                    child: Text(
                      entry.key,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: EpColors.muted(context),
                      ),
                    ),
                  ),
                  ...entry.value.map((tx) => _TxTile(tx: tx, data: data)),
                ],
              );
            }),
        ],
      ),
    );
  }

  Widget _filterChip(String id, String label) {
    final active = _filter == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _filter = id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          decoration: BoxDecoration(
            color: active ? EpColors.accent(context) : EpColors.card(context),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: active ? EpColors.accent(context) : EpColors.line(context),
            ),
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

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool primary;
  final Color? tint;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    this.primary = false,
    this.tint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: primary
                  ? EpColors.accent(context)
                  : tint != null
                      ? tint!.withValues(alpha: 0.16)
                      : EpColors.card2(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: primary
                    ? Colors.transparent
                    : (tint ?? EpColors.line(context)).withValues(alpha: tint != null ? 0.4 : 1),
              ),
            ),
            child: Icon(
              icon,
              size: 23,
              color: primary ? Colors.white : (tint ?? EpColors.text(context)),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: EpColors.text(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool active;
  final VoidCallback onTap;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: EpColors.card(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? EpColors.accent(context) : EpColors.line(context),
            width: active ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: EpColors.muted(context))),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tabular(TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: valueColor,
              )),
            ),
          ],
        ),
      ),
    );
  }
}

class _TxTile extends ConsumerWidget {
  final MoneyTransaction tx;
  final AppData data;

  const _TxTile({required this.tx, required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(appStateProvider.notifier);
    final acc = notifier.accountById(tx.accountId);
    final cat = notifier.categoryById(tx.categoryId);
    final isIn = tx.type == TxType.income;
    final prefix = isIn ? '+' : tx.type == TxType.expense ? '-' : '';

    return Dismissible(
      key: ValueKey(tx.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 8),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: EpColors.dangerColor(context).withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(Icons.delete_outline_rounded, color: EpColors.dangerColor(context)),
      ),
      onDismissed: (_) => notifier.deleteTransaction(tx.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: EpColors.card(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: EpColors.line(context)),
        ),
        child: Row(
          children: [
            tx.merchantId != null
                ? BrandLogo(brandId: tx.merchantId, size: 42, radius: 12)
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
                    tx.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      color: EpColors.text(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${cat.name} · ${acc?.name ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: EpColors.muted(context)),
                  ),
                ],
              ),
            ),
            Text(
              '$prefix${Formatters.money(tx.totalWithExtras, tx.currency, hidden: data.hideBalances)}',
              style: tabular(TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14.5,
                color: isIn ? EpColors.incomeColor(context) : EpColors.text(context),
              )),
            ),
          ],
        ),
      ),
    );
  }
}
