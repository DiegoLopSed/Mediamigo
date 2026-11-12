//* Contrato para proveedores de verificación OTP (correo, SMS, voz).
//? Sin dependencias externas (capa de abstracción).
//! VerificationApiService: contrato unificado; implementaciones intercambiables.
import '../../models/enums/verification_channel.dart';

//* Resultado de envío con identificador de sesión del backend.
class VerificationSession {
  const VerificationSession({
    required this.sessionId,
    required this.channel,
    required this.contact,
    this.expiresInSeconds = 600,
  });

  final String sessionId;
  final VerificationChannel channel;
  final String contact;
  final int expiresInSeconds;
}

//* Contrato para proveedores de verificación OTP.
abstract class VerificationApiService {
  bool get isConfigured;

  VerificationChannel get channel;

  Future<VerificationSession> sendCode(String contact);

  Future<void> verifyCode({
    required String sessionId,
    required String code,
    required String contact,
  });

  void clear();
}

//* Excepción con mensaje legible para mostrar en la UI.
class VerificationApiException implements Exception {
  VerificationApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
