//* OTP por SMS/RCS (SMS Masivos) con validación server-side.
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/enums/verification_channel.dart';
import 'verification_api_service.dart';
import 'verification_config.dart';

class RcsSmsVerificationApi implements VerificationApiService {
  static const _baseUrl = 'https://api.smsmasivos.com.mx';
  static const _timeout = Duration(seconds: 45);

  String? _sessionId;
  String? _pendingContact;

  @override
  VerificationChannel get channel => VerificationChannel.sms;

  @override
  bool get isConfigured => VerificationConfig.isRcsSmsConfigured;

  @override
  Future<VerificationSession> sendCode(String contact) async {
    final response = await _post('/otp/send', _sendPayload(contact));

    if (!_isSuccess(response)) {
      throw VerificationApiException(_messageFrom(response));
    }

    _sessionId = contact;
    _pendingContact = contact;

    return VerificationSession(
      sessionId: contact,
      channel: channel,
      contact: contact,
      expiresInSeconds: VerificationConfig.otpExpirySeconds,
    );
  }

  Future<void> resendCode(String contact) async {
    final response = await _post('/otp/resend', {
      'phone_number': contact,
      'country_code': VerificationConfig.mexicoCountryCode,
      'locale': 'es',
      ..._channelPayload(),
    });

    if (!_isSuccess(response)) {
      throw VerificationApiException(_messageFrom(response));
    }

    _sessionId = contact;
    _pendingContact = contact;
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

    if (_pendingContact != contact) {
      throw VerificationApiException(
        'El teléfono no coincide con la solicitud de verificación.',
      );
    }

    final response = await _post('/otp/verify', {
      'phone_number': contact,
      'verification_code': code.trim(),
      'locale': 'es',
    });

    if (!_isSuccess(response)) {
      throw VerificationApiException(_messageFrom(response));
    }

    clear();
  }

  @override
  void clear() {
    _sessionId = null;
    _pendingContact = null;
  }

  Map<String, dynamic> _sendPayload(String contact) {
    final payload = <String, dynamic>{
      'phone_number': contact,
      'country_code': VerificationConfig.mexicoCountryCode,
      'company': VerificationConfig.smsCompanyName,
      'template': VerificationConfig.smsOtpTemplate,
      'code_length': VerificationConfig.otpCodeLength,
      'code_type': 'numeric',
      'locale': 'es',
    };

    if (VerificationConfig.smsSender.isNotEmpty) {
      payload['sender'] = VerificationConfig.smsSender;
    }

    return payload;
  }

  Map<String, dynamic> _channelPayload() => {
        if (VerificationConfig.smsSender.isNotEmpty)
          'sender': VerificationConfig.smsSender,
      };

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse('$_baseUrl$path');

    try {
      final response = await http
          .post(
            uri,
            headers: {
              'apikey': VerificationConfig.smsApiKey,
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);

      return _parseBody(response);
    } on TimeoutException {
      return _errorMap('El servicio de mensajería tardó demasiado en responder.');
    } on http.ClientException catch (e) {
      return _errorMap(
        'No se pudo conectar con SMS Masivos. Verifique su internet '
        '(${e.message}).',
      );
    } catch (e) {
      return _errorMap('Error al contactar SMS Masivos: $e');
    }
  }

  Map<String, dynamic> _parseBody(http.Response response) {
    final raw = response.body.trim();
    if (raw.isEmpty) {
      return _errorMap(
        'Respuesta vacía del servicio (${response.statusCode}).',
      );
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      // No JSON.
    }

    return _errorMap(
      'Respuesta inválida del servicio (${response.statusCode}).',
    );
  }

  Map<String, dynamic> _errorMap(String message) => {
        'success': false,
        'message': message,
      };

  bool _isSuccess(Map<String, dynamic> response) {
    final success = response['success'];
    if (success == true || success == 'true' || success == 1) return true;

    final code = response['code']?.toString();
    if (code == 'verification_01' || code == 'validation_01') return true;

    final status = response['status'];
    if (status == 200 || status == '200') return true;

    return false;
  }

  String _messageFrom(Map<String, dynamic> response) {
    final code = response['code']?.toString();
    final apiMessage = response['message']?.toString();

    final mapped = switch (code) {
      'auth_01' => 'Falta la API Key del servicio SMS.',
      'auth_05' =>
        'API Key inválida. Verifique su clave en SMS Masivos → Integraciones.',
      'auth_06' => 'Cuenta SMS Masivos suspendida. Contacte a soporte.',
      'auth_04' =>
        'Su IP no está autorizada en SMS Masivos. Revise la lista blanca de IPs.',
      'verification_02' => 'El código expiró. Solicite uno nuevo.',
      'verification_03' =>
        'Ya se envió un código. Use reenviar o espere unos minutos.',
      'verification_04' => 'Este teléfono ya fue verificado.',
      'verification_05' =>
        'No se pudo enviar el SMS. Verifique créditos y número en SMS Masivos.',
      'verification_07' => 'Número de teléfono incorrecto.',
      'verification_08' => 'Código de país incorrecto.',
      'verification_09' => 'Longitud de código no permitida por el proveedor.',
      'verification_18' => 'Lada no soportada para este servicio.',
      'verification_20' => 'Falta el nombre de la empresa en la configuración.',
      'verification_25' =>
        'El código expiró sin validarse. Solicite uno nuevo.',
      'validation_02' => 'El código expiró. Solicite uno nuevo.',
      'validation_03' =>
        'No hay verificación pendiente para este teléfono.',
      'validation_04' =>
        'Demasiados intentos. Espere un momento e intente de nuevo.',
      'validation_05' => 'Código incorrecto. Revise e intente de nuevo.',
      'validation_06' => 'Este teléfono ya fue verificado.',
      'validation_07' => 'Número de teléfono incorrecto.',
      'validation_08' => 'Código incorrecto o no enviado.',
      _ => null,
    };

    if (mapped != null) return mapped;
    if (apiMessage != null && apiMessage.isNotEmpty) return apiMessage;
    return 'No se pudo completar la verificación. Intente de nuevo.';
  }
}
