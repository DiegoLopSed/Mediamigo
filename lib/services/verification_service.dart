//* Orquesta verificación OTP exclusivamente por SMS (RCS/SMS Masivos o modo local).
import 'dart:async';
import 'dart:io';

import '../models/enums/verification_channel.dart';
import '../utils/input_sanitizer.dart';
import '../utils/validators.dart';
import 'verification/local_dev_verification_api.dart';
import 'verification/rcs_sms_verification_api.dart';
import 'verification/verification_api_service.dart';
import 'verification/verification_config.dart';

export 'verification/verification_api_service.dart' show VerificationApiException;

class VerificationService {
  VerificationService._();
  static final VerificationService instance = VerificationService._();

  VerificationSession? _activeSession;
  final Map<VerificationChannel, VerificationApiService> _apis = {};
  final RcsSmsVerificationApi _rcsSms = RcsSmsVerificationApi();

  VerificationApiService _apiFor(VerificationChannel channel) {
    if (channel == VerificationChannel.sms && !VerificationConfig.useLocalDev) {
      return _rcsSms;
    }

    return _apis.putIfAbsent(channel, () {
      return LocalDevVerificationApi(channel: channel);
    });
  }

  Future<VerificationResult> sendCode(String phone) =>
      sendPhoneCode(phone);

  Future<VerificationResult> verifyCode(
    String inputCode, {
    required String phone,
  }) =>
      verifyPhoneCode(inputCode, phone: phone);

  Future<VerificationResult> sendCodeForChannel({
    required String contact,
    required VerificationChannel channel,
  }) async {
    if (channel != VerificationChannel.sms) {
      return VerificationResult.failure(
        'Solo la verificación por SMS está disponible.',
      );
    }
    return sendPhoneCode(contact);
  }

  Future<VerificationResult> verifyCodeWithChannel({
    required String inputCode,
    required String contact,
    VerificationChannel? channel,
  }) async {
    return verifyPhoneCode(inputCode, phone: contact);
  }

  Future<VerificationResult> resendPhoneCode(String phone) async {
    final validationError = Validators.mexicoPhone(phone);
    if (validationError != null) {
      return VerificationResult.failure(validationError);
    }

    if (VerificationConfig.useLocalDev) {
      return sendPhoneCode(phone);
    }

    if (!VerificationConfig.isRcsSmsConfigured) {
      return VerificationResult.failure(
        'Servicio de mensajería no configurado. Defina SMS_API_KEY en '
        '.env y ejecute con --dart-define-from-file=.env',
      );
    }

    final normalized = InputSanitizer.sanitizePhone(phone);
    try {
      await _rcsSms.resendCode(normalized);
      _activeSession = VerificationSession(
        sessionId: normalized,
        channel: VerificationChannel.sms,
        contact: normalized,
        expiresInSeconds: VerificationConfig.otpExpirySeconds,
      );
    } on VerificationApiException catch (e) {
      return VerificationResult.failure(e.message);
    } catch (e) {
      return VerificationResult.failure(_networkErrorMessage(e));
    }

    return VerificationResult.success(
      message: _successMessage(normalized),
      sessionId: _activeSession!.sessionId,
      channel: VerificationChannel.sms,
    );
  }

  Future<VerificationResult> sendPhoneCode(String phone) async {
    final validationError = Validators.mexicoPhone(phone);
    if (validationError != null) {
      return VerificationResult.failure(validationError);
    }

    final normalized = InputSanitizer.sanitizePhone(phone);
    final api = _apiFor(VerificationChannel.sms);

    if (!api.isConfigured) {
      return VerificationResult.failure(
        'Servicio de mensajería no configurado. Defina SMS_API_KEY (y '
        'RCS_SENDER si usa RCS) en .env con --dart-define-from-file=.env',
      );
    }

    try {
      _activeSession = await api.sendCode(normalized);
    } on VerificationApiException catch (e) {
      return VerificationResult.failure(e.message);
    } catch (e) {
      return VerificationResult.failure(_networkErrorMessage(e));
    }

    return VerificationResult.success(
      message: _successMessage(normalized),
      sessionId: _activeSession!.sessionId,
      channel: VerificationChannel.sms,
    );
  }

  String _networkErrorMessage(Object error) {
    if (error is SocketException) {
      return 'Sin conexión a internet. Verifique su red e intente de nuevo.';
    }
    if (error is TimeoutException) {
      return 'El servicio SMS tardó demasiado. Intente de nuevo.';
    }
    final text = error.toString();
    if (text.isNotEmpty && text != 'Exception') {
      return 'No se pudo enviar el código: $text';
    }
    return 'No se pudo enviar el código. Intente de nuevo.';
  }

  Future<VerificationResult> verifyPhoneCode(
    String inputCode, {
    required String phone,
  }) async {
    final codeError = Validators.verificationCode(inputCode);
    if (codeError != null) {
      return VerificationResult.failure(codeError);
    }

    final session = _activeSession;
    if (session == null) {
      return VerificationResult.failure(
        'No hay verificación pendiente. Solicite un código nuevo.',
      );
    }

    final normalized = InputSanitizer.sanitizePhone(phone);
    final api = _apiFor(VerificationChannel.sms);

    try {
      await api.verifyCode(
        sessionId: session.sessionId,
        code: inputCode,
        contact: normalized,
      );
    } on VerificationApiException catch (e) {
      return VerificationResult.failure(e.message);
    } catch (_) {
      return VerificationResult.failure(
        'No se pudo verificar el código. Intente de nuevo.',
      );
    }

    _activeSession = null;
    return VerificationResult.verified(
      contact: normalized,
      channel: VerificationChannel.sms,
    );
  }

  String _successMessage(String contact) {
    if (VerificationConfig.usesRcsDelivery) {
      return 'Código enviado por RCS (o SMS) al teléfono +52 $contact.';
    }
    return 'Código enviado por SMS al teléfono +52 $contact.';
  }

  void clear() {
    _activeSession = null;
    _rcsSms.clear();
    for (final api in _apis.values) {
      api.clear();
    }
    _apis.clear();
  }
}

class VerificationResult {
  const VerificationResult._({
    required this.success,
    this.message,
    this.contact,
    this.sessionId,
    this.channel,
  });

  final bool success;
  final String? message;
  final String? contact;
  final String? sessionId;
  final VerificationChannel? channel;

  bool get isVerified => contact != null;

  factory VerificationResult.success({
    required String message,
    String? sessionId,
    VerificationChannel? channel,
  }) =>
      VerificationResult._(
        success: true,
        message: message,
        sessionId: sessionId,
        channel: channel,
      );

  factory VerificationResult.verified({
    required String contact,
    VerificationChannel? channel,
  }) =>
      VerificationResult._(
        success: true,
        message: 'Teléfono verificado correctamente',
        contact: contact,
        channel: channel,
      );

  factory VerificationResult.failure(String message) =>
      VerificationResult._(success: false, message: message);
}
