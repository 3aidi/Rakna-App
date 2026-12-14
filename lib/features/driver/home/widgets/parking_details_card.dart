import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/area_model.dart';

/// Floating summary card displayed above the bottom navigation bar when a
/// parking marker is selected on the map.
class ParkingDetailsCard extends StatelessWidget {
  const ParkingDetailsCard({
    super.key,
    required this.area,
    required this.onReservePressed,
    this.distanceLabel,
    this.onClose,
  });

  final AreaModel area;
  final String? distanceLabel;
  final VoidCallback onReservePressed;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final trimmedAddress = area.address.trim();
    final trimmedDistance = distanceLabel?.trim() ?? '';
    final subtitleParts = <String>[
      if (trimmedDistance.isNotEmpty) trimmedDistance,
      if (trimmedAddress.isNotEmpty) trimmedAddress,
    ];
    final subtitle = subtitleParts.join(' · ');
    final priceText = BookingUtils.formatEgp(area.hourlyRateMinorUnits);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Material(
        color: Colors.white,
        elevation: 6,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: AppDecorations.white22CardBorder,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          area.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.s18BoldPrimaryH12,
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.s13SecondaryH13,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: AppDecorations.primarySoft12,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: priceText,
                            style: AppTextStyles.s15BoldBrand,
                          ),
                          const TextSpan(
                            text: ' / h',
                            style: AppTextStyles.s12w500Secondary,
                          ),
                        ],
                      ),
                      maxLines: 1,
                    ),
                  ),
                  if (onClose != null) ...[
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: onClose,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: AppDecorations.surfaceSubtleCircle,
                        alignment: Alignment.center,
                        child: const Icon(
                          LucideIcons300.x,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: AppDecorations.successSoft20,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: AppDecorations.statusActiveCircle,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${area.totalSpaces} ${area.totalSpaces == 1 ? 'spot' : 'spots'} available',
                          style: AppTextStyles.s12w600Success,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: onReservePressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Reserve a spot',
                    style: AppTextStyles.s16Bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
