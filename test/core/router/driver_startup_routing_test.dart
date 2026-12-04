import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_parking/app/driver_app.dart';
import 'package:smart_parking/core/router/driver_router.dart';
import 'package:smart_parking/core/utils/location_service.dart';
import 'package:smart_parking/data/models/area_model.dart';
import 'package:smart_parking/data/repositories/area_repository.dart';
import 'package:smart_parking/data/repositories/auth_repository.dart';
import 'package:smart_parking/features/authentication/screens/login_screen.dart';
import 'package:smart_parking/features/driver/home/screens/home_screen.dart';
import 'package:smart_parking/features/driver/onboarding/screens/onboarding_screen.dart';

class _InMemoryTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(TileProvider.transparentImage);
  }
}

class _FakeAreaRepository implements AreaRepository {
  @override
  Future<List<AreaModel>> getActiveAreasInBounds(
    GeoViewportBounds bounds,
  ) async => const <AreaModel>[];
}

class _FakeLocationService implements LocationService {
  @override
  Duration get timeout => const Duration(seconds: 10);

  @override
  Future<LocationLookupResult> getCurrentLocation() async =>
      const LocationLookupResult(status: LocationLookupStatus.permissionDenied);
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<void> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> sendPasswordReset({required String email}) async {}

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {}
}

Route<dynamic> _testGenerateRoute(RouteSettings settings) {
  if (settings.name == DriverRouter.homeRoute) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => HomeScreen(
        areaRepository: _FakeAreaRepository(),
        locationService: _FakeLocationService(),
        tileProvider: _InMemoryTileProvider(),
      ),
    );
  }
  if (settings.name == DriverRouter.loginRoute) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => LoginScreen(authRepository: _FakeAuthRepository()),
    );
  }
  return DriverRouter.onGenerateRoute(settings);
}

void main() {
  test(
    'DriverRouter.resolveInitialRoute picks home or onboarding based on auth',
    () {
      expect(
        DriverRouter.resolveInitialRoute(isAuthenticated: true),
        DriverRouter.homeRoute,
      );
      expect(
        DriverRouter.resolveInitialRoute(isAuthenticated: false),
        DriverRouter.initialRoute,
      );
    },
  );

  testWidgets('authenticated startup navigates directly to HomeScreen', (
    tester,
  ) async {
    await tester.pumpWidget(
      const DriverApp(
        initialIsAuthenticated: true,
        onGenerateRoute: _testGenerateRoute,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('unauthenticated startup navigates to OnboardingScreen', (
    tester,
  ) async {
    await tester.pumpWidget(
      const DriverApp(
        initialIsAuthenticated: false,
        onGenerateRoute: _testGenerateRoute,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets(
    'explicit sign-out returns an authenticated user to LoginScreen',
    (tester) async {
      final authController = StreamController<bool>.broadcast();
      addTearDown(authController.close);

      await tester.pumpWidget(
        DriverApp(
          initialIsAuthenticated: true,
          authStateChanges: authController.stream,
          onGenerateRoute: _testGenerateRoute,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      // Explicit sign-out transitions active session -> LoginScreen.
      authController.add(false);
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
    },
  );
}
