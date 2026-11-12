//* Estado del vínculo entre cuidador y adulto mayor.
enum CareLinkStatus {
  pending('pending', 'Pendiente'),
  active('active', 'Activo'),
  revoked('revoked', 'Revocado');

  const CareLinkStatus(this.value, this.label);

  final String value;
  final String label;

  static CareLinkStatus fromValue(String value) {
    return CareLinkStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => CareLinkStatus.pending,
    );
  }
}
