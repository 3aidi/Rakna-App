// Root widget of the driver app: owns the theme, toast layer,
// navigator, and the Firebase Auth listener that reacts to session
// changes. Screens navigate themselves on sign-in; this listener
// only reconciles the cold-start route and handles sign-out.
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toastification/toastification.dart';

import '../core/constants/app_strings.dart';
import '../core/router/driver_router.dart';
import '../core/theme/app_theme.dart';

/// Root widget for the Driver mobile application.
/// [initialIsAuthenticated] is the synchronous currentUser guess from
/// main.dart; it picks the first route before the auth stream speaks.
class DriverApp extends StatefulWidget {
  const DriverApp({super.key, required this.initialIsAuthenticated});

  /// Startup session guess, used only to choose the initial route.
  final bool initialIsAuthenticated;

  @override
  State<DriverApp> createState() => _DriverAppState();
}

/// Holds the live signed-in flag and the auth-stream subscription.
/// Navigation from here clears the whole stack, so the back button
/// never returns to a screen from the previous session state.
class _DriverAppState extends State<DriverApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<bool>? _authSubscription;
  late bool _isAuthenticated;

  /// Whether the auth stream has delivered its first event. The initial
  /// route is chosen synchronously from `currentUser` so startup doesn't
  /// wait on the stream; if that first event disagrees (session restored
  /// asynchronously), it reconciles the route once.
  bool _receivedFirstAuthEvent = false;

  /// Seeds the signed-in flag, then subscribes to auth changes for the
  /// app's lifetime. Only an actual change in signed-in-ness acts;
  /// repeat events for the same state are ignored.
  @override
  void initState() {
    super.initState();
    _isAuthenticated = widget.initialIsAuthenticated;

    _authSubscription = FirebaseAuth.instance
        .authStateChanges()
        .map((user) => user != null)
        .listen((signedIn) {
          final isFirstEvent = !_receivedFirstAuthEvent;
          _receivedFirstAuthEvent = true;
          if (signedIn == _isAuthenticated) return;
          final wasSignedIn = _isAuthenticated;
          _isAuthenticated = signedIn;

          if (isFirstEvent) {
            // Cold-start reconciliation only: the synchronous initial
            // route guessed wrong, so land where the session says.
            _navigateToRoute(
              signedIn ? DriverRouter.homeRoute : DriverRouter.loginRoute,
            );
            return;
          }

          // After that, only sign-out navigates from here. Sign-in and
          // registration navigate explicitly from their screens
          // (registration goes to the email verification step first), so
          // auto-navigating home on sign-in would race and skip it.
          if (wasSignedIn && !signedIn) {
            _navigateToRoute(DriverRouter.loginRoute);
          }
        });
  }

  /// Replaces the whole navigation stack with [routeName]. If the
  /// navigator is not mounted yet, defers to after the first frame and
  /// re-checks the target still matches the latest auth state, so a
  /// stale redirect cannot override a newer one.
  void _navigateToRoute(String routeName) {
    final navigator = _navigatorKey.currentState;
    if (navigator != null) {
      navigator.pushNamedAndRemoveUntil(routeName, (route) => false);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final expectedRoute = _isAuthenticated
          ? DriverRouter.homeRoute
          : DriverRouter.loginRoute;
      if (expectedRoute != routeName) return;
      _navigatorKey.currentState?.pushNamedAndRemoveUntil(
        routeName,
        (route) => false,
      );
    });
  }

  /// Cancels the auth subscription so it cannot navigate after the
  /// root widget is gone.
  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  /// Wraps MaterialApp in the toast layer (top-center on mobile) and
  /// wires theme, navigator key, initial route, and DriverRouter.
  @override
  Widget build(BuildContext context) {
    return ToastificationWrapper(
      config: const ToastificationConfig(
        alignment: Alignment.topCenter,
        maxTitleLines: 10,
        maxDescriptionLines: 10,
      ),
      child: MaterialApp(
        title: AppStrings.driverAppTitle,
        theme: AppTheme.light(),
        debugShowCheckedModeBanner: false,
        navigatorKey: _navigatorKey,
        initialRoute: DriverRouter.resolveInitialRoute(
          isAuthenticated: _isAuthenticated,
        ),
        // Generate ONLY the initial route. The default splits
        // '/home' into '/' + '/home', which left onboarding under
        // Home on a signed-in cold start, so the back button popped
        // Home and landed on onboarding like a logout.
        onGenerateInitialRoutes: (initialRoute) => [
          DriverRouter.onGenerateRoute(RouteSettings(name: initialRoute)),
        ],
        onGenerateRoute: DriverRouter.onGenerateRoute,
      ),
    );
  }
}
