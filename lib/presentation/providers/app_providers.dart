import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/medication.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/intake_service.dart';
import '../../services/profile_service.dart';
import 'dashboard_state.dart';

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.light);

final dashboardProvider = FutureProvider<DashboardState>((ref) async {
  final patient = await AuthService.instance.getCurrentPatient();
  if (patient == null) {
    return const DashboardState(
      patientName: 'Usuario',
      medications: [],
      takenToday: 0,
      pendingToday: 0,
      missedToday: 0,
    );
  }

  final meds = await DatabaseService.instance.getMedications(patient.id!);
  final summary = await IntakeService.instance.getSummary();
  final profile = await ProfileService.instance.getCurrentProfile();

  final firstName = patient.name.split(' ').first;
  final nextDose = await _nextDoseLabel(meds);

  return DashboardState(
    patientName: firstName,
    medications: meds,
    takenToday: summary.takenCount,
    pendingToday: summary.pendingCount,
    missedToday: summary.missedCount,
    nextDoseLabel: nextDose,
    emergencyPhone: profile?.familyMember.phone,
  );
});

Future<String?> _nextDoseLabel(List<Medication> meds) async {
  if (meds.isEmpty) return null;

  final db = DatabaseService.instance;
  final now = DateTime.now();
  String? best;
  int? bestMinutes;

  for (final med in meds) {
    if (med.id == null) continue;
    final alarms = await db.getAlarmsForMedication(med.id!);
    for (final alarm in alarms.where((a) => a.enabled)) {
      if (!alarm.daysOfWeek.contains(now.weekday)) continue;
      final minutes = alarm.hour * 60 + alarm.minute;
      final nowMinutes = now.hour * 60 + now.minute;
      final diff = minutes - nowMinutes;
      if (diff >= 0 && (bestMinutes == null || diff < bestMinutes)) {
        bestMinutes = diff;
        best = '${alarm.timeLabel} — ${med.name}';
      }
    }
  }

  return best ?? 'Revise sus alarmas configuradas';
}

final dashboardRefreshProvider = Provider<void Function()>((ref) {
  return () => ref.invalidate(dashboardProvider);
});
