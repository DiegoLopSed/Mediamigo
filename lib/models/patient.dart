//* Modelo del paciente que usa el pastillero (tabla SQLite `patients`).
//? Sin dependencias externas; serialización manual con toMap/fromMap.
//! toMap/fromMap: mapeo crítico entre UI y base de datos local.
class Patient {
  const Patient({
    this.id,
    required this.name,
    this.age,
    this.birthDate,
    this.conditions,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final int? age;
  final String? birthDate;
  final String? conditions;
  final DateTime createdAt;

  //! Serialización para insert/update en SQLite.
  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'age': age,
        'birth_date': birthDate,
        'conditions': conditions,
        'created_at': createdAt.toIso8601String(),
      };

  factory Patient.fromMap(Map<String, Object?> map) => Patient(
        id: map['id'] as int?,
        name: map['name'] as String,
        age: map['age'] as int?,
        birthDate: map['birth_date'] as String?,
        conditions: map['conditions'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );
}
