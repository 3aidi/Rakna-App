import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toastification/toastification.dart';

import '../core/constants/app_strings.dart';
import '../core/router/admin_router.dart';
import '../core/theme/app_theme.dart';
import '../data/repositories/admin_area_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/reservation_repository.dart';
import '../data/repositories/space_repository.dart';

/// Root widget for the Admin web dashboard application.
class AdminApp extends StatefulWidget {
  const AdminApp({
    super.key,
    this.initialIsAdmin = false,
    this.initialErrorMessage,
  });

  final bool initialIsAdmin;
  final String? initialErrorMessage;

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final AuthRepository _authRepository = AuthRepository();
  final AdminAreaRepository _adminAreaRepository = AdminAreaRepository();
  final SpaceRepository _spaceRepository = SpaceRepository();
  final ReservationRepository _reservationRepository = ReservationRepository();

  StreamSubscription<User?>? _authSubscription;
  late bool _isVerifiedAdmin;
  bool _isLoginInProgress = false;
  String? _initialLoginError;
  int _authCheckSequence = 0;

  @override
  void initState() {
    super.initState();
    _isVerifiedAdmin = widget.initialIsAdmin;
    _initialLoginError = widget.initialErrorMessage;

    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      _handleAuthStateChanged,
    );
  }

  Future<void> _handleAuthStateChanged(User? user) async {
    final checkSequence = ++_authCheckSequence;

    if (user == null) {
      if (!_isVerifiedAdmin) return;
      _isVerifiedAdmin = false;
      _initialLoginError = null;
      _navigateToRoute(AdminRouter.loginRoute);
      return;
    }

    if (_isVerifiedAdmin || _isLoginInProgress) return;

    // isAdmin returns false only for a definitive non-admin (no
    // admins/{uid} document); timeouts/network errors throw. Retry the
    // transient case a few times and never sign out for it — a refresh on
    // a slow connection must not log the admin out. Protected routes stay
    // blocked until verification succeeds.
    const maxAttempts = 3;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final hasAdminAccess = await _authRepository.isAdmin(user.uid);
        if (!mounted || checkSequence != _authCheckSequence) return;

        if (hasAdminAccess) {
          _markAdminSignedIn();
        } else {
          await _signOutIfStillUser(user.uid);
        }
        return;
      } catch (_) {
        if (!mounted || checkSequence != _authCheckSequence) return;
        if (attempt == maxAttempts) {
          if (_isVerifiedAdmin || _isLoginInProgress) return;
          _initialLoginError =
              'Could not verify admin permissions right now. '
              'You are still signed in — check your connection and refresh.';
          _navigateToRoute(AdminRouter.loginRoute);
          return;
        }
        await Future<void>.delayed(Duration(seconds: attempt));
        if (!mounted || checkSequence != _authCheckSequence) return;
        if (FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      }
    }
  }

  Future<void> _signOutIfStillUser(String uid) async {
    if (FirebaseAuth.instance.currentUser?.uid != uid) return;
    try {
      await _authRepository.signOut();
    } catch (_) {
      // Ignore cleanup sign-out error; user remains blocked from admin routes.
    }
  }

  void _markAdminSignedIn() {
    if (_isVerifiedAdmin) return;
    _isVerifiedAdmin = true;
    _initialLoginError = null;
    _navigateToRoute(AdminRouter.dashboardRoute);
  }

  void _navigateToRoute(String routeName) {
    final navigator = _navigatorKey.currentState;
    if (navigator != null) {
      navigator.pushNamedAndRemoveUntil(routeName, (route) => false);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final expectedRoute = _isVerifiedAdmin
          ? AdminRouter.dashboardRoute
          : AdminRouter.loginRoute;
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
        alignment: Alignment.topRight,
        maxTitleLines: 10,
        maxDescriptionLines: 10,
      ),
      child: MaterialApp(
        title: AppStrings.adminAppTitle,
        theme: AppTheme.light(),
        debugShowCheckedModeBanner: false,
        navigatorKey: _navigatorKey,
        initialRoute: AdminRouter.resolveInitialRoute(
          isAdminAuthenticated: _isVerifiedAdmin,
        ),
        onGenerateRoute: (settings) {
          final error = _initialLoginError;
          _initialLoginError = null;
          return AdminRouter.onGenerateRoute(
            settings,
            authRepository: _authRepository,
            adminAreaRepository: _adminAreaRepository,
            spaceRepository: _spaceRepository,
            reservationRepository: _reservationRepository,
            isVerifiedAdmin: () => _isVerifiedAdmin,
            onAdminSignedIn: _markAdminSignedIn,
            onSigningInChanged: (inProgress) => _isLoginInProgress = inProgress,
            initialErrorMessage: error,
          );
        },
      ),
    );
  }
}
