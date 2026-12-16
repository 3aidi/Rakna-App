// Floating greeting at the top of Explore: a one-line white pill
// with a moon icon and "Good evening, <name>", plus an initial
// avatar circle pinned to the far right. Both float over the
// soft white top fade HomeScreen paints behind the header.
// Display-only; HomeScreen resolves the name from Firebase Auth /
// Firestore and passes it in. The static helpers are shared with
// Profile for the fallback name.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Top Driver Home header displaying a time-based greeting, user first name,
/// and uppercase initial avatar.
/// Hidden while search is open or a pin is selected, so the map
/// and card get the space. A missing or email-shaped name falls
/// back to "Driver" rather than greeting an email address.
class GreetingHeader extends StatelessWidget {
  const GreetingHeader({super.key, this.displayName});

  static const String fallbackName = 'Driver';

  /// Raw display name from Firebase Auth or Firestore `users/{uid}`.
  final String? displayName;

  /// Returns the greeting line for [time] in local Egypt hours:
  /// - 05:00–11:59 -> `Good morning,`
  /// - 12:00–17:59 -> `Good afternoon,`
  /// - 18:00–04:59 -> `Good evening,`
  static String greetingForTime(DateTime time) {
    final hour = time.hour;
    if (hour >= 5 && hour < 12) return 'Good morning,';
    if (hour >= 12 && hour < 18) return 'Good afternoon,';
    return 'Good evening,';
  }

  /// Extracts the trimmed first word from [rawName], falling back to `Driver`.
  static String resolveFirstName(String? rawName) {
    final trimmed = rawName?.trim() ?? '';
    if (trimmed.isEmpty || trimmed.contains('@')) return fallbackName;
    final parts = trimmed.split(RegExp(r'\s+'));
    final firstWord = parts.first.trim();
    return (firstWord.isEmpty || firstWord.contains('@'))
        ? fallbackName
        : firstWord;
  }

  /// Returns the single uppercase initial for [firstName].
  static String initialForName(String firstName) {
    final trimmed = firstName.trim();
    if (trimmed.isEmpty) return 'D';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final greeting = greetingForTime(DateTime.now());
    final firstName = resolveFirstName(displayName);
    final initial = initialForName(firstName);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // The pill hugs the greeting text; the max-width cap keeps
        // long names ellipsizing instead of pushing the avatar
        // off-screen. NOT Flexible: a flex child shares free space
        // with the Expanded below, which left the avatar stranded
        // mid-screen on tablets.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons300.moon, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '$greeting $firstName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Expanded takes ALL space left after the pill (which is
        // not a flex child), so Align pins the avatar to the far
        // right edge at any width — phone or tablet — aligned
        // with the search bar's right margin.
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 46,
              height: 46,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          alignment: Alignment.center,
              child: Text(
                initial,
                style: textTheme.titleLarge?.copyWith(color: colors.primary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
