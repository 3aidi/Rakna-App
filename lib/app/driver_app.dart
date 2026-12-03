import 'package:material_ui/material_ui.dart';

import '../core/router/driver_router.dart';

/// Root widget for the Driver mobile application.
class DriverApp extends StatelessWidget {
  const DriverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Parking',
      debugShowCheckedModeBanner: false,
      initialRoute: DriverRouter.initialRoute,
      onGenerateRoute: DriverRouter.onGenerateRoute,
    );
  }
}
