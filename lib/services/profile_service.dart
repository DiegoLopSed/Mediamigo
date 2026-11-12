//* Carga y actualización del perfil de cuenta (paciente + familiar).
//? Dependencias: DatabaseService, AuthService.
import '../models/account_profile.dart';
import '../utils/input_sanitizer.dart';
import '../utils/validators.dart';
import 'auth_service.dart';
import 'database_service.dart';

class ProfileUpdateResult {
  const ProfileUpdateResult._({required this.success, this.message});

  final bool success;
  final String? message;

  factory ProfileUpdateResult.ok() => const ProfileUpdateResult._(success: true);

  factory ProfileUpdateResult.fail(String message) =>
      ProfileUpdateResult._(success: false, message: message);
}

class ProfileService {
  ProfileService._();
  static final ProfileService instance = ProfileService._();

  final _db = DatabaseService.instance;
  final _auth = AuthService.instance;

  Future<AccountProfile?> getCurrentProfile() async {
    final patient = await _auth.getCurrentPatient();
    if (patient?.id == null) return null;

    final family = await _db.getFamilyForPatient(patient!.id!);
    if (family == null) return null;

    return AccountProfile(patient: patient, familyMember: family);
  }

  Future<ProfileUpdateResult> updateProfile({
    required AccountProfile current,
    required String patientName,
    int? patientAge,
    String? birthDate,
    String? conditions,
    required String familyName,
    required String familyRelation,
    required String phone,
    String? currentPassword,
    String? newPassword,
    String? confirmPassword,
  }) async {
    final patientNameError = Validators.name(patientName, 'el nombre del paciente');
    if (patientNameError != null) return ProfileUpdateResult.fail(patientNameError);

    final familyNameError = Validators.name(familyName, 'su nombre');
    if (familyNameError != null) return ProfileUpdateResult.fail(familyNameError);

    final phoneError = Validators.mexicoPhone(phone);
    if (phoneError != null) return ProfileUpdateResult.fail(phoneError);

    if (familyRelation.trim().isEmpty) {
      return ProfileUpdateResult.fail('Seleccione el parentesco');
    }

    final sanitizedPhone = InputSanitizer.sanitizePhone(phone);
    final familyId = current.familyMember.id!;

    if (await _db.isPhoneUsedByOther(sanitizedPhone, familyId)) {
      return ProfileUpdateResult.fail('Ese teléfono ya está registrado en otra cuenta.');
    }

    final phoneChanged = sanitizedPhone != current.familyMember.phone;

    if (newPassword != null && newPassword.isNotEmpty) {
      if (currentPassword == null || currentPassword.isEmpty) {
        return ProfileUpdateResult.fail('Ingrese su contraseña actual para cambiarla.');
      }
      if (_auth.hashPassword(currentPassword) != current.familyMember.passwordHash) {
        return ProfileUpdateResult.fail('La contraseña actual no es correcta.');
      }
      final passwordError = Validators.password(newPassword);
      if (passwordError != null) return ProfileUpdateResult.fail(passwordError);
      final confirmError = Validators.confirmPassword(confirmPassword, newPassword);
      if (confirmError != null) return ProfileUpdateResult.fail(confirmError);

      await _db.updateFamilyPassword(
        familyId: familyId,
        passwordHash: _auth.hashPassword(newPassword),
      );
    }

    await _db.updatePatient(
      patientId: current.patient.id!,
      name: InputSanitizer.sanitizeText(patientName, maxLength: 150),
      age: patientAge,
      birthDate: birthDate,
      conditions: conditions != null && conditions.trim().isNotEmpty
          ? InputSanitizer.sanitizeText(conditions, maxLength: 500)
          : null,
    );

    await _db.updateFamilyMember(
      familyId: familyId,
      name: InputSanitizer.sanitizeText(familyName, maxLength: 150),
      relation: InputSanitizer.sanitizeText(familyRelation, maxLength: 80),
      email: current.familyMember.email,
      phone: sanitizedPhone,
      phoneVerified: phoneChanged ? false : current.familyMember.phoneVerified,
    );

    return ProfileUpdateResult.ok();
  }
}
