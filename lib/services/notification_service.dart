//* Servicio de alarmas locales tipo despertador para recordatorios de medicamentos.
//? Dependencias: flutter_local_notifications, flutter_timezone, timezone.
//! pluginIdFor(), scheduleAlarm(), previewAlarm() y rescheduleAllAlarms() son críticos.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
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

  //* v4: tono del despertador del sistema (stream ALARM), no sonido de notificación.
  static const _channelId = 'medication_alarm_v4';
  static const _channelName = 'Alarmas de medicamentos';
  static const _channelDescription =
      'Alarmas sonoras tipo despertador para tomar medicamentos';

  //? FLAG_INSISTENT en Android: repite hasta que el usuario interactúe.
  static const int _insistentFlag = 4;
  static const int _previewNotificationId = 99999;

  static void Function(NotificationResponse response)? onNotificationResponse;

  static final Int64List _alarmVibration = Int64List.fromList([
    0, 800, 400, 800, 400, 800, 400, 1200,
  ]);

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  AndroidNotificationSound? _alarmSound;

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  //! ID único por alarma y día (evita colisiones entre varias alarmas).
  static int pluginIdFor(MedicationAlarm alarm, int dayOfWeek) {
    final base = alarm.id ?? alarm.notificationId;
    return base * 10 + dayOfWeek;
  }

  //* Llamado desde main() al arrancar la app.
  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    await _configureLocalTimezone();
    _alarmSound = await _resolveAlarmSound();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: onBackgroundNotificationResponse,
    );

    await _createAlarmChannel();
    _initialized = true;
  }

  Future<AndroidNotificationSound?> _resolveAlarmSound() async {
    final uri = await AlarmSoundService.getDefaultAlarmUri();
    if (uri == null || uri.isEmpty) return null;
    return UriAndroidNotificationSound(uri);
  }

  //? Fallback a Ciudad de México si no se detecta zona horaria.
  Future<void> _configureLocalTimezone() async {
    try {
      final timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.getLocation('America/Mexico_City'));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
    }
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

  //* Permisos: notificaciones, alarmas exactas y pantalla completa en bloqueo.
  Future<void> ensurePermissions({BuildContext? context}) async {
    await _androidPlugin?.requestNotificationsPermission();
    await _androidPlugin?.requestExactAlarmsPermission();
    await _androidPlugin?.requestFullScreenIntentPermission();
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

    try {
      for (final day in alarm.daysOfWeek) {
        await _scheduleWeekly(
          alarm: alarm,
          medicationName: medicationName,
          medicationId: medicationId ?? alarm.medicationId,
          dosage: dosage,
          dayOfWeek: day,
        );
      }
      return null;
    } catch (e, stack) {
      debugPrint('Error al programar alarma: $e\n$stack');
      return 'No se pudo programar la alarma en el sistema.';
    }
  }

  Future<void> _scheduleWeekly({
    required MedicationAlarm alarm,
    required String medicationName,
    required int medicationId,
    String? dosage,
    required int dayOfWeek,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      alarm.hour,
      alarm.minute,
    );

    while (scheduled.weekday != dayOfWeek || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final notificationId = pluginIdFor(alarm, dayOfWeek);
    final payload = AlarmPayload(
      notificationId: notificationId,
      medicationName: medicationName,
      medicationId: medicationId,
      alarmId: alarm.id,
      dosage: dosage,
    );

    final canExact =
        await _androidPlugin?.canScheduleExactNotifications() ?? false;

    await _plugin.zonedSchedule(
      notificationId,
      '¡ALARMA DE MEDICAMENTO!',
      'Es hora de tomar: $medicationName',
      scheduled,
      NotificationDetails(
        android: _baseAndroidDetails(forPreview: false, payload: payload),
      ),
      androidScheduleMode: canExact
          ? AndroidScheduleMode.exactAllowWhileIdle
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

  void showPermissionSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Active notificaciones, alarmas exactas y pantalla completa en bloqueo.',
          style: TextStyle(fontSize: 18),
        ),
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
