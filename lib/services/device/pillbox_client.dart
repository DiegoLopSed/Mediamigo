//* Cliente HTTP del Pastillero MediAmigo (puerto 7000).
//? Endpoints: /api/status, /api/posicion, /api/imagen, /api/apagar, /api/tarar, /api/calibrar
//! Requiere misma red Wi‑Fi local; sin vínculo la app sigue en modo solo celular.
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/pillbox_network_kind.dart';
import 'pillbox_config_service.dart';
import 'pillbox_discovery_service.dart';

class PillboxResult {
  const PillboxResult({
    required this.ok,
    this.message,
    this.data,
  });

  final bool ok;
  final String? message;
  final Map<String, dynamic>? data;

  factory PillboxResult.success([Map<String, dynamic>? data]) =>
      PillboxResult(ok: true, data: data);

  factory PillboxResult.fail(String message) =>
      PillboxResult(ok: false, message: message);
}

class PillboxClient {
  PillboxClient._();
  static final PillboxClient instance = PillboxClient._();

  final _config = PillboxConfigService.instance;
  final _discovery = PillboxDiscoveryService.instance;
  static const _timeout = Duration(seconds: 6);
  bool _rediscovering = false;

  Future<bool> get isReady async {
    if (!await _config.isEnabled()) return false;
    return await _config.getHost() != null;
  }

  /// Conexión rápida: vínculo guardado, o rediscubrimiento en la Wi‑Fi.
  Future<bool> ensureConnected() async {
    if (!await _config.isEnabled()) return false;
    final probe = await testConnection();
    if (probe.ok) return true;
    if (_rediscovering) return false;
    _rediscovering = true;
    try {
      return (await _rediscover()).ok;
    } finally {
      _rediscovering = false;
    }
  }

  Future<PillboxDiscoveryResult> _rediscover() async {
    final kind = await _config.getNetworkKind();
    return _discovery.discoverAndConnect(
      networkKind: kind ?? PillboxNetworkKind.home,
    );
  }

  Future<PillboxResult> testConnection() async {
    final base = await _config.baseUri();
    if (base == null) {
      return PillboxResult.fail('Configure o busque el pastillero primero.');
    }
    try {
      final uri = base.replace(path: '/api/status');
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map) {
            return PillboxResult.success(Map<String, dynamic>.from(decoded));
          }
        } catch (_) {
          // HTML antiguo sin /api/status: aceptar 200.
        }
        return PillboxResult.success({'statusCode': response.statusCode});
      }
      // Fallback página raíz (App Lab sin actualizar).
      final home = await http.get(base).timeout(_timeout);
      if (home.statusCode >= 200 &&
          home.statusCode < 300 &&
          home.body.toLowerCase().contains('pastillero')) {
        return PillboxResult.success({'fallback': 'html'});
      }
      return PillboxResult.fail('Respuesta inesperada (${response.statusCode}).');
    } on TimeoutException {
      return PillboxResult.fail(
        'Sin respuesta en ${base.host}:${base.port}. Use «Buscar pastillero».',
      );
    } catch (e) {
      return PillboxResult.fail('No se pudo conectar: $e');
    }
  }

  Future<PillboxResult> activateCompartment(String letter) async {
    final normalized = letter.trim().toUpperCase();
    return _get('/api/posicion', {'letra': normalized});
  }

  Future<PillboxResult> showImage(String name) async {
    return _get('/api/imagen', {'nombre': name});
  }

  Future<PillboxResult> turnOffLeds() => _get('/api/apagar');

  Future<PillboxResult> tare() => _get('/api/tarar');

  Future<PillboxResult> calibrate(int grams) =>
      _get('/api/calibrar', {'gramos': '$grams'});

  Future<PillboxResult> _get(
    String path, [
    Map<String, String>? query,
  ]) async {
    if (!await _config.isEnabled()) {
      return PillboxResult.fail('Pastillero desactivado en la app.');
    }

    var base = await _config.baseUri();
    if (base == null) {
      final found = await _rediscover();
      if (!found.ok) {
        return PillboxResult.fail(
          found.message ?? 'Pastillero no encontrado en la Wi‑Fi.',
        );
      }
      base = await _config.baseUri();
      if (base == null) {
        return PillboxResult.fail('Pastillero no configurado.');
      }
    }

    final uri = base.replace(path: path, queryParameters: query);
    try {
      final response = await http.get(uri).timeout(_timeout);
      return _parse(response);
    } on TimeoutException {
      // El vínculo pudo cambiar de número de red: un rediscubrimiento y reintento.
      if (!_rediscovering) {
        _rediscovering = true;
        try {
          final found = await _rediscover();
          if (found.ok) {
            final retryBase = await _config.baseUri();
            if (retryBase != null) {
              final retryUri =
                  retryBase.replace(path: path, queryParameters: query);
              final retry = await http.get(retryUri).timeout(_timeout);
              return _parse(retry);
            }
          }
        } catch (_) {
          // Continuar con error original.
        } finally {
          _rediscovering = false;
        }
      }
      return PillboxResult.fail(
        'Tiempo agotado al contactar ${base.host}:${base.port}.',
      );
    } catch (e) {
      return PillboxResult.fail('Error de red con el pastillero: $e');
    }
  }

  PillboxResult _parse(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        if (map['ok'] == false) {
          return PillboxResult.fail(
            map['error']?.toString() ?? 'Error del pastillero.',
          );
        }
        return PillboxResult.success(map);
      }
    } catch (_) {
      // Respuesta no JSON.
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return PillboxResult.success();
    }
    return PillboxResult.fail('HTTP ${response.statusCode}');
  }
}
