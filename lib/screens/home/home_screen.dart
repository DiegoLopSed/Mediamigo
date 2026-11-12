//* Pantalla de medicamentos con casillas del pastillero Wi‑Fi.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/spacing.dart';
import '../../models/medication.dart';
import '../../models/patient.dart';
import '../../presentation/providers/pillbox_status_provider.dart';
import '../../presentation/widgets/cards/medication_card.dart';
import '../../presentation/widgets/device/pillbox_status_card.dart';
import '../../presentation/widgets/feedback/mediamigo_loader.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../theme/app_theme.dart';
import '../medications/add_medication_screen.dart';
import '../medications/medication_alarms_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _db = DatabaseService.instance;
  Patient? _patient;
  List<Medication> _medications = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final patient = await AuthService.instance.getCurrentPatient();
    if (patient == null) {
      if (!mounted) return;
      setState(() => _loading = false);
      return;
    }
    final meds = await _db.getMedications(patient.id!);
    if (!mounted) return;
    setState(() {
      _patient = patient;
      _medications = meds;
      _loading = false;
    });
  }

  Future<void> _addMedication() async {
    if (_patient?.id == null) return;

    final result = await Navigator.of(context).push<Medication>(
      MaterialPageRoute(
        builder: (_) => AddMedicationScreen(patientId: _patient!.id!),
      ),
    );

    if (result != null) {
      await _loadData();
      if (!mounted) return;
      _openAlarms(result);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.compartmentLetter == null
                ? 'Medicamento "${result.name}" guardado. Configure sus alarmas.'
                : 'Medicamento "${result.name}" en casilla ${result.compartmentLetter}. Configure alarmas.',
            style: const TextStyle(fontSize: 18),
          ),
        ),
      );
    }
  }

  void _openAlarms(Medication medication) {
    // Pantalla completa (sin AppBar del shell encima).
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => MedicationAlarmsScreen(medication: medication),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _loading
          ? const Center(child: MediAmigoLoader(message: 'Cargando…'))
          : RefreshIndicator(
              onRefresh: () async {
                await _loadData();
                ref.invalidate(pillboxStatusProvider);
              },
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                children: [
                  Text(
                    _patient != null
                        ? 'Medicamentos de ${_patient!.name.split(' ').first}'
                        : 'Medicamentos',
                    style: Theme.of(context).textTheme.headlineLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Asocie cada medicamento a una casilla A–H del pastillero.',
                    style: Theme.of(context).textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const PillboxStatusCard(compact: true),
                  const SizedBox(height: AppSpacing.lg),
                  if (_medications.isEmpty)
                    _EmptyState(onAdd: _addMedication)
                  else ...[
                    Text(
                      '${_medications.length} medicamento(s)',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (final med in _medications) ...[
                      MedicationCard(
                        medication: med,
                        onTap: () => _openAlarms(med),
                        statusLabel: med.compartmentLetter == null
                            ? 'Sin casilla'
                            : null,
                        statusColor: med.compartmentLetter == null
                            ? AppColors.medicalAccent
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                  const SizedBox(height: 88),
                ],
              ),
            ),
      floatingActionButton: Semantics(
        label: 'Agregar medicamento',
        button: true,
        child: FloatingActionButton.extended(
          onPressed: _addMedication,
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add, size: 32),
          label: const Text(
            'Nuevo medicamento',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border, width: 2),
      ),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 64, color: AppTheme.border),
          const SizedBox(height: 16),
          Text(
            'Sin medicamentos aún',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Agregue uno y asígnele una casilla del pastillero (A–H).',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 28),
            label: const Text('Agregar medicamento'),
          ),
        ],
      ),
    );
  }
}
