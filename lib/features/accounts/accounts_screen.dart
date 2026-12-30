import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/brand_catalog.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_math.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/account.dart';
import '../../data/models/enums.dart';
import '../../providers/app_state.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/common_widgets.dart';

const _uuid = Uuid();

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  void _showAddAccountSheet(BuildContext context, WidgetRef ref) {
    final searchCtrl = TextEditingController();
    final balanceCtrl = TextEditingController(text: '0');
    BrandEntry? selected = BrandCatalog.veBanks.first;
    String tab = 've';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final q = searchCtrl.text.trim().toLowerCase();
          final source = tab == 've'
              ? BrandCatalog.veBanks
              : BrandCatalog.paymentMethods;
          final list = source
              .where((b) =>
                  q.isEmpty ||
                  b.name.toLowerCase().contains(q) ||
                  b.code.toLowerCase().contains(q))
              .toList();

          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.88,
            ),
            padding: EdgeInsets.fromLTRB(
              18,
              12,
              18,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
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
                Text(
                  'Agregar cuenta',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: EpColors.text(ctx),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: EpColors.card2(ctx),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setS(() => tab = 've'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: tab == 've' ? EpColors.accent(ctx) : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              'Bancos VE (27)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: tab == 've' ? Colors.white : EpColors.muted(ctx),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setS(() => tab = 'pay'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: tab == 'pay' ? EpColors.accent(ctx) : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              'Pagos y billeteras',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: tab == 'pay' ? Colors.white : EpColors.muted(ctx),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: searchCtrl,
                  onChanged: (_) => setS(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Buscar banco o método…',
                    prefixIcon: Icon(Icons.search_rounded, size: 19),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (_, i) {
                      final b = list[i];
                      final isSel = selected?.id == b.id;
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setS(() => selected = b),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: EpColors.card2(ctx),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSel ? EpColors.accent(ctx) : EpColors.line(ctx),
                              width: isSel ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              BrandLogo(brandId: b.id, size: 36, radius: 10),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  b.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: EpColors.text(ctx),
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: EpColors.card(ctx),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  b.autoCurrency.code,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: EpColors.muted(ctx),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: balanceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Saldo inicial (${selected?.autoCurrency.code ?? 'USD'})',
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: selected == null
                        ? null
                        : () {
                            final b = selected!;
                            final bal = double.tryParse(balanceCtrl.text.replaceAll(',', '.')) ?? 0;
                            ref.read(appStateProvider.notifier).addAccount(
                                  Account(
                                    id: _uuid.v4(),
                                    brandId: b.id,
                                    name: b.name,
                                    subtitle: b.group == 've' ? 'Código ${b.code} · Pago Móvil' : b.autoCurrency.label,
                                    type: b.accountType,
                                    currency: b.autoCurrency,
                                    balance: bal,
                                    colorValue: b.bg.toARGB32(),
                                    iconKey: b.group == 've' ? 'bank' : 'wallet',
                                  ),
                                );
                            Navigator.of(ctx).pop();
                          },
                    child: const Text('Guardar cuenta'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showEditBalance(BuildContext context, WidgetRef ref, Account acc) {
    final ctrl = TextEditingController(text: acc.balance.toStringAsFixed(2));
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(acc.name),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Saldo (${acc.currency.code})'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(appStateProvider.notifier).deleteAccount(acc.id);
              Navigator.of(ctx).pop();
            },
            child: Text('Eliminar', style: TextStyle(color: EpColors.dangerColor(ctx))),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final next = double.tryParse(ctrl.text.replaceAll(',', '.')) ?? acc.balance;
              ref.read(appStateProvider.notifier).updateAccount(acc.copyWith(balance: next));
              Navigator.of(ctx).pop();
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final vesAccounts = data.accounts.where((a) => a.currency == CurrencyCode.ves).toList();
    final intlAccounts = data.accounts.where((a) => a.currency != CurrencyCode.ves).toList();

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
                    Text('Tus billeteras', style: TextStyle(fontSize: 13, color: EpColors.muted(context))),
                    Text(
                      'Cuentas',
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
              FilledButton.icon(
                onPressed: () => _showAddAccountSheet(context, ref),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Agregar'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (vesAccounts.isNotEmpty) ...[
            SectionHeader(title: 'Bolívares (VES)'),
            const SizedBox(height: 8),
            ...vesAccounts.map((a) => _AccountCard(
                  acc: a,
                  hidden: data.hideBalances,
                  eqUsd: CurrencyMath.convert(a.balance, a.currency, CurrencyCode.usd, data.rates, usdReference: data.defaultRateSource),
                  onTap: () => _showEditBalance(context, ref, a),
                )),
            const SizedBox(height: 16),
          ],
          if (intlAccounts.isNotEmpty) ...[
            SectionHeader(title: 'Dólares y cripto'),
            const SizedBox(height: 8),
            ...intlAccounts.map((a) => _AccountCard(
                  acc: a,
                  hidden: data.hideBalances,
                  eqUsd: a.balance,
                  onTap: () => _showEditBalance(context, ref, a),
                )),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: EpColors.card(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: EpColors.line(context)),
            ),
            child: Row(
              children: [
                Text('Total consolidado', style: TextStyle(color: EpColors.muted(context), fontWeight: FontWeight.w600)),
                const Spacer(),
                Text(
                  Formatters.money(notifier.netWorthIn(data.displayCurrency), data.displayCurrency, hidden: data.hideBalances),
                  style: tabular(TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: EpColors.text(context))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  final Account acc;
  final bool hidden;
  final double eqUsd;
  final VoidCallback onTap;

  const _AccountCard({
    required this.acc,
    required this.hidden,
    required this.eqUsd,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: EpColors.card(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: EpColors.line(context)),
          ),
          child: Row(
            children: [
              BrandLogo(brandId: acc.brandId, fallbackName: acc.name, size: 44, radius: 13),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      acc.name,
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: EpColors.text(context)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      acc.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: EpColors.muted(context)),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Formatters.money(acc.balance, acc.currency, hidden: hidden),
                    style: tabular(TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: EpColors.text(context))),
                  ),
                  if (acc.currency == CurrencyCode.ves)
                    Text(
                      '≈ ${Formatters.money(eqUsd, CurrencyCode.usd, hidden: hidden)}',
                      style: tabular(TextStyle(fontSize: 11.5, color: EpColors.muted(context))),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
