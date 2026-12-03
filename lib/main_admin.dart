import 'package:material_ui/material_ui.dart';

import 'app/admin_app.dart';

/// Entry point for the Admin web dashboard application.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // TODO: Initialize Firebase once Web options are registered via FlutterFire CLI:
  // await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const AdminApp());
}
