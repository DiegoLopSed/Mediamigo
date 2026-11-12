//* Registro y consulta de adherencia a medicamentos.
//? Dependencias: DatabaseService, AuthService.
import '../models/enums/intake_status.dart';
import '../models/medication_history_summary.dart';
import '../models/medication_intake.dart';
import '../models/medication_intake_record.dart';
import 'auth_service.dart';
import 'database_service.dart';

class IntakeService {
  IntakeService._();
  static final IntakeService instance = IntakeService._();

  final _db = DatabaseService.instance;
  final _auth = AuthService.instance;

  Future<int?> _currentPatientId() async {
    final patient = await _auth.getCurrentPatient();
    return patient?.id;
  }

  Future<MedicationHistorySummary> getSummary() async {
    final patientId = await _currentPatientId();
    if (patientId == null) {
      return const MedicationHistorySummary(
        medicationCount: 0,
        takenCount: 0,
        missedCount: 0,
        skippedCount: 0,
        pendingCount: 0,
      );
    }
    final counts = await _db.getIntakeCountsForPatient(patientId);
    return MedicationHistorySummary.fromCounts(counts);
  }

  Future<List<MedicationIntakeRecord>> getHistory({IntakeStatus? statusFilter}) async {
    final patientId = await _currentPatientId();
    if (patientId == null) return [];

    final rows = await _db.getIntakeRecordsForPatient(
      patientId,
      statusFilter: statusFilter?.value,
    );
    return rows.map(MedicationIntakeRecord.fromQueryRow).toList();
  }

  Future<MedicationIntake> recordIntake({
    required int medicationId,
    required IntakeStatus status,
    int? alarmId,
    DateTime? scheduledAt,
    String? notes,
  }) async {
    final patientId = await _currentPatientId();
    final now = DateTime.now();

    final intake = MedicationIntake(
      medicationId: medicationId,
      alarmId: alarmId,
      scheduledAt: scheduledAt ?? now,
      status: status,
      recordedAt: now,
      recordedByProfileId: patientId,
      notes: notes != null && notes.trim().isNotEmpty ? notes.trim() : null,
    );

    final id = await _db.insertIntake(intake);
    return MedicationIntake(
      id: id,
      medicationId: intake.medicationId,
      alarmId: intake.alarmId,
      scheduledAt: intake.scheduledAt,
      status: intake.status,
      recordedAt: intake.recordedAt,
      recordedByProfileId: intake.recordedByProfileId,
      notes: intake.notes,
    );
  }

  Future<MedicationIntake> recordTaken({
    required int medicationId,
    int? alarmId,
    DateTime? scheduledAt,
    String? notes,
  }) =>
      recordIntake(
        medicationId: medicationId,
        status: IntakeStatus.taken,
        alarmId: alarmId,
        scheduledAt: scheduledAt,
        notes: notes,
      );

  Future<MedicationIntake> recordMissed({
    required int medicationId,
    int? alarmId,
    DateTime? scheduledAt,
    String? notes,
  }) =>
      recordIntake(
        medicationId: medicationId,
        status: IntakeStatus.missed,
        alarmId: alarmId,
        scheduledAt: scheduledAt,
        notes: notes,
      );
}
