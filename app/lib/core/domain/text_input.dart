/// Cleaning text the user types before it is saved.
library;

/// [text] trimmed, or null when nothing is left.
String? trimToNull(String text) {
  final trimmed = text.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Each value trimmed, with blank ones dropped, in the given order.
List<String> cleanEntries(Iterable<String> values) => [
  for (final value in values)
    if (value.trim().isNotEmpty) value.trim(),
];

/// The comma-separated values in [text], trimmed and without blanks:
/// " White-tailed deer, ,Bobwhite quail " gives ["White-tailed deer",
/// "Bobwhite quail"].
List<String> splitCommaList(String text) => cleanEntries(text.split(','));

/// [items] joined with ", " and a final " and ": "A", "A and B",
/// "A, B and C".
String joinWithAnd(List<String> items) {
  if (items.length <= 1) return items.join();
  return '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}';
}
