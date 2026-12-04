import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/data/models/area_model.dart';
import 'package:smart_parking/data/models/reservation_model.dart';
import 'package:smart_parking/data/models/space_model.dart';
import 'package:smart_parking/data/models/user_model.dart';

void main() {
  final createdAt = DateTime.utc(2026, 12, 3, 10, 0);
  final updatedAt = DateTime.utc(2026, 12, 3, 12, 0);

  group('UserModel', () {
    test(
      'constructs and round-trips through Firestore map with Timestamps',
      () {
        final user = UserModel(
          uid: 'user-123',
          displayName: 'Camelia Hassan',
          email: 'camelia@example.com',
          createdAt: createdAt,
          updatedAt: updatedAt,
        );

        final map = user.toMap();
        expect(map['uid'], 'user-123');
        expect(map['displayName'], 'Camelia Hassan');
        expect(map['email'], 'camelia@example.com');
        expect(map['createdAt'], isA<Timestamp>());
        expect(map['updatedAt'], isA<Timestamp>());
        expect(map.containsKey('role'), isFalse);

        final restored = UserModel.fromMap(map);
        expect(restored, equals(user));
      },
    );

    test('throws on empty or missing required fields', () {
      expect(
        () => UserModel(
          uid: '   ',
          displayName: 'Camelia',
          email: 'camelia@example.com',
          createdAt: createdAt,
          updatedAt: updatedAt,
        ),
        throwsArgumentError,
      );

      expect(
        () => UserModel.fromMap(<String, dynamic>{
          'uid': 'user-123',
          'displayName': 'Camelia',
          'createdAt': Timestamp.fromDate(createdAt),
          'updatedAt': Timestamp.fromDate(updatedAt),
        }),
        throwsFormatException,
      );

      expect(
        () => UserModel.fromMap(<String, dynamic>{
          'uid': 'user-123',
          'displayName': 'Camelia',
          'email': 'camelia@example.com',
          'createdAt': 'not-a-timestamp',
          'updatedAt': Timestamp.fromDate(updatedAt),
        }),
        throwsFormatException,
      );
    });
  });

  group('AreaModel', () {
    AreaModel buildValidArea({
      String? id = 'area-1',
      double latitude = 30.0444,
      double longitude = 31.2357,
      int totalSpaces = 40,
      int hourlyRateMinorUnits = 2500,
      String currency = AreaModel.defaultCurrency,
      ParkingAreaStatus status = ParkingAreaStatus.active,
    }) {
      return AreaModel(
        id: id,
        name: 'Tahrir Garage',
        address: 'Downtown Cairo, Egypt',
        latitude: latitude,
        longitude: longitude,
        geohash: 'stq4s3x',
        totalSpaces: totalSpaces,
        hourlyRateMinorUnits: hourlyRateMinorUnits,
        currency: currency,
        status: status,
        ownerAdminId: 'admin-1',
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
    }

    test('defaults currency to EGP and omits availableSpaces in toMap', () {
      final area = buildValidArea();

      expect(area.currency, 'EGP');
      final map = area.toMap();
      expect(map['currency'], 'EGP');
      expect(map['status'], 'active');
      expect(map['hourlyRateMinorUnits'], 2500);
      expect(map['createdAt'], isA<Timestamp>());
      expect(map['updatedAt'], isA<Timestamp>());
      expect(map.containsKey('availableSpaces'), isFalse);
      expect(map.containsKey('id'), isFalse);

      final restored = AreaModel.fromMap(map, id: 'area-1');
      expect(restored, equals(area));
    });

    test('defaults currency to EGP when omitted or null in fromMap', () {
      final map = buildValidArea(id: null).toMap()..remove('currency');
      final restored = AreaModel.fromMap(map);
      expect(restored.currency, 'EGP');

      final nullCurrencyMap = buildValidArea(id: null).toMap()
        ..['currency'] = null;
      expect(AreaModel.fromMap(nullCurrencyMap).currency, 'EGP');
    });

    test('serializes and parses all ParkingAreaStatus enum values', () {
      for (final status in ParkingAreaStatus.values) {
        final map = buildValidArea(status: status).toMap();
        expect(map['status'], status.name);
        expect(AreaModel.fromMap(map, id: 'area-1').status, status);
      }

      final invalidStatusMap = buildValidArea().toMap()..['status'] = 'closed';
      expect(() => AreaModel.fromMap(invalidStatusMap), throwsFormatException);
    });

    test('rejects invalid geographic coordinates', () {
      expect(() => buildValidArea(latitude: -90.1), throwsArgumentError);
      expect(() => buildValidArea(latitude: 90.1), throwsArgumentError);
      expect(() => buildValidArea(latitude: double.nan), throwsArgumentError);
      expect(() => buildValidArea(longitude: -180.1), throwsArgumentError);
      expect(() => buildValidArea(longitude: 180.1), throwsArgumentError);
      expect(
        () => buildValidArea(longitude: double.infinity),
        throwsArgumentError,
      );

      final badLatMap = buildValidArea().toMap()..['latitude'] = 91.0;
      expect(() => AreaModel.fromMap(badLatMap), throwsFormatException);

      final badLngMap = buildValidArea().toMap()..['longitude'] = -181.0;
      expect(() => AreaModel.fromMap(badLngMap), throwsFormatException);
    });

    test('accepts boundary geographic coordinates', () {
      final minBounds = buildValidArea(latitude: -90.0, longitude: -180.0);
      final maxBounds = buildValidArea(latitude: 90.0, longitude: 180.0);

      expect(minBounds.latitude, -90.0);
      expect(maxBounds.longitude, 180.0);
    });

    test('rejects negative hourlyRateMinorUnits and totalSpaces', () {
      expect(
        () => buildValidArea(hourlyRateMinorUnits: -1),
        throwsArgumentError,
      );
      expect(() => buildValidArea(totalSpaces: -1), throwsArgumentError);

      final badRateMap = buildValidArea().toMap()
        ..['hourlyRateMinorUnits'] = -50;
      expect(() => AreaModel.fromMap(badRateMap), throwsFormatException);

      final floatRateMap = buildValidArea().toMap()
        ..['hourlyRateMinorUnits'] = 25.5;
      expect(() => AreaModel.fromMap(floatRateMap), throwsFormatException);
    });

    test('throws on missing or malformed required fields in fromMap', () {
      final missingName = buildValidArea().toMap()..remove('name');
      expect(() => AreaModel.fromMap(missingName), throwsFormatException);

      final emptyAddress = buildValidArea().toMap()..['address'] = '  ';
      expect(() => AreaModel.fromMap(emptyAddress), throwsFormatException);

      final badTotalSpaces = buildValidArea().toMap()..['totalSpaces'] = '40';
      expect(() => AreaModel.fromMap(badTotalSpaces), throwsFormatException);
    });
  });

  group('SpaceModel', () {
    test('constructs and round-trips through Firestore map', () {
      final space = SpaceModel(
        id: 'space-a1',
        spaceNumber: 'A-01',
        status: SpaceStatus.available,
        vehicleType: 'car',
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      final map = space.toMap();
      expect(map['spaceNumber'], 'A-01');
      expect(map['status'], 'available');
      expect(map['vehicleType'], 'car');
      expect(map['createdAt'], isA<Timestamp>());
      expect(map['updatedAt'], isA<Timestamp>());
      expect(map.containsKey('id'), isFalse);

      expect(SpaceModel.fromMap(map, id: 'space-a1'), equals(space));
    });

    test('serializes and parses all SpaceStatus enum values', () {
      for (final status in SpaceStatus.values) {
        final space = SpaceModel(
          spaceNumber: 'B-02',
          status: status,
          vehicleType: 'motorcycle',
          createdAt: createdAt,
          updatedAt: updatedAt,
        );
        final map = space.toMap();
        expect(map['status'], status.name);
        expect(SpaceModel.fromMap(map), equals(space));
      }

      expect(
        () => SpaceModel.fromMap(<String, dynamic>{
          'spaceNumber': 'A-01',
          'status': 'broken',
          'vehicleType': 'car',
          'createdAt': Timestamp.fromDate(createdAt),
          'updatedAt': Timestamp.fromDate(updatedAt),
        }),
        throwsFormatException,
      );
    });

    test('throws on empty or missing required fields', () {
      expect(
        () => SpaceModel(
          spaceNumber: '',
          status: SpaceStatus.available,
          vehicleType: 'car',
          createdAt: createdAt,
          updatedAt: updatedAt,
        ),
        throwsArgumentError,
      );

      expect(
        () => SpaceModel.fromMap(<String, dynamic>{
          'spaceNumber': 'A-01',
          'status': 'available',
          'createdAt': Timestamp.fromDate(createdAt),
          'updatedAt': Timestamp.fromDate(updatedAt),
        }),
        throwsFormatException,
      );
    });
  });

  group('ReservationModel', () {
    final startTime = DateTime.utc(2026, 12, 4, 9, 0);
    final endTime = DateTime.utc(2026, 12, 4, 11, 0);

    ReservationModel buildValidReservation({
      String? id = 'res-1',
      DateTime? start,
      DateTime? end,
      int totalPriceMinorUnits = 5000,
      String currency = ReservationModel.defaultCurrency,
      ReservationStatus status = ReservationStatus.pending,
    }) {
      return ReservationModel(
        id: id,
        driverId: 'driver-1',
        parkingAreaId: 'area-1',
        spaceId: 'space-1',
        startTime: start ?? startTime,
        endTime: end ?? endTime,
        totalPriceMinorUnits: totalPriceMinorUnits,
        currency: currency,
        status: status,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
    }

    test(
      'defaults currency to EGP and converts timestamps in toMap/fromMap',
      () {
        final reservation = buildValidReservation();
        expect(reservation.currency, 'EGP');

        final map = reservation.toMap();
        expect(map['startTime'], isA<Timestamp>());
        expect(map['endTime'], isA<Timestamp>());
        expect(map['createdAt'], isA<Timestamp>());
        expect(map['updatedAt'], isA<Timestamp>());
        expect(map['totalPriceMinorUnits'], 5000);
        expect(map['currency'], 'EGP');
        expect(map['status'], 'pending');

        expect(ReservationModel.fromMap(map, id: 'res-1'), equals(reservation));
      },
    );

    test('defaults currency to EGP when omitted in fromMap', () {
      final map = buildValidReservation(id: null).toMap()..remove('currency');
      expect(ReservationModel.fromMap(map).currency, 'EGP');
    });

    test('serializes and parses all ReservationStatus enum values', () {
      for (final status in ReservationStatus.values) {
        final map = buildValidReservation(status: status).toMap();
        expect(map['status'], status.name);
        expect(ReservationModel.fromMap(map, id: 'res-1').status, status);
      }

      final badStatusMap = buildValidReservation().toMap()
        ..['status'] = 'expired';
      expect(
        () => ReservationModel.fromMap(badStatusMap),
        throwsFormatException,
      );
    });

    test('rejects invalid reservation time intervals', () {
      expect(
        () => buildValidReservation(start: startTime, end: startTime),
        throwsArgumentError,
      );
      expect(
        () => buildValidReservation(start: endTime, end: startTime),
        throwsArgumentError,
      );

      final equalTimesMap = buildValidReservation().toMap()
        ..['endTime'] = Timestamp.fromDate(startTime);
      expect(
        () => ReservationModel.fromMap(equalTimesMap),
        throwsFormatException,
      );

      final reversedTimesMap = buildValidReservation().toMap()
        ..['startTime'] = Timestamp.fromDate(endTime)
        ..['endTime'] = Timestamp.fromDate(startTime);
      expect(
        () => ReservationModel.fromMap(reversedTimesMap),
        throwsFormatException,
      );
    });

    test('rejects negative totalPriceMinorUnits and malformed fields', () {
      expect(
        () => buildValidReservation(totalPriceMinorUnits: -1),
        throwsArgumentError,
      );

      final badPriceMap = buildValidReservation().toMap()
        ..['totalPriceMinorUnits'] = -100;
      expect(
        () => ReservationModel.fromMap(badPriceMap),
        throwsFormatException,
      );

      final missingDriverMap = buildValidReservation().toMap()
        ..remove('driverId');
      expect(
        () => ReservationModel.fromMap(missingDriverMap),
        throwsFormatException,
      );
    });
  });
}
