//* Catálogo fijo de parentescos para el selector del familiar a cargo.
//? Sin dependencias externas.
//* Evita texto libre y normaliza valores guardados en SQLite.
class FamilyRelations {
  FamilyRelations._();

  static const options = [
    'Hijo / Hija',
    'Esposo / Esposa',
    'Padre / Madre',
    'Nieto / Nieta',
    'Hermano / Hermana',
    'Cuidador(a)',
    'Otro familiar',
  ];
}
