/// Shared client-side search helpers (audit B6).
///
/// One normalization + matching implementation for admin dashboard, admin
/// reservations, and driver home search, which previously duplicated the
/// trim/lowercase/contains logic three times.

/// Normalizes raw search input for matching.
String normalizeSearchQuery(String raw) => raw.trim().toLowerCase();

/// Returns true when [normalizedQuery] (see [normalizeSearchQuery]) is empty
/// or appears in any of [fields] (case-insensitive).
bool matchesSearchQuery(String normalizedQuery, Iterable<String> fields) {
  if (normalizedQuery.isEmpty) return true;
  for (final field in fields) {
    if (field.toLowerCase().contains(normalizedQuery)) return true;
  }
  return false;
}
