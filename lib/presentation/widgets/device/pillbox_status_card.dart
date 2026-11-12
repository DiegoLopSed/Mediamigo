//* Tarjeta de estado del pastillero — visible en inicio y medicamentos.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/constants/spacing.dart';
import '../../../core/theme/colors.dart';
import '../../navigation/pillbox_navigation.dart';
import '../../providers/pillbox_status_provider.dart';

class PillboxStatusCard extends ConsumerWidget {
  const PillboxStatusCard({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(pillboxStatusProvider);

    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (status) {
        final Color accent;
        final IconData icon;
        final String title;
        final String subtitle;

        if (!status.configured) {
          accent = AppColors.medicalAccent;
          icon = Symbols.link_off;
          title = 'Pastillero sin vincular';
          subtitle = 'Toque para unir el pastillero a este celular';
        } else if (!status.enabled) {
          accent = AppColors.textSecondary;
          icon = Symbols.power_settings_new;
          title = 'Pastillero desactivado';
          subtitle = 'Toque para activarlo en configuración';
        } else {
          accent = AppColors.primary;
          icon = Symbols.wifi;
          title = 'Pastillero listo';
          subtitle = 'Casillas A–H listas para sus alarmas';
        }

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => openPillboxFlow(context, ref),
            borderRadius: BorderRadius.circular(16),
            child: Ink(
              padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    accent.withValues(alpha: 0.14),
                    AppColors.card,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: accent, width: 2.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: compact ? 48 : 56,
                    height: compact ? 48 : 56,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, size: compact ? 28 : 32, color: accent),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: compact ? 18 : 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: compact ? 15 : 16,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 32, color: accent),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
