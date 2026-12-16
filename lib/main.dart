// Driver app entry point (Android): initializes Firebase, preloads the
// Inter font, and starts [DriverApp] with a synchronous first guess at
// whether a session already exists. The admin web app has its own entry
// point in main_admin.dart; both share the same Firebase backend.
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app/driver_app.dart';
import 'firebase_options.dart';

/// Entry point for the Driver mobile application (Android).
/// Boots the driver app without waiting for the auth stream, so the
/// first frame renders as fast as possible (see the note at runApp).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Must finish before any Auth/Firestore use; currentPlatform picks
  // the Android or web config from the generated firebase_options.dart.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Start fetching Inter right away so the first frames are less likely
  // to render in the fallback font. Fire-and-forget: never blocks startup.
  unawaited(GoogleFonts.pendingFonts([GoogleFonts.inter()]));

  // Don't block the first frame waiting on the auth stream: a persisted
  // session is available synchronously via currentUser, and DriverApp's
  // auth listener reconciles the initial route if the first stream event
  // disagrees (e.g. a session restored asynchronously).
  runApp(
    DriverApp(
      initialIsAuthenticated: FirebaseAuth.instance.currentUser != null,
    ),
  );
}
