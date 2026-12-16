// Floating greeting at the top of Explore: time-of-day line and
// the driver's first name inside a white pill, plus an initial
// avatar circle pinned to the far right. Both float over the
// soft white top fade HomeScreen paints behind the header.
// Display-only; HomeScreen resolves the name from Firebase Auth /
// Firestore and passes it in. The static helpers are shared with
// Profile for the fallback name.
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
        // The pill hugs the greeting text; Flexible caps its width
        // on narrow screens so long names ellipsize instead of
        // pushing the avatar off-screen.
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(fontSize: 13, fontWeight: FontWeight.w500, color: colors.onSurfaceVariant, height: 1.2),
                ),
                const SizedBox(height: 2),
                Text(
                  firstName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w700, height: 1.15),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Expanded (not Spacer): a Spacer is flex 1 just like the
        // Flexible pill, so the two split the free space evenly
        // and the avatar landed mid-screen on wide displays.
        // Expanded takes ALL remaining space and Align pins the
        // avatar to the far right edge, aligned with the search
        // bar's right margin at any width.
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
