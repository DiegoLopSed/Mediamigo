//* Historial de adherencia: tomados, faltantes y pendientes.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/spacing.dart';
import '../../models/enums/intake_status.dart';
import '../../models/medication_intake_record.dart';
import '../../services/intake_service.dart';
import '../../theme/app_theme.dart';

class MedicationHistoryScreen extends StatefulWidget {
  const MedicationHistoryScreen({super.key});

  @override
  State<MedicationHistoryScreen> createState() => _MedicationHistoryScreenState();
}

class _MedicationHistoryScreenState extends State<MedicationHistoryScreen> {
  static const _filters = <_HistoryFilter>[
    _HistoryFilter(label: 'Todos', status: null),
    _HistoryFilter(label: 'Tomados', status: IntakeStatus.taken),
    _HistoryFilter(label: 'Faltantes', status: IntakeStatus.missed),
    _HistoryFilter(label: 'Pendientes', status: IntakeStatus.pending),
  ];

  IntakeStatus? _filter;
  List<MedicationIntakeRecord> _records = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final records = await IntakeService.instance.getHistory(statusFilter: _filter);
    if (!mounted) return;
    setState(() {
      _records = records;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.md,
                AppSpacing.screenPadding,
                AppSpacing.sm,
              ),
              child: Row(
                children: _filters.map((f) {
                  final selected = _filter == f.status;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(f.label, style: const TextStyle(fontSize: 18)),
                      selected: selected,
                      onSelected: (_) {
                        setState(() => _filter = f.status);
                        _load();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(strokeWidth: 4))
                  : _records.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'No hay registros${_filter != null ? ' en esta categoría' : ''}.\n'
                              'Use los botones en cada medicamento para registrar tomas.',
                              style: Theme.of(context).textTheme.bodyLarge,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _records.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final record = _records[index];
                              return _HistoryCard(
                                record: record,
                                dateFormat: dateFormat,
                              );
                            },
                          ),
                        ),
            ),
          ],
    );
  }
}

class _HistoryFilter {
  const _HistoryFilter({required this.label, required this.status});

  final String label;
  final IntakeStatus? status;
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.record,
    required this.dateFormat,
  });

  final MedicationIntakeRecord record;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    final intake = record.intake;
    final statusColor = _statusColor(record.status);
    final recorded = intake.recordedAt ?? intake.scheduledAt;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.medicationName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  record.status.label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Programado: ${dateFormat.format(intake.scheduledAt)}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (intake.recordedAt != null)
            Text(
              'Registrado: ${dateFormat.format(recorded)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          if (intake.notes != null && intake.notes!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              intake.notes!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
            ),
          ],
        ],
      ),
    );
  }

  Color _statusColor(IntakeStatus status) {
    switch (status) {
      case IntakeStatus.taken:
        return AppTheme.accent;
      case IntakeStatus.missed:
        return AppTheme.error;
      case IntakeStatus.skipped:
        return AppTheme.border;
      case IntakeStatus.pending:
        return AppTheme.primary;
    }
  }
}
