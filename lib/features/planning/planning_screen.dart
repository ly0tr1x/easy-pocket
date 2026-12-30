import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/venezuela_presets.dart';
import '../../core/utils/currency_math.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/budget.dart';
import '../../data/models/cashea_plan.dart';
import '../../data/models/enums.dart';
import '../../data/models/recurring_item.dart';
import '../../data/models/savings_goal.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

class PlanningScreen extends ConsumerStatefulWidget {
  const PlanningScreen({super.key});

  @override
  ConsumerState<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends ConsumerState<PlanningScreen> {
  static const _uuid = Uuid();
  int _tab = 0; // 0 Presupuestos, 1 Cashea, 2 Metas, 3 Recurrentes

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Planificación'),
        actions: [
          IconButton(
            tooltip: 'Agregar',
            icon: const Icon(Icons.add_rounded),
            onPressed: () {
              switch (_tab) {
                case 0:
                  _showAddBudget(context);
                case 1:
                  _showAddCashea(context);
                case 2:
                  _showAddGoal(context);
                case 3:
                  _showAddRecurring(context);
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Presupuestos')),
                  ButtonSegment(value: 1, label: Text('Cashea')),
                  ButtonSegment(value: 2, label: Text('Metas')),
                  ButtonSegment(value: 3, label: Text('Recurrentes')),
                ],
                selected: {_tab},
                onSelectionChanged: (s) => setState(() => _tab = s.first),
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                _buildBudgets(),
                _buildCashea(),
                _buildGoals(),
                _buildRecurring(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgets() {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();

    if (data.budgets.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          EmptyStateCard(
            icon: Icons.pie_chart_outline_rounded,
            title: 'Sin presupuestos aún',
            subtitle:
                'Crea límites mensuales, quincenales (15 y último) o semanales en la moneda que prefieras.',
            actionLabel: 'Crear presupuesto',
            onAction: () => _showAddBudget(context),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: data.budgets.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final b = data.budgets[idx];
        final window = CurrencyMath.periodWindow(b.period, now);
        final spent = data.transactions
            .where((tx) =>
                tx.type == TxType.expense &&
                !tx.date.isBefore(window.start) &&
                !tx.date.isAfter(window.end) &&
                (b.categoryId == null || tx.categoryId == b.categoryId))
            .fold<double>(
              0,
              (acc, tx) =>
                  acc +
                  CurrencyMath.convert(
                    tx.totalWithExtras,
                    tx.currency,
                    b.currency,
                    data.rates,
                    usdReference: b.rateSource,
                  ),
            );
        final ratio =
            b.limitAmount <= 0 ? 0.0 : (spent / b.limitAmount).clamp(0.0, 1.0);
        final over = spent > b.limitAmount;
        final barColor = over
            ? cs.error
            : ratio >= 0.8
                ? const Color(0xFFD97706)
                : cs.primary;
        final cat = b.categoryId != null
            ? notifier.categoryById(b.categoryId!)
            : null;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (cat != null) ...[
                      Icon(
                        VenezuelaPresets.iconFromKey(cat.iconKey),
                        size: 20,
                        color: Color(cat.colorValue),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${b.period.label} · ${window.label}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      onPressed: () => notifier.deleteBudget(b.id),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 8,
                    color: barColor,
                    backgroundColor: barColor.withValues(alpha: 0.14),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TabularAmountText(
                      amount: spent,
                      currency: b.currency,
                      hidden: data.hideBalances,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: barColor,
                      ),
                    ),
                    Text(
                      'de ${Formatters.money(b.limitAmount, b.currency, hidden: data.hideBalances)} (${(ratio * 100).toStringAsFixed(0)}%)',
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCashea() {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final cs = Theme.of(context).colorScheme;

    if (data.casheaPlans.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          EmptyStateCard(
            icon: Icons.calendar_month_rounded,
            title: 'Controla tus cuotas de Cashea',
            subtitle:
                'Registra la inicial y genera automáticamente tus cuotas cada 14 días en USD con su equivalente en Bs. a la tasa del día.',
            actionLabel: 'Nuevo plan Cashea',
            onAction: () => _showAddCashea(context),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: data.casheaPlans.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, idx) {
        final plan = data.casheaPlans[idx];
        final rate = CurrencyMath.vesPerUnit(data.rates, plan.rateSource);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan.merchant,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            'Total \$${plan.totalUsd.toStringAsFixed(2)} · Inicial ${plan.initialPercent.toStringAsFixed(0)}% · cada ${plan.intervalDays} días',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      onPressed: () => notifier.deleteCasheaPlan(plan.id),
                    ),
                  ],
                ),
                const Divider(height: 20),
                ...plan.installments.map((inst) {
                  final vesEq = inst.amountUsd * rate;
                  final overdue =
                      !inst.paid && inst.dueDate.isBefore(DateTime.now());
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      inst.paid
                          ? Icons.check_circle_rounded
                          : overdue
                              ? Icons.error_outline_rounded
                              : Icons.schedule_rounded,
                      color: inst.paid
                          ? const Color(0xFF15803D)
                          : overdue
                              ? cs.error
                              : const Color(0xFFD97706),
                    ),
                    title: Text(
                      '${inst.label} · ${Formatters.shortDate(inst.dueDate)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      inst.paid
                          ? 'Pagada${inst.paidRateUsed != null ? ' a ${Formatters.rate(inst.paidRateUsed!)}' : ''}'
                          : '≈ ${Formatters.money(vesEq, CurrencyCode.ves)} (${plan.rateSource.shortLabel})',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    trailing: inst.paid
                        ? Text(
                            Formatters.money(inst.amountUsd, CurrencyCode.usd),
                            style: const TextStyle(
                              decoration: TextDecoration.lineThrough,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        : FilledButton.tonal(
                            onPressed: () => _showPayCasheaDialog(plan, inst),
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                            child: Text(
                              'Pagar \$${inst.amountUsd.toStringAsFixed(0)}',
                            ),
                          ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGoals() {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();

    if (data.goals.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          EmptyStateCard(
            icon: Icons.flag_rounded,
            title: 'Crea una meta de ahorro',
            subtitle:
                'Calculamos cuánto apartar cada quincena para llegar sin estrés (ej. laptop, fondo de emergencia, viaje).',
            actionLabel: 'Nueva meta',
            onAction: () => _showAddGoal(context),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: data.goals.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final g = data.goals[idx];
        final biweekly = g.suggestedBiweeklyContribution(now);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Color(g.colorValue).withValues(alpha: 0.14),
                      child: Icon(Icons.savings_rounded, color: Color(g.colorValue)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Meta: ${Formatters.fullDate(g.targetDate)} · sugerido ${Formatters.money(biweekly, g.currency)}/quincena',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      onPressed: () => notifier.deleteGoal(g.id),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: g.progress,
                    minHeight: 8,
                    color: Color(g.colorValue),
                    backgroundColor: Color(g.colorValue).withValues(alpha: 0.14),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TabularAmountText(
                      amount: g.savedAmount,
                      currency: g.currency,
                      hidden: data.hideBalances,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Row(
                      children: [
                        Text(
                          'de ${Formatters.money(g.targetAmount, g.currency, hidden: data.hideBalances)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonal(
                          onPressed: () => _showContributeGoal(g),
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Abonar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecurring() {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    if (data.recurring.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          EmptyStateCard(
            icon: Icons.repeat_rounded,
            title: 'Agenda de pagos recurrentes',
            subtitle:
                'Registra alquiler, internet, suscripciones o ingresos fijos y anótalos con un solo toque cuando toque pagar.',
            actionLabel: 'Agregar recurrente',
            onAction: () => _showAddRecurring(context),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: data.recurring.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final item = data.recurring[idx];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: (item.isIncome
                      ? const Color(0xFF15803D)
                      : const Color(0xFF2563EB))
                  .withValues(alpha: 0.14),
              child: Icon(
                item.isIncome ? Icons.south_west_rounded : Icons.event_repeat_rounded,
                color: item.isIncome
                    ? const Color(0xFF15803D)
                    : const Color(0xFF2563EB),
              ),
            ),
            title: Text(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${item.cadenceLabel} · próximo: ${Formatters.shortDate(item.nextDueDate)}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton.tonal(
                  onPressed: () async {
                    await notifier.recordRecurringNow(item.id);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${item.title} registrado.')),
                      );
                    }
                  },
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Anotar'),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  onPressed: () => notifier.deleteRecurring(item.id),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- Dialogs & sheets ---

  Future<void> _showAddBudget(BuildContext context) async {
    final data = ref.read(appStateProvider);
    final nameCtrl = TextEditingController();
    final limitCtrl = TextEditingController();
    var currency = CurrencyCode.usd;
    var period = BudgetPeriod.biweekly;
    String? catId = 'cat_market';
    final expenseCats = data.categories.where((c) => !c.isIncome).toList();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Nuevo presupuesto'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nombre'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: limitCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Límite'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<CurrencyCode>(
                  initialValue: currency,
                  decoration: const InputDecoration(labelText: 'Moneda'),
                  items: CurrencyCode.values
                      .map((c) =>
                          DropdownMenuItem(value: c, child: Text(c.code)))
                      .toList(),
                  onChanged: (v) => setState(() => currency = v ?? currency),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<BudgetPeriod>(
                  initialValue: period,
                  decoration: const InputDecoration(labelText: 'Ciclo'),
                  items: BudgetPeriod.values
                      .map((p) =>
                          DropdownMenuItem(value: p, child: Text(p.label)))
                      .toList(),
                  onChanged: (v) => setState(() => period = v ?? period),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: catId,
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Todas las categorías'),
                    ),
                    ...expenseCats.map((c) =>
                        DropdownMenuItem<String?>(value: c.id, child: Text(c.name))),
                  ],
                  onChanged: (v) => setState(() => catId = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final limit =
                    double.tryParse(limitCtrl.text.replaceAll(',', '.')) ?? 0;
                if (limit <= 0) return;
                ref.read(appStateProvider.notifier).addBudget(
                      Budget(
                        id: _uuid.v4(),
                        name: nameCtrl.text.trim().isEmpty
                            ? 'Presupuesto'
                            : nameCtrl.text.trim(),
                        categoryId: catId,
                        limitAmount: limit,
                        currency: currency,
                        period: period,
                      ),
                    );
                Navigator.of(ctx).pop();
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddCashea(BuildContext context) async {
    final data = ref.read(appStateProvider);
    final merchCtrl = TextEditingController();
    final totalCtrl = TextEditingController();
    final initialPctCtrl = TextEditingController(text: '40');
    final countCtrl = TextEditingController(text: '3');
    var initialPaid = true;
    var rateSource = RateSource.bcvUsd;
    String? accountId =
        data.accounts.isNotEmpty ? data.accounts.first.id : null;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Nuevo plan Cashea'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: merchCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tienda / comercio',
                    hintText: 'Ej. Traki, Farmatodo, Ivoo…',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: totalCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Precio total (USD)'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: initialPctCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration:
                            const InputDecoration(labelText: 'Inicial (%)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: countCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Nº cuotas'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<RateSource>(
                  initialValue: rateSource,
                  decoration:
                      const InputDecoration(labelText: 'Tasa de referencia'),
                  items: RateSource.values
                      .map((s) =>
                          DropdownMenuItem(value: s, child: Text(s.shortLabel)))
                      .toList(),
                  onChanged: (v) => setState(() => rateSource = v ?? rateSource),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ya pagué la inicial hoy'),
                  value: initialPaid,
                  onChanged: (v) => setState(() => initialPaid = v ?? true),
                ),
                if (initialPaid && data.accounts.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: accountId,
                    decoration:
                        const InputDecoration(labelText: 'Descontar inicial de'),
                    items: data.accounts
                        .map((a) => DropdownMenuItem(
                              value: a.id,
                              child: Text('${a.name} (${a.currency.code})'),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => accountId = v),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final total =
                    double.tryParse(totalCtrl.text.replaceAll(',', '.')) ?? 0;
                final pct = double.tryParse(
                        initialPctCtrl.text.replaceAll(',', '.')) ??
                    40;
                final count = int.tryParse(countCtrl.text) ?? 3;
                if (total <= 0 || merchCtrl.text.trim().isEmpty) return;

                final now = DateTime.now();
                final plan = CasheaPlan(
                  id: _uuid.v4(),
                  merchant: merchCtrl.text.trim(),
                  totalUsd: total,
                  initialPercent: pct,
                  installmentCount: count,
                  intervalDays: 14,
                  purchaseDate: now,
                  rateSource: rateSource,
                  installments: CasheaPlan.generateSchedule(
                    totalUsd: total,
                    initialPercent: pct,
                    installmentCount: count,
                    intervalDays: 14,
                    purchaseDate: now,
                    initialPaid: initialPaid,
                  ),
                );
                ref.read(appStateProvider.notifier).addCasheaPlan(
                      plan,
                      initialAccountId: initialPaid ? accountId : null,
                    );
                Navigator.of(ctx).pop();
              },
              child: const Text('Crear plan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPayCasheaDialog(
    CasheaPlan plan,
    CasheaInstallment inst,
  ) async {
    final data = ref.read(appStateProvider);
    if (data.accounts.isEmpty) return;
    var accId = data.accounts.first.id;
    var rateSource = plan.rateSource;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final acc = data.accounts.firstWhere((a) => a.id == accId);
          final rate = CurrencyMath.vesPerUnit(data.rates, rateSource);
          final eq = acc.currency == CurrencyCode.ves
              ? Formatters.money(inst.amountUsd * rate, CurrencyCode.ves)
              : Formatters.money(inst.amountUsd, CurrencyCode.usd);
          return AlertDialog(
            title: Text('Pagar ${inst.label} · ${plan.merchant}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monto: \$${inst.amountUsd.toStringAsFixed(2)}  ·  A descontar: $eq',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: accId,
                  decoration: const InputDecoration(labelText: 'Desde cuenta'),
                  items: data.accounts
                      .map((a) => DropdownMenuItem(
                            value: a.id,
                            child: Text('${a.name} (${a.currency.code})'),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => accId = v ?? accId),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<RateSource>(
                  initialValue: rateSource,
                  decoration: const InputDecoration(labelText: 'Tasa del pago'),
                  items: RateSource.values
                      .map((s) =>
                          DropdownMenuItem(value: s, child: Text(s.shortLabel)))
                      .toList(),
                  onChanged: (v) => setState(() => rateSource = v ?? rateSource),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () {
                  ref.read(appStateProvider.notifier).payCasheaInstallment(
                        planId: plan.id,
                        installmentNumber: inst.number,
                        accountId: accId,
                        payCurrency: acc.currency,
                        rateSource: rateSource,
                      );
                  Navigator.of(ctx).pop();
                },
                child: const Text('Confirmar pago'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showAddGoal(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    final daysCtrl = TextEditingController(text: '90');
    var currency = CurrencyCode.usd;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Nueva meta de ahorro'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: '¿Para qué ahorras?'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: targetCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Monto objetivo'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<CurrencyCode>(
                      initialValue: currency,
                      decoration: const InputDecoration(labelText: 'Moneda'),
                      items: CurrencyCode.values
                          .map((c) =>
                              DropdownMenuItem(value: c, child: Text(c.code)))
                          .toList(),
                      onChanged: (v) => setState(() => currency = v ?? currency),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: daysCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Plazo (días)'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final target =
                    double.tryParse(targetCtrl.text.replaceAll(',', '.')) ?? 0;
                final days = int.tryParse(daysCtrl.text) ?? 90;
                if (nameCtrl.text.trim().isEmpty || target <= 0) return;
                ref.read(appStateProvider.notifier).addGoal(
                      SavingsGoal(
                        id: _uuid.v4(),
                        name: nameCtrl.text.trim(),
                        targetAmount: target,
                        savedAmount: 0,
                        currency: currency,
                        targetDate: DateTime.now().add(Duration(days: days)),
                        colorValue: 0xFF0F766E,
                      ),
                    );
                Navigator.of(ctx).pop();
              },
              child: const Text('Crear'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showContributeGoal(SavingsGoal g) async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Abonar a ${g.name}'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Monto (${g.currency.code})'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final amt = double.tryParse(ctrl.text.replaceAll(',', '.')) ?? 0;
              if (amt > 0) {
                ref.read(appStateProvider.notifier).contributeGoal(g.id, amt);
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Abonar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddRecurring(BuildContext context) async {
    final data = ref.read(appStateProvider);
    if (data.accounts.isEmpty) return;
    final titleCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    var currency = CurrencyCode.usd;
    var intervalDays = 30;
    var isIncome = false;
    var accId = data.accounts.first.id;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Nuevo recurrente'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    hintText: 'Ej. Internet, alquiler, sueldo…',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: amtCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Monto'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<CurrencyCode>(
                        initialValue: currency,
                        decoration: const InputDecoration(labelText: 'Moneda'),
                        items: CurrencyCode.values
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.code),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => currency = v ?? currency),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: intervalDays,
                        decoration: const InputDecoration(labelText: 'Frecuencia'),
                        items: const [
                          DropdownMenuItem(value: 7, child: Text('Semanal')),
                          DropdownMenuItem(value: 14, child: Text('14 días')),
                          DropdownMenuItem(value: 15, child: Text('Quincenal')),
                          DropdownMenuItem(value: 30, child: Text('Mensual')),
                        ],
                        onChanged: (v) =>
                            setState(() => intervalDays = v ?? 30),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: accId,
                  decoration: const InputDecoration(labelText: 'Cuenta'),
                  items: data.accounts
                      .map((a) => DropdownMenuItem(
                            value: a.id,
                            child: Text('${a.name} (${a.currency.code})'),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => accId = v ?? accId),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Es un ingreso fijo'),
                  value: isIncome,
                  onChanged: (v) => setState(() => isIncome = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final amt =
                    double.tryParse(amtCtrl.text.replaceAll(',', '.')) ?? 0;
                if (titleCtrl.text.trim().isEmpty || amt <= 0) return;
                ref.read(appStateProvider.notifier).addRecurring(
                      RecurringItem(
                        id: _uuid.v4(),
                        title: titleCtrl.text.trim(),
                        amount: amt,
                        currency: currency,
                        categoryId: isIncome ? 'cat_salary' : 'cat_services',
                        accountId: accId,
                        intervalDays: intervalDays,
                        nextDueDate: DateTime.now(),
                        isIncome: isIncome,
                      ),
                    );
                Navigator.of(ctx).pop();
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
