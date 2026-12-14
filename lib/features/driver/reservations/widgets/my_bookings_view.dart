import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/models/reservation_model.dart';
import '../../../../data/repositories/area_repository.dart';
import '../../../../data/repositories/reservation_repository.dart';
import '../../../../data/repositories/space_repository.dart';
import 'reservation_card.dart';

/// Driver Reservations view shown when the Bookings navigation tab is active.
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

class _MyBookingsViewState extends State<MyBookingsView> {
  bool _isLoading = true;
  bool _showUpcoming = true;
  String? _errorMessage;
  String? _cancellingId;
  List<ReservationModel> _reservations = const <ReservationModel>[];
  Map<String, AreaModel> _areasById = const <String, AreaModel>{};
  Map<String, String> _spaceNumbersByKey = const <String, String>{};

  @override
  void initState() {
    super.initState();
    unawaited(_loadReservations());
  }

  @override
  void didUpdateWidget(covariant MyBookingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.driverId != widget.driverId ||
        oldWidget.reservationRepository != widget.reservationRepository) {
      unawaited(_loadReservations());
    }
  }

  String _spaceLookupKey(String areaId, String spaceId) => '$areaId::$spaceId';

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
            child: const Text(
              'Yes, cancel',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await _cancelReservation(reservation);
  }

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
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Reservation cancelled.')));
      await _loadReservations();
    } on ReservationRepositoryException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Could not cancel reservation right now. Please try again.',
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _cancellingId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'My Bookings',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Track your upcoming and past reservations',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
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
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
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

    final nowUtc = DateTime.now().toUtc();
    final filtered = _reservations
        .where((r) {
          final status = r.effectiveStatus(now: nowUtc);
          final isUpcoming =
              status == ReservationStatus.confirmed ||
              status == ReservationStatus.pending;
          return _showUpcoming ? isUpcoming : !isUpcoming;
        })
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
        110,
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
