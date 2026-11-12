//* Casillas del pastillero electrónico (A–H) alineadas con ARDUINO/sketch.
import 'package:flutter/material.dart';

class PillboxCompartment {
  const PillboxCompartment({
    required this.letter,
    required this.index,
    required this.colorName,
    required this.color,
  });

  final String letter;
  final int index;
  final String colorName;
  final Color color;

  static const List<PillboxCompartment> all = [
    PillboxCompartment(letter: 'A', index: 0, colorName: 'Blanco', color: Color(0xFFFFFFFF)),
    PillboxCompartment(letter: 'B', index: 1, colorName: 'Morado', color: Color(0xFF8E2DE2)),
    PillboxCompartment(letter: 'C', index: 2, colorName: 'Azul', color: Color(0xFF1E5BFF)),
    PillboxCompartment(letter: 'D', index: 3, colorName: 'Rojo', color: Color(0xFFE53935)),
    PillboxCompartment(letter: 'E', index: 4, colorName: 'Verde', color: Color(0xFF2E9E44)),
    PillboxCompartment(letter: 'F', index: 5, colorName: 'Amarillo', color: Color(0xFFFFD600)),
    PillboxCompartment(letter: 'G', index: 6, colorName: 'Naranja', color: Color(0xFFFF7A00)),
    PillboxCompartment(letter: 'H', index: 7, colorName: 'Cyan', color: Color(0xFF00D8E8)),
  ];

  static PillboxCompartment? byLetter(String? letter) {
    if (letter == null || letter.isEmpty) return null;
    final normalized = letter.trim().toUpperCase();
    for (final c in all) {
      if (c.letter == normalized) return c;
    }
    return null;
  }

  String get label => '$letter · $colorName';
}
