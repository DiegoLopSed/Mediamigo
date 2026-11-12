//* Punto de entrada de MediAmigo.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'services/alarm_launch_service.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  NotificationService.onNotificationResponse =
      AlarmLaunchService.handleNotificationResponse;

  await NotificationService.instance.initialize();
  try {
    await NotificationService.instance.rescheduleAllAlarms();
  } catch (e) {
    debugPrint('No se pudieron reprogramar alarmas al iniciar: $e');
  }

  await AlarmLaunchService.handleAppLaunch();

  runApp(const ProviderScope(child: MediAmigoApp()));
}
