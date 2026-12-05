/// Shared application titles and user-facing messages reused across modules.
class AppStrings {
  AppStrings._();

  static const String driverAppTitle = 'Smart Parking';
  static const String adminAppTitle = 'Smart Parking Admin';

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
