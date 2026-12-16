// Named-route table and access guard for the admin web app: the
// third link in the guard chain. Dashboard, areas, and reservations
// only build for a verified admin; anything else gets the login
// screen. Forgot-password stays open so a locked-out admin can
// recover access while signed out.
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

/// Route configuration and access guard for the Admin web dashboard.
class AdminRouter {
  AdminRouter._();

  // Route names; on web these appear in the URL fragment (/#/areas).
  static const String loginRoute = '/login';
  static const String forgotPasswordRoute = '/forgot-password';
  static const String dashboardRoute = '/dashboard';
  static const String areasRoute = '/areas';
  static const String reservationsRoute = '/reservations';

  /// Returns the startup route based on verified admin authentication
  /// state, preserving a forgot-password deep link when the app was
  /// opened from one.
  /// A /forgot-password deep link in the URL fragment wins over the
  /// dashboard/login choice, so a refresh or shared link keeps the
  /// admin on the reset page instead of bouncing them to login.
  static String resolveInitialRoute({required bool isAdminAuthenticated}) {
    final fragment = Uri.base.fragment;
    final fragmentPath = Uri.tryParse(fragment)?.path ?? '';
    if (fragmentPath == forgotPasswordRoute) {
      return fragment;
    }
    return isAdminAuthenticated ? dashboardRoute : loginRoute;
  }

  /// Generates the route for [settings.name], enforcing the guard.
  ///
  /// [isVerifiedAdmin] is a callback, not a plain bool, so every
  /// navigation reads AdminApp's current verdict. Repositories and
  /// login callbacks are injected into screens from here; screens
  /// never construct their own. Unknown routes behave like login.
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

    // Route names may carry a query string, so match on the path
    // portion only.
    final routeUri = Uri.tryParse(settings.name ?? '');
    final routePath = routeUri?.path ?? settings.name;

    switch (routePath) {
      // Open route: password recovery must work while signed out.
      case forgotPasswordRoute:
        return _buildForgotPasswordRoute(
          settings,
          authRepository: authRepository,
        );
      // Guarded routes (dashboard/areas/reservations): unverified
      // users get login, with any startup error, never the screen.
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
      // A verified admin asking for login (or an unknown URL) goes
      // straight to the dashboard instead of seeing the login form.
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

  /// Builds the login screen with AdminApp's callbacks, so a
  /// successful verified sign-in flips app state and navigates.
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

  /// Builds the forgot-password page; back replaces it with login.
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

  /// Builds the dashboard (overview/stats) with all repositories.
  /// Sidebar moves to areas/reservations replace the route instead
  /// of stacking, so sections never pile up in the back history.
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

  /// Builds parking-area management; needs only the area repository
  /// plus sidebar navigation callbacks.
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

  /// Builds reservations management; needs area, space, and
  /// reservation data plus sidebar navigation callbacks.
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
