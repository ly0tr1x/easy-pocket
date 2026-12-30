import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../providers/app_state.dart';
import 'debts_screen.dart';
import 'devaluation_screen.dart';
import 'rate_calculator_screen.dart';
import 'shared_expenses_screen.dart';
import 'shopping_list_screen.dart';

class ToolsScreen extends ConsumerWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appStateProvider);
    final items = [
      _ToolEntry(
        icon: Icons.calculate_rounded,
        color: const Color(0xFF0F766E),
        title: 'Calculadora de tasas',
        subtitle:
            'BCV ${Formatters.rate(data.rates.bcvUsd)} · USDT ${Formatters.rate(data.rates.usdtP2p)} · WhatsApp',
        builder: (_) => const RateCalculatorScreen(),
      ),
      _ToolEntry(
        icon: Icons.show_chart_rounded,
        color: const Color(0xFFDC2626),
        title: 'Monitor de devaluación (Bs.)',
        subtitle: 'Pérdida de poder adquisitivo y curva BCV vs. USDT',
        builder: (_) => const DevaluationScreen(),
      ),
      _ToolEntry(
        icon: Icons.handshake_outlined,
        color: const Color(0xFF2563EB),
        title: 'Deudas ("Me deben / Debo")',
        subtitle:
            '${data.debts.where((d) => !d.isSettled).length} pendiente(s) con abonos parciales',
        builder: (_) => const DebtsScreen(),
      ),
      _ToolEntry(
        icon: Icons.shopping_basket_outlined,
        color: const Color(0xFFD97706),
        title: 'Lista de mercado',
        subtitle:
            '${data.shoppingList.length} ítem(s) en Bs. y USD listos para registrar',
        builder: (_) => const ShoppingListScreen(),
      ),
      _ToolEntry(
        icon: Icons.groups_rounded,
        color: const Color(0xFF7C3AED),
        title: 'Gastos compartidos',
        subtitle:
            '${data.sharedGroups.length} grupo(s) · sin cuenta ni servidor',
        builder: (_) => const SharedExpensesScreen(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Herramientas')),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, idx) {
          final e = items[idx];
          return Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: CircleAvatar(
                backgroundColor: e.color.withValues(alpha: 0.14),
                child: Icon(e.icon, color: e.color),
              ),
              title: Text(
                e.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(e.subtitle, style: const TextStyle(fontSize: 12)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: e.builder),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ToolEntry {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final WidgetBuilder builder;

  const _ToolEntry({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.builder,
  });
}
