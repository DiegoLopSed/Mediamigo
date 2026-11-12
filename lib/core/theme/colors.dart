//* Paleta MediAmigo — teal médico cálido, alto contraste para 60+.
import 'package:flutter/material.dart';

abstract final class AppColors {
  //* Marca — teal médico (referencia visual senior-friendly)
  static const Color primary = Color(0xFF0D9488);
  static const Color primaryDark = Color(0xFF0F766E);
  static const Color primaryLight = Color(0xFF7BC9B7);
  static const Color secondary = Color(0xFF22C55E);
  static const Color alert = Color(0xFFDC2626);
  static const Color medicalAccent = Color(0xFFF97316);

  //* Superficies — modo claro (crema + menta)
  static const Color background = Color(0xFFFEF7ED);
  static const Color surface = Color(0xFFF0FDFA);
  static const Color card = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF5C534A);
  static const Color textWarm = Color(0xFF4B3621);
  static const Color border = Color(0xFFE8DDD0);

  //* Navegación inferior (barra oscura flotante)
  static const Color navBar = Color(0xFF1A2E2A);
  static const Color navBarInactive = Color(0xFF9CA3AF);

  //* Superficies — modo oscuro
  static const Color backgroundDark = Color(0xFF0F1F1C);
  static const Color surfaceDark = Color(0xFF1A2E2A);
  static const Color textPrimaryDark = Color(0xFFF0FDFA);
  static const Color textSecondaryDark = Color(0xFF94B8B0);
  static const Color borderDark = Color(0xFF2D4A44);

  //* Estados de adherencia
  static const Color success = secondary;
  static const Color warning = medicalAccent;
  static const Color pending = primary;
  static const Color missed = alert;

  //* Compatibilidad con código legado
  static const Color accent = secondary;
  static const Color error = alert;
}
