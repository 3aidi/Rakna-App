import 'dart:math' as math;

import '../../data/models/reservation_model.dart';
import '../../data/repositories/space_repository.dart';

/// Shared reservation lookup and driver identity formatting helpers used across
/// Admin Overview and Admin Reservations screens.
class AdminReservationHelpers {
  AdminReservationHelpers._();

  /// Loads a `{areaId: {spaceId: spaceNumber}}` lookup map for all unique
  /// parking areas referenced by [reservations].
  static Future<Map<String, Map<String, String>>> loadSpaceNumbersFor(
    List<ReservationModel> reservations, {
    required SpaceRepository spaceRepository,
  }) async {
    final uniqueAreaIds = reservations
        .map((r) => r.parkingAreaId)
        .toSet()
        .toList(growable: false);
    if (uniqueAreaIds.isEmpty) {
      return const <String, Map<String, String>>{};
    }

    final lookup = <String, Map<String, String>>{};
    await Future.wait(
      uniqueAreaIds.map((areaId) async {
        try {
          final spaces = await spaceRepository.getSpacesForArea(areaId);
          lookup[areaId] = <String, String>{
            for (final space in spaces)
              if (space.id != null) space.id!: space.spaceNumber,
          };
        } catch (_) {
          // Best-effort lookup; falls back to shortened space ID in the table.
        }
      }),
    );
    return lookup;
  }

  /// Truncates [value] (trimmed) to at most 6 characters.
  static String shortId(String value) {
    final trimmed = value.trim();
    if (trimmed.length <= 6) return trimmed;
    return trimmed.substring(0, 6);
  }

  /// Derives 1–2 uppercase avatar initials from [name], falling back to the
  /// local part of [email] or [fallback].
  static String initialsFromName(
    String name,
    String email, {
    String fallback = 'DR',
  }) {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty && !trimmed.contains('@')) {
      final parts = trimmed
          .split(RegExp(r'\s+'))
          .where((part) => part.isNotEmpty)
          .toList(growable: false);
      if (parts.length >= 2) {
        return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
      }
      if (parts.isNotEmpty) {
        return parts.first
            .substring(0, math.min(2, parts.first.length))
            .toUpperCase();
      }
    }
    final clean = email.split('@').first.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (clean.length >= 2) return clean.substring(0, 2).toUpperCase();
    if (clean.length == 1) return clean.toUpperCase();
    return fallback;
  }

  /// Derives 2 uppercase alphanumeric avatar initials from [uid], or `'DR'`.
  static String initialsFromUid(String uid) {
    final clean = uid.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (clean.length >= 2) return clean.substring(0, 2).toUpperCase();
    return 'DR';
  }
}
