//* Reproduce el tono de despertador del sistema (stream ALARM, no notificación).
//? Dependencias: flutter_ringtone_player, MethodChannel nativo.
import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';

class AlarmSoundService {
  AlarmSoundService._();

  static const _channel = MethodChannel('com.example.mediamigo/alarm');
  static final _player = FlutterRingtonePlayer();
  static bool _playing = false;
  static String? _cachedAlarmUri;

  //! URI del tono de alarma predeterminado del dispositivo (Android).
  static Future<String?> getDefaultAlarmUri() async {
    if (_cachedAlarmUri != null) return _cachedAlarmUri;
    try {
      _cachedAlarmUri = await _channel.invokeMethod<String>('getDefaultAlarmUri');
    } catch (_) {
      _cachedAlarmUri = 'content://settings/system/alarm_alert';
    }
    return _cachedAlarmUri;
  }

  //! Inicia el sonido de despertador en bucle hasta llamar stopAlarm().
  static Future<void> startAlarm() async {
    if (_playing) return;
    _playing = true;
    await _player.playAlarm(
      looping: true,
      volume: 1.0,
      asAlarm: true,
    );
  }

  static Future<void> stopAlarm() async {
    if (!_playing) return;
    await _player.stop();
    _playing = false;
  }

  static bool get isPlaying => _playing;
}
