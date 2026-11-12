//* Tipos de perfil dentro de una cuenta MediAmigo.
enum ProfileType {
  elder('elder', 'Adulto mayor'),
  caregiver('caregiver', 'Cuidador');

  const ProfileType(this.value, this.label);

  final String value;
  final String label;

  static ProfileType fromValue(String value) {
    return ProfileType.values.firstWhere(
      (t) => t.value == value,
      orElse: () => ProfileType.elder,
    );
  }
}
