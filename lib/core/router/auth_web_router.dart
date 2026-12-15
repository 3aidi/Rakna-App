import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/auth_repository.dart';
import '../../features/authentication/screens/auth_action_screen.dart';
import '../../features/authentication/screens/sign_up_screen.dart';
import '../../features/authentication/screens/web_forgot_password_screen.dart';

/// Public web addresses of the Rakna auth pages. They are served by the same
/// Flutter web build as the admin dashboard, from the Firebase Hosting custom
/// domain rakna.work.gd, so every page lives behind the `#` fragment and needs
/// no extra Hosting rewrite.
class AuthWebLinks {
  AuthWebLinks._();

  static const String baseUrl = 'https://rakna.work.gd';

  /// Where Firebase sends the user after a reset or verification is finished.
  static const String home = '$baseUrl/';
  static const String signIn = '$baseUrl/#/login';
  static const String signUp = '$baseUrl/#/signup';
  static const String forgotPassword = '$baseUrl/#/forgot-password';

  /// The page that consumes Firebase email action links.
  static const String action = '$baseUrl/#/auth/action';
}

/// The `mode` and `oobCode` query parameters Firebase appends to every email
/// action link.
class AuthActionParams {
  const AuthActionParams({this.mode, this.oobCode, this.continueUrl});

  final String? mode;
  final String? oobCode;
  final String? continueUrl;

  static const AuthActionParams empty = AuthActionParams();

  bool get hasCode => (oobCode ?? '').trim().isNotEmpty;

  /// Reads the parameters from the current browser URL. Handles both
  /// `/#/auth/action?mode=...` (hash URL strategy) and `/auth/action?mode=...`
  /// (path URL strategy).
  factory AuthActionParams.fromCurrentUrl() {
    if (!kIsWeb) return empty;
    final uri = Uri.base;
    final fragment = uri.fragment;
    final query = fragment.contains('?')
        ? Uri.splitQueryString(fragment.substring(fragment.indexOf('?') + 1))
        : uri.queryParameters;
    return AuthActionParams(
      mode: query['mode'],
      oobCode: query['oobCode'],
      continueUrl: query['continueUrl'],
    );
  }
}

/// Routes for the public auth pages hosted at rakna.work.gd.
///
/// They are wired into the admin app so one deploy serves both the dashboard
/// and these pages. [maybeBuild] returns null for every other route so
/// [AdminRouter] keeps handling the dashboard routes.
class AuthWebRouter {
  AuthWebRouter._();

  /// Same path as `AdminRouter.loginRoute`; kept here so the public auth
  /// screens do not have to import the admin router.
  static const String signInRoute = '/login';
  static const String signUpRoute = '/signup';
  static const String forgotPasswordRoute = '/forgot-password';
  static const String actionRoute = '/auth/action';

  static bool isPublicRoute(String? routeName) =>
      routeName == signUpRoute ||
      routeName == forgotPasswordRoute ||
      routeName == actionRoute;

  /// Route name the browser URL points at when it is one of the public auth
  /// pages, or null so the caller falls back to the admin entry route.
  static String? initialRouteFromUrl() {
    if (!kIsWeb) return null;
    final uri = Uri.base;
    final rawPath = uri.fragment.isNotEmpty ? uri.fragment : uri.path;
    final path = rawPath.split('?').first;
    if (path.isEmpty || path == '/') return null;
    final normalized = path.startsWith('/') ? path : '/$path';
    return isPublicRoute(normalized) ? normalized : null;
  }

  static Route<dynamic>? maybeBuild(
    RouteSettings settings, {
    required AuthRepository authRepository,
  }) {
    switch (settings.name) {
      case signUpRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => SignUpScreen(authRepository: authRepository),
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
      default:
        return null;
    }
  }
}
