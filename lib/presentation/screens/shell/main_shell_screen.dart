//* Contenedor principal: drawer + indicador Wi‑Fi del pastillero en AppBar.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/colors.dart';
import '../../../screens/home/home_screen.dart';
import '../../../screens/profile/medication_history_screen.dart';
import '../../../screens/profile/profile_hub_screen.dart';
import '../../navigation/pillbox_navigation.dart';
import '../../providers/pillbox_status_provider.dart';
import '../../widgets/layout/app_drawer.dart';
import '../dashboard/dashboard_screen.dart';

class MainShellScreen extends ConsumerWidget {
  const MainShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _titles = ['Inicio', 'Medicamentos', 'Historial', 'Mi cuenta'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = navigationShell.currentIndex;
    final pillbox = ref.watch(pillboxStatusProvider).valueOrNull;
    final pillboxActive = pillbox?.isActive == true;

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[index]),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu, size: 32),
            tooltip: 'Abrir menú',
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            tooltip: pillboxActive
                ? 'Pastillero conectado'
                : 'Vincular pastillero',
            onPressed: () => openPillboxFlow(context, ref),
            icon: Badge(
              isLabelVisible: !pillboxActive,
              backgroundColor: AppColors.medicalAccent,
              smallSize: 10,
              child: Icon(
                pillboxActive ? Symbols.wifi : Symbols.wifi_off,
                size: 28,
                color: pillboxActive ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      drawer: AppDrawer(
        currentIndex: index,
        onDestinationSelected: navigationShell.goBranch,
      ),
      body: navigationShell,
    );
  }

  static Widget dashboardBranch(BuildContext context, GoRouterState state) =>
      const DashboardScreen();

  static Widget medicationsBranch(BuildContext context, GoRouterState state) =>
      const HomeScreen();

  static Widget historyBranch(BuildContext context, GoRouterState state) =>
      const MedicationHistoryScreen();

  static Widget profileBranch(BuildContext context, GoRouterState state) =>
      const ProfileHubScreen();
}
