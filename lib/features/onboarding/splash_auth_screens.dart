import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/app_state.dart';
import '../../widgets/brand_logo.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const SplashScreen({super.key, required this.onFinished});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..forward();
    Future.delayed(const Duration(milliseconds: 1550), () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EpColors.darkBg,
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.25),
            radius: 0.9,
            colors: [
              EpColors.violet.withValues(alpha: 0.25),
              EpColors.darkBg,
            ],
          ),
        ),
        child: Center(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, _) {
              final t = Curves.easeOutCubic.transform(_ctrl.value);
              return Opacity(
                opacity: (t * 1.4).clamp(0.0, 1.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.scale(
                      scale: 0.86 + (0.14 * t),
                      child: const EasyPocketMark(size: 84, radius: 24),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Easy Pocket',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.0,
                        color: EpColors.darkText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tu dinero claro, en bolívares y dólares',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: EpColors.darkMuted.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: 36),
                    Container(
                      width: 140,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: t.clamp(0.08, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF8B6EFF), Color(0xFF6D4AFF)],
                            ),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class AuthScreen extends ConsumerStatefulWidget {
  final VoidCallback onContinue;

  const AuthScreen({super.key, required this.onContinue});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  String _mode = 'home'; // home | email | phone | otp
  bool _obscure = true;
  bool _register = false;
  String _prefix = '+58';
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _signIn(String provider, String label) async {
    await ref
        .read(appStateProvider.notifier)
        .setAuthSession(provider: provider, label: label);
    widget.onContinue();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: EpColors.bg(context),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.5, -0.85),
            radius: 1.1,
            colors: [
              EpColors.violet.withValues(alpha: dark ? 0.28 : 0.12),
              EpColors.bg(context),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 34, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_mode != 'home')
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: EpColors.card2(context),
                      ),
                      onPressed: () => setState(() => _mode = _mode == 'otp' ? 'phone' : 'home'),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                  ),
                const EasyPocketMark(size: 62, radius: 18),
                const SizedBox(height: 22),
                Text(
                  switch (_mode) {
                    'email' => _register ? 'Crea tu cuenta' : 'Correo y contraseña',
                    'phone' => 'Número de teléfono',
                    'otp' => 'Ingresa el código',
                    _ => 'Inicia sesión',
                  },
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.1,
                    color: EpColors.text(context),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  switch (_mode) {
                    'otp' => 'Enviamos un código de 6 dígitos a $_prefix ${_phoneCtrl.text.trim()}.',
                    _ => 'Tus cuentas, tasas y movimientos siempre contigo.',
                  },
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: EpColors.muted(context),
                  ),
                ),
                const Spacer(),
                if (_mode == 'home') _buildHomeButtons(context),
                if (_mode == 'email') _buildEmailForm(context),
                if (_mode == 'phone') _buildPhoneForm(context),
                if (_mode == 'otp') _buildOtpForm(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHomeButtons(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF111118),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: EpColors.line(context)),
              ),
            ),
            onPressed: () => _signIn('google', 'Cuenta Google'),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('G',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: Color(0xFF4285F4),
                    )),
                SizedBox(width: 10),
                Text('Continuar con Google',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _secondaryBtn(
          context,
          icon: Icons.mail_outline_rounded,
          label: 'Correo y contraseña',
          onTap: () => setState(() => _mode = 'email'),
        ),
        const SizedBox(height: 12),
        _secondaryBtn(
          context,
          icon: Icons.smartphone_rounded,
          label: 'Número de teléfono',
          onTap: () => setState(() => _mode = 'phone'),
        ),
        const SizedBox(height: 14),
        TextButton(
          onPressed: () => _signIn('guest', 'Sin cuenta'),
          child: Text(
            'Continuar sin cuenta',
            style: TextStyle(
              color: EpColors.muted(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _secondaryBtn(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          backgroundColor: EpColors.card2(context),
          foregroundColor: EpColors.text(context),
          side: BorderSide(color: EpColors.line(context)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      ),
    );
  }

  Widget _buildEmailForm(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(hintText: 'tucorreo@ejemplo.com'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _passCtrl,
          obscureText: _obscure,
          decoration: InputDecoration(
            hintText: 'Contraseña',
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: () {
              final email = _emailCtrl.text.trim();
              if (email.isEmpty) return;
              _signIn('email', email);
            },
            child: Text(_register ? 'Crear cuenta' : 'Entrar'),
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _register = !_register),
          child: Text(_register ? 'Ya tengo cuenta' : 'Crear una cuenta nueva'),
        ),
      ],
    );
  }

  Widget _buildPhoneForm(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: EpColors.card2(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: EpColors.line(context)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _prefix,
                  items: const [
                    DropdownMenuItem(value: '+58', child: Text('VE +58')),
                    DropdownMenuItem(value: '+1', child: Text('US +1')),
                    DropdownMenuItem(value: '+34', child: Text('ES +34')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _prefix = v);
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: '412 555 1234'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: () {
              if (_phoneCtrl.text.trim().isEmpty) return;
              setState(() => _mode = 'otp');
            },
            child: const Text('Enviar código'),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpForm(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: _otpCtrl,
          keyboardType: TextInputType.number,
          maxLength: 6,
          textAlign: TextAlign.center,
          style: tabular(const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 10)),
          decoration: const InputDecoration(hintText: '••••••', counterText: ''),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => setState(() => _otpCtrl.text = '482910'),
          child: const Text('Usar código de prueba 482910'),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: () {
              if (_otpCtrl.text.trim().length < 6) return;
              _signIn('phone', '$_prefix ${_phoneCtrl.text.trim()}');
            },
            child: const Text('Verificar y entrar'),
          ),
        ),
      ],
    );
  }
}
