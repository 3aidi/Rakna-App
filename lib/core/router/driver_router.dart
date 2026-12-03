import 'package:material_ui/material_ui.dart';

/// Route configuration for the Driver mobile application.
class DriverRouter {
  DriverRouter._();

  static const String initialRoute = '/';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => const _DriverPlaceholderPage(),
    );
  }
}

class _DriverPlaceholderPage extends StatelessWidget {
  const _DriverPlaceholderPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Smart Parking — Driver App'),
      ),
    );
  }
}
