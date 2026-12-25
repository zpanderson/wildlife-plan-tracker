/// Rules and labels for the practice editor and practice lists (S01-9).
library;

import 'advice.dart';
import 'count_word.dart';
import 'formatting.dart';
import 'frequency.dart';
import 'number_input.dart';
import 'plan_rules.dart';
import 'practice_unit.dart';
import 'text_input.dart';
import 'timing_window.dart';

/// The longest practice description allowed, in characters.
const maxPracticeDescriptionLength = 200;

/// The longest "In the plan's words" allowed, in characters (Q45).
const maxLocationLength = 200;

/// The error text for a practice description, or null when it is valid.
String? practiceDescriptionError(String text) {
  if (text.trim().isEmpty) return 'Enter a description';
  return maxLengthError(text, maxPracticeDescriptionLength);
}

/// The error text for "In the plan's words", or null. Empty is valid.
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

/// A practice's target: "200 acres", "12 boxes" or "12 done" for `each`
/// (S08-9, [amountWord] with [countWord]), or "No target amount" when it
/// has none (null or 0).
String targetLabel(
  double? targetAmount,
  PracticeUnit unit, {
  CountWord? countWord,
}) => targetAmount == null || targetAmount == 0
    ? 'No target amount'
    : '${formatNumber(targetAmount)} '
          '${amountWord(unit, targetAmount, word: countWord)}';

/// A planned practice's details in plain words (S08-8 P1, H7; 2026-12-21):
/// the target a year ("40 acres a year"), then the window only when it
/// isn't year-round ("Dec–Mar"), then the frequency only when it isn't
/// once ("Monthly"). Was "40 acres · Year-round · Once".
List<String> practiceDetails({
  required double? targetAmount,
  required PracticeUnit unit,
  required TimingWindow window,
  required Frequency frequency,
  CountWord? countWord,
}) => [
  if (targetAmount == null || targetAmount == 0)
    targetLabel(targetAmount, unit)
  // QA observation 1 (Sprint 8): with nothing to say what is counted, the
  // target reads "12 a year", not "12 done a year"; progress keeps "done".
  else if (unit == PracticeUnit.each && countWord == null)
    '${formatNumber(targetAmount)} a year'
  else
    '${targetLabel(targetAmount, unit, countWord: countWord)} a year',
  if (!window.coversWholeYear) window.label,
  if (frequency.kind != FrequencyKind.once) frequency.label,
];

/// A planned practice's subtitle: [practiceDetails] joined with " · ",
/// "200 acres a year · Dec–Mar".
String practiceSummary({
  required double? targetAmount,
  required PracticeUnit unit,
  required TimingWindow window,
  required Frequency frequency,
  CountWord? countWord,
}) => practiceDetails(
  targetAmount: targetAmount,
  unit: unit,
  window: window,
  frequency: frequency,
  countWord: countWord,
).join(' · ');

/// A catalog practice's subtitle: "acres · Dec–Mar · Once"; for `each`,
/// what it counts when the catalog says ("boxes · Year-round · Once",
/// S08-9).
String catalogPracticeSummary({
  required PracticeUnit unit,
  required TimingWindow window,
  required Frequency frequency,
  CountWord? countWord,
}) =>
    '${unit == PracticeUnit.each ? countWord?.other ?? unit.label : unit.label}'
    ' · ${window.label} · ${frequency.label}';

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

/// Names a practice in advice while its description is still empty.
const thisPracticeLabel = 'This practice';

/// The practice editor's "Plan years" section (S02-15, PLN-6).
const practiceYearsSectionLabel = 'Plan years';

/// The switch that leaves a practice in every plan year (S02-15 AC1).
const everyPlanYearLabel = 'Every plan year';

/// The error when "Every plan year" is off and no year is chosen (S02-15
/// AC3). A data validation, so it blocks (Q85).
const chooseAtLeastOneYearMessage = 'Choose at least one year';

/// How many years after the current one the editor offers for an ongoing
/// plan (S02-15 AC2).
const ongoingPlanYearsAhead = 5;

/// The years the practice editor offers as chips (S02-15 AC1, AC2),
/// ascending: the plan's years from [startYear] to [endYear]; for an
/// ongoing plan ([endYear] null), from [startYear] to [currentYear] + 5 (at
/// least [startYear]). Any year in [saved] outside that range is added, so
/// a year already saved on the practice can still be seen and unselected.
/// With no [startYear] (a draft before step 2), the range starts at
/// [currentYear].
List<int> practiceYearChoices({
  required int? startYear,
  required int? endYear,
  required int currentYear,
  Iterable<int> saved = const [],
}) {
  final first = startYear ?? currentYear;
  final ongoingEnd = currentYear + ongoingPlanYearsAhead;
  final last = endYear ?? (ongoingEnd < first ? first : ongoingEnd);
  return {for (var year = first; year <= last; year++) year, ...saved}.toList()
    ..sort();
}

/// The error for the practice editor's "Plan years", or null: with "Every
/// plan year" off ([everyYear] false), at least one year must be chosen
/// (S02-15 AC3).
String? practiceYearsError({
  required bool everyYear,
  required Iterable<int> selected,
}) => !everyYear && selected.isEmpty ? chooseAtLeastOneYearMessage : null;

/// The caution Recommendation for a practice limited only to years outside
/// its plan's years (S02-15 AC7): "Brush management is limited to 2030,
/// outside the plan years, so it won't apply in any year. Edit the practice
/// or change the plan years." Null when the practice isn't limited, or
/// applies in at least one of its years
/// ([PlannedPracticeInfo.appliesInYear]). It never blocks a save (NFR-15).
Advice? practiceYearsAdvice(
  PlannedPracticeInfo practice,
  PlanVersionInfo plan,
) {
  final years = practice.years;
  if (years.isEmpty) return null;
  if (years.any((year) => practice.appliesInYear(year, plan: plan))) {
    return null;
  }
  return Advice.recommendation(
    '${practice.description} is limited to ${joinYears(years)}, outside the '
    "plan years, so it won't apply in any year. Edit the practice or change "
    'the plan years.',
  );
}
