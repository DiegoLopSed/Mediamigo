//* Registro de adherencia: si se tomó o no una dosis (tabla `medication_intakes` — v2).
import 'enums/intake_status.dart';

class MedicationIntake {
  const MedicationIntake({
    this.id,
    required this.medicationId,
    this.alarmId,
    required this.scheduledAt,
    this.status = IntakeStatus.pending,
    this.recordedAt,
    this.recordedByProfileId,
    this.notes,
  });

  final int? id;
  final int medicationId;
  final int? alarmId;
  final DateTime scheduledAt;
  final IntakeStatus status;
  final DateTime? recordedAt;
  //* Perfil que registró la toma (adulto mayor o cuidador).
  final int? recordedByProfileId;
  final String? notes;

  bool get isTaken => status == IntakeStatus.taken;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'medication_id': medicationId,
        'alarm_id': alarmId,
        'scheduled_at': scheduledAt.toIso8601String(),
        'status': status.value,
        'recorded_at': recordedAt?.toIso8601String(),
        'recorded_by_profile_id': recordedByProfileId,
        'notes': notes,
      };

  factory MedicationIntake.fromMap(Map<String, Object?> map) => MedicationIntake(
        id: map['id'] as int?,
        medicationId: map['medication_id'] as int,
        alarmId: map['alarm_id'] as int?,
        scheduledAt: DateTime.parse(map['scheduled_at'] as String),
        status: IntakeStatus.fromValue(map['status'] as String),
        recordedAt: map['recorded_at'] != null
            ? DateTime.parse(map['recorded_at'] as String)
            : null,
        recordedByProfileId: map['recorded_by_profile_id'] as int?,
        notes: map['notes'] as String?,
      );
}
