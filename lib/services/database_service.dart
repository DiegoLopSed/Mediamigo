//* Capa de acceso a datos SQLite local (pacientes, familiares, medicamentos, alarmas).
//? Dependencias: sqflite, path.
//! Todas las consultas usan whereArgs parametrizados; clearAllData() borra toda la cuenta local.
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/family_member.dart';
import '../models/medication.dart';
import '../models/medication_alarm.dart';
import '../models/medication_intake.dart';
import '../models/patient.dart';

//* Singleton que centraliza lectura y escritura en SQLite.
class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  //* Nombre del archivo de base de datos en el dispositivo.
  static const _dbName = 'mediamigo.db';
  //? Versión del esquema; incrementar si se agregan migraciones.
  static const _dbVersion = 4;

  //* Conexión única reutilizada durante la vida de la app.
  Database? _db;

  //! Acceso lazy a la BD; crea la conexión en el primer uso.
  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  //* Abre o crea el archivo SQLite en el almacenamiento del dispositivo.
  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  //! Crea las tablas iniciales al instalar la app por primera vez.
  Future<void> _onCreate(Database db, int version) async {
    //* Tabla principal del paciente que usa el pastillero.
    await db.execute('''
      CREATE TABLE patients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        age INTEGER,
        birth_date TEXT,
        conditions TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    //* Cuenta del familiar a cargo (login local).
    await db.execute('''
      CREATE TABLE family_members (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        relation TEXT NOT NULL,
        email TEXT NOT NULL,
        phone TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        email_verified INTEGER NOT NULL DEFAULT 0,
        phone_verified INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE
      )
    ''');
    //* Medicamentos asociados a cada paciente.
    await db.execute('''
      CREATE TABLE medications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        dosage TEXT,
        notes TEXT,
        compartment_letter TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE
      )
    ''');
    //* Alarmas semanales por medicamento.
    await db.execute('''
      CREATE TABLE medication_alarms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medication_id INTEGER NOT NULL,
        hour INTEGER NOT NULL,
        minute INTEGER NOT NULL,
        days_of_week TEXT NOT NULL,
        enabled INTEGER NOT NULL DEFAULT 1,
        notification_id INTEGER NOT NULL,
        FOREIGN KEY (medication_id) REFERENCES medications(id) ON DELETE CASCADE
      )
    ''');
    await _createIntakesTable(db);
    await _ensureUniqueCompartmentIndex(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createIntakesTable(db);
    }
    if (oldVersion < 3) {
      await _addCompartmentLetterColumn(db);
    }
    if (oldVersion < 4) {
      await _ensureUniqueCompartmentIndex(db);
    }
  }

  Future<void> _addCompartmentLetterColumn(Database db) async {
    final info = await db.rawQuery('PRAGMA table_info(medications)');
    final hasColumn = info.any((row) => row['name'] == 'compartment_letter');
    if (!hasColumn) {
      await db.execute(
        'ALTER TABLE medications ADD COLUMN compartment_letter TEXT',
      );
    }
  }

  //! Una casilla A–H solo puede tener un medicamento por paciente (NULL permitido).
  Future<void> _ensureUniqueCompartmentIndex(Database db) async {
    // Liberar duplicados previos: conserva el de menor id, limpia el resto.
    await db.execute('''
      UPDATE medications
      SET compartment_letter = NULL
      WHERE id NOT IN (
        SELECT MIN(id) FROM medications
        WHERE compartment_letter IS NOT NULL AND compartment_letter != ''
        GROUP BY patient_id, UPPER(compartment_letter)
      )
      AND compartment_letter IS NOT NULL
      AND compartment_letter != ''
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_med_patient_compartment
      ON medications(patient_id, compartment_letter)
      WHERE compartment_letter IS NOT NULL AND compartment_letter != ''
    ''');
  }

  Future<void> _createIntakesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS medication_intakes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medication_id INTEGER NOT NULL,
        alarm_id INTEGER,
        scheduled_at TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        recorded_at TEXT,
        recorded_by_profile_id INTEGER,
        notes TEXT,
        FOREIGN KEY (medication_id) REFERENCES medications(id) ON DELETE CASCADE,
        FOREIGN KEY (alarm_id) REFERENCES medication_alarms(id) ON DELETE SET NULL
      )
    ''');
  }

  //* Indica si ya existe al menos un paciente registrado en el dispositivo.
  Future<bool> hasRegistration() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM patients',
    );
    final count = Sqflite.firstIntValue(result) ?? 0;
    return count > 0;
  }

  //* Obtiene el último paciente insertado (compatibilidad con flujo anterior).
  Future<Patient?> getCurrentPatient() async {
    final db = await database;
    final rows = await db.query(
      'patients',
      orderBy: 'id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Patient.fromMap(rows.first);
  }

  //! Busca paciente por ID de sesión activa.
  Future<Patient?> getPatientById(int id) async {
    final db = await database;
    final rows = await db.query(
      'patients',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Patient.fromMap(rows.first);
  }

  //! Login por correo: consulta parametrizada contra inyección SQL.
  Future<FamilyMember?> findFamilyByEmail(String email) async {
    final db = await database;
    final rows = await db.query(
      'family_members',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FamilyMember.fromMap(rows.first);
  }

  //! Login por teléfono: solo dígitos en whereArgs.
  Future<FamilyMember?> findFamilyByPhone(String phone) async {
    final db = await database;
    final rows = await db.query(
      'family_members',
      where: 'phone = ?',
      whereArgs: [phone.replaceAll(RegExp(r'\D'), '')],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FamilyMember.fromMap(rows.first);
  }

  //* Familiar vinculado a un paciente concreto.
  Future<FamilyMember?> getFamilyForPatient(int patientId) async {
    final db = await database;
    final rows = await db.query(
      'family_members',
      where: 'patient_id = ?',
      whereArgs: [patientId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FamilyMember.fromMap(rows.first);
  }

  //* Registro — paso paciente.
  Future<int> insertPatient(Patient patient) async {
    final db = await database;
    return db.insert('patients', patient.toMap());
  }

  //* Registro — paso familiar.
  Future<int> insertFamilyMember(FamilyMember member) async {
    final db = await database;
    return db.insert('family_members', member.toMap());
  }

  Future<FamilyMember?> getFamilyById(int id) async {
    final db = await database;
    final rows = await db.query(
      'family_members',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FamilyMember.fromMap(rows.first);
  }

  Future<void> updatePatient({
    required int patientId,
    required String name,
    int? age,
    String? birthDate,
    String? conditions,
  }) async {
    final db = await database;
    await db.update(
      'patients',
      {
        'name': name,
        'age': age,
        'birth_date': birthDate,
        'conditions': conditions,
      },
      where: 'id = ?',
      whereArgs: [patientId],
    );
  }

  Future<void> updateFamilyMember({
    required int familyId,
    required String name,
    required String relation,
    required String email,
    required String phone,
    bool? emailVerified,
    bool? phoneVerified,
  }) async {
    final db = await database;
    final updates = <String, Object>{
      'name': name,
      'relation': relation,
      'email': email,
      'phone': phone,
    };
    if (emailVerified != null) {
      updates['email_verified'] = emailVerified ? 1 : 0;
    }
    if (phoneVerified != null) {
      updates['phone_verified'] = phoneVerified ? 1 : 0;
    }
    await db.update(
      'family_members',
      updates,
      where: 'id = ?',
      whereArgs: [familyId],
    );
  }

  Future<void> updateFamilyPassword({
    required int familyId,
    required String passwordHash,
  }) async {
    final db = await database;
    await db.update(
      'family_members',
      {'password_hash': passwordHash},
      where: 'id = ?',
      whereArgs: [familyId],
    );
  }

  Future<bool> isEmailUsedByOther(String email, int excludeFamilyId) async {
    final db = await database;
    final rows = await db.query(
      'family_members',
      columns: ['id'],
      where: 'email = ? AND id != ?',
      whereArgs: [email.trim().toLowerCase(), excludeFamilyId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<bool> isPhoneUsedByOther(String phone, int excludeFamilyId) async {
    final db = await database;
    final rows = await db.query(
      'family_members',
      columns: ['id'],
      where: 'phone = ? AND id != ?',
      whereArgs: [phone.replaceAll(RegExp(r'\D'), ''), excludeFamilyId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> insertIntake(MedicationIntake intake) async {
    final db = await database;
    return db.insert('medication_intakes', intake.toMap());
  }

  Future<List<MedicationIntake>> getIntakesForPatient(
    int patientId, {
    String? statusFilter,
    int? limit,
  }) async {
    final db = await database;
    final where = StringBuffer('m.patient_id = ?');
    final args = <Object>[patientId];
    if (statusFilter != null) {
      where.write(' AND i.status = ?');
      args.add(statusFilter);
    }
    final limitClause = limit != null ? ' LIMIT $limit' : '';
    final rows = await db.rawQuery(
      '''
      SELECT i.* FROM medication_intakes i
      INNER JOIN medications m ON m.id = i.medication_id
      WHERE ${where.toString()}
      ORDER BY i.scheduled_at DESC, i.id DESC
      $limitClause
      ''',
      args,
    );
    return rows.map(MedicationIntake.fromMap).toList();
  }

  Future<List<Map<String, Object?>>> getIntakeRecordsForPatient(
    int patientId, {
    String? statusFilter,
  }) async {
    final db = await database;
    final where = StringBuffer('m.patient_id = ?');
    final args = <Object>[patientId];
    if (statusFilter != null) {
      where.write(' AND i.status = ?');
      args.add(statusFilter);
    }
    return db.rawQuery(
      '''
      SELECT i.*, m.name AS medication_name
      FROM medication_intakes i
      INNER JOIN medications m ON m.id = i.medication_id
      WHERE ${where.toString()}
      ORDER BY i.scheduled_at DESC, i.id DESC
      ''',
      args,
    );
  }

  Future<Map<String, int>> getIntakeCountsForPatient(int patientId) async {
    final db = await database;
    final medCount = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM medications WHERE patient_id = ?',
        [patientId],
      ),
    ) ?? 0;

    final rows = await db.rawQuery(
      '''
      SELECT i.status, COUNT(*) AS count
      FROM medication_intakes i
      INNER JOIN medications m ON m.id = i.medication_id
      WHERE m.patient_id = ?
      GROUP BY i.status
      ''',
      [patientId],
    );

    final counts = <String, int>{
      'medications': medCount,
      'taken': 0,
      'missed': 0,
      'skipped': 0,
      'pending': 0,
    };
    for (final row in rows) {
      counts[row['status'] as String] = row['count'] as int;
    }
    return counts;
  }
  Future<void> updateFamilyVerification({
    required int familyId,
    bool? emailVerified,
    bool? phoneVerified,
  }) async {
    final db = await database;
    final updates = <String, Object>{};
    if (emailVerified != null) {
      updates['email_verified'] = emailVerified ? 1 : 0;
    }
    if (phoneVerified != null) {
      updates['phone_verified'] = phoneVerified ? 1 : 0;
    }
    if (updates.isEmpty) return;
    await db.update(
      'family_members',
      updates,
      where: 'id = ?',
      whereArgs: [familyId],
    );
  }

  //* Lista de medicamentos del paciente actual.
  Future<List<Medication>> getMedications(int patientId) async {
    final db = await database;
    final rows = await db.query(
      'medications',
      where: 'patient_id = ?',
      whereArgs: [patientId],
      orderBy: 'name ASC',
    );
    return rows.map(Medication.fromMap).toList();
  }

  /// Casillas ya usadas por el paciente (letra → nombre del medicamento).
  Future<Map<String, String>> getOccupiedCompartments(
    int patientId, {
    int? excludeMedicationId,
  }) async {
    final meds = await getMedications(patientId);
    final occupied = <String, String>{};
    for (final med in meds) {
      final letter = med.compartmentLetter?.trim().toUpperCase();
      if (letter == null || letter.isEmpty) continue;
      if (excludeMedicationId != null && med.id == excludeMedicationId) {
        continue;
      }
      occupied[letter] = med.name;
    }
    return occupied;
  }

  /// Medicamento que ya ocupa esa casilla, o null si está libre.
  Future<Medication?> findMedicationByCompartment({
    required int patientId,
    required String letter,
    int? excludeMedicationId,
  }) async {
    final normalized = letter.trim().toUpperCase();
    if (normalized.isEmpty) return null;
    final db = await database;
    final rows = await db.query(
      'medications',
      where: 'patient_id = ? AND UPPER(compartment_letter) = ?',
      whereArgs: [patientId, normalized],
      limit: 2,
    );
    for (final row in rows) {
      final med = Medication.fromMap(row);
      if (excludeMedicationId != null && med.id == excludeMedicationId) {
        continue;
      }
      return med;
    }
    return null;
  }

  Future<int> insertMedication(Medication medication) async {
    final letter = medication.compartmentLetter?.trim().toUpperCase();
    if (letter != null && letter.isNotEmpty) {
      final taken = await findMedicationByCompartment(
        patientId: medication.patientId,
        letter: letter,
      );
      if (taken != null) {
        throw StateError(
          'La casilla $letter ya está asignada a «${taken.name}».',
        );
      }
    }
    final db = await database;
    final map = medication.toMap();
    if (letter != null && letter.isNotEmpty) {
      map['compartment_letter'] = letter;
    }
    return db.insert('medications', map);
  }

  Future<void> updateMedication(Medication medication) async {
    final letter = medication.compartmentLetter?.trim().toUpperCase();
    if (letter != null && letter.isNotEmpty) {
      final taken = await findMedicationByCompartment(
        patientId: medication.patientId,
        letter: letter,
        excludeMedicationId: medication.id,
      );
      if (taken != null) {
        throw StateError(
          'La casilla $letter ya está asignada a «${taken.name}».',
        );
      }
    }
    final db = await database;
    final map = medication.toMap()..remove('id');
    if (letter != null && letter.isNotEmpty) {
      map['compartment_letter'] = letter;
    }
    await db.update(
      'medications',
      map,
      where: 'id = ?',
      whereArgs: [medication.id],
    );
  }

  Future<void> deleteMedication(int id) async {
    final db = await database;
    await db.delete(
      'medications',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  //* Alarmas guardadas para un medicamento (pantalla de recordatorios).
  Future<List<MedicationAlarm>> getAlarmsForMedication(int medicationId) async {
    final db = await database;
    final rows = await db.query(
      'medication_alarms',
      where: 'medication_id = ?',
      whereArgs: [medicationId],
      orderBy: 'hour ASC, minute ASC',
    );
    return rows.map(MedicationAlarm.fromMap).toList();
  }

  //! Usado al abrir la app y tras reinicio para reprogramar notificaciones.
  Future<List<MedicationAlarm>> getAllEnabledAlarms() async {
    final db = await database;
    final rows = await db.query(
      'medication_alarms',
      where: 'enabled = ?',
      whereArgs: [1],
    );
    return rows.map(MedicationAlarm.fromMap).toList();
  }

  //! Persiste la alarma antes de programarla en NotificationService.
  Future<int> insertAlarm(MedicationAlarm alarm) async {
    final db = await database;
    return db.insert('medication_alarms', alarm.toMap());
  }

  Future<void> updateAlarm(MedicationAlarm alarm) async {
    final db = await database;
    await db.update(
      'medication_alarms',
      {
        'hour': alarm.hour,
        'minute': alarm.minute,
        'days_of_week': alarm.daysOfWeekStorage,
        'enabled': alarm.enabled ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [alarm.id],
    );
  }

  Future<void> updateAlarmEnabled(int alarmId, bool enabled) async {
    final db = await database;
    await db.update(
      'medication_alarms',
      {'enabled': enabled ? 1 : 0},
      where: 'id = ?',
      whereArgs: [alarmId],
    );
  }

  Future<void> deleteAlarm(int alarmId) async {
    final db = await database;
    await db.delete(
      'medication_alarms',
      where: 'id = ?',
      whereArgs: [alarmId],
    );
  }

  Future<Medication?> getMedicationById(int id) async {
    final db = await database;
    final rows = await db.query(
      'medications',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Medication.fromMap(rows.first);
  }

  //? Espaciado de 10 para evitar colisión de IDs en el sistema de notificaciones.
  Future<int> nextNotificationId() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COALESCE(MAX(notification_id), 0) + 10 as next_id FROM medication_alarms',
    );
    return Sqflite.firstIntValue(result) ?? 10;
  }

  //! Borra toda la cuenta local al reemplazar o resetear datos.
  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('medication_intakes');
    await db.delete('medication_alarms');
    await db.delete('medications');
    await db.delete('family_members');
    await db.delete('patients');
  }
}

