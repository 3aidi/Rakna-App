// My Bookings tab: the driver's reservations, Upcoming and Past.
// Loads reservations through ReservationRepository, then resolves
// each area's name/address and space number for display. Cancel
// goes through the repository, which releases the space; this
// view only confirms with the driver and refreshes the list.
import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/models/reservation_model.dart';
import '../../../../data/repositories/area_repository.dart';
import '../../../../data/repositories/reservation_repository.dart';
import '../../../../data/repositories/space_repository.dart';
import 'reservation_card.dart';

/// Driver Reservations view shown when the Bookings navigation tab is active.
/// Shown over the map when the Bookings tab is active. The driver
/// sees reservation cards (area, space, date/time, total, status
/// pill), can switch Upcoming/Past, refresh, cancel an upcoming
/// booking, or jump to Explore from the empty state.
class MyBookingsView extends StatefulWidget {
  const MyBookingsView({
    super.key,
    required this.reservationRepository,
    required this.areaRepository,
    required this.spaceRepository,
    required this.driverId,
    required this.onExplorePressed,
  });

  final ReservationRepository reservationRepository;
  final AreaRepository areaRepository;
  final SpaceRepository spaceRepository;
  final String? driverId;
  final VoidCallback onExplorePressed;

  @override
  State<MyBookingsView> createState() => _MyBookingsViewState();
}

/// Loaded reservations plus lookup maps for area details and space
/// numbers, the Upcoming/Past toggle, and loading/error/cancelling
/// flags. Reservations store ids only, hence the lookups.
class _MyBookingsViewState extends State<MyBookingsView> {
  bool _isLoading = true;
  bool _showUpcoming = true;
  String? _errorMessage;
  String? _cancellingId;
  List<ReservationModel> _reservations = const <ReservationModel>[];
  Map<String, AreaModel> _areasById = const <String, AreaModel>{};
  Map<String, String> _spaceNumbersByKey = const <String, String>{};

  /// Starts the first load as soon as the tab is built.
  @override
  void initState() {
    super.initState();
    unawaited(_loadReservations());
  }

  /// Reloads if the driver or repository instance changes, so the
  /// list can never show another account's bookings.
  @override
  void didUpdateWidget(covariant MyBookingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.driverId != widget.driverId ||
        oldWidget.reservationRepository != widget.reservationRepository) {
      unawaited(_loadReservations());
    }
  }

  /// Space ids are only unique inside their area, so the lookup
  /// key pairs area id with space id.
  String _spaceLookupKey(String areaId, String spaceId) => '$areaId::$spaceId';

  /// Fetches the driver's reservations, then loads each referenced
  /// area and its spaces in parallel to resolve names and space
  /// numbers. A failed area/space lookup degrades to showing ids
  /// instead of failing the whole list; only the reservations
  /// fetch itself can put the tab into its error state.
  Future<void> _loadReservations() async {
    final driverId = widget.driverId?.trim() ?? '';
    if (driverId.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = null;
        _reservations = const <ReservationModel>[];
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await widget.reservationRepository.getDriverReservations(
        driverId,
      );
      final uniqueAreaIds = list.map((r) => r.parkingAreaId).toSet();

      final areas = <String, AreaModel>{};
      final spaceNumbers = <String, String>{};

      await Future.wait(
        uniqueAreaIds.map((areaId) async {
          try {
            final area = await widget.areaRepository.getAreaById(areaId);
            if (area != null) {
              areas[areaId] = area;
            }
          } catch (_) {
            // Fall back to areaId when area metadata cannot be loaded.
          }

          try {
            final spaces = await widget.spaceRepository.getSpacesForArea(
              areaId,
            );
            for (final space in spaces) {
              if (space.id != null) {
                spaceNumbers[_spaceLookupKey(areaId, space.id!)] =
                    space.spaceNumber;
              }
            }
          } catch (_) {
            // Fall back to spaceId when space list cannot be loaded.
          }
        }),
      );

      if (!mounted) return;
      setState(() {
        _reservations = list;
        _areasById = areas;
        _spaceNumbersByKey = spaceNumbers;
        _isLoading = false;
      });
    } on ReservationRepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not load your bookings right now.';
        _isLoading = false;
      });
    }
  }

  /// Cancel entry point from a card: confirms with the driver
  /// first (cancelling releases the space for others), then runs
  /// the cancel. Guards against missing ids and double-cancels.
  Future<void> _confirmAndCancelReservation(
    ReservationModel reservation,
  ) async {
    if (reservation.id == null ||
        (widget.driverId?.trim().isEmpty ?? true) ||
        _cancellingId != null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Reservation?'),
        content: const Text(
          'Are you sure you want to cancel this reservation? Your reserved space will be released.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Yes, cancel',
              style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                    color: Theme.of(dialogContext).colorScheme.error,
                  ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await _cancelReservation(reservation);
  }

  /// Cancels through the repository, toasts the outcome, and
  /// reloads so the card moves to Past as Cancelled. The cancelling
  /// id spins that card's button and blocks a second cancel.
  Future<void> _cancelReservation(ReservationModel reservation) async {
    final reservationId = reservation.id;
    final driverId = widget.driverId?.trim() ?? '';
    if (reservationId == null || driverId.isEmpty || _cancellingId != null) {
      return;
    }

    setState(() => _cancellingId = reservationId);
    try {
      await widget.reservationRepository.cancelReservation(
        reservationId: reservationId,
        driverId: driverId,
      );
      if (!mounted) return;
      showToast(context, 'Reservation cancelled.', ToastType.success);
      await _loadReservations();
    } on ReservationRepositoryException catch (e) {
      if (!mounted) return;
      showToast(context, e.message, ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showToast(
        context,
        'Could not cancel reservation right now. Please try again.',
        ToastType.error,
      );
    } finally {
      if (mounted) {
        setState(() => _cancellingId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      bottom: false,
      child: Container(
        color: AppColors.surfaceLight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'My Bookings',
                          style: textTheme.headlineMedium,
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Track your upcoming and past reservations',
                          style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isLoading ? null : _loadReservations,
                    icon: const Icon(
                      LucideIcons300.refreshCw,
                      size: 19,
                      color: AppColors.primary,
                    ),
                    tooltip: 'Refresh bookings',
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.surfaceSubtle),
            if (!_isLoading &&
                _errorMessage == null &&
                _reservations.isNotEmpty)
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment<bool>(value: true, label: Text('Upcoming')),
                    ButtonSegment<bool>(value: false, label: Text('Past')),
                  ],
                  selected: {_showUpcoming},
                  onSelectionChanged: (selection) =>
                      setState(() => _showUpcoming = selection.first),
                ),
              ),
            const Divider(height: 1, color: AppColors.surfaceSubtle),
            Expanded(child: _buildBody(context)),
          ],
        ),
      ),
    );
  }

  /// Picks the tab body by state: loading, error with Retry,
  /// no bookings at all (with Explore shortcut), none in the
  /// selected Upcoming/Past filter, else the card list.
  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const StatusLoadingView();
    }

    if (_errorMessage != null) {
      return StatusErrorView(
        message: _errorMessage!,
        onRetry: _loadReservations,
        padding: const EdgeInsets.all(24),
      );
    }

    if (_reservations.isEmpty) {
      return StatusEmptyView(
        icon: LucideIcons300.ticket,
        title: 'No bookings yet',
        subtitle:
            'Pick a parking area on the Explore map to reserve your spot.',
        actionLabel: 'Explore Parking',
        onAction: widget.onExplorePressed,
        padding: const EdgeInsets.all(24),
      );
    }

    // Upcoming vs Past splits on effective status: pending and
    // confirmed bookings that have not ended count as upcoming,
    // completed and cancelled as past. Times compare in UTC,
    // matching how reservations are stored.
    final nowUtc = DateTime.now().toUtc();
    final filtered = _reservations
        .where(
          (r) =>
              _showUpcoming ==
              BookingUtils.reservationBlocksAvailability(
                r.effectiveStatus(now: nowUtc),
              ),
        )
        .toList(growable: false);

    if (filtered.isEmpty) {
      return StatusEmptyView(
        icon: LucideIcons300.calendar,
        title: _showUpcoming ? 'No upcoming bookings' : 'No past bookings',
        subtitle: _showUpcoming
            ? 'Reserve a parking spot on Explore when you need one.'
            : 'Completed and cancelled reservations will show up here.',
        padding: const EdgeInsets.all(24),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacingMd,
        16,
        AppDimensions.spacingMd,
        AppDimensions.spacingLg,
      ),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final reservation = filtered[index];
        final area = _areasById[reservation.parkingAreaId];
        final spaceNumber =
            _spaceNumbersByKey[_spaceLookupKey(
              reservation.parkingAreaId,
              reservation.spaceId,
            )] ??
            reservation.spaceId;
        // Cancel is offered only before the start time and only
        // while the booking still blocks the space (pending or
        // confirmed); a running or finished booking cannot cancel.
        final canCancel =
            BookingUtils.reservationBlocksAvailability(reservation.status) &&
            reservation.startTime.isAfter(nowUtc);
        final isCancelling = _cancellingId == reservation.id;

        return ReservationCard(
          reservation: reservation,
          areaName: area?.name ?? 'Parking area details unavailable',
          areaAddress: area?.address,
          spaceNumber: spaceNumber,
          isCancelling: isCancelling,
          displayStatus: reservation.effectiveStatus(now: nowUtc),
          onCancel: canCancel
              ? () => _confirmAndCancelReservation(reservation)
              : null,
        );
      },
    );
  }
}
