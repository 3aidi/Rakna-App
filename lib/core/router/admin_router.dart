import 'package:material_ui/material_ui.dart';

import '../../data/repositories/admin_area_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/reservation_repository.dart';
import '../../data/repositories/space_repository.dart';
import '../../features/admin/dashboard/screens/admin_dashboard_screen.dart';
import '../../features/admin/parking/screens/admin_areas_screen.dart';
import '../../features/admin/reservations/screens/admin_reservations_screen.dart';
import '../../features/authentication/screens/admin_forgot_password_screen.dart';
import '../../features/authentication/screens/admin_login_screen.dart';
import '../../features/authentication/screens/auth_action_screen.dart';

/// Route configuration and access guard for the Admin web dashboard.
class AdminRouter {
  AdminRouter._();

  static const String loginRoute = '/login';
  static const String forgotPasswordRoute = '/forgot-password';
  static const String authActionRoute = '/auth/action';
  static const String dashboardRoute = '/dashboard';
  static const String areasRoute = '/areas';
  static const String reservationsRoute = '/reservations';

  /// Returns the startup route based on verified admin authentication
  /// state, preserving a forgot-password or email-action deep link
  /// (including its query string) when the app was opened from one.
  static String resolveInitialRoute({required bool isAdminAuthenticated}) {
    final fragment = Uri.base.fragment;
    final fragmentPath = Uri.tryParse(fragment)?.path ?? '';
    if (fragmentPath == forgotPasswordRoute ||
        fragmentPath == authActionRoute) {
      return fragment;
    }
    return isAdminAuthenticated ? dashboardRoute : loginRoute;
  }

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

    // Route names may carry a query string (email action links), so
    // match on the path portion only.
    final routeUri = Uri.tryParse(settings.name ?? '');
    final routePath = routeUri?.path ?? settings.name;

    switch (routePath) {
      case forgotPasswordRoute:
        return _buildForgotPasswordRoute(
          settings,
          authRepository: authRepository,
        );
      case authActionRoute:
        return _buildAuthActionRoute(
          settings,
          routeUri: routeUri,
          authRepository: authRepository,
        );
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
      builder: (context) => AdminLoginScreen(
        authRepository: authRepository,
        onAdminSignedIn: onAdminSignedIn,
        onSigningInChanged: onSigningInChanged,
        onForgotPasswordTap: () =>
            Navigator.of(context).pushNamed(forgotPasswordRoute),
        initialErrorMessage: initialErrorMessage,
      ),
    );
  }

  static Route<dynamic> _buildForgotPasswordRoute(
    RouteSettings settings, {
    required AuthRepository authRepository,
  }) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (context) => AdminForgotPasswordScreen(
        authRepository: authRepository,
        onBackToSignIn: () =>
            Navigator.of(context).pushReplacementNamed(loginRoute),
      ),
    );
  }

  static Route<dynamic> _buildAuthActionRoute(
    RouteSettings settings, {
    required Uri? routeUri,
    required AuthRepository authRepository,
  }) {
    // Parameters normally arrive in the route name query string
    // (/#/auth/action?mode=...&oobCode=...). Fall back to parsing the
    // browser URL fragment, then the top-level query, so a hand-built
    // link still works however it was opened.
    var params = routeUri?.queryParameters ?? const <String, String>{};
    if (params.isEmpty) {
      params =
          Uri.tryParse(Uri.base.fragment)?.queryParameters ??
          const <String, String>{};
    }
    if (params.isEmpty) {
      params = Uri.base.queryParameters;
    }
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (context) => AuthActionScreen(
        authRepository: authRepository,
        mode: params['mode'],
        oobCode: params['oobCode'],
        onBackToSignIn: () =>
            Navigator.of(context).pushReplacementNamed(loginRoute),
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
