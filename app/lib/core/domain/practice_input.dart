/// Rules and labels for the practice editor and practice lists (S01-9).
library;

import 'advice.dart';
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

/// Shown under the window preview while a catalog practice keeps the
/// catalog's default window (S02-19 AC9).
const catalogWindowAdviceText =
    "Default timing from the app's starter catalog. Use the window your plan "
    'gives, if it gives one.';

/// [catalogWindowAdviceText] for a practice with a TPWD source (S02-3). The
/// source is TPWD's guidance on the practice, which seldom gives the window
/// itself, so the text doesn't claim TPWD set the timing.
const catalogWindowSourcedText =
    "Default timing from the app's starter catalog. See TPWD's guidance on "
    'this practice, and use the window your plan gives, if it gives one.';

/// The advice under the practice editor's window preview (S02-19 AC9), or
/// null once [window] differs from the catalog practice's [defaultWindow].
/// Pass a null [defaultWindow] for a custom practice.
///
/// Without a TPWD source ([tpwdRef] and a first reference,
/// [firstReference]), it is an info Recommendation with no link; with one,
/// it is sourced advice citing that reference ([catalogWindowSourcedText]).
Advice? catalogWindowAdvice({
  required TimingWindow? defaultWindow,
  required TimingWindow window,
  String? tpwdRef,
  AdviceLink? firstReference,
}) {
  if (defaultWindow == null || window != defaultWindow) return null;
  if (tpwdRef != null && firstReference != null) {
    return Advice.sourced(catalogWindowSourcedText, link: firstReference);
  }
  return const Advice.recommendation(
    catalogWindowAdviceText,
    level: AdviceLevel.info,
  );
}
