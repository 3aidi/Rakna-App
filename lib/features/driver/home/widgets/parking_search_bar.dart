import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';

/// Top floating search bar for filtering loaded parking areas locally,
/// built on material_ui [SearchBar] styled to the Parkway look (audit B4).
/// Suggestions remain the custom panel below the bar.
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
    return SearchBar(
      controller: controller,
      focusNode: focusNode,
      onTap: onTap,
      onChanged: onChanged,
      hintText: 'Search parking in Egypt...',
      hintStyle: const WidgetStatePropertyAll<TextStyle>(
        TextStyle(color: AppColors.textSecondary, fontSize: 15),
      ),
      textStyle: const WidgetStatePropertyAll<TextStyle>(
        TextStyle(color: AppColors.textPrimary, fontSize: 15),
      ),
      leading: const Icon(Icons.search, color: AppColors.primary, size: 22),
      trailing: [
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
                child: Icon(Icons.close, color: AppColors.primary, size: 18),
              ),
            ),
          ),
      ],
      elevation: const WidgetStatePropertyAll<double>(3),
      shadowColor: const WidgetStatePropertyAll<Color>(Colors.black26),
      backgroundColor: const WidgetStatePropertyAll<Color>(Colors.white),
      side: const WidgetStatePropertyAll<BorderSide>(
        BorderSide(color: AppColors.border),
      ),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        ),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.only(left: 16, right: 10),
      ),
      constraints: const BoxConstraints(minHeight: 52, maxHeight: 52),
    );
  }
}
