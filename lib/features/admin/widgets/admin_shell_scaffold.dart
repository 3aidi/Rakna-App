import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../data/repositories/auth_repository.dart';
import '../admin_reservation_helpers.dart';
import 'admin_icon_rail.dart';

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

class _AdminShellScaffoldState extends State<AdminShellScaffold> {
  bool _isLoggingOut = false;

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
