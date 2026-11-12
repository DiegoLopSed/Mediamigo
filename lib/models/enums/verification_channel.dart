//* Canales soportados para verificación de contacto (correo, SMS, voz).
enum VerificationChannel {
  email('email', 'Correo electrónico'),
  sms('sms', 'Mensaje SMS'),
  voice('voice', 'Llamada telefónica');

  const VerificationChannel(this.value, this.label);

  final String value;
  final String label;

  static VerificationChannel fromValue(String value) {
    return VerificationChannel.values.firstWhere(
      (c) => c.value == value,
      orElse: () => VerificationChannel.email,
    );
  }
}
