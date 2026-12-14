import 'package:go_router/go_router.dart';

import '../../data/repositories/auth_repository.dart';
import '../../features/authentication/screens/forgot_password_screen.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/authentication/screens/register_screen.dart';
import '../../features/driver/home/screens/home_screen.dart';
import '../../features/driver/onboarding/screens/onboarding_screen.dart';
import 'auth_gate.dart';

/// Route configuration for the Driver mobile application (go_router, B7).
///
/// Central guard: unauthenticated users cannot reach `/home` (sent to
/// `/login`, as before); authenticated users are sent to `/home` from the
/// auth/onboarding routes (matching the previous auth-listener behaviour).
class DriverRouter {
  DriverRouter._();

  static const String initialRoute = '/';
  static const String registerRoute = '/register';
  static const String loginRoute = '/login';
  static const String forgotPasswordRoute = '/forgot-password';
  static const String homeRoute = '/home';

  /// Returns the startup route based on whether an authenticated Firebase
  /// user session already exists.
  static String resolveInitialRoute({required bool isAuthenticated}) =>
      isAuthenticated ? homeRoute : initialRoute;

  static GoRouter create({required AuthGate authGate}) {
    final authRepository = AuthRepository();
    return GoRouter(
      initialLocation: resolveInitialRoute(isAuthenticated: authGate.value),
      refreshListenable: authGate,
      redirect: (context, state) {
        final location = state.matchedLocation;
        if (!authGate.value) {
          return location == homeRoute ? loginRoute : null;
        }
        return location == homeRoute ? null : homeRoute;
      },
      routes: [
        GoRoute(
          path: initialRoute,
          builder: (context, state) => OnboardingScreen(
            onGetStarted: () => context.push(registerRoute),
            onSignIn: () => context.push(loginRoute),
          ),
        ),
        GoRoute(
          path: registerRoute,
          builder: (context, state) => RegisterScreen(
            authRepository: authRepository,
            onSignInTap: () => context.push(loginRoute),
            onSuccess: () => context.go(homeRoute),
          ),
        ),
        GoRoute(
          path: loginRoute,
          builder: (context, state) => LoginScreen(
            authRepository: authRepository,
            onForgotPasswordTap: () => context.push(forgotPasswordRoute),
            onSignUpTap: () => context.push(registerRoute),
            onSuccess: () => context.go(homeRoute),
          ),
        ),
        GoRoute(
          path: forgotPasswordRoute,
          builder: (context, state) => ForgotPasswordScreen(
            authRepository: authRepository,
            onBackToSignIn: () => context.pushReplacement(loginRoute),
          ),
        ),
        GoRoute(
          path: homeRoute,
          builder: (context, state) => const HomeScreen(),
        ),
      ],
    );
  }
}
