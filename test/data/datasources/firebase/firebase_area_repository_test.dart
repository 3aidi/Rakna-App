import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/data/datasources/firebase/firebase_area_repository.dart';
import 'package:smart_parking/data/repositories/area_repository.dart';

void main() {
  const bounds = GeoViewportBounds(
    south: 28.20,
    west: 33.60,
    north: 28.30,
    east: 33.70,
  );

  Future<String> expectMappedMessage(Object error) async {
    final repo = FirebaseAreaRepository(
      queryRange: (_) => Future<List<RawAreaDocument>>.error(error),
    );
    try {
      await repo.getActiveAreasInBounds(bounds);
      fail('Expected AreaRepositoryException');
    } on AreaRepositoryException catch (e) {
      return e.message;
    }
  }

  test('maps explicit Firestore FirebaseException codes cleanly', () async {
    expect(
      await expectMappedMessage(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'unavailable',
          message: 'raw sdk unavailable',
        ),
      ),
      'Cannot reach parking service right now. Check your connection and try again.',
    );

    expect(
      await expectMappedMessage(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'deadline-exceeded',
          message: 'raw deadline',
        ),
      ),
      'Loading parking areas timed out. Please try again.',
    );

    expect(
      await expectMappedMessage(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'raw permission error',
        ),
      ),
      'You do not have permission to view parking areas.',
    );

    expect(
      await expectMappedMessage(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'unauthenticated',
          message: 'raw unauth',
        ),
      ),
      'Please sign in again to view parking areas.',
    );

    expect(
      await expectMappedMessage(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'failed-precondition',
          message: 'raw index required',
        ),
      ),
      'Parking query requires a Firestore index on parking_areas (status, geohash).',
    );

    expect(
      await expectMappedMessage(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'internal',
          message: 'internal details should stay hidden',
        ),
      ),
      'Could not load parking areas right now.',
    );

    expect(
      await expectMappedMessage(TimeoutException('timed out')),
      'Loading parking areas timed out. Please try again.',
    );
  });
}
