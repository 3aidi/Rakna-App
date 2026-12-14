import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_search_field.dart';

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
                style: AppTextStyles.s28w700PrimaryH115,
              ),
              const SizedBox(height: 4),
              Text(
                subtitleText,
                style: AppTextStyles.s135Secondary,
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        AdminSearchField(
          controller: searchController,
          hasQuery: hasSearchQuery,
          hintText: 'Search bookings, drivers, or areas...',
        ),
        const SizedBox(width: 12),
        SizedBox(
          height: 44,
          child: ElevatedButton.icon(
            onPressed: onNewAreaPressed,
            icon: const Icon(Icons.add, size: 18),
            label: const Text(
              'New area',
              style: AppTextStyles.s14w600,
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
