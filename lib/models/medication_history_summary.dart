//* Resumen de medicamentos cargados y adherencia registrada.
class MedicationHistorySummary {
  const MedicationHistorySummary({
    required this.medicationCount,
    required this.takenCount,
    required this.missedCount,
    required this.skippedCount,
    required this.pendingCount,
  });

  final int medicationCount;
  final int takenCount;
  final int missedCount;
  final int skippedCount;
  final int pendingCount;

  int get totalRecords => takenCount + missedCount + skippedCount + pendingCount;

  factory MedicationHistorySummary.fromCounts(Map<String, int> counts) =>
      MedicationHistorySummary(
        medicationCount: counts['medications'] ?? 0,
        takenCount: counts['taken'] ?? 0,
        missedCount: counts['missed'] ?? 0,
        skippedCount: counts['skipped'] ?? 0,
        pendingCount: counts['pending'] ?? 0,
      );
}
