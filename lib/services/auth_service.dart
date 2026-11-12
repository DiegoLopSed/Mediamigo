//* Autenticación local: registro, login, logout y borrado de cuenta.
//? Dependencias: crypto (SHA-256), shared_preferences vía SessionService.
import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/family_member.dart';
import '../models/patient.dart';
import '../utils/input_sanitizer.dart';
import '../utils/validators.dart';
import 'database_service.dart';
import 'notification_service.dart';
import 'session_service.dart';
import 'verification_service.dart';

//* Método de identificación en el login (correo o teléfono).
enum LoginMethod { email, phone }

//* Registro, inicio de sesión y cierre de sesión.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final _db = DatabaseService.instance;
  final _session = SessionService.instance;

  //! Hash SHA-256; nunca persistir contraseña en texto plano.
  String hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  //* Crea paciente + familiar en SQLite y abre sesión.
  Future<RegistrationResult> register({
    required String patientName,
    int? patientAge,
    String? birthDate,
    String? conditions,
    required String familyName,
    required String familyRelation,
    required String phone,
    required String password,
    bool phoneVerified = false,
  }) async {
    //* Sanitización antes de insertar en base de datos.
    final sanitizedPatientName = InputSanitizer.sanitizeText(patientName, maxLength: 150);
    final sanitizedFamilyName = InputSanitizer.sanitizeText(familyName, maxLength: 150);
    final sanitizedRelation = InputSanitizer.sanitizeText(familyRelation, maxLength: 80);
    final sanitizedPhone = InputSanitizer.sanitizePhone(phone);
    //! Correo interno derivado del teléfono; login solo por SMS/teléfono.
    final sanitizedEmail = 'tel+$sanitizedPhone@mediamigo.local';
    final sanitizedConditions = conditions != null && conditions.trim().isNotEmpty
        ? InputSanitizer.sanitizeText(conditions, maxLength: 500)
        : null;

    final patient = Patient(
      name: sanitizedPatientName,
      age: patientAge,
      birthDate: birthDate,
      conditions: sanitizedConditions,
      createdAt: DateTime.now(),
    );

    final patientId = await _db.insertPatient(patient);

    final family = FamilyMember(
      patientId: patientId,
      name: sanitizedFamilyName,
      relation: sanitizedRelation,
      email: sanitizedEmail,
      phone: sanitizedPhone,
      passwordHash: hashPassword(password),
      phoneVerified: phoneVerified,
    );

    final familyId = await _db.insertFamilyMember(family);

    await _session.startSession(patientId: patientId);

    return RegistrationResult(patientId: patientId, familyId: familyId);
  }

  //! Valida credenciales y abre sesión; reprograma alarmas al entrar.
  Future<LoginResult> login({
    required String identifier,
    required String password,
    required LoginMethod method,
  }) async {
    final passwordError = Validators.password(password);
    if (passwordError != null) {
      return LoginResult.failure(passwordError);
    }

    FamilyMember? family;
    if (method == LoginMethod.email) {
      final emailError = Validators.email(identifier);
      if (emailError != null) return LoginResult.failure(emailError);
      family = await _db.findFamilyByEmail(InputSanitizer.sanitizeEmail(identifier));
    } else {
      final phoneError = Validators.mexicoPhone(identifier);
      if (phoneError != null) return LoginResult.failure(phoneError);
      family = await _db.findFamilyByPhone(InputSanitizer.sanitizePhone(identifier));
    }

    if (family == null) {
      return LoginResult.failure(
        'No se encontró una cuenta con esos datos. Verifique o cree una cuenta nueva.',
      );
    }

    if (hashPassword(password) != family.passwordHash) {
      return LoginResult.failure('Contraseña incorrecta.');
    }

    await _session.startSession(patientId: family.patientId);
    //* Tras login, asegurar que las alarmas queden programadas en el SO.
    await NotificationService.instance.rescheduleAllAlarms();

    return LoginResult.success();
  }

  //* Indica si hay datos de registro en el dispositivo.
  Future<bool> hasAccount() => _db.hasRegistration();

  Future<bool> isLoggedIn() => _session.isLoggedIn();

  //? Solo paciente de sesión activa (nunca el último de SQLite si no hay login).
  Future<Patient?> getCurrentPatient() async {
    if (!await _session.isLoggedIn()) return null;
    final patientId = await _session.getPatientId();
    if (patientId == null) return null;
    return _db.getPatientById(patientId);
  }

  //! Cierra sesión sin borrar medicamentos ni datos de la cuenta.
  Future<void> logout() async {
    VerificationService.instance.clear();
    await _session.endSession();
  }

  //! Borra todos los datos locales (al reemplazar cuenta).
  Future<void> deleteLocalAccount() async {
    await logout();
    await NotificationService.instance.cancelAllAlarms();
    await _db.clearAllData();
  }
}

//* IDs devueltos tras registro para verificación y tutorial.
class RegistrationResult {
  const RegistrationResult({required this.patientId, required this.familyId});

  final int patientId;
  final int familyId;
}

//* Resultado del login con mensaje de error opcional.
class LoginResult {
  const LoginResult._({required this.success, this.message});

  final bool success;
  final String? message;

  factory LoginResult.success() => const LoginResult._(success: true);

  factory LoginResult.failure(String message) =>
      LoginResult._(success: false, message: message);
}

