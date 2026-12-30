import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/utils/alerts_engine.dart';
import 'data/models/enums.dart';
import 'features/accounts/accounts_screen.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/splash_auth_screens.dart';
import 'features/planning/planning_screen.dart';
import 'features/tools/tools_screen.dart';
import 'providers/app_state.dart';
import 'widgets/transaction_sheet.dart';

class EasyPocketApp extends ConsumerStatefulWidget {
  const EasyPocketApp({super.key});

  @override
  ConsumerState<EasyPocketApp> createState() => _EasyPocketAppState();
}

class _EasyPocketAppState extends ConsumerState<EasyPocketApp> {
  bool _showSplash = true;
  bool _showAuth = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(appStateProvider.notifier).initialize());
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
      home: _showSplash
          ? SplashScreen(
              onFinished: () {
                setState(() {
                  _showSplash = false;
                  _showAuth = ref.read(appStateProvider).authProvider.isEmpty;
                });
              },
            )
          : _showAuth
              ? AuthScreen(onContinue: () => setState(() => _showAuth = false))
              : const MainShell(),
    );
  }
}

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _tab = 0;
  SpendingAlert? _bannerAlert;
  Timer? _bannerTimer;

  @override
  void dispose() {
    _bannerTimer?.cancel();
    super.dispose();
  }

  void _showAlertBanner(SpendingAlert alert) {
    _bannerTimer?.cancel();
    setState(() => _bannerAlert = alert);
    _bannerTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _bannerAlert = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final screens = [
      HomeScreen(
        onNavigateTab: (i) => setState(() => _tab = i),
        onShowAlertBanner: _showAlertBanner,
      ),
      const AccountsScreen(),
      const PlanningScreen(),
      ToolsScreen(onTestAlert: _showAlertBanner),
    ];

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(index: _tab, children: screens),

          // Floating glass 4-tab bar + glowing violet '+' FAB
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).padding.bottom + 12,
            child: Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        height: 62,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: (dark ? const Color(0xFF16161F) : Colors.white)
                              .withValues(alpha: dark ? 0.84 : 0.88),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: EpColors.line(context)),
                        ),
                        child: Row(
                          children: [
                            _NavItem(
                              icon: Icons.home_rounded,
                              label: 'Inicio',
                              active: _tab == 0,
                              onTap: () => setState(() => _tab = 0),
                            ),
                            _NavItem(
                              icon: Icons.account_balance_wallet_outlined,
                              label: 'Cuentas',
                              active: _tab == 1,
                              onTap: () => setState(() => _tab = 1),
                            ),
                            _NavItem(
                              icon: Icons.schedule_rounded,
                              label: 'Plan',
                              active: _tab == 2,
                              onTap: () => setState(() => _tab = 2),
                            ),
                            _NavItem(
                              icon: Icons.more_horiz_rounded,
                              label: 'Más',
                              active: _tab == 3,
                              onTap: () => setState(() => _tab = 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => showTransactionSheet(
                    context,
                    onAlert: _showAlertBanner,
                  ),
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF8B6EFF), Color(0xFF6D4AFF)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: EpColors.violet.withValues(alpha: 0.45),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
                  ),
                ),
              ],
            ),
          ),

          // Slide-down alert / bank notification banner
          if (_bannerAlert != null)
            Positioned(
              left: 16,
              right: 16,
              top: MediaQuery.of(context).padding.top + 8,
              child: Material(
                color: Colors.transparent,
                child: GestureDetector(
                  onTap: () => setState(() => _bannerAlert = null),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: (dark ? const Color(0xFF1A1A26) : Colors.white)
                              .withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _bannerAlert!.severity == AlertSeverity.critical
                                ? EpColors.dangerColor(context)
                                : EpColors.accent(context),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.notifications_active_rounded,
                              color: _bannerAlert!.severity == AlertSeverity.critical
                                  ? EpColors.dangerColor(context)
                                  : EpColors.accent(context),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _bannerAlert!.title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      color: EpColors.text(context),
                                    ),
                                  ),
                                  Text(
                                    _bannerAlert!.detail,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12, color: EpColors.muted(context)),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.close_rounded, size: 18, color: EpColors.muted(context)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          decoration: BoxDecoration(
            color: active
                ? EpColors.accent(context).withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: active ? EpColors.accent(context) : EpColors.muted(context),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? EpColors.text(context) : EpColors.muted(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
