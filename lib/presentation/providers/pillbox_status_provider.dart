//* Estado del pastillero Wi‑Fi para la UI (Riverpod).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/device/pillbox_config_service.dart';

class PillboxUiStatus {
  const PillboxUiStatus({
    required this.enabled,
    required this.host,
    required this.configured,
  });

  final bool enabled;
  final String? host;
  final bool configured;

  bool get isActive => enabled && configured;
}

final pillboxStatusProvider = FutureProvider<PillboxUiStatus>((ref) async {
  final config = PillboxConfigService.instance;
  final host = await config.getHost();
  final enabled = await config.isEnabled();
  return PillboxUiStatus(
    enabled: enabled,
    host: host,
    configured: host != null && host.isNotEmpty,
  );
});
