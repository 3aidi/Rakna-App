import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/rakna_logo.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../shell/widgets/greeting_header.dart';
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
    this.initialDisplayName,
    this.onDisplayNameChanged,
  });

  final AuthRepository authRepository;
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
    showToast(context, 'Profile updated.', ToastType.success);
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
            child: Text(
              'Log Out',
              style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                    color: Theme.of(dialogContext).colorScheme.error,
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

  Future<void> _showAboutDialog() {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const RaknaLogo(size: 32),
            const SizedBox(width: 10),
            Text(
              'About Rakna',
              style: Theme.of(dialogContext)
                  .dialogTheme
                  .titleTextStyle
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rakna helps drivers across Egypt discover nearby parking areas, check space availability, and reserve parking spots in advance with Pay at Parking in EGP.',
              style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(dialogContext).colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
            ),
            const SizedBox(height: 12),
            Text(
              'Version ${AppStrings.appVersion}',
              style: Theme.of(dialogContext)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.w600),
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ColoredBox(
      color: AppColors.surface,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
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
                    title: 'ABOUT',
                    children: [
                      ProfileMenuItem(
                        icon: LucideIcons300.info,
                        label: 'About Rakna',
                        onTap: _showAboutDialog,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ProfileMenuSection(
                    title: 'ACCOUNT',
                    children: [
                      ProfileMenuItem(
                        icon: LucideIcons300.logOut,
                        label: 'Log Out',
                        isDestructive: true,
                        showChevron: false,
                        isLoading: _isLoggingOut,
                        onTap: _handleLogOut,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: Text(
                      'Rakna · Version ${AppStrings.appVersion}',
                      style: textTheme.bodySmall?.copyWith(fontSize: 12.5, color: AppColors.textHint),
                    ),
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
