//* Perfil de usuario: adulto mayor o cuidador (tabla `user_profiles` — v2).
//? Reemplaza `patients` + datos de identidad de `family_members`.
//! profileType define permisos: elder gestiona medicamentos; caregiver hace seguimiento.
import 'enums/profile_type.dart';

class UserProfile {
  const UserProfile({
    this.id,
    required this.accountId,
    required this.profileType,
    required this.name,
    this.relation,
    this.age,
    this.birthDate,
    this.conditions,
    this.linkCode,
    required this.createdAt,
  });

  final int? id;
  final int accountId;
  final ProfileType profileType;
  final String name;
  final String? relation;
  final int? age;
  final String? birthDate;
  final String? conditions;
  //* Código de 6 caracteres para que un cuidador se vincule (solo elder).
  final String? linkCode;
  final DateTime createdAt;

  bool get isElder => profileType == ProfileType.elder;
  bool get isCaregiver => profileType == ProfileType.caregiver;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'account_id': accountId,
        'profile_type': profileType.value,
        'name': name,
        'relation': relation,
        'age': age,
        'birth_date': birthDate,
        'conditions': conditions,
        'link_code': linkCode,
        'created_at': createdAt.toIso8601String(),
      };

  factory UserProfile.fromMap(Map<String, Object?> map) => UserProfile(
        id: map['id'] as int?,
        accountId: map['account_id'] as int,
        profileType: ProfileType.fromValue(map['profile_type'] as String),
        name: map['name'] as String,
        relation: map['relation'] as String?,
        age: map['age'] as int?,
        birthDate: map['birth_date'] as String?,
        conditions: map['conditions'] as String?,
        linkCode: map['link_code'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );
}
