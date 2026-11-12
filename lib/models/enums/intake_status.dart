//* Estado de una dosis programada (adherencia al tratamiento).
enum IntakeStatus {
  pending('pending', 'Pendiente'),
  taken('taken', 'Tomado'),
  missed('missed', 'No tomado'),
  skipped('skipped', 'Omitido a propósito');

  const IntakeStatus(this.value, this.label);

  final String value;
  final String label;

  static IntakeStatus fromValue(String value) {
    return IntakeStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => IntakeStatus.pending,
    );
  }
}
