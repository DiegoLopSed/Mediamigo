//* Registro de adherencia con nombre del medicamento para listas en UI.
import 'enums/intake_status.dart';
import 'medication_intake.dart';

class MedicationIntakeRecord {
  const MedicationIntakeRecord({
    required this.intake,
    required this.medicationName,
  });

  final MedicationIntake intake;
  final String medicationName;

  IntakeStatus get status => intake.status;

  factory MedicationIntakeRecord.fromQueryRow(Map<String, Object?> row) {
    final intakeMap = <String, Object?>{
      'id': row['id'],
      'medication_id': row['medication_id'],
      'alarm_id': row['alarm_id'],
      'scheduled_at': row['scheduled_at'],
      'status': row['status'],
      'recorded_at': row['recorded_at'],
      'recorded_by_profile_id': row['recorded_by_profile_id'],
      'notes': row['notes'],
    };
    return MedicationIntakeRecord(
      intake: MedicationIntake.fromMap(intakeMap),
      medicationName: row['medication_name'] as String,
    );
  }
}
