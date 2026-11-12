//* Configuración OTP por SMS/RCS o modo desarrollo local.
//? Valores sensibles solo desde AppEnv (--dart-define-from-file=.env).
//! Nunca hardcodear API keys aquí.
import '../../core/config/app_env.dart';

class VerificationConfig {
  VerificationConfig._();

  /// Override solo para tests; en runtime usa [AppEnv] + clave presente.
  static bool? _useLocalDevOverride;

  /// `true` = código fijo [devVerificationCode] (sin mensajes reales).
  /// Si no hay `SMS_API_KEY`, siempre fuerza modo local.
  static bool get useLocalDev {
    if (_useLocalDevOverride != null) return _useLocalDevOverride!;
    if (AppEnv.smsApiKey.trim().isEmpty) return true;
    return AppEnv.useLocalDev;
  }

  static set useLocalDev(bool value) => _useLocalDevOverride = value;

  static void clearOverrides() => _useLocalDevOverride = null;

  static String get devVerificationCode => AppEnv.devVerificationCode;

  @Deprecated('Use devVerificationCode')
  static String get devFallbackCode => devVerificationCode;

  static const int otpExpirySeconds = 600;
  static const int otpCodeLength = 6;
  static const int mexicoCountryCode = 52;

  static String get smsApiKey => AppEnv.smsApiKey.trim();
  static String get smsCompanyName => AppEnv.smsCompanyName.trim();
  static String get smsOtpTemplate => AppEnv.smsOtpTemplate.trim();

  /// `true` = intenta RCS primero (fallback a SMS del proveedor).
  static bool get preferRcsChannel => AppEnv.preferRcsChannel;

  static String get rcsSender => AppEnv.rcsSender.trim();
  static String get smsSender => AppEnv.smsSender.trim();

  /// 1 = SMS, 2 = RCS. Sin remitente RCS se usa SMS.
  static int get messagingChannelCode =>
      preferRcsChannel && rcsSender.isNotEmpty ? 2 : 1;

  static bool get isRcsSmsConfigured =>
      smsApiKey.isNotEmpty && smsCompanyName.isNotEmpty;

  static bool get usesRcsDelivery => messagingChannelCode == 2;
}
