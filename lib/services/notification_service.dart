//* Servicio de alarmas locales tipo despertador para recordatorios de medicamentos.
//? Dependencias: flutter_local_notifications, flutter_timezone, timezone, permission_handler.
//! pluginIdFor(), scheduleAlarm(), previewAlarm() y rescheduleAllAlarms() son críticos.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/alarm_payload.dart';
import '../models/medication_alarm.dart';
import '../theme/app_theme.dart';
import 'alarm_sound_service.dart';
import 'database_service.dart';
import 'notification_response_handler.dart';

//* Recordatorios de medicamentos programados como alarmas.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  //* v5: canal nuevo para forzar importancia máxima tras cambios de sonido/permisos.
  static const _channelId = 'medication_alarm_v5';
  static const _channelName = 'Alarmas de medicamentos';
  static const _channelDescription =
      'Alarmas sonoras tipo despertador para tomar medicamentos';

  //? FLAG_INSISTENT en Android: repite hasta que el usuario interactúe.
  static const int _insistentFlag = 4;
  static const int _previewNotificationId = 99999;

  static void Function(NotificationResponse response)? onNotificationResponse;

  static final Int64List _alarmVibration = Int64List.fromList([
    0,
    800,
    400,
    800,
    400,
    800,
    400,
    1200,
  ]);

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  AndroidNotificationSound? _alarmSound;
  String _resolvedTimeZone = 'America/Mexico_City';

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  //! ID único por alarma y día (evita colisiones entre varias alarmas).
  static int pluginIdFor(MedicationAlarm alarm, int dayOfWeek) {
    final base = alarm.id ?? alarm.notificationId;
    return base * 10 + dayOfWeek;
  }

  String get resolvedTimeZone => _resolvedTimeZone;

  //* Llamado desde main() al arrancar la app.
  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    await _configureLocalTimezone();
    _alarmSound = await _resolveAlarmSound();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse:
          onBackgroundNotificationResponse,
    );

    await _createAlarmChannel();
    _initialized = true;
  }

  Future<AndroidNotificationSound?> _resolveAlarmSound() async {
    final uri = await AlarmSoundService.getDefaultAlarmUri();
    if (uri == null || uri.isEmpty) return null;
    return UriAndroidNotificationSound(uri);
  }

  //! Resuelve zona horaria real del dispositivo (evita saltos al día siguiente).
  Future<void> _configureLocalTimezone() async {
    final candidates = <String>[];

    try {
      final native = await FlutterTimezone.getLocalTimezone();
      candidates.add(native.trim());
      // Android a veces entrega "GMT-06:00" o nombres con espacios.
      final normalized = _normalizeTimeZoneId(native);
      if (normalized != null) candidates.add(normalized);
    } catch (e) {
      debugPrint('No se pudo leer zona nativa: $e');
    }

    candidates.addAll(const [
      'America/Mexico_City',
      'America/Monterrey',
      'America/Cancun',
      'America/Tijuana',
    ]);

    for (final name in candidates) {
      try {
        tz.setLocalLocation(tz.getLocation(name));
        _resolvedTimeZone = name;
        debugPrint('Zona horaria de alarmas: $name');
        return;
      } catch (_) {
        // Probar siguiente candidato.
      }
    }

    // Último recurso: offset del reloj del dispositivo → fixed location.
    final offset = DateTime.now().timeZoneOffset;
    final fixedName = 'UTC${offset.isNegative ? '' : '+'}'
        '${offset.inHours}:${(offset.inMinutes.abs() % 60).toString().padLeft(2, '0')}';
    try {
      // No hay Location fija genérica; usar Mexico_City como aproximación LATAM.
      tz.setLocalLocation(tz.getLocation('America/Mexico_City'));
      _resolvedTimeZone = 'America/Mexico_City (fallback, offset $fixedName)';
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
      _resolvedTimeZone = 'UTC';
    }
    debugPrint('Zona horaria fallback: $_resolvedTimeZone');
  }

  String? _normalizeTimeZoneId(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return null;
    if (value.contains('/')) return value;

    // Mapeos frecuentes en Android / OEM.
    const map = {
      'CST': 'America/Mexico_City',
      'CDT': 'America/Mexico_City',
      'Mexico City': 'America/Mexico_City',
      'Mexico_City': 'America/Mexico_City',
      'Central Standard Time': 'America/Mexico_City',
      'hora estándar central': 'America/Mexico_City',
    };
    if (map.containsKey(value)) return map[value];

    final gmt = RegExp(r'^GMT([+-])(\d{1,2})(?::?(\d{2}))?$').firstMatch(value);
    if (gmt != null) {
      final sign = gmt.group(1)!;
      final hours = int.parse(gmt.group(2)!);
      // México centro ≈ UTC-6
      if (sign == '-' && hours == 6) return 'America/Mexico_City';
      if (sign == '-' && hours == 5) return 'America/Cancun';
      if (sign == '-' && hours == 7) return 'America/Mazatlan';
      if (sign == '-' && hours == 8) return 'America/Tijuana';
    }
    return null;
  }

  void _onNotificationResponse(NotificationResponse response) {
    onNotificationResponse?.call(response);
  }

  //! Canal con tono de despertador y categoría ALARM.
  Future<void> _createAlarmChannel() async {
    final channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.max,
      playSound: true,
      sound: _alarmSound,
      enableVibration: true,
      vibrationPattern: _alarmVibration,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    );
    await _androidPlugin?.createNotificationChannel(channel);
  }

  //* Permisos: notificaciones, alarmas exactas, pantalla completa y batería.
  Future<void> ensurePermissions({BuildContext? context}) async {
    if (Platform.isAndroid) {
      await Permission.notification.request();
      await _androidPlugin?.requestNotificationsPermission();
      await _androidPlugin?.requestExactAlarmsPermission();
      await _androidPlugin?.requestFullScreenIntentPermission();

      // Sin esto, Doze retrasa o silencia alarmas con el equipo suspendido.
      final battery = await Permission.ignoreBatteryOptimizations.status;
      if (!battery.isGranted) {
        await Permission.ignoreBatteryOptimizations.request();
      }
    } else {
      await _androidPlugin?.requestNotificationsPermission();
    }
  }

  AndroidNotificationDetails _baseAndroidDetails({
    required bool forPreview,
    required AlarmPayload payload,
  }) {
    return AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      sound: _alarmSound,
      playSound: true,
      enableVibration: true,
      vibrationPattern: _alarmVibration,
      enableLights: false,
      visibility: NotificationVisibility.public,
      icon: '@mipmap/ic_launcher',
      channelAction: AndroidNotificationChannelAction.createIfNotExists,
      fullScreenIntent: !forPreview,
      ongoing: !forPreview,
      autoCancel: forPreview,
      onlyAlertOnce: false,
      additionalFlags: forPreview ? null : Int32List.fromList([_insistentFlag]),
      styleInformation: BigTextStyleInformation(
        'Es hora de tomar: ${payload.medicationName}',
        contentTitle: '¡ALARMA DE MEDICAMENTO!',
        summaryText: 'MediAmigo',
      ),
      actions: forPreview
          ? null
          : const [
              AndroidNotificationAction(
                'taken',
                'Ya tomé',
                showsUserInterface: false,
                cancelNotification: true,
              ),
              AndroidNotificationAction(
                'dismiss',
                'Detener',
                showsUserInterface: false,
                cancelNotification: true,
              ),
            ],
    );
  }

  //! Programa la alarma en el sistema. Devuelve mensaje de error si falla.
  Future<String?> scheduleAlarm({
    required MedicationAlarm alarm,
    required String medicationName,
    int? medicationId,
    String? dosage,
  }) async {
    if (!_initialized) await initialize();
    if (!alarm.enabled || alarm.daysOfWeek.isEmpty) return null;
    if (alarm.id == null) {
      return 'La alarma debe guardarse en la base de datos antes de programarse.';
    }

    await ensurePermissions();

    final canExact = await canScheduleExactAlarms;
    if (!canExact) {
      await _androidPlugin?.requestExactAlarmsPermission();
    }
    final canExactAfter = await canScheduleExactAlarms;

    try {
      // Cancelar instancias previas de esta alarma antes de reprogramar.
      await cancelAlarm(alarm);

      for (final day in alarm.daysOfWeek) {
        await _scheduleWeekly(
          alarm: alarm,
          medicationName: medicationName,
          medicationId: medicationId ?? alarm.medicationId,
          dosage: dosage,
          dayOfWeek: day,
          forceExact: canExactAfter,
        );
      }

      if (!canExactAfter) {
        return 'Alarmas guardadas, pero el sistema no permite alarmas exactas. '
            'Active «Alarmas y recordatorios» / «Alarmas exactas» en Ajustes '
            'o las tomas pueden retrasarse mucho.';
      }
      return null;
    } catch (e, stack) {
      debugPrint('Error al programar alarma: $e\n$stack');
      return 'No se pudo programar la alarma en el sistema.';
    }
  }

  /// Próxima fecha/hora local en que sonaría esta alarma (para UI).
  tz.TZDateTime? nextFireFor(MedicationAlarm alarm) {
    if (!alarm.enabled || alarm.daysOfWeek.isEmpty) return null;
    tz.TZDateTime? soonest;
    for (final day in alarm.daysOfWeek) {
      final next = _nextInstanceOf(day, alarm.hour, alarm.minute);
      if (soonest == null || next.isBefore(soonest)) soonest = next;
    }
    return soonest;
  }

  String? nextFireLabel(MedicationAlarm alarm) {
    final next = nextFireFor(alarm);
    if (next == null) return null;
    final hh = next.hour.toString().padLeft(2, '0');
    final mm = next.minute.toString().padLeft(2, '0');
    final day = MedicationAlarm.dayLabels[next.weekday - 1];
    return '$day $hh:$mm';
  }

  //! Calcula la próxima ocurrencia sin saltar de más por DST/timezone.
  tz.TZDateTime _nextInstanceOf(int dayOfWeek, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // Hasta 8 intentos: alinear weekday y que sea estrictamente futuro.
    for (var i = 0; i < 8; i++) {
      if (scheduled.weekday == dayOfWeek && scheduled.isAfter(now)) {
        return scheduled;
      }
      final nextDay = scheduled.add(const Duration(days: 1));
      scheduled = tz.TZDateTime(
        tz.local,
        nextDay.year,
        nextDay.month,
        nextDay.day,
        hour,
        minute,
      );
    }
    return scheduled;
  }

  Future<void> _scheduleWeekly({
    required MedicationAlarm alarm,
    required String medicationName,
    required int medicationId,
    String? dosage,
    required int dayOfWeek,
    required bool forceExact,
  }) async {
    final scheduled = _nextInstanceOf(dayOfWeek, alarm.hour, alarm.minute);
    final notificationId = pluginIdFor(alarm, dayOfWeek);
    final payload = AlarmPayload(
      notificationId: notificationId,
      medicationName: medicationName,
      medicationId: medicationId,
      alarmId: alarm.id,
      dosage: dosage,
    );

    debugPrint(
      'Programando alarma id=${alarm.id} día=$dayOfWeek → $scheduled '
      '(tz=$_resolvedTimeZone, exact=$forceExact)',
    );

    await _plugin.zonedSchedule(
      notificationId,
      '¡ALARMA DE MEDICAMENTO!',
      'Es hora de tomar: $medicationName',
      scheduled,
      NotificationDetails(
        android: _baseAndroidDetails(forPreview: false, payload: payload),
      ),
      // alarmClock: máxima prioridad al despertar con pantalla apagada.
      androidScheduleMode: forceExact
          ? AndroidScheduleMode.alarmClock
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: payload.encode(),
    );
  }

  Future<void> cancelAlarm(MedicationAlarm alarm) async {
    for (var day = 1; day <= 7; day++) {
      await _plugin.cancel(pluginIdFor(alarm, day));
    }
  }

  Future<void> cancelNotification(int notificationId) async {
    await _plugin.cancel(notificationId);
  }

  Future<void> cancelAllAlarms() async {
    await _plugin.cancelAll();
    await AlarmSoundService.stopAlarm();
  }

  Future<void> rescheduleAllAlarms() async {
    if (!_initialized) await initialize();
    await _plugin.cancelAll();
    final db = DatabaseService.instance;
    final alarms = await db.getAllEnabledAlarms();

    for (final alarm in alarms) {
      if (alarm.id == null) continue;
      try {
        final medication = await db.getMedicationById(alarm.medicationId);
        if (medication != null) {
          await scheduleAlarm(
            alarm: alarm,
            medicationName: medication.name,
            medicationId: medication.id,
            dosage: medication.dosage,
          );
        }
      } catch (e, stack) {
        debugPrint('Error al reprogramar alarma ${alarm.id}: $e\n$stack');
      }
    }
  }

  //! Abre la pantalla de alarma de prueba (despertador + pantalla completa).
  Future<String?> previewAlarm({
    required String medicationName,
    int? medicationId,
    String? dosage,
  }) async {
    if (!_initialized) await initialize();
    await ensurePermissions();

    final payload = AlarmPayload(
      notificationId: _previewNotificationId,
      medicationName: medicationName,
      medicationId: medicationId,
      dosage: dosage,
      isPreview: true,
    );

    try {
      await _plugin.show(
        _previewNotificationId,
        '¡ALARMA DE MEDICAMENTO!',
        'Prueba: $medicationName',
        NotificationDetails(
          android: _baseAndroidDetails(forPreview: false, payload: payload),
        ),
        payload: payload.encode(),
      );
      return null;
    } catch (e, stack) {
      debugPrint('Error en prueba de alarma: $e\n$stack');
      return 'No se pudo reproducir la alerta. Verifique permisos de notificación.';
    }
  }

  Future<NotificationAppLaunchDetails?> getLaunchDetails() =>
      _plugin.getNotificationAppLaunchDetails();

  Future<bool> get canScheduleExactAlarms async =>
      await _androidPlugin?.canScheduleExactNotifications() ?? false;

  Future<void> openExactAlarmSettings() async {
    await _androidPlugin?.requestExactAlarmsPermission();
  }

  Future<void> openBatteryOptimizationSettings() async {
    await Permission.ignoreBatteryOptimizations.request();
  }

  void showPermissionSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Active notificaciones, alarmas exactas y «Sin restricciones» de batería '
          'para MediAmigo. Si no, las alarmas se atrasan o no suenan con la '
          'pantalla apagada.',
          style: TextStyle(fontSize: 18),
        ),
        duration: const Duration(seconds: 8),
        backgroundColor: AppTheme.error,
        action: SnackBarAction(
          label: 'Ajustes',
          textColor: Colors.white,
          onPressed: openExactAlarmSettings,
        ),
      ),
    );
  }
}
