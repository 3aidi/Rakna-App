// Small floating pieces over the Explore map: the status banner
// under the search bar and the current-location dot.
// Display-only; HomeScreen decides which state applies and the
// map view places the dot.
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';

/// Floating status pill banner displayed below the Home search bar for loading,
/// empty, and area-error states.
/// One pill at a time, in priority order: loading areas, load
/// failed (with Retry), or loaded but no active areas exist. When
/// areas are on the map it renders nothing and the pins speak for
/// themselves. The empty message waits for the first load to finish
/// so it never flashes before data arrives.
class HomeStatusBanner extends StatelessWidget {
  const HomeStatusBanner({
    super.key,
    required this.isLoadingAreas,
    required this.hasLoadedOnce,
    required this.hasAreas,
    required this.areasError,
    required this.onRetryAreas,
  });

  final bool isLoadingAreas;
  final bool hasLoadedOnce;
  final bool hasAreas;
  final String? areasError;
  final VoidCallback onRetryAreas;

  @override
  Widget build(BuildContext context) {
    if (isLoadingAreas) {
      return const Center(
        child: _StatusPill(
          icon: Icons.sync,
          message: AppStrings.loadingParkingAreas,
        ),
      );
    }

    if (areasError != null) {
      return Center(
        child: _StatusPill(
          icon: Icons.error_outline,
          iconColor: AppColors.danger,
          message: areasError!,
          actionLabel: AppStrings.retry,
          onAction: onRetryAreas,
        ),
      );
    }

    if (hasLoadedOnce && !hasAreas) {
      return const Center(
        child: _StatusPill(
          icon: Icons.local_parking_outlined,
          message: AppStrings.noActiveParkingAreas,
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

/// The shared pill look: icon, message, and an optional tappable
/// action label (Retry on the error state).
class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.message,
    this.iconColor = AppColors.primary,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: Colors.white,
      elevation: 2,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                message,
                style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onAction,
                child: Text(
                  actionLabel!,
                  style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold, color: colors.primary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Blue dot marker showing the driver's resolved GPS position on the map.
/// Blue dot with a soft halo, placed by HomeMapView at the GPS
/// position HomeScreen resolved; purely a marker, not a button.
class CurrentLocationMarker extends StatelessWidget {
  const CurrentLocationMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.22),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: AppColors.locationBlue,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
        ),
      ),
    );
  }
}
