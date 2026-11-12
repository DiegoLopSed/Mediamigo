//* Pantalla de carga inicial con aviso médico obligatorio al abrir la app.
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/constants/spacing.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../services/alarm_launch_service.dart';

class HealthDisclaimerGate extends StatefulWidget {
  const HealthDisclaimerGate({super.key, required this.child});

  final Widget child;

  @override
  State<HealthDisclaimerGate> createState() => _HealthDisclaimerGateState();
}

class _HealthDisclaimerGateState extends State<HealthDisclaimerGate> {
  bool _loading = true;
  bool _accepted = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _loading = false);
    });
  }

  void _accept() {
    setState(() => _accepted = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AlarmLaunchService.flushPendingAlarm();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_accepted) return widget.child;

    return Material(
      color: AppColors.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            children: [
              const Spacer(flex: 1),
              Image.asset(
                'assets/icon/app_icon.png',
                width: 120,
                height: 120,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'MediAmigo',
                style: TextStyle(
                  fontSize: AppTypography.titleMax,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (_loading) ...[
                const CircularProgressIndicator(strokeWidth: 4),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Cargando...',
                  style: TextStyle(
                    fontSize: AppTypography.minBody,
                    color: AppColors.textSecondary,
                  ),
                ),
              ] else ...[
                _DisclaimerCard(onAccept: _accept),
              ],
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}

class _DisclaimerCard extends StatelessWidget {
  const _DisclaimerCard({required this.onAccept});

  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: const BorderSide(color: AppColors.primary, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Symbols.medical_services, size: 36, color: AppColors.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Aviso importante',
                    style: TextStyle(
                      fontSize: AppTypography.titleMin,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Jamás automedicarse.',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Ante cualquier problema de salud relacionado con la toma '
              'de sus medicamentos, contacte a su médico de confianza.',
              style: TextStyle(
                fontSize: AppTypography.minBody,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              height: AppSpacing.buttonHeight,
              child: FilledButton(
                onPressed: onAccept,
                child: const Text(
                  'Entiendo, continuar',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
