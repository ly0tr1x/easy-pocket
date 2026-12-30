import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/venezuela_presets.dart';
import '../../core/services/ads_service.dart';
import '../../core/utils/currency_math.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/enums.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/transaction_sheet.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenSettings;

  const HomeScreen({
    super.key,
    required this.onNavigateTab,
    required this.onOpenSettings,
  });

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _refreshingRates = false;

  Future<void> _refreshRates() async {
    setState(() => _refreshingRates = true);
    try {
      final msg = await ref.read(appStateProvider.notifier).refreshRates();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sin conexión. Usando última tasa guardada en caché.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _refreshingRates = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final netWorth = notifier.netWorthIn(data.displayCurrency);

    // Current month cashflow (in displayCurrency).
    final window = CurrencyMath.periodWindow(BudgetPeriod.monthly, DateTime.now());
    var monthIncome = 0.0;
    var monthExpense = 0.0;
    for (final tx in data.transactions) {
      if (tx.date.isBefore(window.start) || tx.date.isAfter(window.end)) continue;
      final val = CurrencyMath.convert(
        tx.totalWithExtras,
        tx.currency,
        data.displayCurrency,
        data.rates,
        usdReference: tx.rateSource,
      );
      if (tx.type == TxType.income) monthIncome += val;
      if (tx.type == TxType.expense) monthExpense += val;
    }

    final vesTotal = notifier.totalVesBalance();
    final oldRate = data.rateHistory.isNotEmpty
        ? data.rateHistory.first.bcvUsd
        : data.rates.bcvUsd;
    final vesLoss = CurrencyMath.vesLossUsd(
      vesBalance: vesTotal,
      oldRate: oldRate,
      newRate: data.rates.bcvUsd,
    );
    final pendingCashea = notifier.totalPendingCasheaUsd();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: cs.primary,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text('Easy Pocket'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ocultar montos',
            icon: Icon(
              data.hideBalances
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded,
            ),
            onPressed: notifier.toggleHideBalances,
          ),
          IconButton(
            tooltip: 'Actualizar tasas',
            icon: _refreshingRates
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded),
            onPressed: _refreshingRates ? null : _refreshRates,
          ),
          IconButton(
            tooltip: 'Ajustes',
            icon: const Icon(Icons.settings_outlined),
            onPressed: widget.onOpenSettings,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshRates,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
          children: [
            // --- Net Worth Hero Card ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    cs.primary,
                    Color.lerp(cs.primary, Colors.black, 0.25)!,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Patrimonio total',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: CurrencyCode.values.map((c) {
                            final active = c == data.displayCurrency;
                            return InkWell(
                              onTap: () => notifier.setDisplayCurrency(c),
                              borderRadius: BorderRadius.circular(999),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                child: Text(
                                  c.code,
                                  style: TextStyle(
                                    color: active ? Colors.white : Colors.white70,
                                    fontWeight: active
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TabularAmountText(
                    amount: netWorth,
                    currency: data.displayCurrency,
                    hidden: data.hideBalances,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniFlowTile(
                          label: 'Ingresos mes',
                          amount: monthIncome,
                          currency: data.displayCurrency,
                          hidden: data.hideBalances,
                          icon: Icons.south_west_rounded,
                          color: const Color(0xFF86EFAC),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MiniFlowTile(
                          label: 'Gastos mes',
                          amount: monthExpense,
                          currency: data.displayCurrency,
                          hidden: data.hideBalances,
                          icon: Icons.north_east_rounded,
                          color: const Color(0xFFFCA5A5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // --- Compact Venezuela Exchange Rate Strip ---
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  RatePill(
                    label: 'BCV USD',
                    value: Formatters.rate(data.rates.bcvUsd),
                  ),
                  const SizedBox(width: 8),
                  RatePill(
                    label: 'BCV EUR',
                    value: Formatters.rate(data.rates.bcvEur),
                    accent: const Color(0xFF2563EB),
                  ),
                  const SizedBox(width: 8),
                  RatePill(
                    label: 'USDT P2P',
                    value: Formatters.rate(data.rates.usdtP2p),
                    accent: const Color(0xFFD97706),
                  ),
                  const SizedBox(width: 8),
                  RatePill(
                    label: 'Brecha',
                    value: Formatters.percent(data.rates.gapPercent),
                    accent: data.rates.gapPercent > 10
                        ? const Color(0xFFDC2626)
                        : const Color(0xFF0F766E),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // --- Quick Action Tiles ---
            Row(
              children: [
                Expanded(
                  child: _QuickCard(
                    icon: Icons.currency_exchange_rounded,
                    label: 'Devaluación Bs.',
                    value: vesTotal > 0
                        ? '-${Formatters.money(vesLoss, CurrencyCode.usd, hidden: data.hideBalances)}'
                        : 'Sin Bs.',
                    subtitle: 'vs. hace ${data.rateHistory.length} días',
                    color: const Color(0xFFDC2626),
                    onTap: () => widget.onNavigateTab(3),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickCard(
                    icon: Icons.calendar_month_rounded,
                    label: 'Cashea pendiente',
                    value: Formatters.money(
                      pendingCashea,
                      CurrencyCode.usd,
                      hidden: data.hideBalances,
                    ),
                    subtitle:
                        '${data.casheaPlans.where((p) => !p.isCompleted).length} plan(es) activo(s)',
                    color: const Color(0xFFD97706),
                    onTap: () => widget.onNavigateTab(2),
                  ),
                ),
              ],
            ),

            AdBannerSlot(
              enabled: data.showAdBanner,
              onSupportTap: widget.onOpenSettings,
            ),

            const SizedBox(height: 18),
            SectionHeader(
              title: 'Movimientos recientes',
              actionLabel: 'Registrar',
              onAction: () => showTransactionSheet(context),
            ),
            const SizedBox(height: 8),

            if (data.transactions.isEmpty)
              EmptyStateCard(
                icon: Icons.bolt_rounded,
                title: 'Tu bolsillo está listo',
                subtitle:
                    'Registra tu primer gasto, ingreso o cambio P2P en 2 toques. Todo se guarda cifrado en tu dispositivo.',
                actionLabel: 'Agregar movimiento',
                onAction: () => showTransactionSheet(context),
              )
            else
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: data.transactions.take(15).length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, idx) {
                    final tx = data.transactions[idx];
                    final cat = notifier.categoryById(tx.categoryId);
                    final acc = notifier.accountById(tx.accountId);
                    final isExpense = tx.type == TxType.expense;
                    final isTransfer = tx.type == TxType.transfer;
                    return Dismissible(
                      key: ValueKey(tx.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        color: cs.error,
                        child: const Icon(Icons.delete_outline_rounded,
                            color: Colors.white),
                      ),
                      onDismissed: (_) => notifier.deleteTransaction(tx.id),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              Color(cat.colorValue).withValues(alpha: 0.14),
                          child: Icon(
                            VenezuelaPresets.iconFromKey(cat.iconKey),
                            color: Color(cat.colorValue),
                            size: 20,
                          ),
                        ),
                        title: Text(
                          tx.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${acc?.name ?? 'Cuenta'} · ${Formatters.shortDate(tx.date)} · ${tx.rateSource.shortLabel}',
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            TabularAmountText(
                              amount: isExpense
                                  ? -tx.totalWithExtras
                                  : tx.amount,
                              currency: tx.currency,
                              hidden: data.hideBalances,
                              showSign: !isTransfer,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: isTransfer
                                    ? cs.onSurface
                                    : isExpense
                                        ? cs.error
                                        : const Color(0xFF15803D),
                              ),
                            ),
                            if (tx.feeAmount > 0 || tx.igtfAmount > 0)
                              Text(
                                'inc. fee/IGTF',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: cs.onSurface.withValues(alpha: 0.5),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniFlowTile extends StatelessWidget {
  final String label;
  final double amount;
  final CurrencyCode currency;
  final bool hidden;
  final IconData icon;
  final Color color;

  const _MiniFlowTile({
    required this.label,
    required this.amount,
    required this.currency,
    required this.hidden,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
                TabularAmountText(
                  amount: amount,
                  currency: currency,
                  hidden: hidden,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _QuickCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface.withValues(alpha: 0.7),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: cs.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
