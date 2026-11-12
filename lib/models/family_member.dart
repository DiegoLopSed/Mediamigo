//* Cuenta del familiar a cargo (tabla `family_members`).
//? Sin dependencias externas.
//! passwordHash: nunca almacenar contraseña en texto plano; solo hash SHA-256.
class FamilyMember {
  const FamilyMember({
    this.id,
    required this.patientId,
    required this.name,
    required this.relation,
    required this.email,
    required this.phone,
    required this.passwordHash,
    this.emailVerified = false,
    this.phoneVerified = false,
  });

  final int? id;
  final int patientId;
  final String name;
  final String relation;
  final String email;
  final String phone;
  final String passwordHash;
  final bool emailVerified;
  //* phoneVerified se activa tras OTP exitoso en registro.
  final bool phoneVerified;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'patient_id': patientId,
        'name': name,
        'relation': relation,
        'email': email,
        'phone': phone,
        'password_hash': passwordHash,
        'email_verified': emailVerified ? 1 : 0,
        'phone_verified': phoneVerified ? 1 : 0,
      };

  factory FamilyMember.fromMap(Map<String, Object?> map) => FamilyMember(
        id: map['id'] as int?,
        patientId: map['patient_id'] as int,
        name: map['name'] as String,
        relation: map['relation'] as String,
        email: map['email'] as String,
        phone: map['phone'] as String,
        passwordHash: map['password_hash'] as String,
        emailVerified: (map['email_verified'] as int) == 1,
        phoneVerified: (map['phone_verified'] as int) == 1,
      );
}
