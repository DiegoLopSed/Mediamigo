//* Tipos de red para vincular el pastillero (lenguaje 70+, sin jerga técnica).
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

enum PillboxNetworkKind {
  home,
  hotspot,
  shared,
}

extension PillboxNetworkKindX on PillboxNetworkKind {
  String get title => switch (this) {
        PillboxNetworkKind.home => 'Wi‑Fi del hogar',
        PillboxNetworkKind.hotspot => 'Datos del celular (Hotspot)',
        PillboxNetworkKind.shared => 'Red compartida',
      };

  String get shortLabel => switch (this) {
        PillboxNetworkKind.home => 'Hogar',
        PillboxNetworkKind.hotspot => 'Hotspot',
        PillboxNetworkKind.shared => 'Escuela / asilo',
      };

  String get description => switch (this) {
        PillboxNetworkKind.home =>
          'El router de la casa (Totalplay, Infinitum, Izzi u otro).',
        PillboxNetworkKind.hotspot =>
          'Encienda el Hotspot del celular y conecte el pastillero a esa red.',
        PillboxNetworkKind.shared =>
          'Wi‑Fi de escuela, asilo, casa hogar o clínica. Si no conecta, use Hotspot.',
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
            'En el pastillero, elija la red del Hotspot e ingrese la clave.',
            'Quédese en MediAmigo (con Hotspot activo) y toque «Buscar pastillero».',
          ],
        PillboxNetworkKind.shared => const [
            'Conecte celular y pastillero a la misma red del lugar.',
            'Si la red bloquea aparatos entre sí, use Hotspot del celular.',
            'Toque «Buscar pastillero» cuando ambos estén listos.',
          ],
      };

  String get failureHint => switch (this) {
        PillboxNetworkKind.home =>
          'Revise que el pastillero esté encendido y en la misma Wi‑Fi que el celular. Si el router tiene «red de invitados», no la use.',
        PillboxNetworkKind.hotspot =>
          'Mantenga el Hotspot encendido. El pastillero debe unirse a la red del celular (no solo a datos móviles sin Hotspot).',
        PillboxNetworkKind.shared =>
          'Muchas redes de escuela o asilo no dejan que un celular hable con el pastillero. La opción más segura es usar Hotspot.',
      };

  IconData get icon => switch (this) {
        PillboxNetworkKind.home => Symbols.home,
        PillboxNetworkKind.hotspot => Symbols.smartphone,
        PillboxNetworkKind.shared => Symbols.apartment,
      };

  Duration get probeTimeout => switch (this) {
        PillboxNetworkKind.home => const Duration(milliseconds: 450),
        PillboxNetworkKind.hotspot => const Duration(milliseconds: 600),
        PillboxNetworkKind.shared => const Duration(milliseconds: 700),
      };
}
