//* Validaciones centralizadas para todos los formularios de la app.
//? Sin dependencias externas (solo dart:core).
//! mexicoPhone(), password(), email(): validación crítica antes de persistir o enviar SMS.
class Validators {
  Validators._();

  static String? required(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingrese $fieldName';
    }
    return null;
  }

  //* Permite letras Unicode, espacios, apóstrofes y guiones.
  static String? name(String? value, String fieldName) {
    final base = required(value, fieldName);
    if (base != null) return base;
    final trimmed = value!.trim();
    if (trimmed.length < 2) {
      return '$fieldName debe tener al menos 2 caracteres';
    }
    if (!RegExp(r"^[\p{L}\s'.-]+$", unicode: true).hasMatch(trimmed)) {
      return '$fieldName contiene caracteres no válidos';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingrese el correo electrónico';
    }
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Correo electrónico no válido';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingrese el teléfono';
    }
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 15) {
      return 'El teléfono debe tener entre 10 y 15 dígitos';
    }
    return null;
  }

  //! Teléfono celular mexicano: exactamente 10 dígitos (sin contar +52).
  static String? mexicoPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingrese el teléfono';
    }
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) {
      return 'El teléfono debe tener exactamente 10 dígitos';
    }
    if (!RegExp(r'^[1-9]\d{9}$').hasMatch(digits)) {
      return 'Número de teléfono no válido';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Ingrese una contraseña';
    }
    if (value.length < 6) {
      return 'Mínimo 6 caracteres';
    }
    if (value.length > 64) {
      return 'Máximo 64 caracteres';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final base = password(value);
    if (base != null) return base;
    if (value != original) {
      return 'Las contraseñas no coinciden';
    }
    return null;
  }

  static String? age(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingrese la edad del paciente';
    }
    final age = int.tryParse(value.trim());
    if (age == null || age < 1 || age > 120) {
      return 'Edad no válida (1–120)';
    }
    return null;
  }

  static String? medicationName(String? value) {
    final base = required(value, 'el nombre del medicamento');
    if (base != null) return base;
    if (value!.trim().length < 2) {
      return 'El nombre debe tener al menos 2 caracteres';
    }
    return null;
  }

  //! Código OTP de Firebase: 6 dígitos numéricos.
  static String? verificationCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingrese el código de verificación';
    }
    if (!RegExp(r'^\d{6}$').hasMatch(value.trim())) {
      return 'El código debe tener 6 dígitos';
    }
    return null;
  }

  static String? alarmTime(int hour, int minute) {
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return 'Hora no válida';
    }
    return null;
  }
}
