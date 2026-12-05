import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../core/router/admin_router.dart';

/// Root widget for the Admin web dashboard application.
class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.adminAppTitle,
      debugShowCheckedModeBanner: false,
      initialRoute: AdminRouter.initialRoute,
      onGenerateRoute: AdminRouter.onGenerateRoute,
    );
  }
}
