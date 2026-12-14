import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Top header bar for the Admin Overview screen: title, email/date subtitle,
/// search input, and "+ New area" button.
class OverviewHeader extends StatelessWidget {
  const OverviewHeader({
    super.key,
    required this.subtitleText,
    required this.searchController,
    required this.hasSearchQuery,
    required this.onNewAreaPressed,
  });

  final String subtitleText;
  final TextEditingController searchController;
  final bool hasSearchQuery;
  final VoidCallback onNewAreaPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Overview',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitleText,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: 280,
          height: 44,
          child: TextField(
            controller: searchController,
            style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search bookings, drivers, or areas...',
              hintStyle: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textHint,
              ),
              prefixIcon: const Icon(
                LucideIcons300.search,
                size: 17,
                color: AppColors.textHint,
              ),
              suffixIcon: hasSearchQuery
                  ? IconButton(
                      onPressed: searchController.clear,
                      icon: const Icon(
                        LucideIcons300.x,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 0,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.4,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          height: 44,
          child: ElevatedButton.icon(
            onPressed: onNewAreaPressed,
            icon: const Icon(Icons.add, size: 18),
            label: const Text(
              'New area',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
