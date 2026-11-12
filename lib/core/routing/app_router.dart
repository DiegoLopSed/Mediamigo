import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/screens/shell/main_shell_screen.dart';
import '../../screens/about/app_info_screen.dart';
import '../../screens/device/pillbox_pairing_wizard_screen.dart';
import '../../screens/device/pillbox_setup_screen.dart';
import '../../screens/profile/profile_settings_screen.dart';
import '../../screens/registration/registration_screen.dart';
import '../../screens/welcome/welcome_screen.dart';
import '../../services/alarm_launch_service.dart';
import '../../services/auth_service.dart';
import '../../services/session_service.dart';
import 'app_routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: AlarmLaunchService.navigatorKey,
    initialLocation: AppRoutes.welcome,
    refreshListenable: SessionService.instance,
    redirect: (context, state) async {
      final isLoggedIn = await AuthService.instance.isLoggedIn();
      final loc = state.matchedLocation;
      final onAuth =
          loc == AppRoutes.welcome || loc == AppRoutes.registration;

      if (!isLoggedIn && !onAuth) return AppRoutes.welcome;
      if (isLoggedIn && onAuth) return AppRoutes.dashboard;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        builder: (_, _) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.registration,
        builder: (_, _) => const RegistrationScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShellScreen(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                builder: MainShellScreen.dashboardBranch,
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.medications,
                builder: MainShellScreen.medicationsBranch,
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: MainShellScreen.historyBranch,
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: MainShellScreen.profileBranch,
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (_, _) => const ProfileSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'about',
                    builder: (_, _) => const AppInfoScreen(),
                  ),
                  GoRoute(
                    path: 'pillbox',
                    builder: (_, _) => const PillboxSetupScreen(),
                    routes: [
                      GoRoute(
                        path: 'pair',
                        builder: (_, _) =>
                            const PillboxPairingWizardScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
