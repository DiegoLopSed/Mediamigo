//* Contacto de emergencia: envío automático de SMS + llamada al teléfono registrado.
//? Dependencias: MethodChannel Android, permission_handler, flutter_phone_direct_caller, url_launcher.
//! Requiere permisos SEND_SMS y CALL_PHONE en Android para acción automática.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/medication.dart';
import 'auth_service.dart';
import 'database_service.dart';
import 'intake_service.dart';
import 'profile_service.dart';

class EmergencyContactResult {
  const EmergencyContactResult._({
    required this.success,
    this.message,
    this.smsSent = false,
    this.callStarted = false,
    this.usedFallback = false,
  });

  final bool success;
  final String? message;
  final bool smsSent;
  final bool callStarted;
  final bool usedFallback;

  factory EmergencyContactResult.ok({
    required bool smsSent,
    required bool callStarted,
    bool usedFallback = false,
  }) =>
      EmergencyContactResult._(
        success: true,
        smsSent: smsSent,
        callStarted: callStarted,
        usedFallback: usedFallback,
      );

  factory EmergencyContactResult.fail(String message) =>
      EmergencyContactResult._(success: false, message: message);
}

class EmergencyContactService {
  EmergencyContactService._();
  static final EmergencyContactService instance = EmergencyContactService._();

  final _intake = IntakeService.instance;
  final _profile = ProfileService.instance;
  final _db = DatabaseService.instance;
  final _auth = AuthService.instance;
  static const _emergencyChannel = MethodChannel('com.example.mediamigo/emergency');

  //! Envía SMS con historial y marca al teléfono de la cuenta (contacto de emergencia).
  Future<EmergencyContactResult> notifyFamily() async {
    final profile = await _profile.getCurrentProfile();
    if (profile == null) {
      return EmergencyContactResult.fail('No se encontró el perfil de la cuenta.');
    }

    final phone = profile.familyMember.phone.trim();
    if (phone.length != 10) {
      return EmergencyContactResult.fail(
        'Configure un teléfono válido en Mi cuenta → Configuración.',
      );
    }

    final e164 = '+52$phone';
    final body = await _buildMedicationReport(patientName: profile.patient.name);

    final permissions = await _ensurePermissions();
    if (!permissions) {
      return EmergencyContactResult.fail(
        'Se necesitan permisos de SMS y llamadas para avisar al familiar. '
        'Actívelos en Ajustes del teléfono.',
      );
    }

    var usedFallback = false;
    var smsSent = await _sendSmsAutomatic(phone: phone, e164: e164, body: body);
    if (!smsSent) {
      smsSent = await _launchSmsIntent(phone: phone, body: body);
      usedFallback = smsSent;
    }

    await Future<void>.delayed(const Duration(milliseconds: 600));

    var callStarted = await _startCallAutomatic(e164: e164);
    if (!callStarted) {
      callStarted = await _launchDialer(e164: e164);
      usedFallback = usedFallback || callStarted;
    }

    if (!smsSent && !callStarted) {
      return EmergencyContactResult.fail(
        'No se pudo enviar el mensaje ni iniciar la llamada.',
      );
    }

    return EmergencyContactResult.ok(
      smsSent: smsSent,
      callStarted: callStarted,
      usedFallback: usedFallback,
    );
  }

  Future<bool> _ensurePermissions() async {
    if (!Platform.isAndroid) return true;

    final sms = await Permission.sms.request();
    final phone = await Permission.phone.request();

    return sms.isGranted && phone.isGranted;
  }

  Future<bool> _sendSmsAutomatic({
    required String phone,
    required String e164,
    required String body,
  }) async {
    if (!Platform.isAndroid) {
      return _launchSmsIntent(phone: phone, body: body);
    }

    try {
      final ok = await _emergencyChannel.invokeMethod<bool>('sendSms', {
        'phone': e164,
        'body': body,
      });
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _startCallAutomatic({required String e164}) async {
    if (!Platform.isAndroid) {
      return _launchDialer(e164: e164);
    }

    try {
      final result = await FlutterPhoneDirectCaller.callNumber(e164);
      return result == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _launchSmsIntent({
    required String phone,
    required String body,
  }) async {
    final uri = Uri(
      scheme: 'sms',
      path: '+52$phone',
      queryParameters: {'body': body},
    );
    if (!await canLaunchUrl(uri)) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<bool> _launchDialer({required String e164}) async {
    final uri = Uri.parse('tel:$e164');
    if (!await canLaunchUrl(uri)) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<String> _buildMedicationReport({required String patientName}) async {
    final records = await _intake.getHistory();
    final summary = await _intake.getSummary();
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
    final now = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());

    final patient = await _auth.getCurrentPatient();
    final medications = patient?.id != null
        ? await _db.getMedications(patient!.id!)
        : <Medication>[];

    final buffer = StringBuffer()
      ..writeln('MediAmigo — Reporte de emergencia')
      ..writeln('Fecha: $now')
      ..writeln('Paciente: $patientName')
      ..writeln('---')
      ..writeln('Medicamentos activos: ${summary.medicationCount}');

    if (medications.isNotEmpty) {
      for (final med in medications.take(10)) {
        final dose = med.dosage?.trim();
        buffer.writeln(
          '• ${med.name}${dose != null && dose.isNotEmpty ? ' ($dose)' : ''}',
        );
      }
    } else {
      buffer.writeln('Sin medicamentos registrados.');
    }

    buffer
      ..writeln('---')
      ..writeln('Historial reciente:');

    final recent = records.take(12).toList();
    if (recent.isEmpty) {
      buffer.writeln('Sin tomas registradas aún.');
    } else {
      for (final record in recent) {
        final intake = record.intake;
        final when = intake.recordedAt ?? intake.scheduledAt;
        buffer.writeln(
          '• ${record.medicationName}: ${intake.status.label} '
          '(${dateFormat.format(when)})',
        );
      }
    }

    buffer
      ..writeln('---')
      ..writeln(
        'Resumen: ${summary.takenCount} tomados, '
        '${summary.missedCount} faltantes, '
        '${summary.pendingCount} pendientes.',
      )
      ..writeln('Contacte al paciente o acuda si es necesario.');

    return buffer.toString().trim();
  }

  Future<String?> getEmergencyPhone() async {
    final profile = await _profile.getCurrentProfile();
    final phone = profile?.familyMember.phone;
    if (phone == null || phone.isEmpty) return null;
    return phone;
  }
}
