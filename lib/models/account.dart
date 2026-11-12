//* Credenciales de acceso (tabla `accounts` — v2).
//? Reemplaza el rol de login de `family_members` en v1.
//! passwordHash: nunca almacenar contraseña en texto plano.
class Account {
  const Account({
    this.id,
    required this.email,
    required this.phone,
    required this.passwordHash,
    this.emailVerified = false,
    this.phoneVerified = false,
    required this.createdAt,
  });

  final int? id;
  final String email;
  final String phone;
  final String passwordHash;
  final bool emailVerified;
  final bool phoneVerified;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'email': email,
        'phone': phone,
        'password_hash': passwordHash,
        'email_verified': emailVerified ? 1 : 0,
        'phone_verified': phoneVerified ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory Account.fromMap(Map<String, Object?> map) => Account(
        id: map['id'] as int?,
        email: map['email'] as String,
        phone: map['phone'] as String,
        passwordHash: map['password_hash'] as String,
        emailVerified: (map['email_verified'] as int) == 1,
        phoneVerified: (map['phone_verified'] as int) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Account copyWith({
    int? id,
    String? email,
    String? phone,
    String? passwordHash,
    bool? emailVerified,
    bool? phoneVerified,
    DateTime? createdAt,
  }) =>
      Account(
        id: id ?? this.id,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        passwordHash: passwordHash ?? this.passwordHash,
        emailVerified: emailVerified ?? this.emailVerified,
        phoneVerified: phoneVerified ?? this.phoneVerified,
        createdAt: createdAt ?? this.createdAt,
      );
}
