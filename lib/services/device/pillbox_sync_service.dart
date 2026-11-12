//* Sincroniza alarmas / tomas de MediAmigo con el pastillero Wi‑Fi.
import '../database_service.dart';
import 'pillbox_client.dart';

class PillboxSyncService {
  PillboxSyncService._();
  static final PillboxSyncService instance = PillboxSyncService._();

  final _client = PillboxClient.instance;
  final _db = DatabaseService.instance;

  //! Al sonar la alarma: gira casilla y muestra “hora de pastilla”.
  Future<void> onAlarmRinging({required int medicationId}) async {
    if (!await _client.ensureConnected()) return;

    final medication = await _db.getMedicationById(medicationId);
    final letter = medication?.compartmentLetter;
    if (letter == null || letter.isEmpty) return;

    await _client.activateCompartment(letter);
    await _client.showImage('pastilla');
  }

  //! Tras confirmar toma: feedback positivo y apaga LED.
  Future<void> onDoseTaken({int? medicationId}) async {
    if (!await _client.ensureConnected()) return;

    if (medicationId != null) {
      final medication = await _db.getMedicationById(medicationId);
      final letter = medication?.compartmentLetter;
      if (letter != null && letter.isNotEmpty) {
        await _client.activateCompartment(letter);
      }
    }

    await _client.showImage('bien');
    await Future<void>.delayed(const Duration(seconds: 2));
    await _client.turnOffLeds();
  }

  Future<void> onAlarmDismissed() async {
    if (!await _client.ensureConnected()) return;
    await _client.turnOffLeds();
  }
}
