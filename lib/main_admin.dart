// Admin web entry point: initializes Firebase, then verifies any
// persisted session really is an admin before the first frame, so a
// browser refresh lands back on the dashboard instead of flashing
// the login page. First link in the admin guard chain: startup check
// here, auth listener in AdminApp, route guards in AdminRouter.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app/admin_app.dart';
import 'data/repositories/auth_repository.dart';
import 'firebase_options.dart';

/// Entry point for the Admin web dashboard application.
/// Resolves the persisted session, checks the admins/{uid} document
/// via AuthRepository.isAdmin, and passes the verdict into [AdminApp].
/// A definitive non-admin is signed out here; a transient failure
/// (timeout/network) keeps the session and lets AdminApp retry.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final authRepository = AuthRepository();
  // authStateChanges().first waits for Firebase to restore the session
  // from browser storage; the 2s cap falls back to currentUser so a
  // slow restore can never hang startup on a blank page.
  final initialUser = await FirebaseAuth.instance
      .authStateChanges()
      .first
      .timeout(
        const Duration(seconds: 2),
        onTimeout: () => FirebaseAuth.instance.currentUser,
      );

  var initialIsAdmin = false;
  String? initialErrorMessage;

  // Caps so a slow network cannot stall startup; the cleanup sign-out
  // gets its own shorter cap because its result changes nothing.
  const startupVerifyTimeout = Duration(seconds: 5);
  const startupSignOutTimeout = Duration(seconds: 3);

  // No persisted session: nothing to verify, AdminApp opens on login.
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
      // Transient verification failure (timeout/network): keep the session.
      // AdminApp's auth listener retries verification and only a definitive
      // non-admin result signs out, so a network hiccup on refresh no
      // longer logs the admin out.
      initialErrorMessage = e.message;
    } catch (_) {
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
