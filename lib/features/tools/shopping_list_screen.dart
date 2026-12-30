import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/currency_math.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/enums.dart';
import '../../data/models/shopping_item.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

class ShoppingListScreen extends ConsumerWidget {
  const ShoppingListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final cs = Theme.of(context).colorScheme;

    var totalUsd = 0.0;
    var checkedUsd = 0.0;
    for (final item in data.shoppingList) {
      final u = CurrencyMath.convert(
        item.lineTotal,
        item.currency,
        CurrencyCode.usd,
        data.rates,
        usdReference: data.defaultRateSource,
      );
      totalUsd += u;
      if (item.checked) checkedUsd += u;
    }
    final rate = CurrencyMath.vesPerUnit(data.rates, data.defaultRateSource);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de mercado'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddItem(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total estimado',
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurface.withValues(alpha: 0.65),
                          ),
                        ),
                        Text(
                          Formatters.money(totalUsd, CurrencyCode.usd),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          '≈ ${Formatters.money(totalUsd * rate, CurrencyCode.ves)} (${data.defaultRateSource.shortLabel})',
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurface.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                    if (data.shoppingList.isNotEmpty)
                      FilledButton.tonalIcon(
                        onPressed: () => _showConvertDialog(
                          context,
                          ref,
                          hasChecked: checkedUsd > 0,
                        ),
                        icon: const Icon(Icons.receipt_long_rounded, size: 18),
                        label: const Text('Registrar'),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: data.shoppingList.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      EmptyStateCard(
                        icon: Icons.shopping_basket_outlined,
                        title: 'Tu lista está vacía',
                        subtitle:
                            'Anota productos en \$ o Bs., revisa el total en vivo en ambas monedas y conviértelo en gasto al salir de caja.',
                        actionLabel: 'Agregar producto',
                        onAction: () => _showAddItem(context, ref),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    itemCount: data.shoppingList.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final item = data.shoppingList[idx];
                      final lineUsd = CurrencyMath.convert(
                        item.lineTotal,
                        item.currency,
                        CurrencyCode.usd,
                        data.rates,
                        usdReference: data.defaultRateSource,
                      );
                      return Card(
                        child: CheckboxListTile(
                          value: item.checked,
                          onChanged: (_) => notifier.toggleShoppingItem(item.id),
                          title: Text(
                            '${item.name} ×${item.quantity % 1 == 0 ? item.quantity.toStringAsFixed(0) : item.quantity}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              decoration: item.checked
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Text(
                            '${Formatters.money(item.lineTotal, item.currency)} · ≈ ${Formatters.money(lineUsd * rate, CurrencyCode.ves)}',
                          ),
                          secondary: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 18),
                            onPressed: () =>
                                notifier.deleteShoppingItem(item.id),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddItem(BuildContext context, WidgetRef ref) async {
    const uuid = Uuid();
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController();
    var currency = CurrencyCode.usd;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Agregar producto'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Producto',
                  hintText: 'Ej. Harina PAN, queso, café…',
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: qtyCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Cantidad'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: priceCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Precio c/u'),
                    ),
                  ),
                ],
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
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final price =
                    double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0;
                final qty =
                    double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 1;
                if (nameCtrl.text.trim().isEmpty || price <= 0) return;
                ref.read(appStateProvider.notifier).addShoppingItem(
                      ShoppingItem(
                        id: uuid.v4(),
                        name: nameCtrl.text.trim(),
                        quantity: qty,
                        unitPrice: price,
                        currency: currency,
                      ),
                    );
                Navigator.of(ctx).pop();
              },
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showConvertDialog(
    BuildContext context,
    WidgetRef ref, {
    required bool hasChecked,
  }) async {
    final data = ref.read(appStateProvider);
    if (data.accounts.isEmpty) return;
    var accId = data.accounts.first.id;
    var onlyChecked = hasChecked;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Registrar mercado como gasto'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: accId,
                decoration: const InputDecoration(labelText: 'Cuenta de pago'),
                items: data.accounts
                    .map((a) => DropdownMenuItem(
                          value: a.id,
                          child: Text('${a.name} (${a.currency.code})'),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => accId = v ?? accId),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Solo ítems marcados'),
                value: onlyChecked,
                onChanged: (v) => setState(() => onlyChecked = v ?? false),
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
                ref.read(appStateProvider.notifier).convertShoppingToExpense(
                      accountId: accId,
                      rateSource: data.defaultRateSource,
                      onlyChecked: onlyChecked,
                    );
                Navigator.of(ctx).pop();
              },
              child: const Text('Registrar gasto'),
            ),
          ],
        ),
      ),
    );
  }
}
