//* Modelo de medicamento asociado a un paciente (tabla `medications`).
//? Sin dependencias externas.
//! patientId: vínculo obligatorio con el paciente dueño del registro.
//! compartmentLetter: casilla A–H del pastillero (opcional).
class Medication {
  const Medication({
    this.id,
    required this.patientId,
    required this.name,
    this.dosage,
    this.notes,
    this.compartmentLetter,
    required this.createdAt,
  });

  final int? id;
  final int patientId;
  final String name;
  final String? dosage;
  final String? notes;
  /// Casilla del pastillero Arduino (`A`..`H`). Null = sin pastillero.
  final String? compartmentLetter;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'patient_id': patientId,
        'name': name,
        'dosage': dosage,
        'notes': notes,
        'compartment_letter': compartmentLetter,
        'created_at': createdAt.toIso8601String(),
      };

  factory Medication.fromMap(Map<String, Object?> map) => Medication(
        id: map['id'] as int?,
        patientId: map['patient_id'] as int,
        name: map['name'] as String,
        dosage: map['dosage'] as String?,
        notes: map['notes'] as String?,
        compartmentLetter: map['compartment_letter'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Medication copyWith({
    int? id,
    int? patientId,
    String? name,
    String? dosage,
    String? notes,
    String? compartmentLetter,
    DateTime? createdAt,
    bool clearCompartment = false,
  }) =>
      Medication(
        id: id ?? this.id,
        patientId: patientId ?? this.patientId,
        name: name ?? this.name,
        dosage: dosage ?? this.dosage,
        notes: notes ?? this.notes,
        compartmentLetter:
            clearCompartment ? null : (compartmentLetter ?? this.compartmentLetter),
        createdAt: createdAt ?? this.createdAt,
      );
}
