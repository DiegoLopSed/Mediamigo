//* Persistencia del vínculo del pastillero (red local compartida con el celular).
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/pillbox_network_kind.dart';

class PillboxConfigService {
  PillboxConfigService._();
  static final PillboxConfigService instance = PillboxConfigService._();

  static const _keyHost = 'pillbox_host';
  static const _keyPort = 'pillbox_port';
  static const _keyEnabled = 'pillbox_enabled';
  static const _keyNetworkKind = 'pillbox_network_kind';
  static const _keyPairedOnce = 'pillbox_paired_once';

  static const defaultPort = 7000;

  Future<String?> getHost() async {
    final prefs = await SharedPreferences.getInstance();
    final host = prefs.getString(_keyHost)?.trim();
    if (host == null || host.isEmpty) return null;
    return host;
  }

  Future<int> getPort() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyPort) ?? defaultPort;
  }

  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyEnabled) ?? false;
  }

  Future<bool> hasPairedOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_keyPairedOnce) == true) return true;
    final host = await getHost();
    return host != null;
  }

  Future<PillboxNetworkKind?> getNetworkKind() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyNetworkKind);
    if (raw == null) return null;
    return PillboxNetworkKind.values.asNameMap()[raw];
  }

  Future<void> save({
    required String host,
    int port = defaultPort,
    bool enabled = true,
    PillboxNetworkKind? networkKind,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyHost, host.trim());
    await prefs.setInt(_keyPort, port);
    await prefs.setBool(_keyEnabled, enabled);
    await prefs.setBool(_keyPairedOnce, true);
    if (networkKind != null) {
      await prefs.setString(_keyNetworkKind, networkKind.name);
    }
  }

  Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEnabled, enabled);
  }

  Future<Uri?> baseUri() async {
    final host = await getHost();
    if (host == null) return null;
    final port = await getPort();
    return Uri(scheme: 'http', host: host, port: port);
  }
}
