/// Shared application titles and user-facing messages reused across modules.
class AppStrings {
  AppStrings._();

  static const String driverAppTitle = 'Rakna';
  static const String adminAppTitle = 'Rakna Admin';

  /// Matches `version: 1.0.0+1` in `pubspec.yaml`.
  static const String appVersion = '1.0.0';

  static const String loadParkingAreasFailed =
      'Could not load parking areas right now.';
  static const String determineLocationFailed =
      'Could not determine your current location right now.';
  static const String loadingParkingAreas = 'Loading parking areas...';
  static const String noActiveParkingAreas =
      'No active parking areas in this area yet.';
  static const String retry = 'Retry';

  static const String signIn = 'Sign In';
  static const String emailRequired = 'Please enter your email';
  static const String emailInvalid = 'Please enter a valid email';
  static const String passwordRequired = 'Please enter your password';
  static const String passwordMinLength =
      'Password must be at least 6 characters';
}
