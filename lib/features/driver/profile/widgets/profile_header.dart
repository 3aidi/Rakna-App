import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Top Profile banner with blue gradient, overlapping circular initials avatar,
/// rounded sheet edge, user identity details, and outlined Edit button.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.displayName,
    required this.email,
    required this.onEditPressed,
    this.surfaceColor = AppColors.surface,
    this.isEditEnabled = true,
  });

  static const double _avatarDiameter = 86;
  static const double _sheetTopRadius = 28;

  final String displayName;
  final String email;
  final VoidCallback onEditPressed;
  final Color surfaceColor;
  final bool isEditEnabled;

  /// Returns up to two uppercase initials derived from [name].
  static String initialsForName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.contains('@')) return 'D';
    final parts = trimmed
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) return 'D';
    if (parts.length == 1) {
      return String.fromCharCode(parts.first.runes.first).toUpperCase();
    }
    final first = String.fromCharCode(parts.first.runes.first).toUpperCase();
    final last = String.fromCharCode(parts.last.runes.first).toUpperCase();
    return '$first$last';
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bannerHeight = topInset + 108;
    final avatarTop = bannerHeight - (_avatarDiameter * 0.56);
    final initials = initialsForName(displayName);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Blue gradient header behind the rounded content sheet.
        Container(
          height: bannerHeight + _sheetTopRadius,
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primary,
                AppColors.primaryLight,
                AppColors.primaryGradientEnd,
              ],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -40,
                right: -30,
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              Positioned(
                top: 20,
                left: -50,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Rounded top edge of the main content area with user identity row.
        Container(
          margin: EdgeInsets.only(top: bannerHeight),
          width: double.infinity,
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(_sheetTopRadius),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(
            20,
            (_avatarDiameter * 0.44) + 16,
            20,
            8,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        height: 1.2,
                      ),
                    ),
                    if (email.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                key: const Key('profile_edit_button'),
                onPressed: isEditEnabled ? onEditPressed : null,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text(
                  'Edit',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: AppColors.primary, width: 1.4),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),
        // Circular avatar overlapping the gradient header and content sheet.
        Positioned(
          top: avatarTop,
          left: 20,
          child: Container(
            key: const Key('profile_avatar'),
            width: _avatarDiameter,
            height: _avatarDiameter,
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
