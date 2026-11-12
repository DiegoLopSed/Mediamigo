//* Pantalla de alarma a pantalla completa (bloqueo / despertador).
//? Dependencias: AlarmSoundService, IntakeService, NotificationService.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../models/alarm_payload.dart';
import '../../services/alarm_sound_service.dart';
import '../../services/device/pillbox_sync_service.dart';
import '../../services/intake_service.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';

class MedicationAlarmRingScreen extends StatefulWidget {
  const MedicationAlarmRingScreen({super.key, required this.payload});

  static const routeName = '/medication-alarm-ring';

  final AlarmPayload payload;

  @override
  State<MedicationAlarmRingScreen> createState() => _MedicationAlarmRingScreenState();
}

class _MedicationAlarmRingScreenState extends State<MedicationAlarmRingScreen> {
  late Timer _clockTimer;
  DateTime _now = DateTime.now();
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _startAlarm();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  Future<void> _startAlarm() async {
    await AlarmSoundService.startAlarm();
    final medicationId = widget.payload.medicationId;
    if (medicationId != null) {
      //? Activa casilla LED + OLED del pastillero (si está en la misma Wi‑Fi).
      await PillboxSyncService.instance.onAlarmRinging(medicationId: medicationId);
    }
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    AlarmSoundService.stopAlarm();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _dismiss({bool recordTaken = false}) async {
    if (_dismissing) return;
    setState(() => _dismissing = true);

    await AlarmSoundService.stopAlarm();
    await NotificationService.instance.cancelNotification(widget.payload.notificationId);

    if (recordTaken && widget.payload.medicationId != null) {
      await IntakeService.instance.recordTaken(
        medicationId: widget.payload.medicationId!,
        alarmId: widget.payload.alarmId,
      );
      await PillboxSyncService.instance.onDoseTaken(
        medicationId: widget.payload.medicationId,
      );
    } else {
      await PillboxSyncService.instance.onAlarmDismissed();
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final timeText = DateFormat('HH:mm').format(_now);
    final dateText = DateFormat('EEEE d MMMM').format(_now);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A1628),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              children: [
                const Spacer(),
                Icon(Icons.alarm, size: 88, color: Colors.orange.shade300),
                const SizedBox(height: 20),
                Text(
                  timeText,
                  style: const TextStyle(
                    fontSize: 72,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  dateText,
                  style: TextStyle(
                    fontSize: 22,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 36),
                Text(
                  '¡Es hora de su medicamento!',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: Colors.white,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24, width: 2),
                  ),
                  child: Column(
                    children: [
                      Text(
                        widget.payload.medicationName,
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (widget.payload.dosage != null &&
                          widget.payload.dosage!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          widget.payload.dosage!,
                          style: TextStyle(
                            fontSize: 22,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: AppTheme.buttonHeight + 8,
                  child: ElevatedButton.icon(
                    onPressed: _dismissing ? null : () => _dismiss(recordTaken: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accent,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.check_circle, size: 32),
                    label: Text(
                      _dismissing ? 'Guardando...' : 'Ya tomé',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: AppTheme.buttonHeight,
                  child: OutlinedButton.icon(
                    onPressed: _dismissing ? null : () => _dismiss(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54, width: 2),
                    ),
                    icon: const Icon(Icons.notifications_off, size: 28),
                    label: const Text(
                      'Detener alarma',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
