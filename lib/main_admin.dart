import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'app/admin_app.dart';
import 'data/repositories/auth_repository.dart';
import 'firebase_options.dart';

/// Entry point for the Admin web dashboard application.
Future<void> main() async {
  // Subset every Lucide icon font in release builds (~3.6 MB otherwise).
  LucideIcons.forceCompileTimeTreeShaking();
  WidgetsFlutterBinding.ensureInitialized();
  // Clean Admin Web URLs (/dashboard instead of /#/dashboard); Firebase
  // Hosting already rewrites all paths to index.html.
  usePathUrlStrategy();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final authRepository = AuthRepository();
  final initialUser = await FirebaseAuth.instance
      .authStateChanges()
      .first
      .timeout(
        const Duration(seconds: 2),
        onTimeout: () => FirebaseAuth.instance.currentUser,
      );

  var initialIsAdmin = false;
  String? initialErrorMessage;

  const startupVerifyTimeout = Duration(seconds: 5);
  const startupSignOutTimeout = Duration(seconds: 3);

  if (initialUser != null) {
    try {
      initialIsAdmin = await authRepository.isAdmin(
        initialUser.uid,
        timeout: startupVerifyTimeout,
      );
      if (!initialIsAdmin) {
        await authRepository.signOut(timeout: startupSignOutTimeout);
        initialErrorMessage =
            'Access denied. This account does not have admin privileges.';
      }
    } on AuthException catch (e) {
      try {
        await authRepository.signOut(timeout: startupSignOutTimeout);
      } catch (_) {}
      initialErrorMessage = e.message;
    } catch (_) {
      try {
        await authRepository.signOut(timeout: startupSignOutTimeout);
      } catch (_) {}
      initialErrorMessage =
          'Could not verify admin permissions right now. Please try again.';
    }
  }

  runApp(
    AdminApp(
      initialIsAdmin: initialIsAdmin,
      initialErrorMessage: initialErrorMessage,
    ),
  );
}
