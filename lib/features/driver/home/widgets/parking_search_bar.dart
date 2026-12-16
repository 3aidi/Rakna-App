// Floating search bar at the top of Explore: white surface,
// rounded corners, and a soft drop shadow so it reads as a card
// hovering over the map, matching the greeting pill above it.
// Display-only shell around the Material SearchBar: HomeScreen
// owns the controller, focus, query, and debounce, and filters
// the already-loaded areas locally, so typing costs no queries.
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Top floating search bar for filtering loaded parking areas locally.
/// Magnifier, "Search parking in Egypt..." hint, and a clear (X)
/// button that appears only while text is present. Tapping the bar
/// opens the suggestions panel under it (nearby areas first).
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
    return SearchBar(
      controller: controller,
      focusNode: focusNode,
      onTap: onTap,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      hintText: 'Search parking in Egypt...',
      hintStyle: WidgetStatePropertyAll<TextStyle?>(
        textTheme.bodyMedium?.copyWith(
          fontSize: 15,
          color: colors.onSurfaceVariant,
        ),
      ),
      textStyle: WidgetStatePropertyAll<TextStyle?>(
        textTheme.bodyMedium?.copyWith(fontSize: 15),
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
      elevation: const WidgetStatePropertyAll<double>(6),
      shadowColor: WidgetStatePropertyAll<Color>(
        Colors.black.withValues(alpha: 0.12),
      ),
      backgroundColor: const WidgetStatePropertyAll<Color>(Colors.white),
      side: const WidgetStatePropertyAll<BorderSide>(
        BorderSide(color: AppColors.border),
      ),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.only(left: 16, right: 10),
      ),
      constraints: const BoxConstraints(minHeight: 52, maxHeight: 52),
    );
  }
}
