import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/admin_area_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/reservation_repository.dart';
import '../../data/repositories/space_repository.dart';
import '../../features/admin/dashboard/screens/admin_dashboard_screen.dart';
import '../../features/admin/parking/screens/admin_areas_screen.dart';
import '../../features/admin/reservations/screens/admin_reservations_screen.dart';
import '../../features/authentication/screens/admin_login_screen.dart';
import '../../features/authentication/screens/auth_action_screen.dart';
import '../../features/authentication/screens/web_forgot_password_screen.dart';

/// Route configuration and access guard for the Admin web dashboard.
class AdminRouter {
  AdminRouter._();

  static const String loginRoute = '/login';
  static const String dashboardRoute = '/dashboard';
  static const String areasRoute = '/areas';
  static const String reservationsRoute = '/reservations';

  /// Public web pages served by the same build. They need no admin session.
  static const String forgotPasswordRoute = '/forgot-password';
  static const String actionRoute = '/auth/action';

  static bool isPublicRoute(String? routeName) =>
      routeName == forgotPasswordRoute || routeName == actionRoute;

  /// The public page the browser URL points at, or null so the caller falls
  /// back to the admin entry route. Handles both `/#/route` and `/route`.
  static String? initialRouteFromUrl() {
    if (!kIsWeb) return null;
    final uri = Uri.base;
    final rawPath = uri.fragment.isNotEmpty ? uri.fragment : uri.path;
    final path = rawPath.split('?').first;
    if (path.isEmpty || path == '/') return null;
    final normalized = path.startsWith('/') ? path : '/$path';
    return isPublicRoute(normalized) ? normalized : null;
  }

  /// Returns the startup route based on verified admin authentication state.
  static String resolveInitialRoute({required bool isAdminAuthenticated}) =>
      isAdminAuthenticated ? dashboardRoute : loginRoute;

  static Route<dynamic> onGenerateRoute(
    RouteSettings settings, {
    required AuthRepository authRepository,
    required AdminAreaRepository adminAreaRepository,
    required SpaceRepository spaceRepository,
    required ReservationRepository reservationRepository,
    required bool Function() isVerifiedAdmin,
    required VoidCallback onAdminSignedIn,
    ValueChanged<bool>? onSigningInChanged,
    String? initialErrorMessage,
  }) {
    final isAdmin = isVerifiedAdmin();

    switch (settings.name) {
      case dashboardRoute:
        if (!isAdmin) {
          return _buildLoginRoute(
            const RouteSettings(name: loginRoute),
            authRepository: authRepository,
            onAdminSignedIn: onAdminSignedIn,
            onSigningInChanged: onSigningInChanged,
            initialErrorMessage: initialErrorMessage,
          );
        }
        return _buildDashboardRoute(
          settings,
          authRepository: authRepository,
          adminAreaRepository: adminAreaRepository,
          spaceRepository: spaceRepository,
          reservationRepository: reservationRepository,
        );
      case areasRoute:
        if (!isAdmin) {
          return _buildLoginRoute(
            const RouteSettings(name: loginRoute),
            authRepository: authRepository,
            onAdminSignedIn: onAdminSignedIn,
            onSigningInChanged: onSigningInChanged,
            initialErrorMessage: initialErrorMessage,
          );
        }
        return _buildAreasRoute(
          settings,
          authRepository: authRepository,
          adminAreaRepository: adminAreaRepository,
        );
      case reservationsRoute:
        if (!isAdmin) {
          return _buildLoginRoute(
            const RouteSettings(name: loginRoute),
            authRepository: authRepository,
            onAdminSignedIn: onAdminSignedIn,
            onSigningInChanged: onSigningInChanged,
            initialErrorMessage: initialErrorMessage,
          );
        }
        return _buildReservationsRoute(
          settings,
          authRepository: authRepository,
          adminAreaRepository: adminAreaRepository,
          spaceRepository: spaceRepository,
          reservationRepository: reservationRepository,
        );
      case forgotPasswordRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) =>
              WebForgotPasswordScreen(authRepository: authRepository),
        );
      case actionRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => AuthActionScreen(authRepository: authRepository),
        );
      case loginRoute:
      default:
        if (isAdmin) {
          return _buildDashboardRoute(
            const RouteSettings(name: dashboardRoute),
            authRepository: authRepository,
            adminAreaRepository: adminAreaRepository,
            spaceRepository: spaceRepository,
            reservationRepository: reservationRepository,
          );
        }
        return _buildLoginRoute(
          const RouteSettings(name: loginRoute),
          authRepository: authRepository,
          onAdminSignedIn: onAdminSignedIn,
          onSigningInChanged: onSigningInChanged,
          initialErrorMessage: initialErrorMessage,
        );
    }
  }

  static Route<dynamic> _buildLoginRoute(
    RouteSettings settings, {
    required AuthRepository authRepository,
    required VoidCallback onAdminSignedIn,
    ValueChanged<bool>? onSigningInChanged,
    String? initialErrorMessage,
  }) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => AdminLoginScreen(
        authRepository: authRepository,
        onAdminSignedIn: onAdminSignedIn,
        onSigningInChanged: onSigningInChanged,
        initialErrorMessage: initialErrorMessage,
      ),
    );
  }

  static Route<dynamic> _buildDashboardRoute(
    RouteSettings settings, {
    required AuthRepository authRepository,
    required AdminAreaRepository adminAreaRepository,
    required SpaceRepository spaceRepository,
    required ReservationRepository reservationRepository,
  }) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (context) => AdminDashboardScreen(
        authRepository: authRepository,
        adminAreaRepository: adminAreaRepository,
        spaceRepository: spaceRepository,
        reservationRepository: reservationRepository,
        onOpenParkingAreas: () =>
            Navigator.of(context).pushReplacementNamed(areasRoute),
        onOpenReservations: () =>
            Navigator.of(context).pushReplacementNamed(reservationsRoute),
      ),
    );
  }

  static Route<dynamic> _buildAreasRoute(
    RouteSettings settings, {
    required AuthRepository authRepository,
    required AdminAreaRepository adminAreaRepository,
  }) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (context) => AdminAreasScreen(
        authRepository: authRepository,
        adminAreaRepository: adminAreaRepository,
        onOpenDashboard: () =>
            Navigator.of(context).pushReplacementNamed(dashboardRoute),
        onOpenReservations: () =>
            Navigator.of(context).pushReplacementNamed(reservationsRoute),
      ),
    );
  }

  static Route<dynamic> _buildReservationsRoute(
    RouteSettings settings, {
    required AuthRepository authRepository,
    required AdminAreaRepository adminAreaRepository,
    required SpaceRepository spaceRepository,
    required ReservationRepository reservationRepository,
  }) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (context) => AdminReservationsScreen(
        authRepository: authRepository,
        adminAreaRepository: adminAreaRepository,
        spaceRepository: spaceRepository,
        reservationRepository: reservationRepository,
        onOpenDashboard: () =>
            Navigator.of(context).pushReplacementNamed(dashboardRoute),
        onOpenParkingAreas: () =>
            Navigator.of(context).pushReplacementNamed(areasRoute),
      ),
    );
  }
}
