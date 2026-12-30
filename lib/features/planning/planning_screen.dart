import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/brand_catalog.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_math.dart';
import '../../core/utils/formatters.dart';
import '../../data/database/seed_data.dart';
import '../../data/models/budget.dart';
import '../../data/models/cashea_plan.dart';
import '../../data/models/enums.dart';
import '../../data/models/recurring_item.dart';
import '../../data/models/savings_goal.dart';
import '../../providers/app_state.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/common_widgets.dart';

const _uuid = Uuid();

class PlanningScreen extends ConsumerStatefulWidget {
  const PlanningScreen({super.key});

  @override
  ConsumerState<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends ConsumerState<PlanningScreen> {
  String _tab = 'credits'; // budgets | credits | goals | recurring

  void _showAddPlanSheet() {
    String platform = 'cashea';
    final merchantCtrl = TextEditingController();
    final totalCtrl = TextEditingController();
    double initialPct = 50;
    int cuotas = 3;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            16,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nueva compra en cuotas', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: EpColors.text(ctx))),
              const SizedBox(height: 12),
              Row(
                children: ['cashea', 'krece', 'ubii'].map((p) {
                  final active = platform == p;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () => setS(() => platform = p),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: EpColors.card2(ctx),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: active ? EpColors.accent(ctx) : EpColors.line(ctx), width: active ? 1.5 : 1),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              BrandLogo(brandId: p, size: 24, radius: 6),
                              const SizedBox(width: 6),
                              Text('${p[0].toUpperCase()}${p.substring(1)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(controller: merchantCtrl, decoration: const InputDecoration(hintText: 'Tienda (ej. Traki, Multimax)')),
              const SizedBox(height: 10),
              TextField(
                controller: totalCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(hintText: 'Monto total (USD)'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('Inicial: ${initialPct.round()}%', style: const TextStyle(fontWeight: FontWeight.w700)),
                  Expanded(
                    child: Slider(
                      value: initialPct,
                      min: 20,
                      max: 60,
                      divisions: 4,
                      onChanged: (v) => setS(() => initialPct = v),
                    ),
                  ),
                  DropdownButton<int>(
                    value: cuotas,
                    items: const [
                      DropdownMenuItem(value: 3, child: Text('3 cuotas')),
                      DropdownMenuItem(value: 4, child: Text('4 cuotas')),
                      DropdownMenuItem(value: 6, child: Text('6 cuotas')),
                    ],
                    onChanged: (v) {
                      if (v != null) setS(() => cuotas = v);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final total = double.tryParse(totalCtrl.text.replaceAll(',', '.')) ?? 0;
                    if (total <= 0 || merchantCtrl.text.trim().isEmpty) return;
                    final now = DateTime.now();
                    final plan = CasheaPlan(
                      id: _uuid.v4(),
                      platform: platform,
                      merchant: merchantCtrl.text.trim(),
                      totalUsd: total,
                      initialPercent: initialPct,
                      installmentCount: cuotas,
                      purchaseDate: now,
                      installments: CasheaPlan.generateSchedule(
                        totalUsd: total,
                        initialPercent: initialPct,
                        installmentCount: cuotas,
                        intervalDays: 14,
                        purchaseDate: now,
                      ),
                    );
                    ref.read(appStateProvider.notifier).addCasheaPlan(plan);
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Guardar plan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddBudgetSheet() {
    final data = ref.read(appStateProvider);
    final limitCtrl = TextEditingController();
    var selectedCat = data.categories.firstWhere((c) => !c.isIncome);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(18, 16, 18, MediaQuery.of(ctx).viewInsets.bottom + 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nuevo presupuesto', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: EpColors.text(ctx))),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: data.categories.where((c) => !c.isIncome && c.id != 'cat_transfer').map((c) {
                  return ChoiceChip(
                    label: Text(c.name),
                    selected: selectedCat.id == c.id,
                    onSelected: (_) => setS(() => selectedCat = c),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: limitCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(hintText: 'Límite mensual (USD)'),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final lim = double.tryParse(limitCtrl.text.replaceAll(',', '.')) ?? 0;
                    if (lim <= 0) return;
                    ref.read(appStateProvider.notifier).addBudget(
                          Budget(
                            id: _uuid.v4(),
                            name: selectedCat.name,
                            categoryId: selectedCat.id,
                            limitAmount: lim,
                            currency: CurrencyCode.usd,
                            period: BudgetPeriod.monthly,
                          ),
                        );
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Crear presupuesto'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddGoalSheet() {
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(18, 16, 18, MediaQuery.of(ctx).viewInsets.bottom + 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nueva meta', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: EpColors.text(ctx))),
            const SizedBox(height: 12),
            TextField(controller: nameCtrl, decoration: const InputDecoration(hintText: 'Nombre de la meta')),
            const SizedBox(height: 10),
            TextField(
              controller: targetCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(hintText: 'Monto objetivo (USD)'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  final amt = double.tryParse(targetCtrl.text.replaceAll(',', '.')) ?? 0;
                  if (amt <= 0 || nameCtrl.text.trim().isEmpty) return;
                  ref.read(appStateProvider.notifier).addGoal(
                        SavingsGoal(
                          id: _uuid.v4(),
                          name: nameCtrl.text.trim(),
                          targetAmount: amt,
                          savedAmount: 0,
                          currency: CurrencyCode.usd,
                          colorValue: 0xFF6D4AFF,
                          targetDate: DateTime.now().add(const Duration(days: 90)),
                        ),
                      );
                  Navigator.of(ctx).pop();
                },
                child: const Text('Guardar meta'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddRecurringSheet() {
    final titleCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final data = ref.read(appStateProvider);
    final subs = BrandCatalog.merchants
        .where((m) => m.group == 'suscripcion' || m.group == 'servicio')
        .toList();
    var autoRecord = true;
    var intervalDays = 30;
    var accountId = data.accounts.first.id;
    var nextDue = DateTime.now().add(const Duration(days: 30));

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(18, 16, 18, MediaQuery.of(ctx).viewInsets.bottom + 22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nuevo pago fijo', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: EpColors.text(ctx))),
                const SizedBox(height: 10),
                SizedBox(
                  height: 54,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: subs.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final m = subs[i];
                      return GestureDetector(
                        onTap: () => setS(() => titleCtrl.text = m.name),
                        child: BrandLogo(brandId: m.id, size: 46, radius: 13),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                TextField(controller: titleCtrl, decoration: const InputDecoration(hintText: 'Servicio (ej. Netflix, Fibex)')),
                const SizedBox(height: 10),
                TextField(
                  controller: amtCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(hintText: 'Monto (USD)'),
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Rápido (manual)')),
                    ButtonSegment(value: true, label: Text('Programado (auto)')),
                  ],
                  selected: {autoRecord},
                  onSelectionChanged: (s) => setS(() => autoRecord = s.first),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: intervalDays,
                        decoration: const InputDecoration(labelText: 'Frecuencia'),
                        items: const [
                          DropdownMenuItem(value: 7, child: Text('Semanal')),
                          DropdownMenuItem(value: 15, child: Text('Quincenal')),
                          DropdownMenuItem(value: 30, child: Text('Mensual')),
                        ],
                        onChanged: (v) => setS(() => intervalDays = v ?? 30),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: nextDue,
                            firstDate: DateTime.now().subtract(const Duration(days: 30)),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) setS(() => nextDue = picked);
                        },
                        icon: const Icon(Icons.event_rounded, size: 16),
                        label: Text(Formatters.shortDate(nextDue)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: accountId,
                  decoration: const InputDecoration(labelText: 'Cuenta'),
                  items: data.accounts
                      .map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.currency.code})')))
                      .toList(),
                  onChanged: (v) => setS(() => accountId = v ?? accountId),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final amt = double.tryParse(amtCtrl.text.replaceAll(',', '.')) ?? 0;
                      if (amt <= 0 || titleCtrl.text.trim().isEmpty) return;
                      ref.read(appStateProvider.notifier).addRecurring(
                            RecurringItem(
                              id: _uuid.v4(),
                              title: titleCtrl.text.trim(),
                              amount: amt,
                              currency: CurrencyCode.usd,
                              accountId: accountId,
                              categoryId: 'cat_services',
                              intervalDays: intervalDays,
                              nextDueDate: nextDue,
                              autoRecord: autoRecord,
                            ),
                          );
                      Navigator.of(ctx).pop();
                    },
                    child: Text(autoRecord ? 'Programar pago' : 'Guardar pago rápido'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Organiza tu mes', style: TextStyle(fontSize: 13, color: EpColors.muted(context))),
                    Text(
                      'Plan',
                      style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -0.8, color: EpColors.text(context)),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: switch (_tab) {
                  'budgets' => _showAddBudgetSheet,
                  'goals' => _showAddGoalSheet,
                  'recurring' => _showAddRecurringSheet,
                  _ => _showAddPlanSheet,
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nuevo'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _tabPill('credits', 'Créditos'),
                _tabPill('budgets', 'Presupuestos'),
                _tabPill('goals', 'Metas'),
                _tabPill('recurring', 'Fijos'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_tab == 'credits') ..._buildCredits(context, data, notifier),
          if (_tab == 'budgets') ..._buildBudgets(context, data, notifier),
          if (_tab == 'goals') ..._buildGoals(context, data, notifier),
          if (_tab == 'recurring') ..._buildRecurring(context, data, notifier),
        ],
      ),
    );
  }

  Widget _tabPill(String id, String label) {
    final active = _tab == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _tab = id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: active ? EpColors.accent(context) : EpColors.card(context),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: active ? EpColors.accent(context) : EpColors.line(context)),
          ),
          child: Text(
            label,
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: active ? Colors.white : EpColors.muted(context)),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCredits(BuildContext context, AppData data, AppStateNotifier notifier) {
    if (data.casheaPlans.isEmpty) {
      return [
        EmptyStateCard(
          icon: Icons.credit_score_rounded,
          title: 'Sin compras en cuotas',
          subtitle: 'Lleva el control de Cashea, Krece y Ubii en un solo lugar.',
          actionLabel: 'Agregar compra',
          onAction: _showAddPlanSheet,
        ),
      ];
    }
    return data.casheaPlans.map((p) {
      final paidRatio = p.totalUsd > 0 ? (p.paidUsd / p.totalUsd).clamp(0.0, 1.0) : 0.0;
      final next = p.nextDue;
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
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
                BrandLogo(brandId: p.platform, size: 42, radius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${p.platformLabel} · ${p.merchant}',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: EpColors.text(context)),
                      ),
                      Text(
                        'Pendiente ${Formatters.money(p.remainingUsd, CurrencyCode.usd, hidden: data.hideBalances)} de ${Formatters.money(p.totalUsd, CurrencyCode.usd, hidden: data.hideBalances)}',
                        style: TextStyle(fontSize: 12, color: EpColors.muted(context)),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => notifier.deleteCasheaPlan(p.id),
                  icon: Icon(Icons.delete_outline_rounded, size: 18, color: EpColors.muted(context)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: paidRatio,
                minHeight: 7,
                backgroundColor: EpColors.card2(context),
                valueColor: const AlwaysStoppedAnimation(EpColors.green),
              ),
            ),
            if (next != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${next.label} · ${Formatters.shortDate(next.dueDate)} · ${Formatters.money(next.amountUsd, CurrencyCode.usd)}',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: EpColors.text(context)),
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: () {
                      notifier.payCasheaInstallment(
                        planId: p.id,
                        installmentNumber: next.number,
                        accountId: data.accounts.first.id,
                        payCurrency: data.accounts.first.currency,
                        rateSource: RateSource.bcvUsd,
                      );
                    },
                    child: const Text('Pagar'),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildBudgets(BuildContext context, AppData data, AppStateNotifier notifier) {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    return data.budgets.map((b) {
      final cat = notifier.categoryById(b.categoryId ?? '');
      double spent = 0;
      for (final tx in data.transactions) {
        if (tx.type != TxType.expense || tx.categoryId != b.categoryId || tx.date.isBefore(monthStart)) continue;
        spent += CurrencyMath.convert(tx.totalWithExtras, tx.currency, b.currency, data.rates, usdReference: data.defaultRateSource);
      }
      final ratio = b.limitAmount > 0 ? (spent / b.limitAmount).clamp(0.0, 1.0) : 0.0;
      final over = spent >= b.limitAmount;
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: EpColors.card(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: EpColors.line(context)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                CategoryIconBox(iconKey: cat.iconKey, color: Color(cat.colorValue), size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.name, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: EpColors.text(context))),
                      Text(
                        '${Formatters.money(spent, b.currency)} / ${Formatters.money(b.limitAmount, b.currency)}',
                        style: tabular(TextStyle(fontSize: 12, color: EpColors.muted(context))),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${(ratio * 100).round()}%',
                  style: tabular(TextStyle(
                    fontWeight: FontWeight.w800,
                    color: over ? EpColors.dangerColor(context) : EpColors.text(context),
                  )),
                ),
                IconButton(
                  onPressed: () => notifier.deleteBudget(b.id),
                  icon: Icon(Icons.close_rounded, size: 17, color: EpColors.muted(context)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 7,
                backgroundColor: EpColors.card2(context),
                valueColor: AlwaysStoppedAnimation(over ? EpColors.dangerColor(context) : Color(cat.colorValue)),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildGoals(BuildContext context, AppData data, AppStateNotifier notifier) {
    return data.goals.map((g) {
      final ratio = g.targetAmount > 0 ? (g.savedAmount / g.targetAmount).clamp(0.0, 1.0) : 0.0;
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: EpColors.card(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: EpColors.line(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(g.name, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: EpColors.text(context))),
                      Text(
                        '${Formatters.money(g.savedAmount, g.currency)} de ${Formatters.money(g.targetAmount, g.currency)}',
                        style: tabular(TextStyle(fontSize: 12.5, color: EpColors.muted(context))),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () => notifier.contributeGoal(g.id, 10),
                  child: const Text('+\$10'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 7,
                backgroundColor: EpColors.card2(context),
                valueColor: AlwaysStoppedAnimation(EpColors.accent(context)),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildRecurring(BuildContext context, AppData data, AppStateNotifier notifier) {
    final scheduled = data.recurring.where((r) => r.autoRecord).toList();
    final manual = data.recurring.where((r) => !r.autoRecord).toList();

    Widget buildCard(RecurringItem r) {
      final match = BrandCatalog.matchByName(r.title);
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: EpColors.card(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: EpColors.line(context)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                BrandLogo(brandId: match?.id, fallbackName: r.title, size: 42, radius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: EpColors.text(context))),
                      Text(
                        '${r.cadenceLabel} · próximo ${Formatters.shortDate(r.nextDueDate)}',
                        style: TextStyle(fontSize: 12, color: EpColors.muted(context)),
                      ),
                    ],
                  ),
                ),
                Text(Formatters.money(r.amount, r.currency), style: tabular(TextStyle(fontWeight: FontWeight.w800, color: EpColors.text(context)))),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                GestureDetector(
                  onTap: () => notifier.toggleRecurringAutoRecord(r.id, !r.autoRecord),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: (r.autoRecord ? EpColors.green : EpColors.muted(context)).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          r.autoRecord ? Icons.schedule_rounded : Icons.bolt_rounded,
                          size: 14,
                          color: r.autoRecord ? EpColors.green : EpColors.muted(context),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          r.autoRecord ? 'Automático' : 'Manual rápido',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: r.autoRecord ? EpColors.green : EpColors.muted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => notifier.deleteRecurring(r.id),
                  icon: Icon(Icons.delete_outline_rounded, size: 18, color: EpColors.muted(context)),
                ),
                const SizedBox(width: 4),
                FilledButton.tonal(
                  onPressed: () => notifier.recordRecurringNow(r.id),
                  child: const Text('Anotar'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (data.recurring.isEmpty) {
      return [
        EmptyStateCard(
          icon: Icons.repeat_rounded,
          title: 'Sin pagos fijos',
          subtitle: 'Programa suscripciones y servicios automáticos o de registro rápido.',
          actionLabel: 'Agregar pago fijo',
          onAction: _showAddRecurringSheet,
        ),
      ];
    }

    return [
      if (scheduled.isNotEmpty) ...[
        SectionHeader(title: 'Programados (automáticos)'),
        const SizedBox(height: 8),
        ...scheduled.map(buildCard),
        const SizedBox(height: 8),
      ],
      if (manual.isNotEmpty) ...[
        SectionHeader(title: 'Registro rápido (manuales)'),
        const SizedBox(height: 8),
        ...manual.map(buildCard),
      ],
    ];
  }
}
