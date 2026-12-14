import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toastification/toastification.dart';

import '../core/constants/app_strings.dart';
import '../core/router/admin_router.dart';
import '../core/router/auth_gate.dart';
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
  final AuthRepository _authRepository = AuthRepository();
  final AdminAreaRepository _adminAreaRepository = AdminAreaRepository();
  final SpaceRepository _spaceRepository = SpaceRepository();
  final ReservationRepository _reservationRepository = ReservationRepository();

  late final AuthGate _authGate;
  late final GoRouter _router;
  StreamSubscription<User?>? _authSubscription;
  bool _isLoginInProgress = false;
  String? _initialLoginError;
  int _authCheckSequence = 0;

  @override
  void initState() {
    super.initState();
    _initialLoginError = widget.initialErrorMessage;
    _authGate = AuthGate(widget.initialIsAdmin);
    _router = AdminRouter.create(
      authGate: _authGate,
      authRepository: _authRepository,
      adminAreaRepository: _adminAreaRepository,
      spaceRepository: _spaceRepository,
      reservationRepository: _reservationRepository,
      onAdminSignedIn: _markAdminSignedIn,
      onSigningInChanged: (inProgress) => _isLoginInProgress = inProgress,
      takeInitialErrorMessage: () {
        final error = _initialLoginError;
        _initialLoginError = null;
        return error;
      },
    );

    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      _handleAuthStateChanged,
    );
  }

  Future<void> _handleAuthStateChanged(User? user) async {
    final checkSequence = ++_authCheckSequence;

    if (user == null) {
      if (!_authGate.value) return;
      _initialLoginError = null;
      // Gate flip re-runs the redirect: admin routes -> /login.
      _authGate.value = false;
      return;
    }

    if (_authGate.value || _isLoginInProgress) return;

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
    if (_authGate.value) return;
    _initialLoginError = null;
    // Gate flip re-runs the redirect: /login -> /dashboard.
    _authGate.value = true;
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
        alignment: Alignment.topRight,
        maxTitleLines: 10,
        maxDescriptionLines: 10,
      ),
      child: MaterialApp.router(
        title: AppStrings.adminAppTitle,
        theme: AppTheme.light(),
        debugShowCheckedModeBanner: false,
        routerConfig: _router,
      ),
    );
  }
}
