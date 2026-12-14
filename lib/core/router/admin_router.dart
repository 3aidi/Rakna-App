import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/admin_area_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/reservation_repository.dart';
import '../../data/repositories/space_repository.dart';
import '../../features/admin/dashboard/screens/admin_dashboard_screen.dart';
import '../../features/admin/parking/screens/admin_areas_screen.dart';
import '../../features/admin/reservations/screens/admin_reservations_screen.dart';
import '../../features/authentication/screens/admin_login_screen.dart';
import 'auth_gate.dart';

/// Route configuration and access guard for the Admin web dashboard
/// (go_router, B7). Real URLs: /login, /dashboard, /areas, /reservations.
///
/// Central guard: no admin route is reachable while [AuthGate.value] is
/// false — every non-login location redirects to `/login`; a verified
/// admin at `/login` redirects to `/dashboard`. The gate only flips after
/// the existing async admin verification (startup check in main_admin,
/// login flow, auth-state listener in AdminApp), and Firestore rules
/// remain the real authorization boundary.
class AdminRouter {
  AdminRouter._();

  static const String loginRoute = '/login';
  static const String dashboardRoute = '/dashboard';
  static const String areasRoute = '/areas';
  static const String reservationsRoute = '/reservations';

  /// Returns the startup route based on verified admin authentication state.
  static String resolveInitialRoute({required bool isAdminAuthenticated}) =>
      isAdminAuthenticated ? dashboardRoute : loginRoute;

  static GoRouter create({
    required AuthGate authGate,
    required AuthRepository authRepository,
    required AdminAreaRepository adminAreaRepository,
    required SpaceRepository spaceRepository,
    required ReservationRepository reservationRepository,
    required VoidCallback onAdminSignedIn,
    ValueChanged<bool>? onSigningInChanged,
    String? Function()? takeInitialErrorMessage,
  }) {
    return GoRouter(
      initialLocation: resolveInitialRoute(
        isAdminAuthenticated: authGate.value,
      ),
      refreshListenable: authGate,
      redirect: (context, state) {
        final location = state.matchedLocation;
        if (!authGate.value) {
          return location == loginRoute ? null : loginRoute;
        }
        return location == loginRoute || location == '/'
            ? dashboardRoute
            : null;
      },
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Page not found.'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go(
                  authGate.value ? dashboardRoute : loginRoute,
                ),
                child: const Text('Go back'),
              ),
            ],
          ),
        ),
      ),
      routes: [
        GoRoute(
          path: loginRoute,
          builder: (context, state) => AdminLoginScreen(
            authRepository: authRepository,
            onAdminSignedIn: onAdminSignedIn,
            onSigningInChanged: onSigningInChanged,
            initialErrorMessage: takeInitialErrorMessage?.call(),
          ),
        ),
        GoRoute(
          path: dashboardRoute,
          builder: (context, state) => AdminDashboardScreen(
            authRepository: authRepository,
            adminAreaRepository: adminAreaRepository,
            spaceRepository: spaceRepository,
            reservationRepository: reservationRepository,
            onOpenParkingAreas: () => context.go(areasRoute),
            onOpenReservations: () => context.go(reservationsRoute),
          ),
        ),
        GoRoute(
          path: areasRoute,
          builder: (context, state) => AdminAreasScreen(
            authRepository: authRepository,
            adminAreaRepository: adminAreaRepository,
            onOpenDashboard: () => context.go(dashboardRoute),
            onOpenReservations: () => context.go(reservationsRoute),
          ),
        ),
        GoRoute(
          path: reservationsRoute,
          builder: (context, state) => AdminReservationsScreen(
            authRepository: authRepository,
            adminAreaRepository: adminAreaRepository,
            spaceRepository: spaceRepository,
            reservationRepository: reservationRepository,
            onOpenDashboard: () => context.go(dashboardRoute),
            onOpenParkingAreas: () => context.go(areasRoute),
          ),
        ),
      ],
    );
  }
}
