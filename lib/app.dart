import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'data/models/enums.dart';
import 'features/accounts/accounts_screen.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/lock_screen.dart';
import 'features/planning/planning_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/tools/tools_screen.dart';
import 'providers/app_state.dart';
import 'widgets/transaction_sheet.dart';

class EasyPocketApp extends ConsumerStatefulWidget {
  const EasyPocketApp({super.key});

  @override
  ConsumerState<EasyPocketApp> createState() => _EasyPocketAppState();
}

class _EasyPocketAppState extends ConsumerState<EasyPocketApp> {
  bool _initialized = false;
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await ref.read(appStateProvider.notifier).initialize();
    final data = ref.read(appStateProvider);
    setState(() {
      _initialized = true;
      _unlocked = !(data.biometricEnabled || data.pinEnabled);
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appStateProvider);
    final themeMode = switch (data.themeMode) {
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
      AppThemeMode.system => ThemeMode.system,
    };

    return MaterialApp(
      title: 'Easy Pocket',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: !_initialized
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : !_unlocked
              ? LockScreen(onUnlocked: () => setState(() => _unlocked = true))
              : const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        onNavigateTab: (i) => setState(() => _index = i),
        onOpenSettings: _openSettings,
      ),
      const AccountsScreen(),
      const PlanningScreen(),
      const ToolsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Registrar movimiento',
        onPressed: () => showTransactionSheet(context),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Cuentas',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Planes',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Herramientas',
          ),
        ],
      ),
    );
  }
}
