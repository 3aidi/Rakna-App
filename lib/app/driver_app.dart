import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../core/router/driver_router.dart';

/// Root widget for the Driver mobile application.
class DriverApp extends StatefulWidget {
  const DriverApp({super.key, this.initialIsAuthenticated});

  final bool? initialIsAuthenticated;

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
    _isAuthenticated = widget.initialIsAuthenticated ?? _readCurrentAuthState();

    final stream = _defaultAuthStateStream();
    _authSubscription = stream?.listen((signedIn) {
      if (signedIn == _isAuthenticated) return;
      final wasSignedIn = _isAuthenticated;
      _isAuthenticated = signedIn;

      if (wasSignedIn && !signedIn) {
        _navigateToRoute(DriverRouter.loginRoute);
      } else if (!wasSignedIn && signedIn) {
        _navigateToRoute(DriverRouter.homeRoute);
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

  bool _readCurrentAuthState() {
    if (Firebase.apps.isEmpty) return false;
    return FirebaseAuth.instance.currentUser != null;
  }

  Stream<bool>? _defaultAuthStateStream() {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.authStateChanges().map((user) => user != null);
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.driverAppTitle,
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      initialRoute: DriverRouter.resolveInitialRoute(
        isAuthenticated: _isAuthenticated,
      ),
      onGenerateRoute: DriverRouter.onGenerateRoute,
    );
  }
}
