import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../utils/search_filter.dart';

/// Owns a search [TextEditingController] + normalized query for a [State],
/// replacing the copy-pasted controller/listener/dispose block that admin
/// dashboard and admin reservations each carried (audit B6).
///
/// Usage: `class _MyState extends State<MyWidget> with SearchQueryState`,
/// call [initSearch] in `initState` and [disposeSearch] in `dispose`.
mixin SearchQueryState<T extends StatefulWidget> on State<T> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  void initSearch() {
    searchController.addListener(_handleSearchChanged);
  }

  void disposeSearch() {
    searchController
      ..removeListener(_handleSearchChanged)
      ..dispose();
  }

  void _handleSearchChanged() {
    final next = normalizeSearchQuery(searchController.text);
    if (next == searchQuery) return;
    setState(() => searchQuery = next);
  }
}

/// Admin search input shared by the dashboard header and reservations card.
/// Size parameters preserve each screen's existing look exactly.
class AdminSearchField extends StatelessWidget {
  const AdminSearchField({
    super.key,
    required this.controller,
    required this.hasQuery,
    required this.hintText,
    this.width = 280,
    this.height = 44,
    this.hintFontSize = 13.5,
    this.iconSize = 17,
    this.clearIconSize = 16,
    this.horizontalPadding = 14,
    this.borderRadius = 12,
  });

  final TextEditingController controller;
  final bool hasQuery;
  final String hintText;
  final double width;
  final double height;
  final double hintFontSize;
  final double iconSize;
  final double clearIconSize;
  final double horizontalPadding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: TextField(
        controller: controller,
        style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(fontSize: hintFontSize, color: AppColors.textHint),
          prefixIcon: Icon(
            LucideIcons300.search,
            size: iconSize,
            color: AppColors.textHint,
          ),
          suffixIcon: hasQuery
              ? IconButton(
                  onPressed: controller.clear,
                  icon: Icon(
                    LucideIcons300.x,
                    size: clearIconSize,
                    color: AppColors.textSecondary,
                  ),
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 0,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadius),
            borderSide: const BorderSide(color: AppColors.cardBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadius),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
          ),
        ),
      ),
    );
  }
}
