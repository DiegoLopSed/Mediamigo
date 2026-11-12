//* Verificación OTP local para desarrollo (sin red ni costo).
//? Sin dependencias externas.
//! Código fijo 123456; no usar en producción.
import '../../models/enums/verification_channel.dart';
import 'verification_api_service.dart';
import 'verification_config.dart';

class LocalDevVerificationApi implements VerificationApiService {
  LocalDevVerificationApi({required this.channel});

  @override
  final VerificationChannel channel;

  static String get devCode => VerificationConfig.devVerificationCode;

  String? _sessionId;
  String? _pendingContact;

  @override
  bool get isConfigured => true;

  @override
  Future<VerificationSession> sendCode(String contact) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _sessionId = 'dev-${DateTime.now().millisecondsSinceEpoch}';
    _pendingContact = contact.trim();

    return VerificationSession(
      sessionId: _sessionId!,
      channel: channel,
      contact: _pendingContact!,
      expiresInSeconds: 600,
    );
  }

  @override
  Future<void> verifyCode({
    required String sessionId,
    required String code,
    required String contact,
  }) async {
    if (_sessionId == null || _sessionId != sessionId) {
      throw VerificationApiException(
        'No hay verificación pendiente. Solicite un código nuevo.',
      );
    }

    if (code.trim() != devCode) {
      throw VerificationApiException('Código incorrecto. En desarrollo use $devCode.');
    }

    clear();
  }

  @override
  void clear() {
    _sessionId = null;
    _pendingContact = null;
  }
}
