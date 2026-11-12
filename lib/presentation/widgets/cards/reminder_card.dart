import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/constants/spacing.dart';
import '../../../core/theme/colors.dart';

class ReminderCard extends StatelessWidget {
  const ReminderCard({
    super.key,
    required this.timeLabel,
    required this.medicationName,
    required this.daysLabel,
    this.enabled = true,
    this.onTap,
  });

  final String timeLabel;
  final String medicationName;
  final String daysLabel;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: onTap != null,
      label: 'Recordatorio $timeLabel para $medicationName',
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: (enabled ? AppColors.secondary : AppColors.textSecondary)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Symbols.alarm,
                    size: 32,
                    color: enabled ? AppColors.secondary : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(timeLabel, style: theme.textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text(medicationName, style: theme.textTheme.bodyLarge),
                      Text(daysLabel, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
                Icon(
                  enabled ? Symbols.notifications : Symbols.notifications_off,
                  size: 32,
                  color: enabled ? AppColors.primary : AppColors.border,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
