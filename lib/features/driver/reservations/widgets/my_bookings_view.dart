import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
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
    this.onExplorePressed,
    this.currentTime,
  });

  final ReservationRepository reservationRepository;
  final AreaRepository areaRepository;
  final SpaceRepository spaceRepository;
  final String? driverId;
  final VoidCallback? onExplorePressed;

  /// Optional clock override for deterministic widget tests.
  final DateTime? currentTime;

  @override
  State<MyBookingsView> createState() => _MyBookingsViewState();
}

class _MyBookingsViewState extends State<MyBookingsView> {
  bool _isLoading = true;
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

  DateTime _currentUtcTime() => (widget.currentTime ?? DateTime.now()).toUtc();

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
                color: Color(0xFFDC2626),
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
        key: const Key('my_bookings_view'),
        color: const Color(0xFFF9FAFB),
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
                    key: const Key('my_bookings_refresh_button'),
                    onPressed: _isLoading ? null : _loadReservations,
                    icon: const Icon(Icons.refresh, color: AppColors.primary),
                    tooltip: 'Refresh bookings',
                  ),
                ],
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
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadReservations,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text(AppStrings.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (_reservations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.confirmation_number_outlined,
                  size: 30,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'No bookings yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pick a parking area on the Explore map to reserve your spot.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              if (widget.onExplorePressed != null) ...[
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: widget.onExplorePressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Explore Parking'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacingMd,
        16,
        AppDimensions.spacingMd,
        110,
      ),
      itemCount: _reservations.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final reservation = _reservations[index];
        final area = _areasById[reservation.parkingAreaId];
        final spaceNumber =
            _spaceNumbersByKey[_spaceLookupKey(
              reservation.parkingAreaId,
              reservation.spaceId,
            )] ??
            reservation.spaceId;
        final nowUtc = _currentUtcTime();
        final canCancel =
            BookingUtils.reservationBlocksAvailability(reservation.status) &&
            reservation.startTime.isAfter(nowUtc);
        final isCancelling = _cancellingId == reservation.id;

        return ReservationCard(
          reservation: reservation,
          areaName: area?.name ?? 'Parking area details unavailable',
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
