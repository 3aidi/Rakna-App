// Shared frame wrapping every admin screen: navigation rail on the left,
// the screen's own body filling the rest, and the log-out behavior.
// Screens supply only their body and which rail section is active.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../data/repositories/auth_repository.dart';
import '../admin_reservation_helpers.dart';
import 'admin_icon_rail.dart';

/// Centralizing the shell here means rail, avatar initials, and logout
/// behave identically on Overview, Areas, and Reservations.
///
/// Shared Admin Web Dashboard scaffold with left [AdminIconRail] and logout.
class AdminShellScaffold extends StatefulWidget {
  const AdminShellScaffold({
    super.key,
    required this.activeSection,
    required this.authRepository,
    required this.onSectionSelected,
    required this.body,
  });

  final AdminNavSection activeSection;
  final AuthRepository authRepository;
  final ValueChanged<AdminNavSection> onSectionSelected;
  final Widget body;

  @override
  State<AdminShellScaffold> createState() => _AdminShellScaffoldState();
}

/// Exists only to hold the in-progress logout flag; everything else is
/// passed through from the hosting screen.
class _AdminShellScaffoldState extends State<AdminShellScaffold> {
  bool _isLoggingOut = false;

  /// Signs the admin out, ignoring repeat taps while one is in flight.
  ///
  /// No navigation happens here on success: the admin app listens to
  /// Firebase auth state and swaps back to the login screen itself.
  /// Failures reset the spinner and explain themselves via toast.
  Future<void> _handleLogOut() async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);
    try {
      await widget.authRepository.signOut();
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      showToast(context, e.message, ToastType.error);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      showToast(
        context,
        'Unable to log out right now. Please try again.',
        ToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    // Avatar initials from the signed-in admin's name/email, falling
    // back to "AD" when the account has neither set.
    final adminInitials = AdminReservationHelpers.initialsFromName(
      user?.displayName ?? '',
      user?.email ?? '',
      fallback: 'AD',
    );

    return Scaffold(
      backgroundColor: AppColors.dashboardBackground,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminIconRail(
            activeSection: widget.activeSection,
            adminInitials: adminInitials,
            isLoggingOut: _isLoggingOut,
            onSectionSelected: widget.onSectionSelected,
            onLogOut: _handleLogOut,
          ),
          Expanded(child: widget.body),
        ],
      ),
    );
  }
}
