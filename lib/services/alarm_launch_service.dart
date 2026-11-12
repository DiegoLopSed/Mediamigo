//* Abre la pantalla de alarma a pantalla completa (bloqueo / despertador).
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/alarm_payload.dart';
import '../screens/alarms/medication_alarm_ring_screen.dart';
import 'notification_response_handler.dart';
import 'notification_service.dart';

class AlarmLaunchService {
  AlarmLaunchService._();

  static final navigatorKey = GlobalKey<NavigatorState>();
  static AlarmPayload? _pendingPayload;

  static Future<void> handleAppLaunch() async {
    final handled = await handleColdStartNotification();
    if (handled) return;

    final details = await NotificationService.instance.getLaunchDetails();
    if (details?.didNotificationLaunchApp == true) {
      final payload = AlarmPayload.decode(
        details?.notificationResponse?.payload,
      );
      if (payload != null) {
        _openRingScreen(payload);
      }
    }
  }

  static void handleNotificationResponse(NotificationResponse response) {
    processNotificationResponse(
      response,
      allowOpenRingScreen: true,
      onOpenRingScreen: _openRingScreen,
    );
  }

  static void showRingScreen({
    required String medicationName,
    int? medicationId,
    int? alarmId,
    String? dosage,
    bool isPreview = false,
    int notificationId = 0,
  }) {
    _openRingScreen(
      AlarmPayload(
        notificationId: notificationId,
        medicationName: medicationName,
        medicationId: medicationId,
        alarmId: alarmId,
        dosage: dosage,
        isPreview: isPreview,
      ),
    );
  }

  static void _openRingScreen(AlarmPayload payload) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) {
      _pendingPayload = payload;
      return;
    }

    final currentRoute = ModalRoute.of(navigator.context);
    if (currentRoute?.settings.name == MedicationAlarmRingScreen.routeName) {
      return;
    }

    navigator.push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: MedicationAlarmRingScreen.routeName),
        fullscreenDialog: true,
        builder: (_) => MedicationAlarmRingScreen(payload: payload),
      ),
    );
  }

  static void flushPendingAlarm() {
    final payload = _pendingPayload;
    if (payload == null) return;
    _pendingPayload = null;
    _openRingScreen(payload);
  }
}
