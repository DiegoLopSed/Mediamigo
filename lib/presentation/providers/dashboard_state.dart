import '../../../models/medication.dart';

class DashboardState {
  const DashboardState({
    required this.patientName,
    required this.medications,
    required this.takenToday,
    required this.pendingToday,
    required this.missedToday,
    this.nextDoseLabel,
    this.emergencyPhone,
  });

  final String patientName;
  final List<Medication> medications;
  final int takenToday;
  final int pendingToday;
  final int missedToday;
  final String? nextDoseLabel;
  final String? emergencyPhone;

  int get totalToday => takenToday + pendingToday + missedToday;

  bool get hasMedications => medications.isNotEmpty;
}
