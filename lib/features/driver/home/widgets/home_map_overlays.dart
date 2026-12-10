import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';

/// Floating status pill banner displayed below the Home search bar for loading,
/// empty, area-error, and OpenStreetMap tile-error states.
class HomeStatusBanner extends StatelessWidget {
  const HomeStatusBanner({
    super.key,
    required this.isLoadingAreas,
    required this.hasLoadedOnce,
    required this.hasAreas,
    required this.areasError,
    required this.tileErrorMessage,
    required this.onRetryAreas,
    required this.onRetryTiles,
    required this.onDismissTileError,
  });

  final bool isLoadingAreas;
  final bool hasLoadedOnce;
  final bool hasAreas;
  final String? areasError;
  final String? tileErrorMessage;
  final VoidCallback onRetryAreas;
  final VoidCallback onRetryTiles;
  final VoidCallback onDismissTileError;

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

    if (tileErrorMessage != null) {
      return Center(
        child: _StatusPill(
          icon: Icons.warning_amber_rounded,
          iconColor: AppColors.warning,
          message: tileErrorMessage!,
          actionLabel: AppStrings.retry,
          onAction: onRetryTiles,
          onDismiss: onDismissTileError,
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.message,
    this.iconColor = AppColors.primary,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });

  final IconData icon;
  final Color iconColor;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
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
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onAction,
                child: Text(
                  actionLabel!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
            if (onDismiss != null) ...[
              const SizedBox(width: 6),
              GestureDetector(
                key: const Key('tile_error_dismiss_button'),
                onTap: onDismiss,
                child: const Icon(
                  Icons.close,
                  size: 16,
                  color: AppColors.textSecondary,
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
