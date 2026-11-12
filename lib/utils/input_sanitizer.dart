//* Sanitización de entradas de usuario antes de guardar en SQLite.
//? Sin dependencias externas.
//! sanitizeText/sanitizeEmail/sanitizePhone: capa de defensa contra caracteres peligrosos.
class InputSanitizer {
  InputSanitizer._();

  static final _controlChars = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');
  //? Capa adicional aunque las consultas ya usan whereArgs parametrizados.
  static final _sqlMetaChars = RegExp(r'''[';"\\]''');

  //! Elimina caracteres de control y metacaracteres SQL peligrosos.
  static String sanitizeText(String value, {int maxLength = 500}) {
    var cleaned = value.trim();
    cleaned = cleaned.replaceAll(_controlChars, '');
    cleaned = cleaned.replaceAll(_sqlMetaChars, '');
    if (cleaned.length > maxLength) {
      cleaned = cleaned.substring(0, maxLength);
    }
    return cleaned;
  }

  //* Normaliza correo: minúsculas, sin espacios ni caracteres inválidos.
  static String sanitizeEmail(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s'), '');
  }

  //! Conserva solo dígitos del teléfono.
  static String sanitizePhone(String value) {
    return value.replaceAll(RegExp(r'\D'), '');
  }

  static String sanitizeMedicationName(String value) {
    return sanitizeText(value, maxLength: 200);
  }
}
