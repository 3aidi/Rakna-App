import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Top Driver Home header displaying a time-based greeting, user first name,
/// and uppercase initial avatar.
class GreetingHeader extends StatelessWidget {
  const GreetingHeader({super.key, this.displayName, this.currentTime});

  static const String fallbackName = 'Driver';

  /// Raw display name from Firebase Auth or Firestore `users/{uid}`.
  final String? displayName;

  /// Optional clock override for deterministic tests; defaults to local time.
  final DateTime? currentTime;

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
    final greeting = greetingForTime(currentTime ?? DateTime.now());
    final firstName = resolveFirstName(displayName);
    final initial = initialForName(firstName);

    return Row(
      key: const Key('home_greeting_header'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                firstName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          key: const Key('home_greeting_avatar'),
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}
