//* Variables de entorno inyectadas en compile-time (--dart-define-from-file=.env).
//! No incluir secretos en el código fuente ni en el repositorio.
abstract final class AppEnv {
  /// `true` = OTP local sin SMS reales. Por defecto true.
  static const bool useLocalDev = bool.fromEnvironment(
    'USE_LOCAL_DEV',
    defaultValue: true,
  );

  static const String devVerificationCode = String.fromEnvironment(
    'DEV_VERIFICATION_CODE',
    defaultValue: '123456',
  );

  static const String smsApiKey = String.fromEnvironment(
    'SMS_API_KEY',
    defaultValue: '',
  );

  static const String smsCompanyName = String.fromEnvironment(
    'SMS_COMPANY_NAME',
    defaultValue: 'MediAmigo',
  );

  static const String smsOtpTemplate = String.fromEnvironment(
    'SMS_OTP_TEMPLATE',
    defaultValue: 'l',
  );

  static const bool preferRcsChannel = bool.fromEnvironment(
    'PREFER_RCS_CHANNEL',
    defaultValue: true,
  );

  static const String rcsSender = String.fromEnvironment(
    'RCS_SENDER',
    defaultValue: '',
  );

  static const String smsSender = String.fromEnvironment(
    'SMS_SENDER',
    defaultValue: '',
  );
}
