import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../widgets/booking_status_pill.dart';
import 'reservations_table_card.dart';

/// Slide-over read-only reservation detail drawer (360px wide, full height)
/// rendered over a dismissible scrim with Escape-key support.
class ReservationDetailDrawer extends StatelessWidget {
  const ReservationDetailDrawer({
    super.key,
    required this.item,
    required this.otherDriverBookings,
    required this.onClose,
  });

  static const double drawerWidth = 360.0;

  final AdminReservationItem item;
  final List<AdminReservationItem> otherDriverBookings;
  final VoidCallback onClose;

  String _shortReservationId(String? id) {
    final trimmed = id?.trim() ?? '';
    if (trimmed.isEmpty) return 'UNKNOWN';
    final upper = trimmed.toUpperCase();
    return upper.length <= 8 ? upper : upper.substring(0, 8);
  }

  String _formatDuration(DateTime start, DateTime end) {
    final minutes = end.difference(start).inMinutes;
    if (minutes <= 0) return '—';
    final hours = minutes ~/ 60;
    final rem = minutes % 60;
    if (rem == 0) {
      return BookingUtils.formatDuration(hours);
    }
    if (hours == 0) return '${rem}m';
    return '${hours}h ${rem}m';
  }

  String _formatHourlyRate() {
    final area = item.area;
    if (area != null) {
      return '${BookingUtils.formatEgp(area.hourlyRateMinorUnits)} / hour';
    }
    final hours = item.reservation.endTime
        .difference(item.reservation.startTime)
        .inHours;
    if (hours > 0) {
      final derived = (item.reservation.totalPriceMinorUnits / hours).round();
      return '${BookingUtils.formatEgp(derived)} / hour';
    }
    return '—';
  }

  String _formatAmountOnly(int minorUnits) {
    final formatted = BookingUtils.formatEgp(minorUnits);
    return formatted.startsWith('EGP ') ? formatted.substring(4) : formatted;
  }

  @override
  Widget build(BuildContext context) {
    final reservation = item.reservation;
    final bookedText =
        '${BookingUtils.formatShortDate(reservation.createdAt)} · '
        '${BookingUtils.formatTime24h(reservation.createdAt)}';

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): onClose,
      },
      child: Focus(
        autofocus: true,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
                child: ColoredBox(color: Colors.black.withValues(alpha: 0.18)),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TweenAnimationBuilder<Offset>(
                tween: Tween<Offset>(
                  begin: const Offset(1, 0),
                  end: Offset.zero,
                ),
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                builder: (context, offset, child) =>
                    FractionalTranslation(translation: offset, child: child),
                child: Material(
                  color: Colors.white,
                  elevation: 12,
                  shadowColor: Colors.black26,
                  child: Container(
                    width: drawerWidth,
                    height: double.infinity,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        left: BorderSide(color: AppColors.cardBorder),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Reservation #${_shortReservationId(reservation.id)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: onClose,
                                tooltip: 'Close',
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: AppColors.cardBorder),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: const BoxDecoration(
                                        color: AppColors.primaryTint,
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        item.driverInitials,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.driverName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            item.driverEmail,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    BookingStatusPill(
                                      status: item.displayStatus,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _DetailTile(
                                        label: 'AREA',
                                        value: item.areaName,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _DetailTile(
                                        label: 'SPACE',
                                        value: item.spaceNumber,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _DetailTile(
                                        label: 'DATE',
                                        value: BookingUtils.formatShortDate(
                                          reservation.startTime,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _DetailTile(
                                        label: 'DURATION',
                                        value: _formatDuration(
                                          reservation.startTime,
                                          reservation.endTime,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                _DetailInfoRow(
                                  label: 'Time',
                                  value: BookingUtils.formatTimeRange(
                                    reservation.startTime,
                                    reservation.endTime,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _DetailInfoRow(
                                  label: 'Booked',
                                  value: bookedText,
                                ),
                                const SizedBox(height: 10),
                                _DetailInfoRow(
                                  label: 'Rate',
                                  value: _formatHourlyRate(),
                                ),
                                const SizedBox(height: 10),
                                const _DetailInfoRow(
                                  label: 'Payment',
                                  value: 'Pay at parking',
                                ),
                                const SizedBox(height: 16),
                                const Divider(
                                  height: 1,
                                  color: AppColors.cardBorder,
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    const Text(
                                      'Total',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      _formatAmountOnly(
                                        reservation.totalPriceMinorUnits,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Text(
                                      'EGP',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceLight,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'OTHER BOOKINGS BY THIS DRIVER',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.4,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      if (otherDriverBookings.isEmpty)
                                        const Text(
                                          'No other bookings by this driver.',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.textSecondary,
                                          ),
                                        )
                                      else
                                        for (
                                          var i = 0;
                                          i < otherDriverBookings.length;
                                          i++
                                        ) ...[
                                          if (i > 0)
                                            const Divider(
                                              height: 16,
                                              color: AppColors.cardBorder,
                                            ),
                                          _OtherBookingRow(
                                            booking: otherDriverBookings[i],
                                          ),
                                        ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 1, color: AppColors.cardBorder),
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(
                                  Icons.info_outline_rounded,
                                  size: 15,
                                  color: AppColors.textHint,
                                ),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Read-only. Reservations cannot be cancelled or edited from the admin app.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _OtherBookingRow extends StatelessWidget {
  const _OtherBookingRow({required this.booking});

  final AdminReservationItem booking;

  @override
  Widget build(BuildContext context) {
    final res = booking.reservation;
    return Row(
      children: [
        Text(
          BookingUtils.formatShortDate(res.startTime),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '${booking.areaName} · ${booking.spaceNumber}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          BookingUtils.formatEgp(res.totalPriceMinorUnits),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textBody,
          ),
        ),
      ],
    );
  }
}
