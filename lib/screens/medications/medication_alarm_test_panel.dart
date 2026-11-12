//* Panel para probar la alarma del medicamento (embebido en la pantalla de alarmas).
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/constants/spacing.dart';
import '../../core/theme/colors.dart';
import '../../models/medication.dart';

class MedicationAlarmTestPanel extends StatelessWidget {
  const MedicationAlarmTestPanel({
    super.key,
    required this.medication,
    required this.onTest,
    this.isLoading = false,
  });

  final Medication medication;
  final VoidCallback onTest;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            side: const BorderSide(color: AppColors.primary, width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                const Icon(
                  Symbols.notifications_active,
                  size: 64,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Probar alarma',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  medication.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (medication.dosage != null &&
                    medication.dosage!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    medication.dosage!,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const _InfoStep(
          icon: Symbols.volume_up,
          text: 'Suba el volumen de ALARMA del teléfono.',
        ),
        const SizedBox(height: AppSpacing.sm),
        const _InfoStep(
          icon: Symbols.touch_app,
          text: 'Toque el botón de abajo. Sonará como un despertador.',
        ),
        const SizedBox(height: AppSpacing.sm),
        const _InfoStep(
          icon: Symbols.smartphone,
          text: 'Verá la pantalla grande, igual que cuando suene de verdad.',
        ),
        const SizedBox(height: AppSpacing.xl),
        SizedBox(
          height: AppSpacing.buttonHeightLarge,
          child: FilledButton.icon(
            onPressed: isLoading ? null : onTest,
            icon: isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Symbols.volume_up, size: 32),
            label: Text(
              isLoading ? 'Preparando…' : 'Probar alarma ahora',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Esta prueba no registra ninguna toma ni modifica sus alarmas.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _InfoStep extends StatelessWidget {
  const _InfoStep({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 24, color: Colors.white),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
