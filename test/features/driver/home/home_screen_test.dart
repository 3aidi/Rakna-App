import 'dart:async';

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_parking/core/utils/location_service.dart';
import 'package:smart_parking/data/models/area_model.dart';
import 'package:smart_parking/data/repositories/area_repository.dart';
import 'package:smart_parking/features/driver/home/screens/home_screen.dart';
import 'package:smart_parking/features/driver/home/widgets/greeting_header.dart';
import 'package:smart_parking/features/driver/home/widgets/home_bottom_navigation.dart';
import 'package:smart_parking/features/driver/home/widgets/parking_details_card.dart';

class _InMemoryTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(TileProvider.transparentImage);
  }
}

class _FailingTileProvider extends TileProvider {
  _FailingTileProvider({this.error});

  Object? error;
  int requests = 0;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    requests++;
    final currentError = error;
    if (currentError != null) {
      return _FailingImageProvider(currentError);
    }
    return MemoryImage(TileProvider.transparentImage);
  }
}

class _FailingImageProvider extends ImageProvider<_FailingImageProvider> {
  const _FailingImageProvider(this.error);

  final Object error;

  @override
  Future<_FailingImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<_FailingImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
    _FailingImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(Future<ImageInfo>.error(error));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is _FailingImageProvider && other.error == error);

  @override
  int get hashCode => error.hashCode;
}

class _FakeAreaRepository implements AreaRepository {
  _FakeAreaRepository({this.areas = const <AreaModel>[], this.completer});

  List<AreaModel> areas;
  Completer<List<AreaModel>>? completer;
  int callCount = 0;

  @override
  Future<List<AreaModel>> getActiveAreasInBounds(
    GeoViewportBounds bounds,
  ) async {
    callCount++;
    if (completer != null) {
      return completer!.future;
    }
    return areas
        .where(
          (area) =>
              area.status == ParkingAreaStatus.active &&
              bounds.contains(area.latitude, area.longitude),
        )
        .toList(growable: false);
  }
}

class _FakeLocationService implements LocationService {
  _FakeLocationService(this.result);

  @override
  Duration get timeout => const Duration(seconds: 10);

  LocationLookupResult result;
  int callCount = 0;

  @override
  Future<LocationLookupResult> getCurrentLocation() async {
    callCount++;
    return result;
  }
}

AreaModel _sampleArea({
  required String id,
  required String name,
  String address = 'El Tur, South Sinai, Egypt',
  required double latitude,
  required double longitude,
  int totalSpaces = 30,
  int hourlyRateMinorUnits = 1000,
  ParkingAreaStatus status = ParkingAreaStatus.active,
}) {
  final now = DateTime.utc(2026, 12, 4, 4, 0);
  return AreaModel(
    id: id,
    name: name,
    address: address,
    latitude: latitude,
    longitude: longitude,
    geohash: 'ssx8m12',
    totalSpaces: totalSpaces,
    hourlyRateMinorUnits: hourlyRateMinorUnits,
    status: status,
    ownerAdminId: 'admin-1',
    createdAt: now,
    updatedAt: now,
  );
}

List<AreaModel> _elTurSampleAreas() => [
  _sampleArea(
    id: 'closest',
    name: 'El Tur Corniche Parking',
    address: 'Corniche Road, El Tur',
    latitude: 28.2335,
    longitude: 33.6487,
  ),
  _sampleArea(
    id: 'second',
    name: 'University Gate Lot',
    address: 'Al-Gebeil Street, El Tur',
    latitude: 28.2355,
    longitude: 33.6505,
  ),
  _sampleArea(
    id: 'third',
    name: 'Marina North Garage',
    address: 'Harbor Avenue, South Sinai',
    latitude: 28.2380,
    longitude: 33.6530,
  ),
  _sampleArea(
    id: 'fourth',
    name: 'Desert Edge Yard',
    address: 'Sharm Highway, El Tur',
    latitude: 28.2415,
    longitude: 33.6565,
  ),
];

void main() {
  testWidgets(
    'tapping Search Bar shows nearest 3 suggestions using map center fallback without requesting GPS',
    (tester) async {
      final areaRepo = _FakeAreaRepository(areas: _elTurSampleAreas());
      final locationService = _FakeLocationService(
        const LocationLookupResult(
          status: LocationLookupStatus.permissionDenied,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: areaRepo,
            locationService: locationService,
            tileProvider: _InMemoryTileProvider(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Suggestions remain hidden initially and GPS is not requested.
      expect(find.byKey(const Key('search_suggestions_panel')), findsNothing);
      expect(locationService.callCount, 0);

      // Tap Search Bar -> opens editable field and displays nearest 3 only.
      await tester.tap(find.byKey(const Key('home_search_field')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('search_suggestions_panel')), findsOneWidget);
      expect(find.text('Nearby parking'), findsOneWidget);
      expect(find.byKey(const Key('search_result_closest')), findsOneWidget);
      expect(find.byKey(const Key('search_result_second')), findsOneWidget);
      expect(find.byKey(const Key('search_result_third')), findsOneWidget);
      expect(find.byKey(const Key('search_result_fourth')), findsNothing);
      expect(locationService.callCount, 0);

      // Verify nearest order in widget tree: Corniche appears above University Gate.
      final cornicheY = tester
          .getTopLeft(find.byKey(const Key('search_result_closest')))
          .dy;
      final universityY = tester
          .getTopLeft(find.byKey(const Key('search_result_second')))
          .dy;
      final marinaY = tester
          .getTopLeft(find.byKey(const Key('search_result_third')))
          .dy;
      expect(cornicheY, lessThan(universityY));
      expect(universityY, lessThan(marinaY));
    },
  );

  testWidgets(
    'nearby suggestions prefer granted user location over shifted map center',
    (tester) async {
      final userSpot = const LatLng(28.2333, 33.6485);
      final areas = [
        _sampleArea(
          id: 'near_user',
          name: 'Near User Parking',
          latitude: 28.2334,
          longitude: 33.6486,
        ),
        _sampleArea(
          id: 'near_panned_center',
          name: 'Panned Side Lot',
          latitude: 28.2334,
          longitude: 33.6620,
        ),
      ];
      final areaRepo = _FakeAreaRepository(areas: areas);
      final locationService = _FakeLocationService(
        LocationLookupResult(
          status: LocationLookupStatus.success,
          position: userSpot,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: areaRepo,
            locationService: locationService,
            tileProvider: _InMemoryTileProvider(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Grant location once via My Location button.
      await tester.tap(find.byKey(const Key('my_location_button')));
      await tester.pumpAndSettle(const Duration(milliseconds: 600));
      expect(locationService.callCount, 1);

      // Pan the map east toward near_panned_center while _currentLocation remains at userSpot.
      await tester.drag(find.byType(FlutterMap), const Offset(-220, 0));
      await tester.pumpAndSettle(const Duration(milliseconds: 600));

      final mapWidget = tester.widget<FlutterMap>(find.byType(FlutterMap));
      final cameraCenter = mapWidget.mapController!.camera.center;
      const dist = Distance(roundResult: false);
      expect(
        dist(cameraCenter, const LatLng(28.2334, 33.6620)),
        lessThan(dist(cameraCenter, const LatLng(28.2334, 33.6486))),
      );

      // Opening Search still ranks near_user first because user location is known.
      await tester.tap(find.byKey(const Key('home_search_field')));
      await tester.pumpAndSettle();

      final nearUserY = tester
          .getTopLeft(find.byKey(const Key('search_result_near_user')))
          .dy;
      final pannedY = tester
          .getTopLeft(find.byKey(const Key('search_result_near_panned_center')))
          .dy;
      expect(nearUserY, lessThan(pannedY));
      expect(locationService.callCount, 1);
    },
  );

  testWidgets(
    'filters by name and address case-insensitively and clear restores nearby suggestions',
    (tester) async {
      final areaRepo = _FakeAreaRepository(areas: _elTurSampleAreas());
      final locationService = _FakeLocationService(
        const LocationLookupResult(
          status: LocationLookupStatus.permissionDenied,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: areaRepo,
            locationService: locationService,
            tileProvider: _InMemoryTileProvider(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('home_search_field')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('search_clear_button')), findsNothing);

      // Case-insensitive match by name (picks up 4th lot too when typed).
      await tester.enterText(
        find.byKey(const Key('home_search_field')),
        'YARD',
      );
      await tester.pumpAndSettle();

      expect(find.text('Search results'), findsOneWidget);
      expect(find.byKey(const Key('search_result_fourth')), findsOneWidget);
      expect(find.byKey(const Key('search_result_closest')), findsNothing);
      expect(find.byKey(const Key('search_clear_button')), findsOneWidget);

      // Case-insensitive match by address.
      await tester.enterText(
        find.byKey(const Key('home_search_field')),
        'al-gebeil',
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('search_result_second')), findsOneWidget);
      expect(find.byKey(const Key('search_result_fourth')), findsNothing);

      // Tapping clear restores the 3 nearby suggestions.
      await tester.tap(find.byKey(const Key('search_clear_button')));
      await tester.pumpAndSettle();

      expect(find.text('Nearby parking'), findsOneWidget);
      expect(find.byKey(const Key('search_clear_button')), findsNothing);
      expect(find.byKey(const Key('search_result_closest')), findsOneWidget);
      expect(find.byKey(const Key('search_result_second')), findsOneWidget);
      expect(find.byKey(const Key('search_result_third')), findsOneWidget);
      expect(locationService.callCount, 0);
    },
  );

  testWidgets(
    'selecting a search result closes suggestions, moves camera, and highlights marker',
    (tester) async {
      final areaRepo = _FakeAreaRepository(areas: _elTurSampleAreas());
      final locationService = _FakeLocationService(
        const LocationLookupResult(
          status: LocationLookupStatus.permissionDenied,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: areaRepo,
            locationService: locationService,
            tileProvider: _InMemoryTileProvider(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('home_search_field')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('home_search_field')),
        'Marina',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('search_result_third')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('search_suggestions_panel')), findsNothing);

      final mapWidget = tester.widget<FlutterMap>(find.byType(FlutterMap));
      final cameraCenter = mapWidget.mapController!.camera.center;
      expect(cameraCenter.latitude, closeTo(28.2380, 1e-4));
      expect(cameraCenter.longitude, closeTo(33.6530, 1e-4));

      final selectedMarker = find.byKey(const Key('parking_marker_third'));
      expect(selectedMarker, findsOneWidget);
      expect(tester.getSize(selectedMarker).width, 48);
      expect(locationService.callCount, 0);
    },
  );

  testWidgets(
    'displays loading state, area-empty state, and query-no-match state accurately',
    (tester) async {
      // 1. Loading state while areas future is pending.
      final completer = Completer<List<AreaModel>>();
      final loadingRepo = _FakeAreaRepository(completer: completer);
      final locationService = _FakeLocationService(
        const LocationLookupResult(
          status: LocationLookupStatus.permissionDenied,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: loadingRepo,
            locationService: locationService,
            tileProvider: _InMemoryTileProvider(),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('home_search_field')));
      await tester.pump();

      expect(find.byKey(const Key('search_suggestions_panel')), findsOneWidget);
      expect(find.text('Loading parking areas...'), findsWidgets);

      // 2. Complete with empty areas -> clear empty state without fake items.
      loadingRepo.completer = null;
      completer.complete(const <AreaModel>[]);
      await tester.pumpAndSettle();

      expect(
        find.text('No active parking areas in this area yet.'),
        findsOneWidget,
      );

      // 3. With loaded areas, non-matching query shows query-specific empty state.
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: _FakeAreaRepository(areas: _elTurSampleAreas()),
            locationService: locationService,
            tileProvider: _InMemoryTileProvider(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('home_search_field')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('home_search_field')),
        'nonexistent lot',
      );
      await tester.pumpAndSettle();

      expect(
        find.text('No parking areas found for "nonexistent lot".'),
        findsOneWidget,
      );
      expect(locationService.callCount, 0);
    },
  );

  testWidgets(
    'bottom navigation displays Bookings, raised Explore, and Profile in order with Explore active',
    (tester) async {
      final areaRepo = _FakeAreaRepository(areas: _elTurSampleAreas());
      final locationService = _FakeLocationService(
        const LocationLookupResult(
          status: LocationLookupStatus.permissionDenied,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: areaRepo,
            locationService: locationService,
            tileProvider: _InMemoryTileProvider(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final nav = tester.widget<HomeBottomNavigation>(
        find.byType(HomeBottomNavigation),
      );
      expect(nav.activeTab, DriverHomeTab.explore);

      final bookingsFinder = find.byKey(const Key('nav_bookings_button'));
      final exploreFinder = find.byKey(const Key('nav_explore_button'));
      final profileFinder = find.byKey(const Key('nav_profile_button'));
      expect(bookingsFinder, findsOneWidget);
      expect(exploreFinder, findsOneWidget);
      expect(profileFinder, findsOneWidget);
      expect(find.text('Bookings'), findsOneWidget);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Left-to-right order: Bookings < Explore < Profile.
      final bookingsX = tester.getCenter(bookingsFinder).dx;
      final exploreX = tester.getCenter(exploreFinder).dx;
      final profileX = tester.getCenter(profileFinder).dx;
      expect(bookingsX, lessThan(exploreX));
      expect(exploreX, lessThan(profileX));

      // Raised circular Explore button (~60px) sits higher than side items.
      final exploreCircle = find.byKey(const Key('nav_explore_circle'));
      expect(tester.getSize(exploreCircle).width, 60);
      expect(tester.getSize(exploreCircle).height, 60);
      expect(
        tester.getTopLeft(exploreCircle).dy,
        lessThan(tester.getTopLeft(bookingsFinder).dy),
      );
      expect(find.byIcon(Icons.explore), findsOneWidget);
    },
  );

  testWidgets(
    'bottom navigation taps show placeholder SnackBars without changing map camera or blocking My Location',
    (tester) async {
      final areaRepo = _FakeAreaRepository(areas: _elTurSampleAreas());
      final locationService = _FakeLocationService(
        const LocationLookupResult(
          status: LocationLookupStatus.permissionDenied,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: areaRepo,
            locationService: locationService,
            tileProvider: _InMemoryTileProvider(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pan the map first so we verify camera position stays unchanged.
      await tester.drag(find.byType(FlutterMap), const Offset(-140, 80));
      await tester.pumpAndSettle(const Duration(milliseconds: 600));
      final mapWidget = tester.widget<FlutterMap>(find.byType(FlutterMap));
      final cameraBefore = mapWidget.mapController!.camera.center;
      final initialRepoCalls = areaRepo.callCount;

      // Tap Bookings -> exact SnackBar, Explore stays active, map camera preserved.
      await tester.tap(find.byKey(const Key('nav_bookings_button')));
      await tester.pumpAndSettle();
      expect(find.text('Bookings is not built yet.'), findsOneWidget);
      expect(
        tester
            .widget<HomeBottomNavigation>(find.byType(HomeBottomNavigation))
            .activeTab,
        DriverHomeTab.explore,
      );
      expect(mapWidget.mapController!.camera.center, cameraBefore);

      // Tap Profile -> exact SnackBar, Explore stays active, map camera preserved.
      await tester.tap(find.byKey(const Key('nav_profile_button')));
      await tester.pumpAndSettle();
      expect(find.text('Profile is not built yet.'), findsOneWidget);
      expect(
        tester
            .widget<HomeBottomNavigation>(find.byType(HomeBottomNavigation))
            .activeTab,
        DriverHomeTab.explore,
      );
      expect(mapWidget.mapController!.camera.center, cameraBefore);

      // Tap Explore -> refreshes Home back to default center/zoom and reloads areas.
      await tester.tap(find.byKey(const Key('nav_explore_button')));
      await tester.pumpAndSettle();
      expect(areaRepo.callCount, initialRepoCalls + 1);
      expect(
        mapWidget.mapController!.camera.center.latitude,
        closeTo(HomeScreen.defaultEgyptCenter.latitude, 1e-4),
      );
      expect(
        mapWidget.mapController!.camera.center.longitude,
        closeTo(HomeScreen.defaultEgyptCenter.longitude, 1e-4),
      );
      expect(mapWidget.mapController!.camera.zoom, HomeScreen.defaultZoom);

      // Dismiss SnackBar, then verify My Location FAB remains above nav bar & tappable.
      ScaffoldMessenger.of(tester.element(find.byType(HomeScreen)))
          .hideCurrentSnackBar();
      await tester.pumpAndSettle();

      final fabFinder = find.byKey(const Key('my_location_button'));
      final navFinder = find.byKey(const Key('home_bottom_navigation'));
      expect(
        tester.getBottomRight(fabFinder).dy,
        lessThanOrEqualTo(tester.getTopLeft(navFinder).dy),
      );

      await tester.tap(fabFinder);
      await tester.pumpAndSettle();
      expect(locationService.callCount, 1);
    },
  );

  testWidgets('bottom navigation layout fits phone and tablet sizes cleanly', (
    tester,
  ) async {
    Future<void> verifyViewport(Size logicalSize) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = logicalSize;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: _FakeAreaRepository(areas: _elTurSampleAreas()),
            locationService: _FakeLocationService(
              const LocationLookupResult(
                status: LocationLookupStatus.permissionDenied,
              ),
            ),
            tileProvider: _InMemoryTileProvider(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final navRect = tester.getRect(
        find.byKey(const Key('home_bottom_navigation')),
      );
      expect(navRect.width, logicalSize.width);
      expect(navRect.bottom, logicalSize.height);
      expect(
        tester.getBottomRight(find.byKey(const Key('my_location_button'))).dy,
        lessThanOrEqualTo(navRect.top),
      );
      expect(tester.takeException(), isNull);
    }

    await verifyViewport(const Size(360, 780));
    await verifyViewport(const Size(800, 1280));
  });

  testWidgets('GreetingHeader shows correct Egypt time-of-day greetings', (
    tester,
  ) async {
    Future<void> expectGreetingAt(DateTime time, String expected) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GreetingHeader(displayName: 'Mahmoud', currentTime: time),
          ),
        ),
      );
      expect(find.text(expected), findsOneWidget);
    }

    await expectGreetingAt(DateTime(2026, 12, 5, 5, 0), 'Good morning,');
    await expectGreetingAt(DateTime(2026, 12, 5, 11, 59), 'Good morning,');
    await expectGreetingAt(DateTime(2026, 12, 5, 12, 0), 'Good afternoon,');
    await expectGreetingAt(DateTime(2026, 12, 5, 17, 59), 'Good afternoon,');
    await expectGreetingAt(DateTime(2026, 12, 5, 18, 0), 'Good evening,');
    await expectGreetingAt(DateTime(2026, 12, 5, 4, 59), 'Good evening,');
  });

  testWidgets(
    'GreetingHeader extracts first name from Auth without Firestore read, falls back to Firestore, then Driver',
    (tester) async {
      var firestoreLookups = 0;

      // 1. Auth displayName present -> uses first word & skips Firestore lookup.
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            key: const ValueKey('auth_name_case'),
            areaRepository: _FakeAreaRepository(areas: _elTurSampleAreas()),
            locationService: _FakeLocationService(
              const LocationLookupResult(
                status: LocationLookupStatus.permissionDenied,
              ),
            ),
            tileProvider: _InMemoryTileProvider(),
            authDisplayName: '  mahmoud   Hassan Ali  ',
            loadFirestoreDisplayName: () async {
              firestoreLookups++;
              return 'Should Not Be Used';
            },
            currentTime: DateTime(2026, 12, 5, 20, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(firestoreLookups, 0);
      expect(find.text('Good evening,'), findsOneWidget);
      expect(find.text('mahmoud'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('home_greeting_avatar')),
          matching: find.text('M'),
        ),
        findsOneWidget,
      );

      // 2. Auth displayName blank -> falls back to Firestore displayName.
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            key: const ValueKey('firestore_fallback_case'),
            areaRepository: _FakeAreaRepository(areas: _elTurSampleAreas()),
            locationService: _FakeLocationService(
              const LocationLookupResult(
                status: LocationLookupStatus.permissionDenied,
              ),
            ),
            tileProvider: _InMemoryTileProvider(),
            authDisplayName: '   ',
            loadFirestoreDisplayName: () async {
              firestoreLookups++;
              return '  sara   Khaled ';
            },
            currentTime: DateTime(2026, 12, 5, 9, 30),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(firestoreLookups, 1);
      expect(find.text('Good morning,'), findsOneWidget);
      expect(find.text('sara'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('home_greeting_avatar')),
          matching: find.text('S'),
        ),
        findsOneWidget,
      );

      // 3. Neither source usable (or email-like string) -> falls back to Driver.
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            key: const ValueKey('driver_fallback_case'),
            areaRepository: _FakeAreaRepository(areas: _elTurSampleAreas()),
            locationService: _FakeLocationService(
              const LocationLookupResult(
                status: LocationLookupStatus.permissionDenied,
              ),
            ),
            tileProvider: _InMemoryTileProvider(),
            authDisplayName: 'driver@example.com',
            loadFirestoreDisplayName: () async => '   ',
            currentTime: DateTime(2026, 12, 5, 14, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Good afternoon,'), findsOneWidget);
      expect(find.text('Driver'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('home_greeting_avatar')),
          matching: find.text('D'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('GreetingHeader does not overflow on narrow phone or tablet', (
    tester,
  ) async {
    Future<void> verifySize(Size size) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: _FakeAreaRepository(areas: _elTurSampleAreas()),
            locationService: _FakeLocationService(
              const LocationLookupResult(
                status: LocationLookupStatus.permissionDenied,
              ),
            ),
            tileProvider: _InMemoryTileProvider(),
            authDisplayName: 'AbdelrahmanVeryLongFirstNameForOverflowCheck',
            currentTime: DateTime(2026, 12, 5, 19, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_greeting_header')), findsOneWidget);
      expect(find.byKey(const Key('home_greeting_avatar')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await verifySize(const Size(320, 640));
    await verifySize(const Size(800, 1280));
  });

  testWidgets(
    'tapping Explore resets camera, zoom, selected marker, search state, and reloads fresh areas',
    (tester) async {
      final areaRepo = _FakeAreaRepository(areas: _elTurSampleAreas());
      final locationService = _FakeLocationService(
        const LocationLookupResult(
          status: LocationLookupStatus.permissionDenied,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: areaRepo,
            locationService: locationService,
            tileProvider: _InMemoryTileProvider(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select a marker via Search Bar (also moves camera to 15.0 & sets search text).
      await tester.tap(find.byKey(const Key('home_search_field')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('home_search_field')),
        'Marina',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('search_result_third')));
      await tester.pumpAndSettle();

      final mapWidget = tester.widget<FlutterMap>(find.byType(FlutterMap));
      expect(mapWidget.mapController!.camera.zoom, 15.0);
      expect(
        tester.getSize(find.byKey(const Key('parking_marker_third'))).width,
        48,
      );

      // Re-open search with a query so suggestions panel and focus are active.
      await tester.tap(find.byKey(const Key('home_search_field')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('home_search_field')),
        'Corniche',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('search_suggestions_panel')), findsOneWidget);

      // Update repository data to verify Explore fetches latest areas.
      final callsBeforeExplore = areaRepo.callCount;
      areaRepo.areas = [
        _sampleArea(
          id: 'fresh_lot',
          name: 'Fresh El Tur Lot',
          latitude: 28.2333,
          longitude: 33.6485,
        ),
      ];

      // Tap outside/directly on Explore button while search is open.
      await tester.tap(find.byKey(const Key('nav_explore_button')));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<HomeBottomNavigation>(find.byType(HomeBottomNavigation))
            .activeTab,
        DriverHomeTab.explore,
      );
      expect(
        mapWidget.mapController!.camera.center.latitude,
        closeTo(HomeScreen.defaultEgyptCenter.latitude, 1e-4),
      );
      expect(
        mapWidget.mapController!.camera.center.longitude,
        closeTo(HomeScreen.defaultEgyptCenter.longitude, 1e-4),
      );
      expect(mapWidget.mapController!.camera.zoom, HomeScreen.defaultZoom);
      expect(find.byKey(const Key('search_suggestions_panel')), findsNothing);
      final searchField = tester.widget<TextField>(
        find.byKey(const Key('home_search_field')),
      );
      expect(searchField.controller!.text, isEmpty);
      expect(searchField.focusNode!.hasFocus, isFalse);

      expect(areaRepo.callCount, callsBeforeExplore + 1);
      expect(find.byKey(const Key('parking_marker_fresh_lot')), findsOneWidget);
      expect(find.byKey(const Key('parking_marker_third')), findsNothing);
      expect(
        tester.getSize(find.byKey(const Key('parking_marker_fresh_lot'))).width,
        40,
      );
      expect(locationService.callCount, 0);
    },
  );

  testWidgets(
    'repeated Explore taps while loading do not issue duplicate Firestore requests',
    (tester) async {
      final completer = Completer<List<AreaModel>>();
      final areaRepo = _FakeAreaRepository(areas: _elTurSampleAreas());
      final locationService = _FakeLocationService(
        const LocationLookupResult(
          status: LocationLookupStatus.permissionDenied,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: areaRepo,
            locationService: locationService,
            tileProvider: _InMemoryTileProvider(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final callsAfterLaunch = areaRepo.callCount;

      areaRepo.completer = completer;

      // Tap Explore twice rapidly while first refresh request is in flight.
      await tester.tap(find.byKey(const Key('nav_explore_button')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('nav_explore_button')));
      await tester.pump();

      expect(areaRepo.callCount, callsAfterLaunch + 1);

      areaRepo.completer = null;
      completer.complete(_elTurSampleAreas());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('parking_marker_closest')), findsOneWidget);
      expect(locationService.callCount, 0);
    },
  );

  testWidgets(
    'tapping markers displays, switches, and dismisses ParkingDetailsCard above nav bar without resetting camera',
    (tester) async {
      final areas = [
        _sampleArea(
          id: 'corniche',
          name: 'El Tur Corniche Parking',
          address: 'Corniche Road, El Tur',
          latitude: 28.2335,
          longitude: 33.6487,
          totalSpaces: 40,
          hourlyRateMinorUnits: 1000,
        ),
        _sampleArea(
          id: 'university',
          name: 'University Gate Lot',
          address: 'Al-Gebeil Street, El Tur',
          latitude: 28.2360,
          longitude: 33.6520,
          totalSpaces: 65,
          hourlyRateMinorUnits: 1250,
        ),
      ];
      final areaRepo = _FakeAreaRepository(areas: areas);
      final locationService = _FakeLocationService(
        const LocationLookupResult(
          status: LocationLookupStatus.permissionDenied,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            areaRepository: areaRepo,
            locationService: locationService,
            tileProvider: _InMemoryTileProvider(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('parking_details_card')), findsNothing);

      final mapWidget = tester.widget<FlutterMap>(find.byType(FlutterMap));
      final cameraBefore = mapWidget.mapController!.camera.center;

      // Tap first marker -> shows card with 10 EGP and real spaces count.
      await tester.tap(find.byKey(const Key('parking_marker_corniche')));
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const Key('parking_details_card'));
      expect(cardFinder, findsOneWidget);
      expect(find.byType(ParkingDetailsCard), findsOneWidget);
      expect(find.text('El Tur Corniche Parking'), findsOneWidget);
      expect(find.text('10 EGP / h'), findsOneWidget);
      expect(find.text('40 spaces'), findsOneWidget);
      expect(
        find.textContaining('away · Corniche Road, El Tur'),
        findsOneWidget,
      );
      expect(mapWidget.mapController!.camera.center, cameraBefore);

      // Card sits cleanly above Bottom Navigation, and My Location sits above card.
      final cardRect = tester.getRect(cardFinder);
      final navRect = tester.getRect(
        find.byKey(const Key('home_bottom_navigation')),
      );
      final fabRect = tester.getRect(
        find.byKey(const Key('my_location_button')),
      );
      expect(cardRect.bottom, lessThanOrEqualTo(navRect.top));
      expect(fabRect.bottom, lessThanOrEqualTo(cardRect.top));

      // Tap Reserve a spot -> shows placeholder SnackBar without navigating away.
      await tester.tap(find.byKey(const Key('parking_details_reserve_button')));
      await tester.pumpAndSettle();
      expect(find.text('Booking is not available yet.'), findsOneWidget);
      expect(find.byType(HomeScreen), findsOneWidget);

      ScaffoldMessenger.of(tester.element(find.byType(HomeScreen)))
          .hideCurrentSnackBar();
      await tester.pumpAndSettle();

      // Tap second marker -> switches card to 12.50 EGP and 65 spaces.
      await tester.tap(find.byKey(const Key('parking_marker_university')));
      await tester.pumpAndSettle();
      expect(find.text('University Gate Lot'), findsOneWidget);
      expect(find.text('12.50 EGP / h'), findsOneWidget);
      expect(find.text('65 spaces'), findsOneWidget);
      expect(
        find.textContaining('away · Al-Gebeil Street, El Tur'),
        findsOneWidget,
      );

      // Tap already-selected marker -> deselects and dismisses card.
      await tester.tap(find.byKey(const Key('parking_marker_university')));
      await tester.pumpAndSettle();
      expect(cardFinder, findsNothing);

      // Re-select marker, then tap empty map area -> dismisses card.
      await tester.tap(find.byKey(const Key('parking_marker_corniche')));
      await tester.pumpAndSettle();
      expect(cardFinder, findsOneWidget);

      await tester.tapAt(const Offset(150, 230));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(cardFinder, findsNothing);
      expect(locationService.callCount, 0);
    },
  );

  testWidgets(
    'ParkingDetailsCard distance uses granted user location when available and handles long text on phone and tablet',
    (tester) async {
      final userLocation = const LatLng(28.2333, 33.6485);
      final longArea = _sampleArea(
        id: 'long_lot',
        name: 'King Salman International University Extended Multi-Story Parking Complex',
        address: 'Al-Gebeil Coastal Boulevard, District 4, El Tur City, South Sinai Governorate, Egypt',
        latitude: 28.2340,
        longitude: 33.6600,
        totalSpaces: 120,
        hourlyRateMinorUnits: 1500,
      );

      Future<void> verifyForSize(Size size) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);

        final locationService = _FakeLocationService(
          LocationLookupResult(
            status: LocationLookupStatus.success,
            position: userLocation,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: HomeScreen(
              key: ValueKey(size),
              areaRepository: _FakeAreaRepository(areas: [longArea]),
              locationService: locationService,
              tileProvider: _InMemoryTileProvider(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Grant user location, then pan away so camera center differs from userLocation.
        await tester.tap(find.byKey(const Key('my_location_button')));
        await tester.pumpAndSettle(const Duration(milliseconds: 600));
        await tester.drag(find.byType(FlutterMap), const Offset(-140, 0));
        await tester.pumpAndSettle(const Duration(milliseconds: 600));

        await tester.tap(find.byKey(const Key('parking_marker_long_lot')));
        await tester.pumpAndSettle();

        final expectedMeters = const Distance(roundResult: false).as(
          LengthUnit.Meter,
          userLocation,
          LatLng(longArea.latitude, longArea.longitude),
        );
        final expectedLabel =
            '${NumberFormat('0.0', 'en_US').format(expectedMeters / 1000)} km away';

        expect(find.byKey(const Key('parking_details_card')), findsOneWidget);
        expect(find.textContaining(expectedLabel), findsOneWidget);
        expect(find.text('15 EGP / h'), findsOneWidget);
        expect(
          tester.getBottomRight(find.byKey(const Key('my_location_button'))).dy,
          lessThanOrEqualTo(
            tester.getTopLeft(find.byKey(const Key('parking_details_card'))).dy,
          ),
        );
        expect(
          tester
              .getBottomRight(find.byKey(const Key('parking_details_card')))
              .dy,
          lessThanOrEqualTo(
            tester
                .getTopLeft(find.byKey(const Key('home_bottom_navigation')))
                .dy,
          ),
        );
        expect(tester.takeException(), isNull);
      }

      await verifyForSize(const Size(320, 640));
      await verifyForSize(const Size(800, 1280));
    },
  );

  testWidgets(
    'classifies HTTP 403, 429, 5xx, decode, and network tile errors distinctly and retries cleanly',
    (tester) async {
      Future<void> verifyTileError(Object error, String expectedMessage) async {
        final tileProvider = _FailingTileProvider(error: error);

        await tester.pumpWidget(
          MaterialApp(
            home: HomeScreen(
              key: UniqueKey(),
              areaRepository: _FakeAreaRepository(areas: _elTurSampleAreas()),
              locationService: _FakeLocationService(
                const LocationLookupResult(
                  status: LocationLookupStatus.permissionDenied,
                ),
              ),
              tileProvider: tileProvider,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(expectedMessage), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
      }

      await verifyTileError(
        NetworkImageLoadException(
          statusCode: 403,
          uri: Uri.parse('https://tile.openstreetmap.org/0/0/0.png'),
        ),
        'Map tile access was blocked by OpenStreetMap (403).',
      );

      await verifyTileError(
        NetworkImageLoadException(
          statusCode: 429,
          uri: Uri.parse('https://tile.openstreetmap.org/0/0/0.png'),
        ),
        'Map tile rate limit reached (429). Please wait and retry.',
      );

      await verifyTileError(
        NetworkImageLoadException(
          statusCode: 503,
          uri: Uri.parse('https://tile.openstreetmap.org/0/0/0.png'),
        ),
        'Map tile server is unavailable (503). Please retry.',
      );

      await verifyTileError(
        const FormatException('Invalid image data'),
        'Received invalid map tile image data.',
      );

      final retryProvider = _FailingTileProvider(
        error: TimeoutException('tile timeout'),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            key: UniqueKey(),
            areaRepository: _FakeAreaRepository(areas: _elTurSampleAreas()),
            locationService: _FakeLocationService(
              const LocationLookupResult(
                status: LocationLookupStatus.permissionDenied,
              ),
            ),
            tileProvider: retryProvider,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Map tile request timed out. Check your connection and retry.',
        ),
        findsOneWidget,
      );
      final requestsBeforeRetry = retryProvider.requests;

      // Clear injected tile failure and tap Retry -> triggers reset & clears banner.
      retryProvider.error = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(retryProvider.requests, greaterThan(requestsBeforeRetry));
      expect(
        find.text(
          'Map tile request timed out. Check your connection and retry.',
        ),
        findsNothing,
      );
    },
  );
}
