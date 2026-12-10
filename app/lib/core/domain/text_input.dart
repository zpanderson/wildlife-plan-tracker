/// Cleaning and checking text the user types before it is saved.
library;

import 'package:characters/characters.dart';

import 'formatting.dart';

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

/// How many characters [text] has as the user sees them (grapheme
/// clusters): an emoji or "É" counts as one (S02-7 AC2).
int characterCount(String text) => text.characters.length;

/// "Use 100 characters or fewer", "Use 2,000 characters or fewer".
String tooLongMessage(int max) =>
    'Use ${formatNumber(max)} characters or fewer';

/// A box's counter: the [count] of characters typed (as [characterCount]
/// counts them), then the limit [max], each with its comma as
/// [tooLongMessage] writes it: "12/2,000", "2,001/2,000" (S06-9 AC1).
String characterCounterText(int count, int max) =>
    '${formatNumber(count)}/${formatNumber(max)}';

/// [tooLongMessage] when trimmed [text] has more than [max] characters,
/// else null. Empty text is valid.
String? maxLengthError(String text, int max) =>
    characterCount(text.trim()) > max ? tooLongMessage(max) : null;

/// [text] trimmed, with runs of spaces inside collapsed to one.
String collapseSpaces(String text) =>
    text.trim().replaceAll(RegExp(r'\s+'), ' ');
