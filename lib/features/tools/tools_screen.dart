import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/alerts_engine.dart';
import '../../providers/app_state.dart';
import '../settings/categories_screen.dart';
import '../settings/settings_screen.dart';
import '../stats/stats_screen.dart';
import 'debts_screen.dart';
import 'devaluation_screen.dart';
import 'rate_calculator_screen.dart';
import 'shared_expenses_screen.dart';
import 'shopping_list_screen.dart';

class ToolsScreen extends ConsumerWidget {
  final void Function(SpendingAlert alert)? onTestAlert;

  const ToolsScreen({super.key, this.onTestAlert});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appStateProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
        children: [
          Text('Herramientas', style: TextStyle(fontSize: 13, color: EpColors.muted(context))),
          Text(
            'Más',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: EpColors.text(context),
            ),
          ),
          const SizedBox(height: 16),
          _MenuTile(
            icon: Icons.bar_chart_rounded,
            color: EpColors.violet,
            title: 'Estadísticas y consejos',
            subtitle: 'Gráficos, alertas y recomendaciones',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const StatsScreen()),
            ),
          ),
          _MenuTile(
            icon: Icons.calculate_rounded,
            color: EpColors.green,
            title: 'Calculadora de tasas',
            subtitle: 'BCV ${data.rates.bcvUsd.toStringAsFixed(2)} · EUR/USD ${data.rates.eurToUsdRatio.toStringAsFixed(3)} · USDT ${data.rates.usdtP2p.toStringAsFixed(2)}',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const RateCalculatorScreen()),
            ),
          ),
          _MenuTile(
            icon: Icons.trending_down_rounded,
            color: EpColors.amber,
            title: 'Devaluación en bolívares',
            subtitle: 'Impacto en tu saldo actual',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const DevaluationScreen()),
            ),
          ),
          _MenuTile(
            icon: Icons.shopping_cart_outlined,
            color: EpColors.blue,
            title: 'Listas de compras',
            subtitle: '${data.shoppingLists.isEmpty ? 1 : data.shoppingLists.length} listas · pasa a gasto en 1 toque',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ShoppingListScreen()),
            ),
          ),
          _MenuTile(
            icon: Icons.category_outlined,
            color: const Color(0xFF8B5CF6),
            title: 'Categorías',
            subtitle: '${data.categories.where((c) => c.id != 'cat_transfer').length} categorías · crea y edita las tuyas',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CategoriesScreen()),
            ),
          ),
          _MenuTile(
            icon: Icons.handshake_outlined,
            color: const Color(0xFFEC4899),
            title: 'Deudas y préstamos',
            subtitle: 'Lo que te deben y lo que debes',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const DebtsScreen()),
            ),
          ),
          _MenuTile(
            icon: Icons.groups_rounded,
            color: const Color(0xFF14B8A6),
            title: 'Gastos compartidos',
            subtitle: 'Divide salidas entre amigos',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SharedExpensesScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _MenuTile(
            icon: Icons.settings_rounded,
            color: EpColors.muted(context),
            title: 'Configuración',
            subtitle: 'Tema, alertas, notificaciones bancarias y CSV',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SettingsScreen(onTestAlert: onTestAlert),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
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
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: EpColors.text(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: EpColors.muted(context)),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: EpColors.muted(context)),
            ],
          ),
        ),
      ),
    );
  }
}
