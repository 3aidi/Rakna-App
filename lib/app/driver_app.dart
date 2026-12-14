import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toastification/toastification.dart';

import '../core/constants/app_strings.dart';
import '../core/router/auth_gate.dart';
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
  late final AuthGate _authGate;
  late final GoRouter _router;
  StreamSubscription<bool>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authGate = AuthGate(widget.initialIsAuthenticated);
    _router = DriverRouter.create(authGate: _authGate);

    // Flipping the gate re-runs the router redirect: sign-in lands on
    // /home, sign-out lands on /login (previous listener behaviour).
    _authSubscription = FirebaseAuth.instance
        .authStateChanges()
        .map((user) => user != null)
        .listen((signedIn) => _authGate.value = signedIn);
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _router.dispose();
    _authGate.dispose();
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
      child: MaterialApp.router(
        title: AppStrings.driverAppTitle,
        theme: AppTheme.light(),
        debugShowCheckedModeBanner: false,
        routerConfig: _router,
      ),
    );
  }
}
