import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/venezuela_presets.dart';
import '../../core/utils/currency_math.dart';
import '../../data/models/account.dart';
import '../../data/models/enums.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cuentas y billeteras'),
        actions: [
          IconButton(
            tooltip: 'Agregar cuenta',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddAccountSheet(context, ref),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total consolidado (${data.displayCurrency.code})',
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                      const SizedBox(height: 4),
                      TabularAmountText(
                        amount: notifier.netWorthIn(data.displayCurrency),
                        currency: data.displayCurrency,
                        hidden: data.hideBalances,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _showAddAccountSheet(context, ref),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Nueva'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Tus cuentas activas'),
          const SizedBox(height: 8),
          ...data.accounts.map((acc) {
            final eqUsd = CurrencyMath.convert(
              acc.balance,
              acc.currency,
              CurrencyCode.usd,
              data.rates,
              usdReference: data.defaultRateSource,
            );
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  leading: CircleAvatar(
                    backgroundColor: Color(acc.colorValue).withValues(alpha: 0.14),
                    child: Icon(
                      VenezuelaPresets.iconFromKey(acc.iconKey),
                      color: Color(acc.colorValue),
                    ),
                  ),
                  title: Text(
                    acc.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    acc.subtitle.isEmpty ? acc.type.label : acc.subtitle,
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
                        amount: acc.balance,
                        currency: acc.currency,
                        hidden: data.hideBalances,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      if (acc.currency != CurrencyCode.usd)
                        TabularAmountText(
                          amount: eqUsd,
                          currency: CurrencyCode.usd,
                          hidden: data.hideBalances,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: cs.onSurface.withValues(alpha: 0.55),
                          ),
                        ),
                    ],
                  ),
                  onTap: () => _showAdjustDialog(context, ref, acc),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Future<void> _showAdjustDialog(
    BuildContext context,
    WidgetRef ref,
    Account acc,
  ) async {
    final ctrl = TextEditingController(text: acc.balance.toStringAsFixed(2));
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Ajustar ${acc.name}'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decoration: InputDecoration(
            labelText: 'Saldo real (${acc.currency.code})',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(appStateProvider.notifier).deleteAccount(acc.id);
              Navigator.of(ctx).pop();
            },
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (v != null) {
                ref
                    .read(appStateProvider.notifier)
                    .updateAccount(acc.copyWith(balance: v));
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddAccountSheet(BuildContext context, WidgetRef ref) async {
    const uuid = Uuid();
    final nameCtrl = TextEditingController();
    final subCtrl = TextEditingController();
    final balCtrl = TextEditingController(text: '0');
    var currency = CurrencyCode.ves;
    var type = AccountType.bank;
    var colorValue = 0xFF0F766E;
    var iconKey = 'bank';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Agregar cuenta venezolana',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: VenezuelaPresets.accountPresets.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, i) {
                      final p = VenezuelaPresets.accountPresets[i];
                      return ActionChip(
                        avatar: Icon(
                          VenezuelaPresets.iconFromKey(p.iconKey),
                          size: 16,
                          color: Color(p.colorValue),
                        ),
                        label: Text(p.name),
                        onPressed: () {
                          setState(() {
                            nameCtrl.text = p.name;
                            subCtrl.text = p.subtitle;
                            currency = CurrencyCode.fromString(p.currencyCode);
                            type = AccountType.fromString(p.typeName);
                            colorValue = p.colorValue;
                            iconKey = p.iconKey;
                          });
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nombre'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: subCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Detalle (opcional)'),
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
                      child: TextField(
                        controller: balCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration:
                            const InputDecoration(labelText: 'Saldo inicial'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) return;
                    final bal =
                        double.tryParse(balCtrl.text.replaceAll(',', '.')) ?? 0;
                    ref.read(appStateProvider.notifier).addAccount(
                          Account(
                            id: uuid.v4(),
                            name: name,
                            subtitle: subCtrl.text.trim(),
                            type: type,
                            currency: currency,
                            balance: bal,
                            colorValue: colorValue,
                            iconKey: iconKey,
                          ),
                        );
                    Navigator.of(ctx).pop();
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Crear cuenta'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
