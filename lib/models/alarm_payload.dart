//* Datos embebidos en la notificación para abrir la pantalla de alarma.
class AlarmPayload {
  const AlarmPayload({
    required this.notificationId,
    required this.medicationName,
    this.medicationId,
    this.alarmId,
    this.dosage,
    this.isPreview = false,
  });

  final int notificationId;
  final String medicationName;
  final int? medicationId;
  final int? alarmId;
  final String? dosage;
  final bool isPreview;

  static const prefix = 'alarm';

  String encode() {
    return [
      prefix,
      notificationId.toString(),
      medicationName,
      medicationId?.toString() ?? '',
      alarmId?.toString() ?? '',
      dosage ?? '',
      isPreview ? '1' : '0',
    ].join('|');
  }

  static AlarmPayload? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.split('|');
    if (parts.length < 3 || parts[0] != prefix) return null;

    final notificationId = int.tryParse(parts[1]);
    if (notificationId == null) return null;

    int? parseOptionalInt(String value) {
      if (value.isEmpty) return null;
      return int.tryParse(value);
    }

    return AlarmPayload(
      notificationId: notificationId,
      medicationName: parts[2],
      medicationId: parts.length > 3 ? parseOptionalInt(parts[3]) : null,
      alarmId: parts.length > 4 ? parseOptionalInt(parts[4]) : null,
      dosage: parts.length > 5 && parts[5].isNotEmpty ? parts[5] : null,
      isPreview: parts.length > 6 && parts[6] == '1',
    );
  }
}
