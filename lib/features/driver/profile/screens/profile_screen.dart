import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/rakna_logo.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../shell/widgets/greeting_header.dart';
import '../../shell/widgets/home_bottom_navigation.dart';
import '../widgets/edit_profile_dialog.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_menu_item.dart';
import '../widgets/profile_menu_section.dart';

/// Driver Profile view displayed when the Profile bottom-navigation tab is
/// active.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.authRepository,
    required this.onMyBookingsPressed,
    this.initialDisplayName,
    this.onDisplayNameChanged,
  });

  final AuthRepository authRepository;
  final VoidCallback onMyBookingsPressed;
  final String? initialDisplayName;
  final ValueChanged<String>? onDisplayNameChanged;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _displayName;
  String _email = '';
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  void _loadCurrentUser() {
    final user = FirebaseAuth.instance.currentUser;
    _email = user?.email?.trim() ?? '';

    final initial = _firstUsableName(
      widget.initialDisplayName,
      user?.displayName,
    );
    _displayName = initial;

    if (user != null) {
      unawaited(_refreshFirestoreDisplayName(user.uid));
    }
  }

  Future<void> _refreshFirestoreDisplayName(String uid) async {
    final savedName = await widget.authRepository.getUserDisplayName(uid);
    if (!mounted) return;
    final trimmed = savedName?.trim() ?? '';
    if (trimmed.isNotEmpty && trimmed != _displayName) {
      setState(() => _displayName = trimmed);
      widget.onDisplayNameChanged?.call(trimmed);
    }
  }

  String? _firstUsableName(String? primary, String? fallback) {
    final first = primary?.trim() ?? '';
    if (first.isNotEmpty && !first.contains('@')) return first;
    final second = fallback?.trim() ?? '';
    if (second.isNotEmpty && !second.contains('@')) return second;
    return null;
  }

  String get _resolvedDisplayName =>
      (_displayName != null && _displayName!.trim().isNotEmpty)
      ? _displayName!.trim()
      : GreetingHeader.fallbackName;

  Future<void> _handleEditProfile() async {
    final updatedName = await EditProfileDialog.show(
      context,
      initialName: _displayName ?? '',
      onSave: widget.authRepository.updateDisplayName,
    );
    if (!mounted || updatedName == null) return;

    setState(() => _displayName = updatedName);
    widget.onDisplayNameChanged?.call(updatedName);
    _showMessage('Profile updated.');
  }

  Future<void> _handleLogOut() async {
    if (_isLoggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log Out?'),
        content: const Text('Are you sure you want to log out of Rakna?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Log Out',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      await widget.authRepository.signOut();
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      _showMessage(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      _showMessage('Unable to log out right now. Please try again.');
    }
  }

  Future<void> _showAboutDialog() {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            RaknaLogo(size: 32),
            SizedBox(width: 10),
            Text(
              'About Rakna',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rakna helps drivers across Egypt discover nearby parking areas, check space availability, and reserve parking spots in advance with Pay at Parking in EGP.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Version ${AppStrings.appVersion}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomClearance =
        HomeBottomNavigation.barHeight +
        HomeBottomNavigation.exploreOverhang +
        bottomInset +
        24;

    return ColoredBox(
      color: AppColors.surface,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomClearance),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ProfileHeader(
              displayName: _resolvedDisplayName,
              email: _email,
              isEditEnabled: !_isLoggingOut,
              onEditPressed: _handleEditProfile,
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProfileMenuSection(
                    title: 'ACCOUNT',
                    children: [
                      ProfileMenuItem(
                        icon: Icons.calendar_today_outlined,
                        label: 'My Bookings',
                        onTap: _isLoggingOut ? null : widget.onMyBookingsPressed,
                      ),
                      ProfileMenuItem(
                        icon: Icons.logout,
                        label: 'Log Out',
                        isDestructive: true,
                        showChevron: false,
                        isLoading: _isLoggingOut,
                        onTap: _handleLogOut,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ProfileMenuSection(
                    title: 'ABOUT',
                    children: [
                      ProfileMenuItem(
                        icon: Icons.info_outline,
                        label: 'About Rakna',
                        onTap: _showAboutDialog,
                      ),
                      const ProfileMenuItem(
                        icon: Icons.notes,
                        label: 'App Version',
                        trailingText: AppStrings.appVersion,
                        showChevron: false,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
