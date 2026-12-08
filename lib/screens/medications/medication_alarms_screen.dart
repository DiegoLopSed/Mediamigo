//* Configuración de alarmas, registro de toma y prueba de sonido por medicamento.
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/constants/spacing.dart';
import '../../models/medication.dart';
import '../../models/medication_alarm.dart';
import '../../presentation/widgets/feedback/mediamigo_loader.dart';
import '../../services/alarm_launch_service.dart';
import '../../services/database_service.dart';
import '../../services/intake_service.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';
import 'medication_alarm_test_panel.dart';

class MedicationAlarmsScreen extends StatefulWidget {
  const MedicationAlarmsScreen({super.key, required this.medication});

  final Medication medication;

  @override
  State<MedicationAlarmsScreen> createState() => _MedicationAlarmsScreenState();
}

class _MedicationAlarmsScreenState extends State<MedicationAlarmsScreen> {
  final _db = DatabaseService.instance;

  late Medication _medication;
  List<MedicationAlarm> _alarms = [];
  bool _loading = true;
  bool _saving = false;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    _medication = widget.medication;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);

    var medication = widget.medication;
    if (medication.id != null) {
      final fresh = await _db.getMedicationById(medication.id!);
      if (fresh != null) medication = fresh;
    }

    final medicationId = medication.id;
    if (medicationId == null) {
      if (!mounted) return;
      setState(() {
        _medication = medication;
        _alarms = [];
        _loading = false;
      });
      return;
    }

    final alarms = await _db.getAlarmsForMedication(medicationId);
    if (!mounted) return;
    setState(() {
      _medication = medication;
      _alarms = alarms;
      _loading = false;
    });
  }

  Future<void> _addAlarm() async {
    final medicationId = _medication.id;
    if (medicationId == null) {
      _showError('Guarde el medicamento antes de configurar alarmas.');
      return;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
      helpText: 'Hora del recordatorio',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)),
          child: child!,
        );
      },
    );
    if (time == null || !mounted) return;

    final timeError = Validators.alarmTime(time.hour, time.minute);
    if (timeError != null) {
      _showError(timeError);
      return;
    }

    final days = await _pickDays();
    if (days == null || days.isEmpty || !mounted) return;

    setState(() => _saving = true);

    try {
      final notificationId = await _db.nextNotificationId();
      final alarm = MedicationAlarm(
        medicationId: medicationId,
        hour: time.hour,
        minute: time.minute,
        daysOfWeek: days,
        notificationId: notificationId,
      );

      final id = await _db.insertAlarm(alarm);
      final saved = MedicationAlarm(
        id: id,
        medicationId: alarm.medicationId,
        hour: alarm.hour,
        minute: alarm.minute,
        daysOfWeek: alarm.daysOfWeek,
        notificationId: alarm.notificationId,
      );

      if (!mounted) return;
      await NotificationService.instance.ensurePermissions(context: context);

      final scheduleError = await NotificationService.instance.scheduleAlarm(
        alarm: saved,
        medicationName: _medication.name,
        medicationId: _medication.id,
        dosage: _medication.dosage,
      );

      if (!mounted) return;
      await _loadData();

      if (scheduleError != null) {
        _showError('Alarma guardada, pero $scheduleError');
        if (mounted) {
          NotificationService.instance.showPermissionSnackBar(context);
        }
      } else {
        final next = NotificationService.instance.nextFireLabel(saved);
        _showSuccess(
          next == null
              ? 'Alarma guardada: ${saved.timeLabel}'
              : 'Alarma guardada. Próxima: $next',
        );
      }
    } catch (_) {
      if (mounted) _showError('No se pudo guardar la alarma. Intente de nuevo.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _testAlarm() async {
    if (!mounted) return;
    setState(() => _testing = true);

    try {
      await NotificationService.instance.ensurePermissions(context: context);

      final med = _medication;
      final error = await NotificationService.instance.previewAlarm(
        medicationName: med.name,
        medicationId: med.id,
        dosage: med.dosage,
      );

      if (!mounted) return;
      if (error != null) {
        _showError(error);
        return;
      }

      AlarmLaunchService.showRingScreen(
        medicationName: med.name,
        medicationId: med.id,
        dosage: med.dosage,
        isPreview: true,
        notificationId: 99999,
      );
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _editAlarm(MedicationAlarm alarm) async {
    final medicationId = _medication.id;
    if (medicationId == null || alarm.id == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: alarm.hour, minute: alarm.minute),
      helpText: 'Editar hora',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)),
          child: child!,
        );
      },
    );
    if (time == null || !mounted) return;

    final timeError = Validators.alarmTime(time.hour, time.minute);
    if (timeError != null) {
      _showError(timeError);
      return;
    }

    final days = await _pickDays(initialDays: alarm.daysOfWeek);
    if (days == null || days.isEmpty || !mounted) return;

    setState(() => _saving = true);

    try {
      await NotificationService.instance.cancelAlarm(alarm);

      final updated = MedicationAlarm(
        id: alarm.id,
        medicationId: alarm.medicationId,
        hour: time.hour,
        minute: time.minute,
        daysOfWeek: days,
        enabled: alarm.enabled,
        notificationId: alarm.notificationId,
      );

      await _db.updateAlarm(updated);

      if (updated.enabled) {
        if (!mounted) return;
        await NotificationService.instance.ensurePermissions(context: context);
        final error = await NotificationService.instance.scheduleAlarm(
          alarm: updated,
          medicationName: _medication.name,
          medicationId: _medication.id,
          dosage: _medication.dosage,
        );
        if (error != null && mounted) _showError(error);
      }

      await _loadData();
      if (mounted) _showSuccess('Alarma actualizada: ${updated.timeLabel}');
    } catch (_) {
      if (mounted) _showError('No se pudo actualizar la alarma.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<List<int>?> _pickDays({List<int>? initialDays}) async {
    final selected = <int>{...(initialDays ?? [1, 2, 3, 4, 5, 6, 7])};
    return showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Días de la semana',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ...List.generate(7, (index) {
                    final day = index + 1;
                    return CheckboxListTile(
                      value: selected.contains(day),
                      activeColor: AppColors.primary,
                      onChanged: (checked) {
                        setSheetState(() {
                          if (checked == true) {
                            selected.add(day);
                          } else {
                            selected.remove(day);
                          }
                        });
                      },
                      title: Text(
                        MedicationAlarm.dayLabels[index],
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      contentPadding: EdgeInsets.zero,
                    );
                  }),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton(
                    onPressed: selected.isEmpty
                        ? null
                        : () => Navigator.pop(context, selected.toList()..sort()),
                    child: const Text('Guardar días'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _toggleAlarm(MedicationAlarm alarm, bool enabled) async {
    await _db.updateAlarmEnabled(alarm.id!, enabled);
    final updated = MedicationAlarm(
      id: alarm.id,
      medicationId: alarm.medicationId,
      hour: alarm.hour,
      minute: alarm.minute,
      daysOfWeek: alarm.daysOfWeek,
      enabled: enabled,
      notificationId: alarm.notificationId,
    );

    if (enabled) {
      if (!mounted) return;
      await NotificationService.instance.ensurePermissions(context: context);
      final error = await NotificationService.instance.scheduleAlarm(
        alarm: updated,
        medicationName: _medication.name,
        medicationId: _medication.id,
        dosage: _medication.dosage,
      );
      if (error != null && mounted) _showError(error);
    } else {
      await NotificationService.instance.cancelAlarm(updated);
    }
    await _loadData();
  }

  Future<void> _deleteAlarm(MedicationAlarm alarm) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar alarma'),
        content: Text(
          '¿Eliminar la alarma de las ${alarm.timeLabel}?',
          style: const TextStyle(fontSize: 18),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await NotificationService.instance.cancelAlarm(alarm);
    await _db.deleteAlarm(alarm.id!);
    await _loadData();
    if (mounted) _showSuccess('Alarma eliminada');
  }

  Future<void> _recordTaken() async {
    final medicationId = _medication.id;
    if (medicationId == null) return;
    await IntakeService.instance.recordTaken(medicationId: medicationId);
    if (!mounted) return;
    _showSuccess('Toma registrada correctamente');
  }

  Future<void> _recordMissed() async {
    final medicationId = _medication.id;
    if (medicationId == null) return;
    await IntakeService.instance.recordMissed(medicationId: medicationId);
    if (!mounted) return;
    _showSuccess('Dosis faltante registrada');
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, style: const TextStyle(fontSize: 18)), backgroundColor: AppTheme.error),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, style: const TextStyle(fontSize: 18))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _medication.name,
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 28),
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: _loading
          ? const Center(
              child: MediAmigoLoader(message: 'Cargando alarmas…'),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.lg,
                AppSpacing.screenPadding,
                AppSpacing.xxl,
              ),
              children: [
                _SectionHeader(
                  title: 'Registrar toma',
                  icon: Symbols.medication,
                ),
                const SizedBox(height: AppSpacing.sm),
                _IntakeSection(
                  onTaken: _recordTaken,
                  onMissed: _recordMissed,
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Expanded(
                      child: _SectionHeader(
                        title: 'Horarios',
                        icon: Symbols.schedule,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton.icon(
                      onPressed: _saving ? null : _addAlarm,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      icon: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Symbols.add_alarm, size: 24),
                      label: const Text('Nueva'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (_alarms.isEmpty)
                  _EmptyAlarmsCard(
                    saving: _saving,
                    onAdd: _addAlarm,
                  )
                else
                  ...[
                    for (var i = 0; i < _alarms.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppSpacing.md),
                      _AlarmCard(
                        alarm: _alarms[i],
                        onToggle: (v) => _toggleAlarm(_alarms[i], v),
                        onEdit: () => _editAlarm(_alarms[i]),
                        onDelete: () => _deleteAlarm(_alarms[i]),
                      ),
                    ],
                  ],
                const SizedBox(height: AppSpacing.xl),
                _SectionHeader(
                  title: 'Probar alarma',
                  icon: Symbols.volume_up,
                ),
                const SizedBox(height: AppSpacing.sm),
                MedicationAlarmTestPanel(
                  medication: _medication,
                  onTest: _testAlarm,
                  isLoading: _testing,
                ),
              ],
            ),
    );
  }
}

class _EmptyAlarmsCard extends StatelessWidget {
  const _EmptyAlarmsCard({required this.saving, required this.onAdd});

  final bool saving;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 2),
      ),
      child: Column(
        children: [
          Icon(Symbols.alarm_off, size: 56, color: AppColors.textSecondary),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Sin alarmas todavía',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Agregue un horario para recordar la toma de este medicamento.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            height: AppSpacing.buttonHeight,
            child: FilledButton.icon(
              onPressed: saving ? null : onAdd,
              icon: const Icon(Symbols.add_alarm, size: 28),
              label: const Text('Agregar primera alarma'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 28, color: AppColors.primary),
        const SizedBox(width: AppSpacing.sm),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }
}

class _IntakeSection extends StatelessWidget {
  const _IntakeSection({required this.onTaken, required this.onMissed});

  final VoidCallback onTaken;
  final VoidCallback onMissed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '¿Ya tomó este medicamento?',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: AppSpacing.buttonHeight,
              child: FilledButton.icon(
                onPressed: onTaken,
                icon: const Icon(Symbols.check_circle, size: 28),
                label: const Text('Sí, ya tomé'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: AppSpacing.buttonHeight,
              child: OutlinedButton.icon(
                onPressed: onMissed,
                icon: const Icon(Symbols.cancel, size: 28, color: AppTheme.error),
                label: const Text('No, la omití'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard({
    required this.alarm,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final MedicationAlarm alarm;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = alarm.enabled;

    return Card(
      color: isActive ? AppColors.card : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: BorderSide(
          color: isActive ? AppColors.primary : AppColors.border,
          width: isActive ? 2 : 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alarm.timeLabel,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: isActive ? AppColors.primaryDark : AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.success.withValues(alpha: 0.15)
                            : AppColors.border.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isActive ? 'Activa' : 'Pausada',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isActive ? AppColors.primaryDark : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Switch(
                      value: alarm.enabled,
                      onChanged: onToggle,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _dayChips(alarm),
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      side: const BorderSide(color: AppColors.primary, width: 2),
                    ),
                    icon: const Icon(Symbols.edit, size: 22),
                    label: const Text('Editar hora'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDelete,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.error,
                      side: const BorderSide(color: AppTheme.error, width: 2),
                    ),
                    icon: const Icon(Symbols.delete, size: 22),
                    label: const Text('Eliminar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _dayChips(MedicationAlarm alarm) {
    if (alarm.daysOfWeek.length == 7) {
      return [
        _DayChip(label: 'Todos los días', active: alarm.enabled),
      ];
    }
    return alarm.daysOfWeek.map((d) {
      return _DayChip(label: MedicationAlarm.dayLabels[d - 1], active: alarm.enabled);
    }).toList();
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: active ? AppColors.primary.withValues(alpha: 0.14) : AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? AppColors.primaryDark : AppColors.textSecondary,
          width: 1.5,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: active ? AppColors.textPrimary : AppColors.textSecondary,
        ),
      ),
    );
  }
}
