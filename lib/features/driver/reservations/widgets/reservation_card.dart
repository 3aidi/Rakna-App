// One reservation card in My Bookings, ticket style.
// Display-only: MyBookingsView resolves the area name and space
// number and decides whether Cancel is offered; this card just
// presents them and reports the cancel tap. The ticketcher
// package cuts the side notches and draws the dashed
// perforation, giving it the feel of a parking ticket stub.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ticketcher/ticketcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/reservation_model.dart';

/// Ticket-style card for a single driver reservation: parking
/// name and location, big space code, date / time / total
/// columns, a perforated divider, then "Pay at parking" with a
/// Cancel action when [onCancel] is given (upcoming bookings
/// only). The status pill sits top-right above the space code,
/// except Completed/Cancelled bookings, where it moves to the
/// stub's bottom-right in place of Cancel. While cancelling, the action becomes a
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

    // Terminal past states (Completed / Cancelled) have no
    // Cancel action, so their pill sits bottom-right in the
    // stub where Cancel would be, and the header keeps only
    // the space code. Confirmed/Pending (cancellable) and
    // Active (running) keep the pill top-right as before.
    final effectiveStatus = displayStatus ?? reservation.status;
    final pillInStub =
        effectiveStatus == ReservationStatus.completed ||
        effectiveStatus == ReservationStatus.cancelled;
    final statusPill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
    );

    // Two ticket sections: details on top, payment/cancel
    // stub below. Ticketcher cuts the notches and draws the
    // dashed perforation at the boundary between them.
    return Ticketcher(
      notchRadius: 8,
      decoration: TicketcherDecoration(
        backgroundColor: Colors.white,
        borderRadius: const TicketRadius(radius: 20),
        border: Border.all(color: AppColors.border),
        divider: TicketDivider.dashed(color: AppColors.border),
        shadows: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      sections: [
        Section(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
          // Header: name + location on the left; status pill
          // (unless it moved to the stub) and the big space
          // code stacked on the right.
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
                  if (!pillInStub) ...[
                    statusPill,
                    const SizedBox(height: 4),
                  ],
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
            ],
          ),
        ),
        // Stub section: payment cue left; right side is Cancel
        // when offered, or the status pill for Completed /
        // Cancelled bookings.
        Section(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Row(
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
              if (pillInStub) statusPill,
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
        ),
      ],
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
