// PrimaryButton: the one call-to-action button for both Rakna apps.
// Auth forms, the booking flow, and admin dialogs use it so the main
// action always looks, sizes, and behaves the same everywhere.
import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';

/// Shared primary action button with loading indicator.
///
/// While [isLoading] is true the label swaps for a spinner and taps are
/// disabled, which prevents double-submits (e.g. two booking requests)
/// during an in-flight Firebase call. A null [onPressed] disables it;
/// [disabledAlpha] controls how faded that disabled state looks.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.disabledAlpha = 0.6,
  });

  /// Button text, shown whenever [isLoading] is false.
  final String label;
  /// Tap handler; null renders the button disabled.
  final VoidCallback? onPressed;
  /// True while the action runs: shows a spinner and blocks taps.
  final bool isLoading;
  /// Opacity of the brand color in the disabled/loading state.
  final double disabledAlpha;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      height: AppDimensions.primaryButtonHeight,
      child: ElevatedButton(
        // Null onPressed is Flutter's disable switch: no tap, no ripple.
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primary.withValues(
            alpha: disabledAlpha,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          ),
          elevation: 0,
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Text(
                label,
                // Explicit white: the theme's titleMedium is dark ink,
                // which would be unreadable on the brand-blue fill.
                style: textTheme.titleMedium?.copyWith(color: Colors.white),
              ),
      ),
    );
  }
}
