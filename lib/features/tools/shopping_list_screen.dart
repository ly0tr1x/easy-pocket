import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_math.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/enums.dart';
import '../../data/models/shopping_item.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

const _uuid = Uuid();

class ShoppingListScreen extends ConsumerWidget {
  const ShoppingListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final lists = data.shoppingLists.isNotEmpty
        ? data.shoppingLists
        : [
            ShoppingListGroup(
              id: 'list_default',
              name: 'Mercado del mes',
              createdAt: DateTime.now(),
              items: data.shoppingList,
            ),
          ];
    final active = lists.firstWhere(
      (l) => l.id == data.activeShoppingListId,
      orElse: () => lists.first,
    );

    var totalUsd = 0.0;
    var checkedUsd = 0.0;
    for (final item in active.items) {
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
        title: const Text('Listas de compras'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Opciones de lista',
            onSelected: (v) {
              if (v == 'rename') _showListNameDialog(context, ref, existing: active);
              if (v == 'duplicate') notifier.duplicateShoppingList(active.id);
              if (v == 'delete') notifier.deleteShoppingList(active.id);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'rename', child: Text('Renombrar lista')),
              PopupMenuItem(value: 'duplicate', child: Text('Duplicar lista')),
              PopupMenuItem(value: 'delete', child: Text('Eliminar lista')),
            ],
          ),
          IconButton(
            tooltip: 'Agregar producto',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddItem(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          // Horizontal multi-list selector
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ...lists.map((l) {
                  final sel = l.id == active.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${l.name} (${l.items.length})'),
                      selected: sel,
                      onSelected: (_) => notifier.setActiveShoppingList(l.id),
                    ),
                  );
                }),
                ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Nueva lista'),
                  onPressed: () => _showListNameDialog(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Active list summary card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: EpColors.card(context),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: EpColors.line(context)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total estimado · ${active.name}',
                        style: TextStyle(fontSize: 12, color: EpColors.muted(context)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Formatters.money(totalUsd, CurrencyCode.usd),
                        style: tabular(TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: EpColors.text(context),
                        )),
                      ),
                      Text(
                        '≈ ${Formatters.money(totalUsd * rate, CurrencyCode.ves)} (${data.defaultRateSource.shortLabel})',
                        style: tabular(TextStyle(fontSize: 12, color: EpColors.muted(context))),
                      ),
                    ],
                  ),
                  if (active.items.isNotEmpty)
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
          // Items list
          Expanded(
            child: active.items.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      EmptyStateCard(
                        icon: Icons.shopping_basket_outlined,
                        title: 'Lista "${active.name}" vacía',
                        subtitle:
                            'Anota productos en \$ o Bs., revisa el total en vivo y conviértelo en gasto al salir de caja.',
                        actionLabel: 'Agregar producto',
                        onAction: () => _showAddItem(context, ref),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 32),
                    itemCount: active.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final item = active.items[idx];
                      final lineUsd = CurrencyMath.convert(
                        item.lineTotal,
                        item.currency,
                        CurrencyCode.usd,
                        data.rates,
                        usdReference: data.defaultRateSource,
                      );
                      return Container(
                        decoration: BoxDecoration(
                          color: EpColors.card(context),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: EpColors.line(context)),
                        ),
                        child: CheckboxListTile(
                          value: item.checked,
                          onChanged: (_) => notifier.toggleShoppingItem(item.id),
                          title: Text(
                            '${item.name} ×${item.quantity % 1 == 0 ? item.quantity.toStringAsFixed(0) : item.quantity}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              decoration: item.checked ? TextDecoration.lineThrough : null,
                              color: item.checked ? EpColors.muted(context) : EpColors.text(context),
                            ),
                          ),
                          subtitle: Text(
                            '${Formatters.money(item.lineTotal, item.currency)} · ≈ ${Formatters.money(lineUsd * rate, CurrencyCode.ves)}',
                            style: TextStyle(fontSize: 12, color: EpColors.muted(context)),
                          ),
                          secondary: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 18),
                            onPressed: () => notifier.deleteShoppingItem(item.id),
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

  Future<void> _showListNameDialog(
    BuildContext context,
    WidgetRef ref, {
    ShoppingListGroup? existing,
  }) async {
    final ctrl = TextEditingController(text: existing?.name ?? '');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Nueva lista de compras' : 'Renombrar lista'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Ej. Carnicería, Farmacia, Hogar…'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              if (existing == null) {
                ref.read(appStateProvider.notifier).createShoppingList(name);
              } else {
                ref.read(appStateProvider.notifier).renameShoppingList(existing.id, name);
              }
              Navigator.of(ctx).pop();
            },
            child: Text(existing == null ? 'Crear' : 'Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddItem(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController();
    var currency = CurrencyCode.usd;

    await showDialog<void>(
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
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Cantidad'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Precio c/u'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SegmentedButton<CurrencyCode>(
                segments: const [
                  ButtonSegment(value: CurrencyCode.usd, label: Text('USD')),
                  ButtonSegment(value: CurrencyCode.ves, label: Text('VES')),
                ],
                selected: {currency == CurrencyCode.ves ? CurrencyCode.ves : CurrencyCode.usd},
                onSelectionChanged: (s) => setState(() => currency = s.first),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final price = double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0;
                final qty = double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 1;
                if (nameCtrl.text.trim().isEmpty || price <= 0) return;
                ref.read(appStateProvider.notifier).addShoppingItem(
                      ShoppingItem(
                        id: _uuid.v4(),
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
    var rateSource = data.defaultRateSource;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Registrar compra como gasto'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: accId,
                decoration: const InputDecoration(labelText: 'Cuenta'),
                items: data.accounts
                    .map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.currency.code})')))
                    .toList(),
                onChanged: (v) => setState(() => accId = v ?? accId),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<RateSource>(
                initialValue: rateSource,
                decoration: const InputDecoration(labelText: 'Tasa'),
                items: RateSource.values
                    .map((r) => DropdownMenuItem(value: r, child: Text(r.shortLabel)))
                    .toList(),
                onChanged: (v) => setState(() => rateSource = v ?? rateSource),
              ),
              if (hasChecked)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Solo ítems marcados'),
                  value: onlyChecked,
                  onChanged: (v) => setState(() => onlyChecked = v),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                ref.read(appStateProvider.notifier).convertShoppingToExpense(
                      accountId: accId,
                      rateSource: rateSource,
                      onlyChecked: onlyChecked,
                    );
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Compra registrada en tus gastos.')),
                );
              },
              child: const Text('Registrar gasto'),
            ),
          ],
        ),
      ),
    );
  }
}
