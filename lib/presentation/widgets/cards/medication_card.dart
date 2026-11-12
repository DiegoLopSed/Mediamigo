import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/constants/spacing.dart';
import '../../../core/theme/colors.dart';
import '../../../models/medication.dart';
import '../../../models/pillbox_compartment.dart';

class MedicationCard extends StatelessWidget {
  const MedicationCard({
    super.key,
    required this.medication,
    required this.onTap,
    this.statusLabel,
    this.statusColor,
    this.trailingIcon = Symbols.alarm,
  });

  final Medication medication;
  final VoidCallback onTap;
  final String? statusLabel;
  final Color? statusColor;
  final IconData trailingIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      label: 'Medicamento ${medication.name}. Toque para ver alarmas.',
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Builder(
                  builder: (context) {
                    final compartment =
                        PillboxCompartment.byLetter(medication.compartmentLetter);
                    return Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: compartment?.color.withValues(alpha: 0.4) ??
                            AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: compartment?.color ?? AppColors.primary,
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: compartment == null
                          ? const Icon(
                              Symbols.medication,
                              size: 32,
                              color: AppColors.primary,
                            )
                          : Text(
                              compartment.letter,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                    );
                  },
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(medication.name, style: theme.textTheme.titleLarge),
                      if (medication.dosage != null) ...[
                        const SizedBox(height: 4),
                        Text(medication.dosage!, style: theme.textTheme.bodyMedium),
                      ],
                      if (medication.compartmentLetter != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Casilla ${PillboxCompartment.byLetter(medication.compartmentLetter)?.label ?? medication.compartmentLetter}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                      if (statusLabel != null) ...[
                        const SizedBox(height: 8),
                        _StatusChip(label: statusLabel!, color: statusColor ?? AppColors.pending),
                      ],
                    ],
                  ),
                ),
                Icon(trailingIcon, size: 36, color: AppColors.secondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
