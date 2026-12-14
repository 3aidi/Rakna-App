import '../constants/app_strings.dart';

/// Shared form validators.
///
/// Hand-rolled instead of adopting form_builder_validators: that ecosystem
/// has an open Call for Maintainers and no release since Feb 2026 (audit B8).
/// These are pure functions with the exact user-facing messages the forms
/// already showed.
class Validators {
  Validators._();

  // Practical email shape: local@domain.tld with no spaces. Deliberately not
  // full RFC 5322 — Firebase Auth remains the authority on deliverability.
  static final RegExp _emailPattern = RegExp(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$",
  );

  static bool isValidEmail(String value) =>
      _emailPattern.hasMatch(value.trim());

  /// Required email field (auth forms).
  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return AppStrings.emailRequired;
    if (!isValidEmail(v)) return AppStrings.emailInvalid;
    return null;
  }

  /// Required password field (minimum 6 characters, matching Firebase Auth).
  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return AppStrings.passwordRequired;
    if (v.length < 6) return AppStrings.passwordMinLength;
    return null;
  }

  /// Required text field; [message] is shown verbatim when empty.
  static String? Function(String?) required(String message) {
    return (value) => (value?.trim() ?? '').isEmpty ? message : null;
  }

  /// Confirm-password field matching [password].
  static String? Function(String?) confirmPassword(String Function() password) {
    return (value) {
      if ((value ?? '').isEmpty) return 'Please confirm your password';
      if (value != password()) return 'Passwords do not match';
      return null;
    };
  }

  /// Required decimal within [min]..[max] (area form coordinates).
  static String? Function(String?) decimalInRange({
    required String label,
    required double min,
    required double max,
  }) {
    return (value) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isEmpty) return 'Enter $label';
      final parsed = double.tryParse(trimmed);
      if (parsed == null || !parsed.isFinite || parsed < min || parsed > max) {
        return 'Must be between ${min.toInt()} and ${max.toInt()}';
      }
      return null;
    };
  }

  /// Required positive decimal amount (hourly rate in EGP).
  static String? positiveAmount(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter hourly rate in EGP';
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      return 'Hourly rate must be a positive EGP amount';
    }
    return null;
  }

  /// Required whole number within 1..[max] (space count).
  static String? Function(String?) wholeNumberUpTo(int max) {
    return (value) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isEmpty) return 'Please enter number of spaces';
      final parsed = int.tryParse(trimmed);
      if (parsed == null || parsed < 1 || parsed > max) {
        return 'Must be between 1 and $max';
      }
      return null;
    };
  }
}
