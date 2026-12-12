import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app/admin_app.dart';
import 'data/repositories/auth_repository.dart';
import 'firebase_options.dart';

/// Entry point for the Admin web dashboard application.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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

  if (initialUser != null) {
    try {
      initialIsAdmin = await authRepository.isAdmin(initialUser.uid);
      if (!initialIsAdmin) {
        await authRepository.signOut();
        initialErrorMessage =
            'Access denied. This account does not have admin privileges.';
      }
    } on AuthException catch (e) {
      try {
        await authRepository.signOut();
      } catch (_) {}
      initialErrorMessage = e.message;
    } catch (_) {
      try {
        await authRepository.signOut();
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
