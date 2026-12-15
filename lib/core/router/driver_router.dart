import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/auth_repository.dart';
import '../../features/authentication/screens/forgot_password_screen.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/authentication/screens/register_screen.dart';
import '../../features/authentication/screens/verify_email_screen.dart';
import '../../features/driver/home/screens/home_screen.dart';
import '../../features/driver/onboarding/screens/onboarding_screen.dart';

/// Route configuration for the Driver mobile application.
class DriverRouter {
  DriverRouter._();

  static const String initialRoute = '/';
  static const String registerRoute = '/register';
  static const String loginRoute = '/login';
  static const String forgotPasswordRoute = '/forgot-password';
  static const String verifyEmailRoute = '/verify-email';
  static const String homeRoute = '/home';

  /// Returns the startup route based on whether an authenticated Firebase user
  /// session already exists.
  static String resolveInitialRoute({required bool isAuthenticated}) =>
      isAuthenticated ? homeRoute : initialRoute;

  static final AuthRepository _authRepository = AuthRepository();

  static bool _isAuthenticated() =>
      FirebaseAuth.instance.currentUser != null;

  static Route<dynamic> _buildLoginRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (context) => LoginScreen(
        authRepository: _authRepository,
        onForgotPasswordTap: () =>
            Navigator.of(context).pushNamed(forgotPasswordRoute),
        onSignUpTap: () => Navigator.of(context).pushNamed(registerRoute),
        onSuccess: () =>
            Navigator.of(context)
                .pushNamedAndRemoveUntil(homeRoute, (route) => false),
      ),
    );
  }

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case homeRoute:
        if (!_isAuthenticated()) {
          return _buildLoginRoute(const RouteSettings(name: loginRoute));
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const HomeScreen(),
        );
      case registerRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => RegisterScreen(
            authRepository: _authRepository,
            onSignInTap: () => Navigator.of(context).pushNamed(loginRoute),
            onRegistered: (email) => Navigator.of(context)
                .pushNamedAndRemoveUntil(
                  verifyEmailRoute,
                  (route) => false,
                  arguments: email,
                ),
          ),
        );
      case verifyEmailRoute:
        if (!_isAuthenticated()) {
          return _buildLoginRoute(const RouteSettings(name: loginRoute));
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => VerifyEmailScreen(
            authRepository: _authRepository,
            email: (settings.arguments as String?) ?? '',
            onContinue: () =>
                Navigator.of(context)
                    .pushNamedAndRemoveUntil(homeRoute, (route) => false),
          ),
        );
      case loginRoute:
        return _buildLoginRoute(settings);
      case forgotPasswordRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => ForgotPasswordScreen(
            authRepository: _authRepository,
            onBackToSignIn: () =>
                Navigator.of(context).pushReplacementNamed(loginRoute),
          ),
        );
      case initialRoute:
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => OnboardingScreen(
            onGetStarted: () => Navigator.of(context).pushNamed(registerRoute),
            onSignIn: () => Navigator.of(context).pushNamed(loginRoute),
          ),
        );
    }
  }
}
