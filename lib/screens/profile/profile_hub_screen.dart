//* Panel principal de cuenta: resumen, configuración e historial.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_info.dart';
import '../../core/constants/spacing.dart';
import '../../core/routing/app_routes.dart';
import '../../models/account_profile.dart';
import '../../models/medication_history_summary.dart';
import '../../services/device/pillbox_config_service.dart';
import '../../services/emergency_contact_service.dart';
import '../../services/intake_service.dart';
import '../../services/profile_service.dart';
import '../../presentation/widgets/feedback/accessible_dialog.dart';
import '../../presentation/widgets/feedback/accessible_snackbar.dart';
import '../../theme/app_theme.dart';

class ProfileHubScreen extends StatefulWidget {
  const ProfileHubScreen({super.key});

  @override
  State<ProfileHubScreen> createState() => _ProfileHubScreenState();
}

class _ProfileHubScreenState extends State<ProfileHubScreen> {
  AccountProfile? _profile;
  MedicationHistorySummary? _summary;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = await ProfileService.instance.getCurrentProfile();
    final summary = await IntakeService.instance.getSummary();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _summary = summary;
      _loading = false;
    });
  }

  Future<void> _openSettings() async {
    final updated = await context.push<bool>('/profile/settings');
    if (updated == true) await _load();
  }

  void _openHistory() {
    context.go('/history');
  }

  void _openAppInfo() {
    context.push(AppRoutes.appInfo);
  }

  Future<void> _openPillbox() async {
    final paired = await PillboxConfigService.instance.hasPairedOnce();
    if (!mounted) return;
    await context.push(
      paired ? AppRoutes.pillboxSetup : AppRoutes.pillboxPair,
    );
  }

  Future<void> _notifyEmergency() async {
    final phone = _profile?.familyMember.phone;
    if (phone == null || phone.isEmpty) return;

    final confirmed = await AccessibleDialog.confirm(
      context,
      title: 'Avisar a mi familiar',
      message:
          'Se enviará automáticamente un SMS con el reporte de medicamentos '
          'y se marcará al +52 $phone.',
      confirmLabel: 'Avisar ahora',
    );
    if (confirmed != true || !mounted) return;

    final result = await EmergencyContactService.instance.notifyFamily();
    if (!mounted) return;

    if (!result.success) {
      AccessibleSnackBar.error(context, result.message ?? 'No se pudo avisar.');
      return;
    }

    final parts = <String>[];
    if (result.smsSent) parts.add('SMS enviado');
    if (result.callStarted) parts.add('llamada iniciada');
    AccessibleSnackBar.success(
      context,
      'Emergencia: ${parts.join(' y ')}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 4));
    }

    if (_profile == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.screenPadding),
          child: Text(
            'No se encontró el perfil de la cuenta.',
            style: TextStyle(fontSize: 20),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Icon(Icons.account_circle, size: AppTheme.iconSize, color: AppTheme.primary),
          const SizedBox(height: AppSpacing.md),
          Text(
            _profile!.familyMember.name,
            style: Theme.of(context).textTheme.headlineLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Paciente: ${_profile!.patient.name}',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.error, width: 2),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _notifyEmergency,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.emergency, size: 36, color: AppTheme.error),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Contacto de emergencia',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            Text(
                              '+52 ${_profile!.familyMember.phone}',
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tocar para enviar SMS con historial y llamar',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 32),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (_summary != null) _SummaryGrid(summary: _summary!),
          const SizedBox(height: AppSpacing.xl),
          _HubTile(
            icon: Icons.settings,
            title: 'Configuración del perfil',
            subtitle: 'Teléfono, datos del paciente y contraseña',
            onTap: _openSettings,
          ),
          const SizedBox(height: AppSpacing.sm),
          _HubTile(
            icon: Icons.history,
            title: 'Historial de medicamentos',
            subtitle: 'Registro de tomas correctas y dosis faltantes',
            onTap: _openHistory,
          ),
          const SizedBox(height: AppSpacing.sm),
          _HubTile(
            icon: Icons.medication_liquid,
            title: 'Mi pastillero',
            subtitle: 'Vincular, probar casillas y controlar el equipo',
            onTap: _openPillbox,
          ),
          const SizedBox(height: AppSpacing.sm),
          _HubTile(
            icon: Icons.info_outline,
            title: 'Acerca de MediAmigo',
            subtitle: 'Información, características y versión ${AppInfo.versionDisplay}',
            onTap: _openAppInfo,
          ),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.summary});

  final MedicationHistorySummary summary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Resumen',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Cargados',
                value: '${summary.medicationCount}',
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Tomados',
                value: '${summary.takenCount}',
                color: AppTheme.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Faltantes',
                value: '${summary.missedCount}',
                color: AppTheme.error,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Pendientes',
                value: '${summary.pendingCount}',
                color: AppTheme.border,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(color: color),
          ),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border, width: 2),
          ),
          child: Row(
            children: [
              Icon(icon, size: 40, color: AppTheme.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 36),
            ],
          ),
        ),
      ),
    );
  }
}
