// One reservation card in My Bookings, ticket style.
// Display-only: MyBookingsView resolves the area name and space
// number and decides whether Cancel is offered; this card just
// presents them and reports the cancel tap. The dashed
// perforation line with side notches gives it the feel of a
// parking ticket stub.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/reservation_model.dart';

/// Ticket-style card for a single driver reservation: parking
/// name and location, status pill, big space code, date / time /
/// total columns, a perforated divider, then "Pay at parking"
/// with a Cancel action when [onCancel] is given (upcoming
/// bookings only). While cancelling, the action becomes a
/// spinner so it cannot be tapped twice.
class ReservationCard extends StatelessWidget {
  const ReservationCard({
    super.key,
    required this.reservation,
    required this.areaName,
    this.areaAddress,
    required this.spaceNumber,
    required this.isCancelling,
    this.displayStatus,
    this.onCancel,
  });

  final ReservationModel reservation;
  final String areaName;
  final String? areaAddress;
  final String spaceNumber;
  final bool isCancelling;
  final ReservationStatus? displayStatus;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    // A booking running right now (start <= now < end) shows a
    // green "Active" pill instead of its stored status, so the
    // driver can tell at a glance which reservation they are in.
    // Otherwise the effective status (a confirmed booking past its
    // end reads Completed) decides the pill.
    final badge =
        classifyBookingStatus(reservation, DateTime.now().toUtc()) ==
            BookingDisplayStatus.active
        ? (
            label: 'Active',
            fill: AppColors.successSoft,
            text: AppColors.success,
          )
        : _statusStyle(displayStatus ?? reservation.status);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: name + location on the left; status pill and
          // the big space code stacked on the right.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      areaName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleLarge?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if ((areaAddress ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            LucideIcons300.mapPin,
                            size: 13,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              areaAddress!.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 12.5,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badge.fill,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: badge.text,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          badge.label,
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: badge.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'SPACE',
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 9,
                      letterSpacing: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    spaceNumber,
                    style: textTheme.headlineSmall?.copyWith(
                      fontSize: 24,
                      height: 1.1,
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Date / time / total as three compact columns. Values
          // scale down instead of overflowing on narrow screens.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: _DetailColumn(
                  icon: LucideIcons300.calendar,
                  label: 'DATE',
                  value: BookingUtils.formatFullDate(reservation.startTime),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _DetailColumn(
                  icon: LucideIcons300.clock,
                  label: 'TIME',
                  value: BookingUtils.formatTimeRange12h(
                    reservation.startTime,
                    reservation.endTime,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: _DetailColumn(
                  icon: LucideIcons300.banknote,
                  label: 'TOTAL',
                  value: BookingUtils.formatEgp(
                    reservation.totalPriceMinorUnits,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Perforation: dashed line with a notch punched into
          // each card edge, like a tear-off ticket stub.
          const _Perforation(),
          const SizedBox(height: 6),
          // Footer: payment cue left, Cancel right when offered.
          Row(
            children: [
              const Icon(
                LucideIcons300.banknote,
                size: 15,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                'Pay at parking',
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              if (onCancel != null)
                TextButton(
                  onPressed: isCancelling ? null : onCancel,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: isCancelling
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          'Cancel',
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.error,
                          ),
                        ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Pill label and colors per stored/effective status: Confirmed
  /// green, Pending amber, Cancelled red, Completed grey.
  ({String label, Color fill, Color text}) _statusStyle(
    ReservationStatus status,
  ) {
    switch (status) {
      case ReservationStatus.confirmed:
        return (
          label: 'Confirmed',
          fill: AppColors.successSoft,
          text: AppColors.success,
        );
      case ReservationStatus.pending:
        return (
          label: 'Pending',
          fill: AppColors.warningSoft,
          text: AppColors.warning,
        );
      case ReservationStatus.cancelled:
        return (
          label: 'Cancelled',
          fill: AppColors.dangerSoft,
          text: AppColors.danger,
        );
      case ReservationStatus.completed:
        return (
          label: 'Completed',
          fill: AppColors.surfaceSubtle,
          text: AppColors.textSecondary,
        );
    }
  }
}

/// One compact detail column: small icon tile, tiny label, value.
/// The value shrinks to fit its column rather than wrapping or
/// overflowing, keeping the three columns on one line.
class _DetailColumn extends StatelessWidget {
  const _DetailColumn({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 15, color: AppColors.primary),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 9,
                  letterSpacing: 1,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Dashed perforation line with a semicircular notch on each
/// side. Notches are filled with the My Bookings background
/// (AppColors.surfaceLight) so they read as holes punched in
/// the card; they overflow the card padding into the list's
/// side margin, centred exactly on the card edge.
class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 16,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _DashedLinePainter()),
          ),
          // Card padding is 16 and the notch radius is 8, so
          // offsetting by -24 centres the circle on the edge.
          const Positioned(left: -24, top: 0, child: _Notch()),
          const Positioned(right: -24, top: 0, child: _Notch()),
        ],
      ),
    );
  }
}

/// One punched notch: background-coloured circle with the card
/// border colour as its outline.
class _Notch extends StatelessWidget {
  const _Notch();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
    );
  }
}

/// Paints a horizontal dashed line across the middle of its box.
class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1.2;
    const dashWidth = 5.0;
    const dashGap = 4.0;
    final y = size.height / 2;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + dashWidth).clamp(0, size.width), y),
        paint,
      );
      x += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) => false;
}
