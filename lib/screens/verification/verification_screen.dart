//* Verificación OTP exclusivamente por SMS (RCS/SMS Masivos o modo local).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/constants/spacing.dart';
import '../../presentation/widgets/layout/standard_page_scaffold.dart';
import '../../services/verification/verification_config.dart';
import '../../services/verification_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/accessible_text_field.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({
    super.key,
    required this.phone,
    required this.onVerified,
  });

  final String phone;
  final VoidCallback onVerified;

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final _codeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _sending = false;
  bool _verifying = false;
  bool _codeSent = false;
  String? _statusMessage;

  String get _subtitle {
    if (VerificationConfig.useLocalDev) {
      return 'Modo de prueba: use el código ${VerificationConfig.devVerificationCode} '
          'después de pulsar enviar.';
    }
    if (VerificationConfig.usesRcsDelivery) {
      return 'Recibirá un código de 6 dígitos por mensaje RCS o SMS.';
    }
    return 'Recibirá un código de 6 dígitos por mensaje SMS.';
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    setState(() {
      _sending = true;
      _statusMessage = null;
    });

    final result = _codeSent
        ? await VerificationService.instance.resendPhoneCode(widget.phone)
        : await VerificationService.instance.sendPhoneCode(widget.phone);

    if (!mounted) return;
    setState(() {
      _sending = false;
      _codeSent = result.success;
      _statusMessage = result.message;
    });

    if (!result.success) {
      _showError(result.message ?? 'Error al enviar código');
      return;
    }

    if (VerificationConfig.useLocalDev && mounted) {
      setState(() {
        _statusMessage =
            'Código de verificación: ${VerificationConfig.devVerificationCode}';
      });
    }
  }

  Future<void> _verifyCode() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _verifying = true);
    final result = await VerificationService.instance.verifyPhoneCode(
      _codeController.text,
      phone: widget.phone,
    );

    if (!mounted) return;
    setState(() => _verifying = false);

    if (result.isVerified) {
      widget.onVerified();
      return;
    }

    _showError(result.message ?? 'Error de verificación');
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 18)),
        backgroundColor: AppTheme.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StandardPageScaffold(
      title: 'Verificar teléfono',
      scrollable: true,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Symbols.phone_android,
              size: AppTheme.iconSize,
              color: AppColors.primary,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Confirme su teléfono',
              style: Theme.of(context).textTheme.headlineLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _subtitle,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, width: 2),
              ),
              child: Row(
                children: [
                  const Icon(Symbols.phone, size: 32, color: AppColors.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      '+52 ${widget.phone}',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            if (VerificationConfig.useLocalDev) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary, width: 2),
                ),
                child: Row(
                  children: [
                    const Icon(Symbols.pin, size: 32, color: AppColors.primary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Código temporal: ${VerificationConfig.devVerificationCode}',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              onPressed: _sending ? null : _sendCode,
              child: _sending
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppTheme.textPrimary,
                      ),
                    )
                  : Text(_codeSent ? 'Reenviar código por SMS' : 'Enviar código por SMS'),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.secondary, width: 2),
                ),
                child: Text(
                  _statusMessage!,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
            if (_codeSent) ...[
              const SizedBox(height: AppSpacing.lg),
              AccessibleTextField(
                label: 'Código de verificación',
                controller: _codeController,
                hint: VerificationConfig.useLocalDev
                    ? VerificationConfig.devVerificationCode
                    : '6 dígitos',
                keyboardType: TextInputType.number,
                validator: Validators.verificationCode,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _verifying ? null : _verifyCode,
                child: _verifying
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Verificar código'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
