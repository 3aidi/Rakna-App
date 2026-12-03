import 'package:material_ui/material_ui.dart';

import '../../data/datasources/firebase/firebase_auth_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../features/authentication/screens/forgot_password_screen.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/authentication/screens/register_screen.dart';
import '../../features/driver/onboarding/screens/onboarding_screen.dart';

/// Route configuration for the Driver mobile application.
class DriverRouter {
  DriverRouter._();

  static const String initialRoute = '/';
  static const String registerRoute = '/register';
  static const String loginRoute = '/login';
  static const String forgotPasswordRoute = '/forgot-password';

  static final AuthRepository _authRepository = FirebaseAuthRepository();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case registerRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => RegisterScreen(
            authRepository: _authRepository,
            onSignInTap: () => Navigator.of(context).pushNamed(loginRoute),
            // TODO: Wire onSuccess to Home route once implemented.
          ),
        );
      case loginRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => LoginScreen(
            authRepository: _authRepository,
            onForgotPasswordTap: () =>
                Navigator.of(context).pushNamed(forgotPasswordRoute),
            onSignUpTap: () => Navigator.of(context).pushNamed(registerRoute),
            // TODO: Wire onSuccess to Home route once implemented.
          ),
        );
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
