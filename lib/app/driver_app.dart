import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toastification/toastification.dart';

import '../core/constants/app_strings.dart';
import '../core/router/driver_router.dart';
import '../core/theme/app_theme.dart';

/// Root widget for the Driver mobile application.
class DriverApp extends StatefulWidget {
  const DriverApp({super.key, required this.initialIsAuthenticated});

  final bool initialIsAuthenticated;

  @override
  State<DriverApp> createState() => _DriverAppState();
}

class _DriverAppState extends State<DriverApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<bool>? _authSubscription;
  late bool _isAuthenticated;

  @override
  void initState() {
    super.initState();
    _isAuthenticated = widget.initialIsAuthenticated;

    _authSubscription = FirebaseAuth.instance
        .authStateChanges()
        .map((user) => user != null)
        .listen((signedIn) {
          if (signedIn == _isAuthenticated) return;
          final wasSignedIn = _isAuthenticated;
          _isAuthenticated = signedIn;

          // Only sign-out navigates from here. Sign-in and registration
          // navigate explicitly from their screens (registration goes
          // to the email verification step first), so auto-navigating
          // home on sign-in would race and skip that step.
          if (wasSignedIn && !signedIn) {
            _navigateToRoute(DriverRouter.loginRoute);
          }
        });
  }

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

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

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
        onGenerateRoute: DriverRouter.onGenerateRoute,
      ),
    );
  }
}
