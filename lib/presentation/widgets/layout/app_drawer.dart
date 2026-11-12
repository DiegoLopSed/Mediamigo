//* Menú lateral — navegación + pastillero Wi‑Fi como sección destacada.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/constants/app_info.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/colors.dart';
import '../../../services/alarm_launch_service.dart';
import '../../../services/auth_service.dart';
import '../../navigation/pillbox_navigation.dart';
import '../../providers/app_providers.dart';
import '../../providers/pillbox_status_provider.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  static const _destinations = [
    _DrawerDestination(
      icon: Symbols.home,
      label: 'Inicio',
      route: AppRoutes.dashboard,
    ),
    _DrawerDestination(
      icon: Symbols.medication,
      label: 'Medicamentos',
      route: AppRoutes.medications,
    ),
    _DrawerDestination(
      icon: Symbols.history,
      label: 'Historial',
      route: AppRoutes.history,
    ),
    _DrawerDestination(
      icon: Symbols.person,
      label: 'Mi cuenta',
      route: AppRoutes.profile,
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pillbox = ref.watch(pillboxStatusProvider);

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            //? Cabecera flexible (sin DrawerHeader de altura fija → evita overflow).
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/icon/app_icon.png',
                    width: 48,
                    height: 48,
                    semanticLabel: 'Logo MediAmigo',
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'MediAmigo',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Medicamentos y pastillero',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                children: [
                  for (var i = 0; i < _destinations.length; i++)
                    _DrawerTile(
                      destination: _destinations[i],
                      selected: currentIndex == i,
                      onTap: () {
                        Navigator.of(context).pop();
                        onDestinationSelected(i);
                      },
                    ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      'DISPOSITIVO',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  _PillboxDrawerTile(
                    status: pillbox.valueOrNull,
                    onTap: () {
                      Navigator.of(context).pop();
                      openPillboxFlow(context, ref);
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.info_outline, size: 32),
              title: const Text('Acerca de MediAmigo', style: TextStyle(fontSize: 20)),
              subtitle: Text(
                'Versión ${AppInfo.versionDisplay}',
                style: const TextStyle(fontSize: 16),
              ),
              minVerticalPadding: AppSpacing.md,
              onTap: () {
                Navigator.of(context).pop();
                context.push(AppRoutes.appInfo);
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, size: 32),
              title: const Text('Cerrar sesión', style: TextStyle(fontSize: 20)),
              minVerticalPadding: AppSpacing.md,
              onTap: () => _logout(context, ref),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  //! Cierra el drawer, confirma con el navigator raíz y limpia la sesión.
  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    // Capturar antes de cerrar el drawer (el WidgetRef del drawer se dispone).
    final router = GoRouter.of(context);
    final container = ProviderScope.containerOf(context, listen: false);

    Navigator.of(context).pop();

    final rootContext = AlarmLaunchService.navigatorKey.currentContext;
    if (rootContext == null || !rootContext.mounted) return;

    final confirmed = await showDialog<bool>(
      context: rootContext,
      useRootNavigator: true,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text(
          '¿Desea cerrar sesión? Sus medicamentos y alarmas se conservan.',
          style: TextStyle(fontSize: 18),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await AuthService.instance.logout();
    container.invalidate(dashboardProvider);
    container.invalidate(pillboxStatusProvider);
    router.go(AppRoutes.welcome);
  }
}

class _PillboxDrawerTile extends StatelessWidget {
  const _PillboxDrawerTile({required this.status, required this.onTap});

  final PillboxUiStatus? status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ready = status?.isActive == true;
    final accent = ready ? AppColors.primary : AppColors.medicalAccent;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
      child: Material(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          leading: Icon(Symbols.medication_liquid, size: 32, color: accent),
          title: const Text(
            'Mi pastillero',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            ready
                ? 'Vinculado y activo'
                : status?.configured == true
                    ? 'Vinculado · toque para activar'
                    : 'Vincular pastillero',
            style: TextStyle(fontSize: 15, color: accent),
          ),
          trailing: Icon(Icons.chevron_right, color: accent),
          minVerticalPadding: AppSpacing.md,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _DrawerDestination {
  const _DrawerDestination({
    required this.icon,
    required this.label,
    required this.route,
  });

  final IconData icon;
  final String label;
  final String route;
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _DrawerDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      child: Material(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          selected: selected,
          leading: Icon(
            destination.icon,
            size: 32,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
          title: Text(
            destination.label,
            style: TextStyle(
              fontSize: 20,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
          minVerticalPadding: AppSpacing.md,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onTap: onTap,
        ),
      ),
    );
  }
}
