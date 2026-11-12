//* Descubrimiento del pastillero en Wi‑Fi (hogar, hotspot o red compartida).
//? Prioriza IP guardada, puerta de enlace y rangos típicos; confirma por HTTP.
//! Celular y pastillero deben poder verse en la misma red local (no solo Internet).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:network_info_plus/network_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../models/pillbox_network_kind.dart';
import 'pillbox_config_service.dart';

class PillboxDiscoveryResult {
  const PillboxDiscoveryResult({
    required this.ok,
    this.host,
    this.message,
    this.scanned = 0,
    this.networkKind,
  });

  final bool ok;
  final String? host;
  final String? message;
  final int scanned;
  final PillboxNetworkKind? networkKind;

  factory PillboxDiscoveryResult.found(
    String host, {
    int scanned = 0,
    PillboxNetworkKind? networkKind,
  }) =>
      PillboxDiscoveryResult(
        ok: true,
        host: host,
        scanned: scanned,
        networkKind: networkKind,
        message: 'Pastillero vinculado correctamente',
      );

  factory PillboxDiscoveryResult.fail(
    String message, {
    int scanned = 0,
    PillboxNetworkKind? networkKind,
  }) =>
      PillboxDiscoveryResult(
        ok: false,
        message: message,
        scanned: scanned,
        networkKind: networkKind,
      );
}

class PillboxDiscoveryService {
  PillboxDiscoveryService._();
  static final PillboxDiscoveryService instance = PillboxDiscoveryService._();

  final _config = PillboxConfigService.instance;
  final _info = NetworkInfo();

  static const _batchSize = 32;
  static const _tcpTimeout = Duration(milliseconds: 220);

  /// Busca el pastillero y, si lo encuentra, guarda host y lo activa.
  Future<PillboxDiscoveryResult> discoverAndConnect({
    void Function(String status)? onProgress,
    PillboxNetworkKind networkKind = PillboxNetworkKind.home,
  }) async {
    final probeTimeout = networkKind.probeTimeout;

    // 1) Reutilizar última IP conocida (conexión rápida).
    final saved = await _config.getHost();
    if (saved != null) {
      onProgress?.call('Comprobando vínculo guardado...');
      if (await _isPillbox(saved, probeTimeout)) {
        await _config.save(
          host: saved,
          enabled: true,
          networkKind: networkKind,
        );
        return PillboxDiscoveryResult.found(
          saved,
          networkKind: networkKind,
        );
      }
    }

    // 2) Permiso de ubicación (Android) para leer IP / puerta de enlace Wi‑Fi.
    onProgress?.call('Preparando la Wi‑Fi del celular...');
    try {
      await Permission.locationWhenInUse.request();
    } catch (_) {
      // Se intenta igual con interfaces locales.
    }

    onProgress?.call('Detectando su red...');
    final localIps = await _localIpv4List();
    if (localIps.isEmpty) {
      return PillboxDiscoveryResult.fail(
        'No se detectó Wi‑Fi en el celular.\n'
        'Conéctese a una red Wi‑Fi (o active Hotspot) e intente de nuevo.\n'
        'No use solo datos móviles sin Hotspot.',
        networkKind: networkKind,
      );
    }

    final gateway = await _gatewayIpv4();
    final prefixes =
        localIps.map(_subnetPrefix).whereType<String>().toSet();

    if (prefixes.isEmpty) {
      return PillboxDiscoveryResult.fail(
        'No se pudo leer la red del celular.',
        networkKind: networkKind,
      );
    }

    final phoneSet = localIps.toSet();
    final ordered = _buildCandidateHosts(
      prefixes: prefixes,
      phoneIps: phoneSet,
      gateway: gateway,
      networkKind: networkKind,
    );

    const huntMessages = [
      'Buscando su pastillero…',
      'Revisando la Wi‑Fi…',
      'Casi listo, un momento…',
      'Sigue buscando el equipo…',
    ];
    onProgress?.call(huntMessages.first);

    var scanned = 0;
    var msgIndex = 0;
    for (var start = 0; start < ordered.length; start += _batchSize) {
      final end = (start + _batchSize).clamp(0, ordered.length);
      final batch = ordered.sublist(start, end);
      scanned += batch.length;
      if (scanned % (_batchSize * 2) < _batchSize) {
        msgIndex = (msgIndex + 1) % huntMessages.length;
        onProgress?.call(huntMessages[msgIndex]);
      }

      final openHosts = <String>[];
      await Future.wait(batch.map((host) async {
        if (await _tcpOpen(host)) openHosts.add(host);
      }));

      for (final host in openHosts) {
        if (await _isPillbox(host, probeTimeout)) {
          await _config.save(
            host: host,
            enabled: true,
            networkKind: networkKind,
          );
          return PillboxDiscoveryResult.found(
            host,
            scanned: scanned,
            networkKind: networkKind,
          );
        }
      }
    }

    return PillboxDiscoveryResult.fail(
      'No se encontró el pastillero en esta red.\n\n'
      '${networkKind.failureHint}',
      scanned: scanned,
      networkKind: networkKind,
    );
  }

  List<String> _buildCandidateHosts({
    required Set<String> prefixes,
    required Set<String> phoneIps,
    required String? gateway,
    required PillboxNetworkKind networkKind,
  }) {
    final priority = <String>[];
    final rest = <String>[];

    void addPriority(String host) {
      if (!_isIpv4(host) || phoneIps.contains(host)) return;
      if (!priority.contains(host)) priority.add(host);
    }

    if (gateway != null) addPriority(gateway);

    for (final prefix in prefixes) {
      // Rangos cercanos al router y al celular (suele asignarse DHCP bajo).
      for (final last in [1, 2, 3, 4, 5, 10, 20, 50, 100, 150, 200, 254]) {
        addPriority('$prefix.$last');
      }

      // Hotspot Android / iPhone / Windows frecuente.
      if (networkKind == PillboxNetworkKind.hotspot ||
          _looksLikeHotspotPrefix(prefix)) {
        for (var i = 1; i <= 40; i++) {
          addPriority('$prefix.$i');
        }
      }
    }

    for (final prefix in prefixes) {
      for (var i = 1; i <= 254; i++) {
        final host = '$prefix.$i';
        if (phoneIps.contains(host) || priority.contains(host)) continue;
        rest.add(host);
      }
    }

    return [...priority, ...rest];
  }

  bool _looksLikeHotspotPrefix(String prefix) {
    // Android: 192.168.43 / Windows: 192.168.137 / iOS: 172.20.10
    return prefix.startsWith('192.168.43') ||
        prefix.startsWith('192.168.137') ||
        prefix.startsWith('172.20.10');
  }

  Future<List<String>> _localIpv4List() async {
    final found = <String>{};

    try {
      final wifi = await _info.getWifiIP();
      if (wifi != null && _isIpv4(wifi) && !wifi.startsWith('127.')) {
        found.add(wifi);
      }
    } catch (_) {}

    try {
      for (final iface in await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      )) {
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (_isIpv4(ip) &&
              !ip.startsWith('127.') &&
              !ip.startsWith('169.254.')) {
            found.add(ip);
          }
        }
      }
    } catch (_) {}

    return found.toList();
  }

  Future<String?> _gatewayIpv4() async {
    try {
      final gw = await _info.getWifiGatewayIP();
      if (gw != null && _isIpv4(gw)) return gw;
    } catch (_) {}
    return null;
  }

  bool _isIpv4(String ip) =>
      RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(ip);

  String? _subnetPrefix(String ip) {
    final parts = ip.split('.');
    if (parts.length != 4) return null;
    return '${parts[0]}.${parts[1]}.${parts[2]}';
  }

  Future<bool> _tcpOpen(String host) async {
    final port = await _config.getPort();
    try {
      final socket = await Socket.connect(host, port, timeout: _tcpTimeout);
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _isPillbox(String host, Duration probeTimeout) async {
    final port = await _config.getPort();
    if (await _probeStatus(host, port, probeTimeout)) return true;
    return _probeHtml(host, port, probeTimeout);
  }

  Future<bool> _probeStatus(
    String host,
    int port,
    Duration probeTimeout,
  ) async {
    try {
      final uri =
          Uri(scheme: 'http', host: host, port: port, path: '/api/status');
      final response = await http.get(uri).timeout(probeTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return false;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return false;
      final map = Map<String, dynamic>.from(decoded);
      if (map['device']?.toString() == 'pastillero') return true;
      if (map['ok'] == true &&
          map['name']?.toString().toLowerCase().contains('amigo') == true) {
        return true;
      }
      return map['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _probeHtml(
    String host,
    int port,
    Duration probeTimeout,
  ) async {
    try {
      final uri = Uri(scheme: 'http', host: host, port: port, path: '/');
      final response = await http.get(uri).timeout(probeTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return false;
      final body = response.body.toLowerCase();
      return body.contains('pastillero') || body.contains('casilla');
    } catch (_) {
      return false;
    }
  }
}
