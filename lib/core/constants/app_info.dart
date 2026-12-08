//* Metadatos públicos de MediAmigo (versión, nombre, características).
//! Mantener alineado con README.md y pubspec.yaml (version: 2.3.2+5).
abstract final class AppInfo {
  static const String appName = 'MediAmigo';
  static const String version = '2.3.2';
  static const String buildNumber = '5';
  /// Texto visible en UI (mismo formato que README: «2.3.2 (build 5)»).
  static const String versionDisplay = '$version (build $buildNumber)';
  static const String buildLabel = '$version+$buildNumber';
  static const String tagline =
      'Seguimiento de medicamentos para adultos mayores (70+) y sus familiares.';

  static const List<AppFeature> features = [
    AppFeature(
      iconName: 'medication',
      title: 'Medicamentos y alarmas',
      description:
          'Registre medicamentos, programe recordatorios por hora y día, y reciba notificaciones locales.',
    ),
    AppFeature(
      iconName: 'sms',
      title: 'Verificación por SMS',
      description:
          'Cuenta segura con código al teléfono celular; sin correo electrónico.',
    ),
    AppFeature(
      iconName: 'emergency',
      title: 'Contacto de emergencia',
      description:
          'El teléfono de la cuenta avisa al familiar con SMS del historial y llamada directa.',
    ),
    AppFeature(
      iconName: 'history',
      title: 'Historial de tomas',
      description:
          'Consulte tomas registradas, pendientes y faltantes desde el panel principal.',
    ),
    AppFeature(
      iconName: 'pillbox',
      title: 'Pastillero Wi‑Fi',
      description:
          'Vincule el pastillero al crear la cuenta o más tarde desde el menú; casa, Hotspot o red compartida.',
    ),
    AppFeature(
      iconName: 'accessibility',
      title: 'Diseño accesible',
      description:
          'Texto amplio, alto contraste y menú lateral fácil de usar para personas de 70 años o más.',
    ),
  ];
}

class AppFeature {
  const AppFeature({
    required this.iconName,
    required this.title,
    required this.description,
  });

  final String iconName;
  final String title;
  final String description;
}
