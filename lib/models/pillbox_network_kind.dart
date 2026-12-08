//* Tipos de red para vincular el pastillero (lenguaje 70+, sin jerga técnica).
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

enum PillboxNetworkKind {
  home,
  hotspot,
  shared,
}

/// Una diapositiva educativa del asistente de Wi‑Fi.
class PillboxNetworkGuideSlide {
  const PillboxNetworkGuideSlide({
    required this.title,
    required this.body,
    required this.icon,
  });

  final String title;
  final String body;
  final IconData icon;
}

extension PillboxNetworkKindX on PillboxNetworkKind {
  String get title => switch (this) {
        PillboxNetworkKind.home => 'Wi‑Fi del hogar',
        PillboxNetworkKind.hotspot => 'Datos del celular (Hotspot)',
        PillboxNetworkKind.shared => 'Red de institución',
      };

  String get shortLabel => switch (this) {
        PillboxNetworkKind.home => 'Hogar',
        PillboxNetworkKind.hotspot => 'Hotspot',
        PillboxNetworkKind.shared => 'Universidad / clínica',
      };

  String get description => switch (this) {
        PillboxNetworkKind.home =>
          'El router de la casa (Totalplay, Infinitum, Izzi u otro).',
        PillboxNetworkKind.hotspot =>
          'El celular crea su propia Wi‑Fi. Es la forma más segura de probar.',
        PillboxNetworkKind.shared =>
          'Wi‑Fi de universidad, escuela, asilo, clínica o zona de proveedores. '
              'Muchas veces no deja que el celular hable con el pastillero.',
      };

  /// Nota visible al elegir la red (qué esperar).
  String get selectionNote => switch (this) {
        PillboxNetworkKind.home =>
          'Celular y pastillero deben estar en la misma Wi‑Fi de la casa '
          '(no use «red de invitados»).',
        PillboxNetworkKind.hotspot =>
          'Ideal si está en la universidad o en una zona de proveedores: '
          'el celular y el pastillero se ven entre sí sin depender de esa red.',
        PillboxNetworkKind.shared =>
          'Si la institución tiene «zona exclusiva para proveedores» o Wi‑Fi '
          'con aislamiento, la búsqueda fallará aunque ambos tengan Internet. '
          'En ese caso use Hotspot.',
      };

  /// Pasos grandes, uno por línea, para adultos mayores.
  List<String> get setupSteps => switch (this) {
        PillboxNetworkKind.home => const [
            'Encienda el pastillero y espere a que se conecte a la Wi‑Fi.',
            'En el celular, conecte la misma Wi‑Fi de la casa.',
            'Vuelva a MediAmigo y toque «Buscar pastillero».',
          ],
        PillboxNetworkKind.hotspot => const [
            'En el celular: Ajustes → Hotspot / Zona Wi‑Fi y actívelo.',
            'Anote el nombre y la clave del Hotspot.',
            'En el pastillero (App Lab), elija esa red e ingrese la clave.',
            'Quédese en MediAmigo con el Hotspot activo y toque «Buscar pastillero».',
          ],
        PillboxNetworkKind.shared => const [
            'Conecte celular y pastillero a la misma red del lugar.',
            'Anote la IP del pastillero en App Lab (puede ser 10.92.40.x).',
            'Si la red es de proveedores o aísla aparatos, cambie a Hotspot.',
            'Toque «Buscar pastillero» o use la opción avanzada con esa IP.',
          ],
      };

  /// Diapositivas del asistente (qué es / cómo configurar / si falla).
  List<PillboxNetworkGuideSlide> get guideSlides => switch (this) {
        PillboxNetworkKind.home => const [
            PillboxNetworkGuideSlide(
              title: 'Qué es esta red',
              body:
                  'Es la Wi‑Fi de su casa. El pastillero y el celular '
                  'deben usar exactamente la misma red.',
              icon: Symbols.home,
            ),
            PillboxNetworkGuideSlide(
              title: 'Cómo configurarla',
              body:
                  '1) Encienda el pastillero y únalo a la Wi‑Fi del hogar.\n'
                  '2) En el celular, elija esa misma Wi‑Fi.\n'
                  '3) Abra MediAmigo y busque el pastillero.',
              icon: Symbols.settings,
            ),
            PillboxNetworkGuideSlide(
              title: 'Si no conecta',
              body:
                  'Evite la red de invitados. Reinicie el router o pruebe '
                  'Hotspot del celular para comprobar que el pastillero funciona.',
              icon: Symbols.help,
            ),
          ],
        PillboxNetworkKind.hotspot => const [
            PillboxNetworkGuideSlide(
              title: 'Qué es esta red',
              body:
                  'El celular comparte sus datos creando una Wi‑Fi pequeña. '
                  'Es la mejor opción en universidad o zona de proveedores.',
              icon: Symbols.smartphone,
            ),
            PillboxNetworkGuideSlide(
              title: 'Cómo configurarla',
              body:
                  '1) Active Hotspot / Zona Wi‑Fi en el celular.\n'
                  '2) En el pastillero, conecte a esa red con la clave.\n'
                  '3) No apague el Hotspot mientras busca en MediAmigo.',
              icon: Symbols.settings,
            ),
            PillboxNetworkGuideSlide(
              title: 'Para sus pruebas',
              body:
                  'Use Hotspot para probar alarmas, casillas A–H e imágenes. '
                  'Así comprueba el pastillero aunque la red del edificio bloquee aparatos.',
              icon: Symbols.science,
            ),
          ],
        PillboxNetworkKind.shared => const [
            PillboxNetworkGuideSlide(
              title: 'Qué es esta red',
              body:
                  'Wi‑Fi de universidad, clínica o «zona de proveedores». '
                  'A menudo usa IP 10.x y no permite que un celular hable con el pastillero.',
              icon: Symbols.apartment,
            ),
            PillboxNetworkGuideSlide(
              title: 'Cómo intentarla',
              body:
                  '1) Une celular y pastillero a la misma SSID.\n'
                  '2) Anote la IP del pastillero en App Lab.\n'
                  '3) Busque en MediAmigo o escriba esa IP en opción avanzada.',
              icon: Symbols.settings,
            ),
            PillboxNetworkGuideSlide(
              title: 'Si la institución aísla aparatos',
              body:
                  'Aunque ambos tengan Internet, no se verán entre sí. '
                  'No es un fallo del pastillero: cambie a Hotspot para completar las pruebas.',
              icon: Symbols.warning,
            ),
          ],
      };

  String get failureHint => switch (this) {
        PillboxNetworkKind.home =>
          'Revise que el pastillero esté encendido y en la misma Wi‑Fi que el celular. Si el router tiene «red de invitados», no la use.',
        PillboxNetworkKind.hotspot =>
          'Mantenga el Hotspot encendido. El pastillero debe unirse a la red del celular (no solo a datos móviles sin Hotspot).',
        PillboxNetworkKind.shared =>
          'En redes de institución o zona de proveedores (IP 10.x) suele haber aislamiento. '
              'Use la IP del pastillero en opción avanzada, o —más fiable— Hotspot del celular.',
      };

  IconData get icon => switch (this) {
        PillboxNetworkKind.home => Symbols.home,
        PillboxNetworkKind.hotspot => Symbols.smartphone,
        PillboxNetworkKind.shared => Symbols.apartment,
      };

  Duration get probeTimeout => switch (this) {
        PillboxNetworkKind.home => const Duration(milliseconds: 450),
        PillboxNetworkKind.hotspot => const Duration(milliseconds: 650),
        PillboxNetworkKind.shared => const Duration(milliseconds: 900),
      };

  String get manualIpHint => switch (this) {
        PillboxNetworkKind.home => 'Ejemplo: 192.168.1.50',
        PillboxNetworkKind.hotspot => 'Ejemplo: 192.168.43.20',
        PillboxNetworkKind.shared => 'Ejemplo: 10.92.40.50',
      };
}
