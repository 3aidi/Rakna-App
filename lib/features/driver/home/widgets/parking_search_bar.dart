import 'package:material_ui/material_ui.dart';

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
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 52,
        padding: const EdgeInsets.only(left: 16, right: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            const Icon(Icons.search, color: Color(0xFF3F46F9), size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                key: const Key('home_search_field'),
                controller: controller,
                focusNode: focusNode,
                onTap: onTap,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: const TextStyle(color: Color(0xFF111827), fontSize: 15),
                decoration: const InputDecoration(
                  hintText: 'Search parking in Egypt...',
                  hintStyle: TextStyle(color: Color(0xFF6B7280), fontSize: 15),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (hasText)
              Material(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  key: const Key('search_clear_button'),
                  onTap: onClear,
                  borderRadius: BorderRadius.circular(10),
                  child: const SizedBox(
                    width: 34,
                    height: 34,
                    child: Icon(
                      Icons.close,
                      color: Color(0xFF3F46F9),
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
