//* Navegación al pastillero: vinculación inicial vs configuración / pruebas.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_routes.dart';
import '../../services/device/pillbox_config_service.dart';
import '../providers/pillbox_status_provider.dart';

Future<void> openPillboxFlow(BuildContext context, WidgetRef ref) async {
  final configured = await PillboxConfigService.instance.hasPairedOnce();
  if (!context.mounted) return;
  final route =
      configured ? AppRoutes.pillboxSetup : AppRoutes.pillboxPair;
  await context.push(route);
  ref.invalidate(pillboxStatusProvider);
}
