import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'app/driver_app.dart';
import 'firebase_options.dart';

/// Entry point for the Driver mobile application (Android).
Future<void> main() async {
  // Subset every Lucide icon font in release builds (~3.6 MB otherwise).
  LucideIcons.forceCompileTimeTreeShaking();
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final initialUser = await FirebaseAuth.instance
      .authStateChanges()
      .first
      .timeout(
        const Duration(seconds: 2),
        onTimeout: () => FirebaseAuth.instance.currentUser,
      );

  runApp(DriverApp(initialIsAuthenticated: initialUser != null));
}
