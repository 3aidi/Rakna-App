/// AppDimensions: the shared spacing/radius scale for both Rakna apps.
/// Only values reused across screens live here; one-off layout numbers
/// stay inline in their widget, which keeps this file small and honest.
///
/// Shared layout spacing, border radii, and control dimensions.
///
/// Static-only (private constructor): read as `AppDimensions.spacingMd`.
class AppDimensions {
  AppDimensions._();

  // Standard screen gutter: content never touches the screen edge.
  static const double pageHorizontalPadding = 24.0;
  // The two gaps used between stacked sections/cards. A tiny scale is
  // intentional: screens compose 16/24 instead of inventing new gaps.
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  // Default corner radius for cards, inputs, and the primary button.
  static const double radiusMd = 16.0;
  // Fixed height of PrimaryButton: a comfortable touch target that
  // stays identical on auth, booking, and admin forms.
  static const double primaryButtonHeight = 51.0;
}
