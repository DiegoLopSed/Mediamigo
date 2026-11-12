//* Registro de cuentas y credenciales (v2 — reemplaza parte de AuthService).
//? Dependencias: crypto, DatabaseService (fase 1), SessionService.
//! registerCombined(): crea Account + perfiles elder/caregiver + CareLink.
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../models/account.dart';
import '../models/care_link.dart';
import '../models/enums/care_link_status.dart';
import '../models/enums/profile_type.dart';
import '../models/user_profile.dart';
import '../utils/input_sanitizer.dart';

class AccountService {
  AccountService._();
  static final AccountService instance = AccountService._();

  String hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  String generateLinkCode() {
    final rng = Random.secure();
    return (rng.nextInt(900000) + 100000).toString();
  }

  //* Datos para registro combinado (equivalente al flujo v1 mejorado).
  Future<RegistrationBundle> buildCombinedRegistration({
    required String elderName,
    int? elderAge,
    String? elderBirthDate,
    String? elderConditions,
    required String caregiverName,
    required String caregiverRelation,
    required String email,
    required String phone,
    required String password,
    bool emailVerified = false,
    bool phoneVerified = false,
  }) {
    final now = DateTime.now();
    final account = Account(
      email: InputSanitizer.sanitizeEmail(email),
      phone: InputSanitizer.sanitizePhone(phone),
      passwordHash: hashPassword(password),
      emailVerified: emailVerified,
      phoneVerified: phoneVerified,
      createdAt: now,
    );

    final elderProfile = UserProfile(
      accountId: 0,
      profileType: ProfileType.elder,
      name: InputSanitizer.sanitizeText(elderName, maxLength: 150),
      age: elderAge,
      birthDate: elderBirthDate,
      conditions: elderConditions != null && elderConditions.trim().isNotEmpty
          ? InputSanitizer.sanitizeText(elderConditions, maxLength: 500)
          : null,
      linkCode: generateLinkCode(),
      createdAt: now,
    );

    final caregiverProfile = UserProfile(
      accountId: 0,
      profileType: ProfileType.caregiver,
      name: InputSanitizer.sanitizeText(caregiverName, maxLength: 150),
      relation: InputSanitizer.sanitizeText(caregiverRelation, maxLength: 80),
      createdAt: now,
    );

    return Future.value(RegistrationBundle(
      account: account,
      elderProfile: elderProfile,
      caregiverProfile: caregiverProfile,
      careLink: CareLink(
        elderProfileId: 0,
        caregiverProfileId: 0,
        status: CareLinkStatus.active,
        linkedAt: now,
      ),
    ));
  }
}

//* Paquete de entidades listas para persistir en SQLite v2.
class RegistrationBundle {
  const RegistrationBundle({
    required this.account,
    required this.elderProfile,
    required this.caregiverProfile,
    required this.careLink,
  });

  final Account account;
  final UserProfile elderProfile;
  final UserProfile caregiverProfile;
  final CareLink careLink;
}
