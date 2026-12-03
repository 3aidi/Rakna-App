import 'package:material_ui/material_ui.dart';

/// Route configuration for the Admin web dashboard application.
class AdminRouter {
  AdminRouter._();

  static const String initialRoute = '/';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => const _AdminPlaceholderPage(),
    );
  }
}

class _AdminPlaceholderPage extends StatelessWidget {
  const _AdminPlaceholderPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Smart Parking — Admin Dashboard'),
      ),
    );
  }
}
