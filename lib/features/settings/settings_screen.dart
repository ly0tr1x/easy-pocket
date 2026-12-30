import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/venezuela_presets.dart';
import '../../core/services/backup_service.dart';
import '../../core/services/security_service.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/enums.dart';
import '../../providers/app_state.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
        children: [
          _GroupTitle('Tasas de cambio (Venezuela)'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.sync_rounded),
                  title: const Text('Actualizar tasas en vivo'),
                  subtitle: Text(
                    'Fuente: ${data.rates.sourceLabel}\n'
                    'BCV: ${Formatters.rate(data.rates.bcvUsd)} · USDT: ${Formatters.rate(data.rates.usdtP2p)}',
                  ),
                  isThreeLine: true,
                  onTap: () async {
                    try {
                      final msg = await notifier.refreshRates();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(msg)));
                      }
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('No se pudo conectar. Revisa tu internet.'),
                          ),
                        );
                      }
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.edit_rounded),
                  title: const Text('Editar tasas manualmente'),
                  subtitle: Text('Tasa manual: ${Formatters.rate(data.rates.manualRate)}'),
                  onTap: () => _showEditRatesDialog(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_download_outlined),
                  title: const Text('URL JSON estático propio (opcional)'),
                  subtitle: Text(
                    data.customRatesUrl.isEmpty
                        ? 'Usando ve.dolarapi.com (gratis)'
                        : data.customRatesUrl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => _showCustomUrlDialog(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _GroupTitle('Apariencia'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SegmentedButton<AppThemeMode>(
                segments: AppThemeMode.values
                    .map((m) => ButtonSegment(value: m, label: Text(m.label)))
                    .toList(),
                selected: {data.themeMode},
                onSelectionChanged: (s) => notifier.setThemeMode(s.first),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _GroupTitle('Seguridad y privacidad (100% local)'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint_rounded),
                  title: const Text('Bloqueo biométrico'),
                  subtitle: const Text('Face ID / huella al abrir la app'),
                  value: data.biometricEnabled,
                  onChanged: (v) async {
                    if (v) {
                      final ok = await ref
                          .read(securityServiceProvider)
                          .canCheckBiometrics();
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Biometría no disponible en este equipo.'),
                          ),
                        );
                        return;
                      }
                    }
                    await notifier.setBiometricEnabled(v);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.pin_outlined),
                  title: const Text('Bloqueo con PIN'),
                  subtitle: const Text('PIN de 4 dígitos guardado cifrado'),
                  value: data.pinEnabled,
                  onChanged: (v) => _togglePin(context, ref, v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _GroupTitle('Respaldos e importación (100% gratis)'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_outline_rounded),
                  title: const Text('Exportar respaldo cifrado (.epb)'),
                  subtitle: const Text(
                    'AES-256 · guárdalo en Google Drive, iCloud o archivos',
                  ),
                  onTap: () => _exportEncrypted(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text('Restaurar respaldo cifrado (.epb)'),
                  onTap: () => _importEncrypted(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.table_chart_outlined),
                  title: const Text('Exportar movimientos CSV (Excel)'),
                  onTap: () async {
                    final csvText = BackupService.transactionsToCsv(
                      transactions: data.transactions,
                      accounts: data.accounts,
                      categories: data.categories,
                    );
                    await BackupService.shareTextFile(
                      filename: 'easy_pocket_movimientos.csv',
                      content: csvText,
                      subject: 'Movimientos Easy Pocket (CSV)',
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.upload_file_rounded),
                  title: const Text('Importar CSV (Wallet / Excel)'),
                  onTap: () => _importCsv(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _GroupTitle('Apoya Easy Pocket (Open Source · MIT)'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.coffee_rounded,
                      color: Color(0xFFD97706)),
                  title: const Text('Buy Me a Coffee'),
                  subtitle: const Text('Donación 100% voluntaria, cero bloqueos'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => launchUrl(
                    Uri.parse(VenezuelaPresets.defaultBuyMeACoffeeUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.code_rounded),
                  title: const Text('Código fuente en GitHub'),
                  subtitle: const Text('Licencia MIT · contribuciones bienvenidas'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => launchUrl(
                    Uri.parse(VenezuelaPresets.defaultRepoUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.ad_units_outlined),
                  title: const Text('Mostrar espacio de banner discreto'),
                  subtitle: const Text(
                    'Opcional. Desactivado por defecto en builds open source.',
                  ),
                  value: data.showAdBanner,
                  onChanged: notifier.setShowAdBanner,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: cs.error),
            onPressed: () => _confirmReset(context, ref),
            icon: const Icon(Icons.delete_forever_rounded),
            label: const Text('Borrar todos los datos locales'),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditRatesDialog(BuildContext context, WidgetRef ref) async {
    final rates = ref.read(appStateProvider).rates;
    final bcvCtrl = TextEditingController(text: rates.bcvUsd.toStringAsFixed(2));
    final eurCtrl = TextEditingController(text: rates.bcvEur.toStringAsFixed(2));
    final usdtCtrl =
        TextEditingController(text: rates.usdtP2p.toStringAsFixed(2));
    final manCtrl =
        TextEditingController(text: rates.manualRate.toStringAsFixed(2));

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar tasas (Bs.)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: bcvCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'BCV USD'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: eurCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'BCV EUR'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: usdtCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'USDT P2P'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: manCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Tasa manual'),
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
              ref.read(appStateProvider.notifier).updateManualRates(
                    bcvUsd: double.tryParse(bcvCtrl.text.replaceAll(',', '.')),
                    bcvEur: double.tryParse(eurCtrl.text.replaceAll(',', '.')),
                    usdtP2p:
                        double.tryParse(usdtCtrl.text.replaceAll(',', '.')),
                    manualRate:
                        double.tryParse(manCtrl.text.replaceAll(',', '.')),
                  );
              Navigator.of(ctx).pop();
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCustomUrlDialog(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController(
      text: ref.read(appStateProvider).customRatesUrl,
    );
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('URL JSON de tasas'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'URL HTTPS (vacío = ve.dolarapi.com)',
            hintText: VenezuelaPresets.defaultRepoRatesUrl,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(appStateProvider.notifier).setCustomRatesUrl(ctrl.text);
              Navigator.of(ctx).pop();
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _togglePin(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final sec = ref.read(securityServiceProvider);
    final notifier = ref.read(appStateProvider.notifier);
    if (!enable) {
      await sec.clearPin();
      await notifier.setPinEnabled(false);
      return;
    }
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Definir PIN (4 dígitos)'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          obscureText: true,
          maxLength: 6,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'PIN'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              final pin = ctrl.text.trim();
              if (pin.length < 4) return;
              await sec.savePin(pin);
              await notifier.setPinEnabled(true);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Activar'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportEncrypted(BuildContext context, WidgetRef ref) async {
    final passCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clave del respaldo'),
        content: TextField(
          controller: passCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Contraseña (mín. 4 caracteres)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              final pass = passCtrl.text;
              if (pass.length < 4) return;
              final json =
                  ref.read(appStateProvider.notifier).exportPlainJson();
              Navigator.of(ctx).pop();
              await BackupService.shareEncryptedBackup(
                plainJson: json,
                passphrase: pass,
              );
            },
            child: const Text('Exportar'),
          ),
        ],
      ),
    );
  }

  Future<void> _importEncrypted(BuildContext context, WidgetRef ref) async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty || files.first.path == null) return;
    final raw = await File(files.first.path!).readAsString();
    if (!context.mounted) return;
    final passCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Contraseña del respaldo'),
        content: TextField(
          controller: passCtrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Contraseña'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final plain = SecurityService.decryptWithPassphrase(
                  raw,
                  passCtrl.text,
                );
                await ref
                    .read(appStateProvider.notifier)
                    .restoreFromJson(plain);
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Respaldo restaurado.')),
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
  }

  Future<void> _importCsv(BuildContext context, WidgetRef ref) async {
    final data = ref.read(appStateProvider);
    if (data.accounts.isEmpty) return;
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt'],
    );
    if (files.isEmpty || files.first.path == null) return;
    final raw = await File(files.first.path!).readAsString();
    final txs = BackupService.parseCsvTransactions(
      rawCsv: raw,
      fallbackAccountId: data.accounts.first.id,
      fallbackCategoryId: 'cat_market',
      fallbackRate: data.rates.bcvUsd,
    );
    if (txs.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se encontraron movimientos válidos en el CSV.'),
          ),
        );
      }
      return;
    }
    await ref.read(appStateProvider.notifier).importTransactionsBulk(txs);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${txs.length} movimientos importados.')),
      );
    }
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Borrar todos los datos?'),
        content: const Text(
          'Esta acción elimina los registros locales cifrados en este dispositivo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await ref.read(appStateProvider.notifier).resetAllData();
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Borrar todo'),
          ),
        ],
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  final String text;
  const _GroupTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}
