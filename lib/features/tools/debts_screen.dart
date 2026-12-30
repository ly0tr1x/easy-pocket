import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/debt_item.dart';
import '../../data/models/enums.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  static const _uuid = Uuid();
  DebtKind _filter = DebtKind.owedToMe;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final items = data.debts.where((d) => d.kind == _filter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Deudas y préstamos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddDebt(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          SegmentedButton<DebtKind>(
            segments: const [
              ButtonSegment(value: DebtKind.owedToMe, label: Text('Me deben')),
              ButtonSegment(value: DebtKind.iOwe, label: Text('Debo')),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            EmptyStateCard(
              icon: Icons.handshake_outlined,
              title: _filter == DebtKind.owedToMe
                  ? 'Nadie te debe nada'
                  : 'No tienes deudas registradas',
              subtitle:
                  'Lleva abonos parciales en bolívares o dólares y consolida el cobro o pago en tu cuenta al instante.',
              actionLabel: 'Agregar registro',
              onAction: () => _showAddDebt(context),
            )
          else
            ...items.map((d) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    title: Text(
                      d.person,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${d.description.isEmpty ? d.kind.label : d.description}\n'
                      '${d.isSettled ? 'Saldado' : 'Pendiente: ${Formatters.money(d.remaining, d.currency)} de ${Formatters.money(d.totalAmount, d.currency)}'}',
                    ),
                    isThreeLine: true,
                    trailing: d.isSettled
                        ? const Icon(Icons.check_circle_rounded,
                            color: Color(0xFF15803D))
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FilledButton.tonal(
                                onPressed: () => _showPaymentDialog(d),
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: const Text('Abono'),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: cs.error,
                                ),
                                onPressed: () => notifier.deleteDebt(d.id),
                              ),
                            ],
                          ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _showAddDebt(BuildContext context) async {
    final personCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    var currency = CurrencyCode.usd;
    var kind = _filter;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Nuevo registro'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<DebtKind>(
                segments: const [
                  ButtonSegment(
                      value: DebtKind.owedToMe, label: Text('Me deben')),
                  ButtonSegment(value: DebtKind.iOwe, label: Text('Debo')),
                ],
                selected: {kind},
                onSelectionChanged: (s) => setState(() => kind = s.first),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: personCtrl,
                decoration: const InputDecoration(labelText: 'Persona'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: descCtrl,
                decoration:
                    const InputDecoration(labelText: 'Motivo (opcional)'),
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
                if (personCtrl.text.trim().isEmpty || amt <= 0) return;
                ref.read(appStateProvider.notifier).addDebt(
                      DebtItem(
                        id: _uuid.v4(),
                        kind: kind,
                        person: personCtrl.text.trim(),
                        description: descCtrl.text.trim(),
                        totalAmount: amt,
                        currency: currency,
                        createdAt: DateTime.now(),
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

  Future<void> _showPaymentDialog(DebtItem d) async {
    final data = ref.read(appStateProvider);
    final amtCtrl = TextEditingController(text: d.remaining.toStringAsFixed(2));
    var currency = d.currency;
    String? accountId =
        data.accounts.isNotEmpty ? data.accounts.first.id : null;
    var recordInAccount = true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Abonar · ${d.person}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amtCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Monto del abono'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<CurrencyCode>(
                initialValue: currency,
                decoration: const InputDecoration(labelText: 'Moneda del pago'),
                items: CurrencyCode.values
                    .map((c) =>
                        DropdownMenuItem(value: c, child: Text(c.code)))
                    .toList(),
                onChanged: (v) => setState(() => currency = v ?? currency),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Reflejar en una cuenta'),
                value: recordInAccount,
                onChanged: (v) =>
                    setState(() => recordInAccount = v ?? true),
              ),
              if (recordInAccount && data.accounts.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: accountId,
                  decoration: const InputDecoration(labelText: 'Cuenta'),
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
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final amt =
                    double.tryParse(amtCtrl.text.replaceAll(',', '.')) ?? 0;
                if (amt <= 0) return;
                ref.read(appStateProvider.notifier).addDebtPayment(
                      d.id,
                      amt,
                      currency,
                      accountId: recordInAccount ? accountId : null,
                    );
                Navigator.of(ctx).pop();
              },
              child: const Text('Guardar abono'),
            ),
          ],
        ),
      ),
    );
  }
}
