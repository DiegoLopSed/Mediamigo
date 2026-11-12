//* Pantalla de inicio: login por teléfono o creación de cuenta con animaciones.
//? Dependencias: AuthService, StandardPageScaffold, slidePageRoute.
//! Login solo por teléfono; la verificación es exclusivamente SMS.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/spacing.dart';
import '../../core/routing/slide_page_route.dart';
import '../../presentation/widgets/layout/standard_page_scaffold.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/accessible_text_field.dart';
import '../../widgets/mexico_phone_field.dart';
import '../registration/registration_screen.dart';

enum _AuthMode { login, register }

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  _AuthMode _mode = _AuthMode.login;
  bool _obscurePassword = true;
  bool _loading = false;
  bool _hasAccount = false;
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _checkAccount();
  }

  Future<void> _checkAccount() async {
    final hasAccount = await AuthService.instance.hasAccount();
    if (!mounted) return;
    setState(() {
      _hasAccount = hasAccount;
      if (!hasAccount) _mode = _AuthMode.register;
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _setMode(_AuthMode mode) {
    if (_mode == mode) return;
    setState(() => _mode = mode);
    _animController.forward(from: 0);
  }

  Future<void> _login() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _loading = true);

    final result = await AuthService.instance.login(
      identifier: _phoneController.text.trim(),
      password: _passwordController.text,
      method: LoginMethod.phone,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result.success) {
      context.go('/dashboard');
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.message ?? 'No se pudo iniciar sesión',
          style: const TextStyle(fontSize: 18),
        ),
        backgroundColor: AppTheme.error,
      ),
    );
  }

  Future<void> _goToRegistration() async {
    if (_hasAccount) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Cuenta existente', style: TextStyle(fontSize: 22)),
          content: const Text(
            'Ya hay una cuenta en este dispositivo. Si crea una nueva, '
            'se borrarán los medicamentos y datos actuales.',
            style: TextStyle(fontSize: 18),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
              child: const Text('Reemplazar cuenta'),
            ),
          ],
        ),
      );

      if (replace != true || !mounted) return;
      await AuthService.instance.deleteLocalAccount();
      if (!mounted) return;
      setState(() => _hasAccount = false);
    }

    if (!mounted) return;
    await Navigator.of(context).push<void>(
      slidePageRoute(page: const RegistrationScreen()),
    );
    await _checkAccount();
  }

  @override
  Widget build(BuildContext context) {
    return StandardPageScaffold(
      scrollable: true,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Hero(
                tag: 'app-logo',
                child: Image.asset(
                  'assets/icon/app_icon.png',
                  width: AppTheme.iconSize,
                  height: AppTheme.iconSize,
                  semanticLabel: 'Logo de MediAmigo',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'MediAmigo',
              style: Theme.of(context).textTheme.headlineLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _hasAccount
                  ? 'Gestione medicamentos con recordatorios y alertas'
                  : 'Bienvenido. Cree su cuenta para comenzar',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            if (_hasAccount) _buildModeToggle(),
            const SizedBox(height: AppSpacing.lg),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.08, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: _mode == _AuthMode.login && _hasAccount
                  ? _buildLoginForm(key: const ValueKey('login'))
                  : _buildRegisterPanel(key: const ValueKey('register')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeToggle() {
    return SegmentedButton<_AuthMode>(
      segments: const [
        ButtonSegment(
          value: _AuthMode.login,
          icon: Icon(Icons.login, size: 24),
          label: Text('Iniciar sesión', style: TextStyle(fontSize: 18)),
        ),
        ButtonSegment(
          value: _AuthMode.register,
          icon: Icon(Icons.person_add, size: 24),
          label: Text('Crear cuenta', style: TextStyle(fontSize: 18)),
        ),
      ],
      selected: {_mode},
      onSelectionChanged: (set) => _setMode(set.first),
      style: ButtonStyle(
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildLoginForm({required Key key}) {
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Inicie sesión con su teléfono', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: AppSpacing.md),
        MexicoPhoneField(controller: _phoneController),
        const SizedBox(height: AppSpacing.lg),
        AccessibleTextField(
          label: 'Contraseña',
          controller: _passwordController,
          obscureText: _obscurePassword,
          validator: Validators.password,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _login(),
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword ? Icons.visibility : Icons.visibility_off,
              size: 28,
            ),
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        ElevatedButton(
          onPressed: _loading ? null : _login,
          child: _loading
              ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                )
              : const Text('Iniciar sesión'),
        ),
      ],
    );
  }

  Widget _buildRegisterPanel({required Key key}) {
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 2),
          ),
          child: Column(
            children: [
              Icon(Icons.family_restroom, size: 56, color: AppColors.primary),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Crear cuenta familiar',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Registre al paciente y su teléfono. '
                'Verificaremos su número por SMS.',
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton.icon(
          onPressed: _goToRegistration,
          icon: const Icon(Icons.arrow_forward, size: 28),
          label: Text(_hasAccount ? 'Crear otra cuenta' : 'Comenzar registro'),
        ),
        if (_hasAccount) ...[
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: () => _setMode(_AuthMode.login),
            child: const Text('Ya tengo cuenta — iniciar sesión'),
          ),
        ],
      ],
    );
  }
}
