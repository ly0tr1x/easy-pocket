import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/backup_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/alerts_engine.dart';
import '../../data/models/enums.dart';
import '../../providers/app_state.dart';
import '../../widgets/brand_logo.dart';

class SettingsScreen extends ConsumerWidget {
  final void Function(SpendingAlert alert)? onTestAlert;

  const SettingsScreen({super.key, this.onTestAlert});

  static const _bankApps = [
    ('0134', 'Banesco'),
    ('0105', 'Mercantil'),
    ('0102', 'BDV'),
    ('0108', 'Provincial'),
    ('0191', 'BNC'),
    ('binance', 'Binance'),
    ('zinli', 'Zinli'),
    ('zelle', 'Zelle'),
    ('paypal', 'PayPal'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
        children: [
          // Apariencia
          _Card(
            title: 'Apariencia',
            children: [
              SegmentedButton<AppThemeMode>(
                segments: const [
                  ButtonSegment(value: AppThemeMode.dark, label: Text('Oscuro')),
                  ButtonSegment(value: AppThemeMode.light, label: Text('Claro')),
                  ButtonSegment(value: AppThemeMode.system, label: Text('Auto')),
                ],
                selected: {data.themeMode},
                onSelectionChanged: (s) => notifier.setThemeMode(s.first),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Alertas de gasto
          _Card(
            title: 'Alertas de gasto',
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activar alertas inteligentes'),
                subtitle: const Text('Avisos cuando superes tu ritmo o límites'),
                value: data.alertsEnabled,
                onChanged: notifier.setAlertsEnabled,
              ),
              if (data.alertsEnabled) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aviso de presupuestos'),
                  value: data.alertOnBudget,
                  onChanged: notifier.setAlertOnBudget,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Gastos sin presupuesto'),
                  value: data.alertOutOfBudget,
                  onChanged: notifier.setAlertOutOfBudget,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Exceso frente a tu ingreso'),
                  value: data.alertOnPace,
                  onChanged: notifier.setAlertOnPace,
                ),
                const SizedBox(height: 6),
                Text('Umbral de aviso', style: TextStyle(fontSize: 12.5, color: EpColors.muted(context))),
                const SizedBox(height: 8),
                Row(
                  children: [70, 80, 90].map((pct) {
                    final active = data.alertThresholdPct == pct;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: GestureDetector(
                          onTap: () => notifier.setAlertThresholdPct(pct),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: active ? EpColors.accent(context) : EpColors.card2(context),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$pct%',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: active ? Colors.white : EpColors.muted(context),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Lectura de notificaciones bancarias (Android)
          _Card(
            title: 'Lectura de notificaciones',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: EpColors.green.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(99),
              ),
              child: const Text(
                'Android',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: EpColors.green),
              ),
            ),
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Detectar pagos automáticamente'),
                subtitle: const Text('Lee avisos de tus bancos y billeteras'),
                value: data.notifEnabled,
                onChanged: notifier.setNotifEnabled,
              ),
              if (data.notifEnabled) ...[
                const SizedBox(height: 4),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'ask', label: Text('Preguntar antes')),
                    ButtonSegment(value: 'auto', label: Text('Anotar directo')),
                  ],
                  selected: {data.notifMode},
                  onSelectionChanged: (s) => notifier.setNotifMode(s.first),
                ),
                const SizedBox(height: 12),
                ..._bankApps.map((pair) {
                  final on = data.notifApps[pair.$1] ?? false;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        BrandLogo(brandId: pair.$1, size: 30, radius: 8),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(pair.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                        Switch(
                          value: on,
                          onChanged: (v) => notifier.toggleNotifApp(pair.$1, v),
                        ),
                      ],
                    ),
                  );
                }),
              ],
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    final demoAlert = const SpendingAlert(
                      id: 'demo_bank_push',
                      severity: AlertSeverity.info,
                      title: 'Pago detectado · Banesco',
                      detail: 'Pago Móvil por Bs. 3.800,00 en Farmatodo',
                    );
                    if (onTestAlert != null) {
                      Navigator.of(context).pop();
                      onTestAlert!(demoAlert);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Pago detectado · Banesco · Bs. 3.800,00')),
                      );
                    }
                  },
                  icon: const Icon(Icons.notifications_active_outlined, size: 18),
                  label: const Text('Probar notificación bancaria'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Sesión y datos
          _Card(
            title: 'Cuenta y datos',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline_rounded),
                title: Text(data.userLabel.isEmpty ? 'Usando sin cuenta' : data.userLabel),
                subtitle: Text(data.authProvider.isEmpty ? 'Todo se guarda en tu dispositivo' : 'Sesión: ${data.authProvider}'),
                trailing: data.authProvider.isNotEmpty
                    ? TextButton(onPressed: notifier.signOut, child: const Text('Salir'))
                    : null,
              ),
              const Divider(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.file_download_outlined),
                title: const Text('Exportar movimientos (CSV)'),
                onTap: () async {
                  final csv = BackupService.transactionsToCsv(
                    transactions: data.transactions,
                    accounts: data.accounts,
                    categories: data.categories,
                  );
                  await BackupService.shareTextFile(
                    filename: 'easy_pocket_movimientos.csv',
                    content: csv,
                    subject: 'Movimientos Easy Pocket',
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.restart_alt_rounded, color: EpColors.dangerColor(context)),
                title: Text('Reiniciar datos de muestra', style: TextStyle(color: EpColors.dangerColor(context))),
                onTap: () async {
                  await notifier.resetAllData();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Datos restaurados.')),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final List<Widget> children;

  const _Card({required this.title, this.trailing, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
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
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: EpColors.text(context)),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}
