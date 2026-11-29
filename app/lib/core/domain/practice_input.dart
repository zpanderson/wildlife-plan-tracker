/// Rules and labels for the practice editor and practice lists (S01-9).
library;

import 'formatting.dart';
import 'frequency.dart';
import 'number_input.dart';
import 'practice_unit.dart';
import 'text_input.dart';
import 'timing_window.dart';

/// The longest practice description allowed, in characters.
const maxPracticeDescriptionLength = 200;

/// The longest "Area or location" allowed, in characters (Q45).
const maxLocationLength = 200;

/// The error text for a practice description, or null when it is valid.
String? practiceDescriptionError(String text) {
  if (text.trim().isEmpty) return 'Enter a description';
  return maxLengthError(text, maxPracticeDescriptionLength);
}

/// The error text for "Area or location", or null. Empty is valid.
String? locationError(String text) => maxLengthError(text, maxLocationLength);

/// The error text for a target amount, or null when it is valid. Empty is
/// valid: the practice has no target.
String? targetAmountError(String text) => positiveNumberError(
  text,
  notPositiveMessage: 'Enter an amount greater than 0',
);

/// The error text for "Times a year", or null when it is a whole number
/// from 2 to 99.
String? timesAYearError(String text) {
  final trimmed = text.trim();
  final count = RegExp(r'^[0-9]{1,2}$').hasMatch(trimmed)
      ? int.parse(trimmed)
      : null;
  if (count == null ||
      count < Frequency.minCount ||
      count > Frequency.maxCount) {
    return 'Enter a number from ${Frequency.minCount} to '
        '${Frequency.maxCount}';
  }
  return null;
}

/// The editor's window preview: the window label, plus "(crosses the year
/// end)" when it wraps, e.g. "Dec–Feb (crosses the year end)".
String windowPreview(TimingWindow window) =>
    window.wraps ? '${window.label} (crosses the year end)' : window.label;

/// A practice's target: "200 acres", or "No target amount" when it has none
/// (null or 0).
String targetLabel(double? targetAmount, PracticeUnit unit) =>
    targetAmount == null || targetAmount == 0
    ? 'No target amount'
    : '${formatNumber(targetAmount)} ${unit.label}';

/// A planned practice's subtitle: "200 acres · Dec–Mar · Once".
String practiceSummary({
  required double? targetAmount,
  required PracticeUnit unit,
  required TimingWindow window,
  required Frequency frequency,
}) =>
    '${targetLabel(targetAmount, unit)} · ${window.label} · '
    '${frequency.label}';

/// A catalog practice's subtitle: "acres · Dec–Mar · Once".
String catalogPracticeSummary({
  required PracticeUnit unit,
  required TimingWindow window,
  required Frequency frequency,
}) => '${unit.label} · ${window.label} · ${frequency.label}';
