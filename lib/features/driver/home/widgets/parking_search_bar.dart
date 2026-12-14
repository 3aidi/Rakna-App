import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';

/// Top floating search bar for filtering loaded parking areas locally.
class ParkingSearchBar extends StatelessWidget {
  const ParkingSearchBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hasText,
    required this.onTap,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasText;
  final VoidCallback onTap;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      child: Container(
        height: 52,
        padding: const EdgeInsets.only(left: 16, right: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.search, color: AppColors.primary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                onTap: onTap,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: textTheme.bodyMedium?.copyWith(fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Search parking in Egypt...',
                  hintStyle: textTheme.bodyMedium?.copyWith(fontSize: 15, color: colors.onSurfaceVariant),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (hasText)
              Material(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: onClear,
                  borderRadius: BorderRadius.circular(10),
                  child: const SizedBox(
                    width: 34,
                    height: 34,
                    child: Icon(
                      Icons.close,
                      color: AppColors.primary,
                      size: 18,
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
