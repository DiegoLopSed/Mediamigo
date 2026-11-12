//* Alarma semanal de un medicamento (tabla `medication_alarms`).
//? Sin dependencias externas; daysOfWeek usa 1=Lun … 7=Dom (DateTime.weekday).
//! id y daysOfWeek: usados por NotificationService.pluginIdFor() para IDs únicos.
class MedicationAlarm {
  const MedicationAlarm({
    this.id,
    required this.medicationId,
    required this.hour,
    required this.minute,
    required this.daysOfWeek,
    this.enabled = true,
    required this.notificationId,
  });

  final int? id;
  final int medicationId;
  final int hour;
  final int minute;
  final List<int> daysOfWeek;
  final bool enabled;
  final int notificationId;

  //* Formato CSV para columna days_of_week en SQLite.
  String get daysOfWeekStorage => daysOfWeek.join(',');

  String get timeLabel {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static const dayLabels = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  String get daysLabel {
    if (daysOfWeek.length == 7) return 'Todos los días';
    return daysOfWeek.map((d) => dayLabels[d - 1]).join(', ');
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'medication_id': medicationId,
        'hour': hour,
        'minute': minute,
        'days_of_week': daysOfWeekStorage,
        'enabled': enabled ? 1 : 0,
        'notification_id': notificationId,
      };

  factory MedicationAlarm.fromMap(Map<String, Object?> map) {
    final daysRaw = map['days_of_week'] as String;
    final days = daysRaw.isEmpty
        ? <int>[]
        : daysRaw.split(',').map(int.parse).toList();
    return MedicationAlarm(
      id: map['id'] as int?,
      medicationId: map['medication_id'] as int,
      hour: map['hour'] as int,
      minute: map['minute'] as int,
      daysOfWeek: days,
      enabled: (map['enabled'] as int) == 1,
      notificationId: map['notification_id'] as int,
    );
  }
}
