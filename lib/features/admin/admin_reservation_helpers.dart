// Shared reservation display logic for the admin web dashboard.
//
// Firestore reservations store only IDs (driver, area, space), so this file
// joins them with area names, space numbers, and driver profiles into
// ready-to-render rows, and owns the search state both admin screens share.
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/area_model.dart';
import '../../data/models/reservation_model.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/space_repository.dart';
import 'widgets/booking_status_pill.dart';

/// One reservation plus every label the admin tables need to display it.
///
/// Built once per load by [AdminReservationHelpers.buildItems] so the table
/// widgets stay dumb: they render fields, they never look anything up.
/// Enriched reservation item rendered in Admin Overview and Reservations tables.
class AdminReservationItem {
  const AdminReservationItem({
    required this.reservation,
    required this.areaName,
    required this.spaceNumber,
    required this.driverName,
    required this.driverEmail,
    required this.driverInitials,
    required this.displayStatus,
  });

  final ReservationModel reservation;
  final String areaName;
  final String spaceNumber;
  final String driverName;
  final String driverEmail;
  final String driverInitials;
  /// Derived from the reservation times at load, not stored in Firestore:
  /// Active = running now, Upcoming = starts later, Completed = already
  /// ended, Cancelled = cancelled by the driver.
  final BookingDisplayStatus displayStatus;

  /// Case-insensitive match of normalized [query] (trimmed, lower-cased)
  /// against the searchable fields. The Overview search also matches the
  /// display-status name; the Reservations search does not.
  bool matchesSearch(String query, {bool includeStatus = false}) =>
      query.isEmpty ||
      driverName.toLowerCase().contains(query) ||
      driverEmail.toLowerCase().contains(query) ||
      areaName.toLowerCase().contains(query) ||
      spaceNumber.toLowerCase().contains(query) ||
      (includeStatus && displayStatus.name.contains(query));
}

/// Stateless helpers (all static) shared by the Overview and Reservations
/// screens so both tables enrich and format reservations identically.
/// Shared reservation lookup and formatting helpers used across Admin screens.
class AdminReservationHelpers {
  AdminReservationHelpers._();

  /// Fetches the space-number lookup for every area the reservations touch.
  ///
  /// Reservations store a space document ID, but the admin reads labels like
  /// "A03", so each unique area's spaces are loaded once, in parallel.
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

  /// Joins raw reservations with their area, space, and driver labels.
  ///
  /// Every lookup has a fallback ("Unknown area", shortened ID, generated
  /// driver label) so a deleted area or missing profile never breaks a row.
  /// [currentUser] covers bookings made by the signed-in admin themself,
  /// who may have no driver profile document.
  /// Enriches [reservations] with area names, space numbers, driver profiles,
  /// and display status relative to [nowUtc].
  static List<AdminReservationItem> buildItems({
    required List<ReservationModel> reservations,
    required Map<String, AreaModel> areasById,
    required Map<String, Map<String, String>> spaceNumbersByArea,
    required Map<String, UserModel> driversById,
    required DateTime nowUtc,
    User? currentUser,
  }) {
    return reservations
        .map((reservation) {
          final areaName =
              areasById[reservation.parkingAreaId]?.name ?? 'Unknown area';
          final spaceNumber =
              spaceNumbersByArea[reservation.parkingAreaId]?[reservation
                  .spaceId] ??
              shortId(reservation.spaceId);
          final profile = driversById[reservation.driverId];
          final isCurrentUser =
              currentUser != null && reservation.driverId == currentUser.uid;

          final String driverName;
          final String driverEmail;
          final String initials;
          // Fallback chain: stored driver profile, then the signed-in
          // admin's own Auth identity, then a label derived from the UID.
          if (profile != null) {
            driverName = profile.displayName;
            driverEmail = profile.email;
            initials = initialsFromName(profile.displayName, profile.email);
          } else if (isCurrentUser) {
            final name = currentUser.displayName?.trim() ?? '';
            driverName = name.isNotEmpty ? name : 'Admin';
            driverEmail = currentUser.email ?? reservation.driverId;
            initials = initialsFromName(name, currentUser.email ?? '', fallback: 'AD');
          } else {
            driverName = 'Driver ${shortId(reservation.driverId)}';
            driverEmail = reservation.driverId;
            initials = initialsFromUid(reservation.driverId);
          }

          return AdminReservationItem(
            reservation: reservation,
            areaName: areaName,
            spaceNumber: spaceNumber,
            driverName: driverName,
            driverEmail: driverEmail,
            driverInitials: initials,
            displayStatus: classifyBookingStatus(reservation, nowUtc),
          );
        })
        .toList(growable: false);
  }

  /// Truncates [value] (trimmed) to at most 6 characters.
  static String shortId(String value) {
    final trimmed = value.trim();
    if (trimmed.length <= 6) return trimmed;
    return trimmed.substring(0, 6);
  }

  /// Avatar initials, since drivers have no profile photos in Rakna.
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
    final clean = email
        .split('@')
        .first
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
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

/// Search-box state shared by the Overview and Reservations screens.
///
/// Shared search state for the Admin Overview and Reservations screens:
/// owns the controller and the normalized (trimmed, lower-cased) query
/// both screens filter their rows by.
mixin AdminSearchQuery<T extends StatefulWidget> on State<T> {
  final searchController = TextEditingController();
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    searchController.addListener(_handleSearchChanged);
  }

  @override
  void dispose() {
    searchController
      ..removeListener(_handleSearchChanged)
      ..dispose();
    super.dispose();
  }

  /// Normalizes the query once here so row matching stays a plain
  /// `contains` check, and skips rebuilds when nothing actually changed.
  void _handleSearchChanged() {
    final next = searchController.text.trim().toLowerCase();
    if (next == searchQuery) return;
    setState(() => searchQuery = next);
  }
}
