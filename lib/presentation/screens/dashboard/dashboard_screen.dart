import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/constants/spacing.dart';
import '../../../core/theme/colors.dart';
import '../../../services/emergency_contact_service.dart';
import '../../providers/app_providers.dart';
import '../../providers/dashboard_state.dart';
import '../../widgets/buttons/app_buttons.dart';
import '../../widgets/cards/medication_card.dart';
import '../../widgets/device/pillbox_status_card.dart';
import '../../widgets/feedback/accessible_dialog.dart';
import '../../widgets/feedback/accessible_snackbar.dart';
import '../../widgets/feedback/mediamigo_loader.dart';
import '../../widgets/layout/section_header.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);

    return dashboard.when(
      loading: () => const Center(
        child: MediAmigoLoader(message: 'Cargando su día…'),
      ),
      error: (_, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            'No se pudo cargar su resumen.',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ),
      ),
      data: (state) => RefreshIndicator(
        onRefresh: () async => ref.invalidate(dashboardProvider),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            GreetingHeader(
              name: state.patientName,
              subtitle: 'Resumen de hoy y pastillero Wi‑Fi',
            ),
            const SizedBox(height: AppSpacing.lg),
            const PillboxStatusCard(),
            const SizedBox(height: AppSpacing.lg),
            _TodaySummaryCard(state: state),
            const SizedBox(height: AppSpacing.lg),
            if (state.nextDoseLabel != null) ...[
              _NextDoseCard(label: state.nextDoseLabel!),
              const SizedBox(height: AppSpacing.lg),
            ],
            EmergencyButton(
              label: 'Avisar a mi familiar',
              onPressed: () => _triggerEmergency(context, state.emergencyPhone),
            ),
            const SizedBox(height: AppSpacing.xl),
            SectionHeader(
              title: 'Medicamentos y casillas',
              subtitle: state.hasMedications
                  ? '${state.medications.length} en su lista · toque para alarmas'
                  : 'Aún no hay medicamentos',
            ),
            if (!state.hasMedications)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    'Abra el menú → Medicamentos para agregar el primero.',
                    style: Theme.of(context).textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ...state.medications.take(3).map(
                    (med) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: MedicationCard(
                        medication: med,
                        onTap: () => context.go('/medications'),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  //! Envía SMS con historial y abre llamada al teléfono registrado en la cuenta.
  Future<void> _triggerEmergency(BuildContext context, String? phone) async {
    if (phone == null || phone.isEmpty) {
      await AccessibleDialog.info(
        context,
        title: 'Sin contacto',
        message: 'Configure su teléfono en Mi cuenta → Configuración.',
      );
      return;
    }

    final confirmed = await AccessibleDialog.confirm(
      context,
      title: 'Avisar a mi familiar',
      message:
          'Se enviará automáticamente un SMS con el reporte de medicamentos '
          'y se marcará al +52 $phone (contacto de emergencia registrado).',
      confirmLabel: 'Avisar ahora',
    );
    if (confirmed != true || !context.mounted) return;

    final result = await EmergencyContactService.instance.notifyFamily();
    if (!context.mounted) return;

    if (!result.success) {
      AccessibleSnackBar.error(context, result.message ?? 'No se pudo avisar.');
      return;
    }

    final parts = <String>[];
    if (result.smsSent) parts.add('SMS enviado');
    if (result.callStarted) parts.add('llamada iniciada');
    final suffix = result.usedFallback
        ? ' (algunas acciones usaron la app del teléfono)'
        : '';
    AccessibleSnackBar.success(
      context,
      'Emergencia: ${parts.join(' y ')}.$suffix',
    );
  }
}

class _TodaySummaryCard extends StatelessWidget {
  const _TodaySummaryCard({required this.state});

  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            ProgressRing(taken: state.takenToday, total: state.totalToday),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Progreso del día', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.sm),
                  _StatRow(
                    icon: Symbols.check_circle,
                    color: AppColors.success,
                    label: 'Tomados: ${state.takenToday}',
                  ),
                  _StatRow(
                    icon: Symbols.schedule,
                    color: AppColors.pending,
                    label: 'Pendientes: ${state.pendingToday}',
                  ),
                  _StatRow(
                    icon: Symbols.error,
                    color: AppColors.missed,
                    label: 'Faltantes: ${state.missedToday}',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge)),
        ],
      ),
    );
  }
}

class _NextDoseCard extends StatelessWidget {
  const _NextDoseCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.primary.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            const Icon(Symbols.alarm, size: 40, color: AppColors.primary),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Próxima toma', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(label, style: Theme.of(context).textTheme.bodyLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
