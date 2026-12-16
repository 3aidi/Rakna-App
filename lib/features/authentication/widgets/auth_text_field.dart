// Shared text field for every auth form, driver and admin alike:
// one consistent style, an optional label above the field, an
// optional show/hide password eye, and the shared email/password
// validators so the rules match on every screen.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';

/// Shared styled form field used across the authentication screens.
/// A styled TextFormField with a leading icon. The parent screen
/// owns the controller and, for passwords, the obscure flag; this
/// widget only renders and reports taps through callbacks.
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.label,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.onToggleObscure,
    this.onFieldSubmitted,
    this.validator,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final String? label;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  /// When set, shows the eye button; the parent flips [obscureText].
  final VoidCallback? onToggleObscure;
  final ValueChanged<String>? onFieldSubmitted;
  /// Form validator: returns null when valid, an error string when
  /// not. Screens pass validateEmail/validatePassword or their own.
  final FormFieldValidator<String>? validator;

  /// Validates a required email address field across authentication forms.
  /// Deliberately simple shape check (non-empty, contains @ and .);
  /// Firebase Auth remains the real authority on the address.
  static String? validateEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return AppStrings.emailRequired;
    if (!v.contains('@') || !v.contains('.')) {
      return AppStrings.emailInvalid;
    }
    return null;
  }

  /// Validates a required password field (minimum 6 characters).
  /// Six characters is Firebase Auth's own minimum password length,
  /// checked here so the user hears about it before submitting.
  static String? validatePassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return AppStrings.passwordRequired;
    if (v.length < 6) return AppStrings.passwordMinLength;
    return null;
  }

  /// Renders the field, with the label above it when one is given.
  /// The eye icon reflects the current obscure state.
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final toggle = onToggleObscure;

    final field = TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: textTheme.bodyMedium?.copyWith(fontSize: 15, color: colors.onSurfaceVariant),
        prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 19),
        suffixIcon: toggle == null
            ? null
            : IconButton(
                icon: Icon(
                  obscureText ? LucideIcons300.eyeOff : LucideIcons300.eye,
                  size: 19,
                  color: AppColors.textSecondary,
                ),
                onPressed: toggle,
              ),
        filled: true,
        fillColor: AppColors.surfaceLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacingMd,
          vertical: AppDimensions.spacingMd,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          borderSide: const BorderSide(color: AppColors.danger, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      ),
    );

    if (label == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label!,
          style: textTheme.labelLarge,
        ),
        const SizedBox(height: 6),
        field,
      ],
    );
  }
}
