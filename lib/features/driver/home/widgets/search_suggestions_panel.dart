import 'package:material_ui/material_ui.dart';

import '../../../../data/models/area_model.dart';

/// Dropdown panel displaying nearby parking suggestions and local search results.
class SearchSuggestionsPanel extends StatelessWidget {
  const SearchSuggestionsPanel({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetryLoad,
    required this.query,
    required this.results,
    required this.areaKeyOf,
    required this.onSelect,
  });

  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetryLoad;
  final String query;
  final List<({AreaModel area, String distanceLabel})> results;
  final String Function(AreaModel area) areaKeyOf;
  final ValueChanged<AreaModel> onSelect;

  @override
  Widget build(BuildContext context) {
    final trimmedQuery = query.trim();

    return Material(
      key: const Key('search_suggestions_panel'),
      color: Colors.white,
      elevation: 4,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 260),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: _buildBody(trimmedQuery),
      ),
    );
  }

  Widget _buildBody(String trimmedQuery) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF3F46F9),
              ),
            ),
            SizedBox(width: 12),
            Text(
              'Loading parking areas...',
              style: TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
            ),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                errorMessage!,
                style: const TextStyle(fontSize: 13, color: Color(0xFF374151)),
              ),
            ),
            TextButton(onPressed: onRetryLoad, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (results.isEmpty) {
      final emptyMessage = trimmedQuery.isEmpty
          ? 'No active parking areas in this area yet.'
          : 'No parking areas found for "$trimmedQuery".';
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(
          children: [
            const Icon(
              Icons.local_parking_outlined,
              color: Color(0xFF6B7280),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                emptyMessage,
                style: const TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
              ),
            ),
          ],
        ),
      );
    }

    final headerText = trimmedQuery.isEmpty
        ? 'Nearby parking'
        : 'Search results';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            headerText,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF6B7280),
            ),
          ),
        ),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 6),
            itemCount: results.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, indent: 56, color: Color(0xFFF3F4F6)),
            itemBuilder: (context, index) {
              final entry = results[index];
              final area = entry.area;
              final key = areaKeyOf(area);
              return InkWell(
                key: Key('search_result_$key'),
                onTap: () => onSelect(area),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEEF2FF),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'P',
                          style: TextStyle(
                            color: Color(0xFF3F46F9),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              area.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              area.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          entry.distanceLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF3F46F9),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
