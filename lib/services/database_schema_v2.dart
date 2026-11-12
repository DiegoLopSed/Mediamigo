//* Esquema SQLite v2 y script de migración desde v1.
//? Sin dependencias externas.
//! migrateFromV1(): transforma patients/family_members a accounts/user_profiles.
import 'package:sqflite/sqflite.dart';

class DatabaseSchemaV2 {
  DatabaseSchemaV2._();

  static const int version = 2;

  static Future<void> createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT NOT NULL UNIQUE,
        phone TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        email_verified INTEGER NOT NULL DEFAULT 0,
        phone_verified INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE user_profiles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        account_id INTEGER NOT NULL,
        profile_type TEXT NOT NULL,
        name TEXT NOT NULL,
        relation TEXT,
        age INTEGER,
        birth_date TEXT,
        conditions TEXT,
        link_code TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE care_links (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        elder_profile_id INTEGER NOT NULL,
        caregiver_profile_id INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'active',
        linked_at TEXT NOT NULL,
        FOREIGN KEY (elder_profile_id) REFERENCES user_profiles(id) ON DELETE CASCADE,
        FOREIGN KEY (caregiver_profile_id) REFERENCES user_profiles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE medications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        elder_profile_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        dosage TEXT,
        notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (elder_profile_id) REFERENCES user_profiles(id) ON DELETE CASCADE
      )
    ''');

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

    await db.execute('''
      CREATE TABLE medication_intakes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medication_id INTEGER NOT NULL,
        alarm_id INTEGER,
        scheduled_at TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        recorded_at TEXT,
        recorded_by_profile_id INTEGER,
        notes TEXT,
        FOREIGN KEY (medication_id) REFERENCES medications(id) ON DELETE CASCADE,
        FOREIGN KEY (alarm_id) REFERENCES medication_alarms(id) ON DELETE SET NULL,
        FOREIGN KEY (recorded_by_profile_id) REFERENCES user_profiles(id) ON DELETE SET NULL
      )
    ''');
  }

  //! Lee datos v1, elimina tablas antiguas y recrea estructura v2.
  static Future<void> migrateFromV1(Database db) async {
    final patients = await db.query('patients', orderBy: 'id ASC');
    final families = await db.query('family_members', orderBy: 'id ASC');
    final oldMeds = await db.query('medications');
    final oldAlarms = await db.query('medication_alarms');

    await db.execute('DROP TABLE IF EXISTS medication_alarms');
    await db.execute('DROP TABLE IF EXISTS medications');
    await db.execute('DROP TABLE IF EXISTS family_members');
    await db.execute('DROP TABLE IF EXISTS patients');

    await createV2Tables(db);

    final patientToElderProfile = <int, int>{};

    for (final family in families) {
      final accountId = await db.insert('accounts', {
        'email': family['email'],
        'phone': family['phone'],
        'password_hash': family['password_hash'],
        'email_verified': family['email_verified'],
        'phone_verified': family['phone_verified'],
        'created_at': DateTime.now().toIso8601String(),
      });

      final patientId = family['patient_id'] as int;
      final patient = patients.cast<Map<String, Object?>>().where((p) => p['id'] == patientId).firstOrNull;

      late final int elderProfileId;
      if (patientToElderProfile.containsKey(patientId)) {
        elderProfileId = patientToElderProfile[patientId]!;
      } else if (patient != null) {
        elderProfileId = await db.insert('user_profiles', {
          'account_id': accountId,
          'profile_type': 'elder',
          'name': patient['name'],
          'age': patient['age'],
          'birth_date': patient['birth_date'],
          'conditions': patient['conditions'],
          'link_code': _generateLinkCode(),
          'created_at': patient['created_at'],
        });
        patientToElderProfile[patientId] = elderProfileId;
      } else {
        continue;
      }

      final caregiverProfileId = await db.insert('user_profiles', {
        'account_id': accountId,
        'profile_type': 'caregiver',
        'name': family['name'],
        'relation': family['relation'],
        'created_at': DateTime.now().toIso8601String(),
      });

      await db.insert('care_links', {
        'elder_profile_id': elderProfileId,
        'caregiver_profile_id': caregiverProfileId,
        'status': 'active',
        'linked_at': DateTime.now().toIso8601String(),
      });
    }

    for (final p in patients) {
      final patientId = p['id'] as int;
      if (patientToElderProfile.containsKey(patientId)) continue;

      final accountId = await db.insert('accounts', {
        'email': 'elder_$patientId@mediamigo.local',
        'phone': '000000${patientId.toString().padLeft(4, '0')}',
        'password_hash': '',
        'email_verified': 0,
        'phone_verified': 0,
        'created_at': p['created_at'],
      });

      final elderProfileId = await db.insert('user_profiles', {
        'account_id': accountId,
        'profile_type': 'elder',
        'name': p['name'],
        'age': p['age'],
        'birth_date': p['birth_date'],
        'conditions': p['conditions'],
        'link_code': _generateLinkCode(),
        'created_at': p['created_at'],
      });
      patientToElderProfile[patientId] = elderProfileId;
    }

    final medIdMap = <int, int>{};
    for (final med in oldMeds) {
      final oldPatientId = med['patient_id'] as int;
      final elderProfileId = patientToElderProfile[oldPatientId];
      if (elderProfileId == null) continue;

      final newMedId = await db.insert('medications', {
        'elder_profile_id': elderProfileId,
        'name': med['name'],
        'dosage': med['dosage'],
        'notes': med['notes'],
        'created_at': med['created_at'],
      });
      medIdMap[med['id'] as int] = newMedId;
    }

    for (final alarm in oldAlarms) {
      final newMedId = medIdMap[alarm['medication_id'] as int];
      if (newMedId == null) continue;

      await db.insert('medication_alarms', {
        'medication_id': newMedId,
        'hour': alarm['hour'],
        'minute': alarm['minute'],
        'days_of_week': alarm['days_of_week'],
        'enabled': alarm['enabled'],
        'notification_id': alarm['notification_id'],
      });
    }
  }

  static String _generateLinkCode() {
    final n = DateTime.now().microsecondsSinceEpoch % 1000000;
    return n.toString().padLeft(6, '0');
  }
}

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull {
    final iterator = this.iterator;
    if (!iterator.moveNext()) return null;
    return iterator.current;
  }
}
