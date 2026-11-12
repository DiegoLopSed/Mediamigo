//* Indicador visual de etapas (sin «Paso X de Y»).
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class StepProgressBar extends StatelessWidget {
  const StepProgressBar({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.labels,
  });

  final int currentStep;
  final int totalSteps;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < totalSteps; i++) ...[
              _StageChip(
                label: i < labels.length ? labels[i] : '',
                done: i < currentStep,
                active: i == currentStep,
              ),
              if (i < totalSteps - 1)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 5,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        gradient: i < currentStep
                            ? const LinearGradient(
                                colors: [
                                  AppTheme.primary,
                                  AppColors.primaryLight,
                                ],
                              )
                            : null,
                        color: i < currentStep ? null : AppTheme.border,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            labels[currentStep.clamp(0, labels.length - 1)],
            key: ValueKey(currentStep),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                  fontSize: 18,
                ),
          ),
        ),
      ],
    );
  }
}

class _StageChip extends StatelessWidget {
  const _StageChip({
    required this.label,
    required this.done,
    required this.active,
  });

  final String label;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final filled = done || active;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      padding: EdgeInsets.symmetric(
        horizontal: active ? 14 : 10,
        vertical: active ? 10 : 8,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: filled
            ? const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
              )
            : null,
        color: filled ? null : Colors.white,
        border: Border.all(
          color: filled ? AppColors.primary : AppColors.border,
          width: 2,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done
                ? Icons.check_circle
                : active
                    ? Icons.radio_button_checked
                    : Icons.circle_outlined,
            size: 18,
            color: filled ? Colors.white : AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: filled ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
