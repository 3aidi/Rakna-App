// Named-route table and guard for the driver app: maps route names
// to screens, injects the shared AuthRepository, and wires each
// screen's callbacks to the next route. Home and verify-email
// require a signed-in user; the auth screens themselves are open.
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

  // Route names used with Navigator.pushNamed across the driver app.
  static const String initialRoute = '/';
  static const String registerRoute = '/register';
  static const String loginRoute = '/login';
  static const String forgotPasswordRoute = '/forgot-password';
  static const String verifyEmailRoute = '/verify-email';
  static const String homeRoute = '/home';

  /// Returns the startup route based on whether an authenticated Firebase user
  /// session already exists.
  /// Signed-in drivers skip onboarding and land on Home; everyone
  /// else starts at onboarding ('/').
  static String resolveInitialRoute({required bool isAuthenticated}) =>
      isAuthenticated ? homeRoute : initialRoute;

  // One shared instance for all auth screens; screens receive it by
  // constructor and never construct their own repository.
  static final AuthRepository _authRepository = AuthRepository();

  /// Synchronous session check for the route guards; reads the
  /// persisted Firebase user, no network call involved.
  static bool _isAuthenticated() =>
      FirebaseAuth.instance.currentUser != null;

  /// Builds Login with its exits wired: forgot-password and sign-up
  /// push on top, success clears the stack to Home. Also serves as
  /// the fallback when a guarded route is opened while signed out.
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

  /// Generates the route for [settings.name]; unknown names fall
  /// back to onboarding. Guarded routes silently substitute Login
  /// when signed out instead of erroring or showing a blank page.
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      // Guarded: Home (map, booking) needs an account.
      case homeRoute:
        if (!_isAuthenticated()) {
          return _buildLoginRoute(const RouteSettings(name: loginRoute));
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const HomeScreen(),
        );
      // On success the stack is replaced by verify-email (carrying
      // the registered email), so back cannot return to the form.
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
      // Guarded: only a just-registered, signed-in driver waits here.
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
      // This screen only requests the reset email; the new password
      // is set on Firebase's hosted page opened from that email.
      case forgotPasswordRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => ForgotPasswordScreen(
            authRepository: _authRepository,
            onBackToSignIn: () =>
                Navigator.of(context).pushReplacementNamed(loginRoute),
          ),
        );
      // Onboarding: the signed-out landing and unknown-route fallback.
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
