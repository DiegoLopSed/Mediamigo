//* Descubrimiento del pastillero en Wi‑Fi (hogar, hotspot o red compartida).
//? Prioriza IP Wi‑Fi, puerta de enlace y vecinos; en 10.x/campus amplía subredes.
//! Celular y pastillero deben verse en LAN (muchas redes universitarias aíslan clientes).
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
    this.detectedWifiIp,
  });

  final bool ok;
  final String? host;
  final String? message;
  final int scanned;
  final PillboxNetworkKind? networkKind;

  /// IP Wi‑Fi del celular detectada (p. ej. 10.92.40.12) para ayudar al usuario.
  final String? detectedWifiIp;

  factory PillboxDiscoveryResult.found(
    String host, {
    int scanned = 0,
    PillboxNetworkKind? networkKind,
    String? detectedWifiIp,
  }) =>
      PillboxDiscoveryResult(
        ok: true,
        host: host,
        scanned: scanned,
        networkKind: networkKind,
        detectedWifiIp: detectedWifiIp,
        message: 'Pastillero vinculado correctamente',
      );

  factory PillboxDiscoveryResult.fail(
    String message, {
    int scanned = 0,
    PillboxNetworkKind? networkKind,
    String? detectedWifiIp,
  }) =>
      PillboxDiscoveryResult(
        ok: false,
        message: message,
        scanned: scanned,
        networkKind: networkKind,
        detectedWifiIp: detectedWifiIp,
      );
}

class PillboxDiscoveryService {
  PillboxDiscoveryService._();
  static final PillboxDiscoveryService instance = PillboxDiscoveryService._();

  final _config = PillboxConfigService.instance;
  final _info = NetworkInfo();

  static const _batchSize = 32;

  /// Timeout TCP según tipo de red (campus/10.x suele ser más lento).
  Duration _tcpTimeoutFor(PillboxNetworkKind kind) => switch (kind) {
        PillboxNetworkKind.home => const Duration(milliseconds: 280),
        PillboxNetworkKind.hotspot => const Duration(milliseconds: 350),
        PillboxNetworkKind.shared => const Duration(milliseconds: 550),
      };

  /// IP Wi‑Fi actual del celular (si se puede leer).
  Future<String?> currentWifiIpv4() async {
    try {
      await Permission.locationWhenInUse.request();
    } catch (_) {}
    return _wifiIpv4();
  }

  /// Prefijo /24 sugerido para el hint manual (p. ej. `10.92.40`).
  Future<String?> suggestedSubnetPrefix() async {
    final ip = await currentWifiIpv4();
    if (ip == null) return null;
    return _subnetPrefix(ip);
  }

  /// Busca el pastillero y, si lo encuentra, guarda host y lo activa.
  Future<PillboxDiscoveryResult> discoverAndConnect({
    void Function(String status)? onProgress,
    PillboxNetworkKind networkKind = PillboxNetworkKind.home,
  }) async {
    final probeTimeout = networkKind.probeTimeout;
    final tcpTimeout = _tcpTimeoutFor(networkKind);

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
    } catch (_) {}

    onProgress?.call('Detectando su red...');
    final wifiIp = await _wifiIpv4();
    final localIps = await _localIpv4List(preferredWifi: wifiIp);
    if (localIps.isEmpty) {
      return PillboxDiscoveryResult.fail(
        'No se detectó Wi‑Fi en el celular.\n'
        'Conéctese a una red Wi‑Fi (o active Hotspot) e intente de nuevo.\n'
        'No use solo datos móviles sin Hotspot.',
        networkKind: networkKind,
      );
    }

    final gateway = await _gatewayIpv4();
    final basePrefixes =
        localIps.map(_subnetPrefix).whereType<String>().toSet();
    final prefixes = _expandPrefixes(
      basePrefixes,
      networkKind: networkKind,
      wifiIp: wifiIp ?? localIps.first,
    );

    if (prefixes.isEmpty) {
      return PillboxDiscoveryResult.fail(
        'No se pudo leer la red del celular.',
        networkKind: networkKind,
        detectedWifiIp: wifiIp,
      );
    }

    final phoneSet = localIps.toSet();
    final ordered = _buildCandidateHosts(
      prefixes: prefixes,
      primaryPrefix: _subnetPrefix(wifiIp ?? localIps.first),
      phoneIps: phoneSet,
      gateway: gateway,
      networkKind: networkKind,
    );

    final huntMessages = <String>[
      'Buscando su pastillero…',
      if (wifiIp != null) 'Su celular está en $wifiIp…',
      'Revisando la Wi‑Fi…',
      if (_isCampusStyleIp(wifiIp ?? localIps.first))
        'Red tipo escuela/campus: buscando en subredes cercanas…',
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
        if (await _tcpOpen(host, tcpTimeout)) openHosts.add(host);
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
            detectedWifiIp: wifiIp,
          );
        }
      }
    }

    final campusHint = _isCampusStyleIp(wifiIp ?? localIps.first)
        ? '\n\nSu celular está en ${wifiIp ?? localIps.first}. '
            'En redes 10.x (universidad) a veces el pastillero tiene otra '
            'subred o la Wi‑Fi no deja que se hablen. '
            'Pruebe «opción avanzada» con la IP del pastillero o use Hotspot.'
        : '';

    return PillboxDiscoveryResult.fail(
      'No se encontró el pastillero en esta red.\n\n'
      '${networkKind.failureHint}$campusHint',
      scanned: scanned,
      networkKind: networkKind,
      detectedWifiIp: wifiIp,
    );
  }

  /// Amplía /24 vecinos en redes compartidas o cuando la IP es 10.x / 172.16-31.
  Set<String> _expandPrefixes(
    Set<String> base, {
    required PillboxNetworkKind networkKind,
    required String wifiIp,
  }) {
    final out = {...base};
    final shouldExpand = networkKind == PillboxNetworkKind.shared ||
        _isCampusStyleIp(wifiIp);
    if (!shouldExpand) return out;

    for (final prefix in base.toList()) {
      final parts = prefix.split('.');
      if (parts.length != 3) continue;
      final a = int.tryParse(parts[0]);
      final b = int.tryParse(parts[1]);
      final c = int.tryParse(parts[2]);
      if (a == null || b == null || c == null) continue;

      // Vecinos ±2 en el tercer octeto (mismo 10.a.* o 172.b.*).
      for (var delta = -2; delta <= 2; delta++) {
        if (delta == 0) continue;
        final nc = c + delta;
        if (nc < 0 || nc > 255) continue;
        out.add('$a.$b.$nc');
      }
    }

    // Límite: subred primaria + hasta 4 vecinas.
    if (out.length <= 5) return out;
    final primary = _subnetPrefix(wifiIp);
    final ordered = <String>[
      ?primary,
      ...out.where((p) => p != primary),
    ];
    return ordered.take(5).toSet();
  }

  List<String> _buildCandidateHosts({
    required Set<String> prefixes,
    required String? primaryPrefix,
    required Set<String> phoneIps,
    required String? gateway,
    required PillboxNetworkKind networkKind,
  }) {
    final priority = <String>[];
    final nearPhone = <String>[];
    final rest = <String>[];

    void addPriority(String host) {
      if (!_isIpv4(host) || phoneIps.contains(host)) return;
      if (!priority.contains(host)) priority.add(host);
    }

    if (gateway != null) addPriority(gateway);

    // Octetos cercanos a la IP del celular (DHCP campus suele agrupar).
    final phoneLasts = <int>{};
    for (final ip in phoneIps) {
      final parts = ip.split('.');
      if (parts.length == 4) {
        final last = int.tryParse(parts[3]);
        if (last != null) phoneLasts.add(last);
      }
    }

    for (final prefix in prefixes) {
      for (final last in [1, 2, 3, 4, 5, 10, 20, 50, 100, 150, 200, 254]) {
        addPriority('$prefix.$last');
      }

      if (networkKind == PillboxNetworkKind.hotspot ||
          _looksLikeHotspotPrefix(prefix)) {
        for (var i = 1; i <= 40; i++) {
          addPriority('$prefix.$i');
        }
      }

      for (final phoneLast in phoneLasts) {
        for (var i = phoneLast - 15; i <= phoneLast + 15; i++) {
          if (i < 1 || i > 254) continue;
          final host = '$prefix.$i';
          if (phoneIps.contains(host) || priority.contains(host)) continue;
          if (!nearPhone.contains(host)) nearPhone.add(host);
        }
      }
    }

    // Primero la subred del celular; después vecinas (campus 10.x).
    final primary =
        (primaryPrefix != null && prefixes.contains(primaryPrefix))
            ? primaryPrefix
            : null;
    final orderedPrefixes = <String>[
      ?primary,
      ...prefixes.where((p) => p != primary),
    ];

    for (final prefix in orderedPrefixes) {
      for (var i = 1; i <= 254; i++) {
        final host = '$prefix.$i';
        if (phoneIps.contains(host) ||
            priority.contains(host) ||
            nearPhone.contains(host)) {
          continue;
        }
        rest.add(host);
      }
    }

    return [...priority, ...nearPhone, ...rest];
  }

  bool _looksLikeHotspotPrefix(String prefix) {
    return prefix.startsWith('192.168.43') ||
        prefix.startsWith('192.168.137') ||
        prefix.startsWith('172.20.10');
  }

  bool _isCampusStyleIp(String ip) {
    if (!_isIpv4(ip)) return false;
    final parts = ip.split('.').map(int.parse).toList();
    // 10.0.0.0/8 y 172.16.0.0/12 (típicas universidad / empresa).
    if (parts[0] == 10) return true;
    if (parts[0] == 172 && parts[1] >= 16 && parts[1] <= 31) return true;
    return false;
  }

  Future<String?> _wifiIpv4() async {
    try {
      final wifi = await _info.getWifiIP();
      if (wifi != null && _isIpv4(wifi) && !wifi.startsWith('127.')) {
        return wifi;
      }
    } catch (_) {}
    return null;
  }

  Future<List<String>> _localIpv4List({String? preferredWifi}) async {
    final found = <String>{};
    if (preferredWifi != null) found.add(preferredWifi);

    try {
      final wifi = preferredWifi ?? await _wifiIpv4();
      if (wifi != null) found.add(wifi);
    } catch (_) {}

    try {
      for (final iface in await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      )) {
        final name = iface.name.toLowerCase();
        // Evitar interfaces celulares / VPN cuando ya hay Wi‑Fi.
        if (preferredWifi != null &&
            (name.contains('rmnet') ||
                name.contains('ccmni') ||
                name.contains('tun') ||
                name.contains('ppp') ||
                name.contains('cellular'))) {
          continue;
        }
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

    // Preferir Wi‑Fi al inicio de la lista.
    final list = found.toList();
    if (preferredWifi != null) {
      list.remove(preferredWifi);
      list.insert(0, preferredWifi);
    }
    return list;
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

  Future<bool> _tcpOpen(String host, Duration timeout) async {
    final port = await _config.getPort();
    try {
      final socket = await Socket.connect(host, port, timeout: timeout);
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
