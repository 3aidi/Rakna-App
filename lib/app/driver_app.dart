import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../core/router/driver_router.dart';

/// Root widget for the Driver mobile application.
class DriverApp extends StatefulWidget {
  const DriverApp({
    super.key,
    this.initialIsAuthenticated,
    this.authStateChanges,
    this.onGenerateRoute,
  });

  final bool? initialIsAuthenticated;
  final Stream<bool>? authStateChanges;
  final RouteFactory? onGenerateRoute;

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

    final stream = widget.authStateChanges ?? _defaultAuthStateStream();
    _authSubscription = stream?.listen((signedIn) {
      final wasSignedIn = _isAuthenticated;
      _isAuthenticated = signedIn;

      // Only redirect when an authenticated session signs out explicitly.
      // Login and registration navigate via onSuccess after profile persistence.
      if (wasSignedIn && !signedIn) {
        _navigatorKey.currentState?.pushNamedAndRemoveUntil(
          DriverRouter.loginRoute,
          (route) => false,
        );
      }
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
      onGenerateRoute: widget.onGenerateRoute ?? DriverRouter.onGenerateRoute,
    );
  }
}
