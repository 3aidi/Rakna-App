/// AppStrings: user-facing copy that more than one screen needs.
/// Centralizing repeated titles, errors, and validation messages keeps
/// wording identical everywhere and makes a future localization pass a
/// one-file job. Screen-specific text stays in its own screen.
///
/// Shared application titles and user-facing messages reused across modules.
///
/// Static-only (private constructor): read as `AppStrings.retry`.
class AppStrings {
  AppStrings._();

  // Window/app titles for the two entry points (driver vs admin web).
  static const String driverAppTitle = 'Rakna';
  static const String adminAppTitle = 'Rakna Admin';

  /// Matches `version: 1.0.0+1` in `pubspec.yaml`.
  static const String appVersion = '1.0.0';

  // Parking-load and location states shared by the driver home map,
  // admin area lists, and the shared status views. Failures say what
  // happened in plain words; internal exception text never reaches UI.
  static const String loadParkingAreasFailed =
      'Could not load parking areas right now.';
  static const String determineLocationFailed =
      'Could not determine your current location right now.';
  static const String loadingParkingAreas = 'Loading parking areas...';
  static const String noActiveParkingAreas =
      'No active parking areas in this area yet.';
  static const String retry = 'Retry';

  // Auth form labels and validators, reused by driver and admin login/
  // register screens so both enforce the same email/password rules.
  static const String signIn = 'Sign In';
  static const String emailRequired = 'Please enter your email';
  static const String emailInvalid = 'Please enter a valid email';
  static const String passwordRequired = 'Please enter your password';
  static const String passwordMinLength =
      'Password must be at least 6 characters';
}
