// Root widget of the admin web app: owns the theme, toast layer,
// navigator, the shared repositories, and the auth listener that is
// the second link in the admin guard chain (after the main_admin.dart
// startup verification, before the AdminRouter route guards).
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
/// [initialIsAdmin] and [initialErrorMessage] carry the startup
/// verdict from main_admin.dart, so a refresh restores the dashboard
/// directly or explains on the login page why it could not.
class AdminApp extends StatefulWidget {
  const AdminApp({
    super.key,
    this.initialIsAdmin = false,
    this.initialErrorMessage,
  });

  /// Whether startup already verified this session as an admin.
  final bool initialIsAdmin;
  /// One-time startup error to show on the first login screen.
  final String? initialErrorMessage;

  @override
  State<AdminApp> createState() => _AdminAppState();
}

/// Tracks whether the current user is a verified admin and gates
/// every navigation decision on it. A signed-in Firebase user is not
/// enough: admin means an admins/{uid} document exists in Firestore.
class _AdminAppState extends State<AdminApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final AuthRepository _authRepository = AuthRepository();
  final AdminAreaRepository _adminAreaRepository = AdminAreaRepository();
  final SpaceRepository _spaceRepository = SpaceRepository();
  final ReservationRepository _reservationRepository = ReservationRepository();

  StreamSubscription<User?>? _authSubscription;
  late bool _isVerifiedAdmin;
  // True while AdminLoginScreen runs its own sign-in + admin check,
  // so this listener does not race it with a duplicate check.
  bool _isLoginInProgress = false;
  String? _initialLoginError;
  // Generation counter: each auth event bumps it, so a slow check
  // that finishes late can tell it is stale and do nothing.
  int _authCheckSequence = 0;

  /// Seeds the verified flag and startup error, then subscribes to
  /// auth changes for the app's lifetime.
  @override
  void initState() {
    super.initState();
    _isVerifiedAdmin = widget.initialIsAdmin;
    _initialLoginError = widget.initialErrorMessage;

    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      _handleAuthStateChanged,
    );
  }

  /// Reacts to every Firebase Auth session change.
  ///
  /// Signed out: drops admin state and returns to login. Signed in
  /// but not yet verified: checks admin access with retries (below).
  /// Already verified, or the login screen is mid-check: no-op.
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

  /// Signs out a definitive non-admin, but only if that same user is
  /// still current; the session may have changed during the check.
  /// Failures are swallowed because route guards still block access.
  Future<void> _signOutIfStillUser(String uid) async {
    if (FirebaseAuth.instance.currentUser?.uid != uid) return;
    try {
      await _authRepository.signOut();
    } catch (_) {
      // Ignore cleanup sign-out error; user remains blocked from admin routes.
    }
  }

  /// Marks the user verified, clears any startup error, and opens
  /// the dashboard. The login screen calls this on success too, so
  /// both entry paths (refresh restore, fresh login) converge here.
  void _markAdminSignedIn() {
    if (_isVerifiedAdmin) return;
    _isVerifiedAdmin = true;
    _initialLoginError = null;
    _navigateToRoute(AdminRouter.dashboardRoute);
  }

  /// Replaces the whole navigation stack with [routeName]. If the
  /// navigator is not mounted yet, defers to after the first frame
  /// and re-checks the target still matches the verified state.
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

  /// Cancels the auth subscription so it cannot navigate after the
  /// root widget is gone.
  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  /// Wraps MaterialApp in the toast layer (top-right on web) and
  /// hands AdminRouter the repositories plus live callbacks into this
  /// state (verified flag, sign-in success, login-in-progress) on
  /// every route request, so guards always read current values.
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
          // The startup error shows once, on the first login route,
          // then clears so later navigations do not repeat it.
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
