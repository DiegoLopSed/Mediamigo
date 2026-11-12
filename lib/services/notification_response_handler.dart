//* Procesa respuestas de notificaciones (foreground, background y arranque en frío).
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/alarm_payload.dart';
import 'alarm_sound_service.dart';
import 'intake_service.dart';
import 'notification_service.dart';

/// Callback top-level para acciones con la app cerrada (`showsUserInterface: false`).
@pragma('vm:entry-point')
Future<void> onBackgroundNotificationResponse(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.initialize();
  await processNotificationResponse(response, allowOpenRingScreen: false);
}

/// Enruta acciones de la notificación de alarma.
Future<void> processNotificationResponse(
  NotificationResponse response, {
  required bool allowOpenRingScreen,
  void Function(AlarmPayload payload)? onOpenRingScreen,
}) async {
  final payload = AlarmPayload.decode(response.payload);
  if (payload == null) return;

  if (response.actionId == 'dismiss') {
    AlarmSoundService.stopAlarm();
    await NotificationService.instance.cancelNotification(payload.notificationId);
    return;
  }

  if (response.actionId == 'taken') {
    AlarmSoundService.stopAlarm();
    await NotificationService.instance.cancelNotification(payload.notificationId);
    await _recordTakenFromPayload(payload);
    return;
  }

  if (allowOpenRingScreen && onOpenRingScreen != null) {
    onOpenRingScreen(payload);
  }
}

Future<void> _recordTakenFromPayload(AlarmPayload payload) async {
  final medicationId = payload.medicationId;
  if (medicationId == null) return;
  await IntakeService.instance.recordTaken(
    medicationId: medicationId,
    alarmId: payload.alarmId,
  );
}

/// Usado al abrir la app desde una notificación (arranque en frío).
Future<bool> handleColdStartNotification() async {
  final details = await NotificationService.instance.getLaunchDetails();
  if (details?.didNotificationLaunchApp != true) return false;

  final response = details?.notificationResponse;
  if (response == null) return false;

  if (response.actionId == 'taken' || response.actionId == 'dismiss') {
    await processNotificationResponse(response, allowOpenRingScreen: false);
    return true;
  }

  return false;
}
