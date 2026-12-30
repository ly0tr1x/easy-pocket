import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/currency_math.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/enums.dart';
import '../../data/models/shared_expense.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

class SharedExpensesScreen extends ConsumerWidget {
  const SharedExpensesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gastos compartidos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.group_add_rounded),
            onPressed: () => _showAddGroup(context, ref),
          ),
        ],
      ),
      body: data.sharedGroups.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                EmptyStateCard(
                  icon: Icons.groups_rounded,
                  title: 'Divide gastos sin servidor',
                  subtitle:
                      'Crea un grupo para casa, pareja o viaje. Calculamos quién le debe a quién y puedes compartir el resumen por WhatsApp.',
                  actionLabel: 'Crear grupo',
                  onAction: () => _showAddGroup(context, ref),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              itemCount: data.sharedGroups.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, idx) {
                final group = data.sharedGroups[idx];
                final settlements = group.computeSettlements(
                  (amt, cur) => CurrencyMath.convert(
                    amt,
                    cur,
                    CurrencyCode.usd,
                    data.rates,
                    usdReference: data.defaultRateSource,
                  ),
                );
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
                                    group.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    group.members.join(' · '),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: cs.onSurface.withValues(alpha: 0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Compartir resumen',
                              icon: const Icon(Icons.share_rounded, size: 20),
                              onPressed: () {
                                final lines = settlements.isEmpty
                                    ? 'Todo está cuadrado en ${group.name}.'
                                    : settlements
                                        .map((s) =>
                                            '• ${s.from} le paga \$${s.amountUsd.toStringAsFixed(2)} a ${s.to}')
                                        .join('\n');
                                SharePlus.instance.share(
                                  ShareParams(
                                    text:
                                        'Resumen Easy Pocket · ${group.name}\n$lines',
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded,
                                  size: 18),
                              onPressed: () =>
                                  notifier.deleteSharedGroup(group.id),
                            ),
                          ],
                        ),
                        const Divider(height: 18),
                        if (settlements.isEmpty)
                          const Text(
                            'Sin saldos pendientes.',
                            style: TextStyle(fontSize: 12.5),
                          )
                        else
                          ...settlements.map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  Icon(Icons.arrow_forward_rounded,
                                      size: 16, color: cs.primary),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '${s.from} debe pagar a ${s.to}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  Text(
                                    Formatters.money(
                                        s.amountUsd, CurrencyCode.usd),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: cs.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 10),
                        FilledButton.tonalIcon(
                          onPressed: () =>
                              _showAddExpense(context, ref, group),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Agregar gasto al grupo'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _showAddGroup(BuildContext context, WidgetRef ref) async {
    const uuid = Uuid();
    final nameCtrl = TextEditingController();
    final membersCtrl = TextEditingController(text: 'Yo, Pareja');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuevo grupo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nombre del grupo',
                hintText: 'Ej. Casa, Viaje Mérida…',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: membersCtrl,
              decoration: const InputDecoration(
                labelText: 'Integrantes (separados por coma)',
              ),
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
              final members = membersCtrl.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              if (nameCtrl.text.trim().isEmpty || members.length < 2) return;
              ref.read(appStateProvider.notifier).addSharedGroup(
                    SharedGroup(
                      id: uuid.v4(),
                      name: nameCtrl.text.trim(),
                      members: members,
                    ),
                  );
              Navigator.of(ctx).pop();
            },
            child: const Text('Crear'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddExpense(
    BuildContext context,
    WidgetRef ref,
    SharedGroup group,
  ) async {
    const uuid = Uuid();
    final titleCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    var currency = CurrencyCode.usd;
    var paidBy = group.members.first;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Gasto en ${group.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Concepto'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: amtCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Monto'),
                    ),
                  ),
                  const SizedBox(width: 8),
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
                      onChanged: (v) => setState(() => currency = v ?? currency),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: paidBy,
                decoration: const InputDecoration(labelText: 'Pagó'),
                items: group.members
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) => setState(() => paidBy = v ?? paidBy),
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
                final amt =
                    double.tryParse(amtCtrl.text.replaceAll(',', '.')) ?? 0;
                if (titleCtrl.text.trim().isEmpty || amt <= 0) return;
                ref.read(appStateProvider.notifier).addSharedExpense(
                      group.id,
                      SharedExpenseEntry(
                        id: uuid.v4(),
                        title: titleCtrl.text.trim(),
                        amount: amt,
                        currency: currency,
                        paidBy: paidBy,
                        participants: group.members,
                        date: DateTime.now(),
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
