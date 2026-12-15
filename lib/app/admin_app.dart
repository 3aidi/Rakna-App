import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toastification/toastification.dart';

import '../core/constants/app_strings.dart';
import '../core/router/admin_router.dart';
import '../core/router/auth_web_router.dart';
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
  late String _currentRoute;
  bool _isLoginInProgress = false;
  String? _initialLoginError;
  int _authCheckSequence = 0;

  @override
  void initState() {
    super.initState();
    _isVerifiedAdmin = widget.initialIsAdmin;
    _initialLoginError = widget.initialErrorMessage;

    _currentRoute = AuthWebRouter.initialRouteFromUrl() ??
        AdminRouter.resolveInitialRoute(isAdminAuthenticated: _isVerifiedAdmin);

    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      _handleAuthStateChanged,
    );
  }

  Future<void> _handleAuthStateChanged(User? user) async {
    // Public auth pages manage their own session; never bounce them to the
    // admin dashboard or sign them out mid-form.
    if (AuthWebRouter.isPublicRoute(_currentRoute)) return;

    final checkSequence = ++_authCheckSequence;

    if (user == null) {
      if (!_isVerifiedAdmin) return;
      _isVerifiedAdmin = false;
      _initialLoginError = null;
      _navigateToRoute(AdminRouter.loginRoute);
      return;
    }

    if (_isVerifiedAdmin || _isLoginInProgress) return;

    try {
      final hasAdminAccess = await _authRepository.isAdmin(user.uid);
      if (!mounted || checkSequence != _authCheckSequence) return;

      if (hasAdminAccess) {
        _markAdminSignedIn();
      } else {
        await _signOutIfStillUser(user.uid);
      }
    } catch (_) {
      if (!mounted || checkSequence != _authCheckSequence) return;
      await _signOutIfStillUser(user.uid);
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
    _currentRoute = routeName;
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
        initialRoute: _currentRoute,
        onGenerateRoute: (settings) {
          _currentRoute = settings.name ?? _currentRoute;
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
