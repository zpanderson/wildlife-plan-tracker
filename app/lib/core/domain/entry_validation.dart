/// Checking and reading the "Log work" form (S01-11 AC7–AC9, AC11).
library;

import 'advice.dart';
import 'dashboard.dart';
import 'formatting.dart';
import 'number_input.dart';
import 'plan_rules.dart';
import 'practice_unit.dart';
import 'text_input.dart';

/// The longest "Performed by" text, in characters.
const maxPerformedByLength = 100;

/// The longest "What was done" text, in characters (the same limit as a
/// practice description).
const maxWhatWasDoneLength = 200;

/// The longest "Notes" text, in characters (Q45).
const maxNotesLength = 2000;

/// "Date can't be in the future".
const futureDateMessage = "Date can't be in the future";

/// "End date can't be before the start date".
const endBeforeStartMessage = "End date can't be before the start date";

/// The message for a range that crosses Dec 31 (Q4).
const rangeAcrossYearsMessage =
    'A date range must stay within one year. Log each year\'s part '
    'separately.';

/// The advice when a planned practice's entry is dated in a year the plan
/// doesn't include the practice (S02-19 AC17, Q87): a caution
/// Recommendation based on 96-354, or null when the practice is in the
/// plan for [year]. The entry is still saved, with its practice, and shows
/// as "Outside plan years".
Advice? entryPlanYearAdvice({
  required String description,
  required int year,
  required bool practiceAppliesInYear,
}) {
  if (practiceAppliesInYear) return null;
  return Advice.recommendation(
    "$description isn't in your plan for $year, so this entry won't count "
    "toward $year's progress or 3-of-7. It's kept with the practice and "
    'marked "Outside plan years". If the work is part of your plan, update '
    'the plan.',
    referenceId: ReferenceIds.comptroller96354,
  );
}

/// Whether an edited entry's start date is another calendar day than the
/// saved one (S02-14 AC7).
bool startDateChanged(DateTime saved, DateTime edited) =>
    dateOnly(saved) != dateOnly(edited);

/// The practice [practiceKey] as the version in effect on [date] has it
/// (PLN-9), when that version is in effect and the practice applies in
/// [date]'s year; null when there is no such version, the version has no
/// practice with the key, or the practice doesn't apply that year.
PlannedPracticeInfo? practiceInEffectOn(
  PropertyPlans plans,
  String practiceKey,
  DateTime date,
) {
  final version = versionInEffectOn(plans.versions, date);
  if (version == null) return null;
  for (final practice in plans.practicesOf(version.id)) {
    if (practice.practiceKey != practiceKey) continue;
    return practice.appliesInYear(date.year, plan: version) ? practice : null;
  }
  return null;
}

/// The advice when an edited entry of a practice retired in [year] is
/// dated where the plan no longer has it (S02-23 AC7): a caution
/// Recommendation based on 96-354, with the day the practice was dropped
/// ([droppedOn]) in the shared date format.
Advice retiredEntryAdvice({
  required String description,
  required int year,
  required DateTime droppedOn,
}) => Advice.recommendation(
  '$description was dropped from your plan on ${formatDate(droppedOn)}, so '
  "this entry won't count toward $year's targets or 3-of-7. It's kept with "
  'the practice and marked "Retired". If the work is part of your plan, '
  'update the plan.',
  referenceId: ReferenceIds.comptroller96354,
);

/// The advice under the date when a planned entry is edited (S02-14 AC7):
/// a caution Recommendation when the start date moved to a day whose
/// version in effect doesn't include the practice [practiceKey] for that
/// year. When the practice is retired in the new date's year on [today]
/// (a local calendar date; [PropertyPlans.retiredIn], S02-16), it is
/// [retiredEntryAdvice] (S02-23 AC7, AC8); otherwise S02-19 AC17's
/// [entryPlanYearAdvice]. Null when the start date is unchanged, so an old
/// entry for a dropped practice can be fixed without it, or when the
/// practice is in the plan then. It never blocks Save.
Advice? editedEntryPlanYearAdvice({
  required PropertyPlans plans,
  required String practiceKey,
  required String description,
  required DateTime savedStartDate,
  required DateTime startDate,
  required DateTime today,
}) {
  if (!startDateChanged(savedStartDate, startDate)) return null;
  if (practiceInEffectOn(plans, practiceKey, startDate) != null) return null;
  final year = startDate.year;
  for (final retired in plans.retiredIn(year, today)) {
    if (retired.practiceKey != practiceKey) continue;
    return retiredEntryAdvice(
      description: description,
      year: year,
      droppedOn: retired.droppedOn,
    );
  }
  return entryPlanYearAdvice(
    description: description,
    year: year,
    practiceAppliesInYear: false,
  );
}

/// The form fields that can show an error.
enum EntryField {
  /// "Date", or "Start date" when "Date range" is on.
  startDate,
  endDate,
  amount,
  unit,
  hours,
  cost,
  performedBy,
  whatWasDone,
  notes,
}

/// What the user entered on the "Log work" form. Number and text fields
/// hold the typed text.
final class EntryInput {
  const EntryInput({
    required this.startDate,
    this.endDate,
    this.isUnplanned = false,
    this.unit,
    this.amount = '',
    this.hours = '',
    this.cost = '',
    this.performedBy = '',
    this.notes = '',
    this.whatWasDone = '',
  });

  /// The date, or the first day when [endDate] is set. Its calendar date
  /// (year, month, day) is what counts.
  final DateTime startDate;

  /// The last day when "Date range" is on; null for a single day.
  final DateTime? endDate;

  /// Unplanned work (PLN-11): needs "What was done", and a unit when an
  /// amount is entered.
  final bool isUnplanned;

  /// The practice's unit, or the unit chosen for unplanned work.
  final PracticeUnit? unit;
  final String amount;
  final String hours;
  final String cost;
  final String performedBy;
  final String notes;

  /// "What was done", for unplanned work.
  final String whatWasDone;
}

/// The values to save, read from a valid [EntryInput].
final class EntryValues {
  const EntryValues({
    required this.startDate,
    required this.endDate,
    this.unit,
    this.amount,
    this.hours,
    this.costCents,
    this.performedBy,
    this.notes,
    this.description,
  });

  /// Date-only UTC values (`DateTime.utc(y, m, d)`); equal for one day.
  final DateTime startDate;
  final DateTime endDate;
  final PracticeUnit? unit;
  final double? amount;
  final double? hours;

  /// The cost in whole cents: "1,250.5" is 125050.
  final int? costCents;
  final String? performedBy;
  final String? notes;

  /// "What was done", for unplanned work; null for a planned practice.
  final String? description;
}

/// The result of [validateEntry]: an error per field, or the [values].
final class EntryValidation {
  EntryValidation._(Map<EntryField, String> errors, this.values)
    : errors = Map.unmodifiable(errors);

  final Map<EntryField, String> errors;

  /// The values to save; null when there is any error.
  final EntryValues? values;

  bool get isValid => errors.isEmpty;

  /// The error text for [field], or null.
  String? operator [](EntryField field) => errors[field];
}

/// The error for a single date: [futureDateMessage] when it is after
/// [today] (a local calendar date), else null.
String? entryDateError(DateTime date, DateTime today) =>
    dateOnly(date).isAfter(dateOnly(today)) ? futureDateMessage : null;

/// The error for the end of a date range, or null: [endBeforeStartMessage]
/// or, for a range that crosses Dec 31, [rangeAcrossYearsMessage] (Q4).
String? entryRangeError(DateTime start, DateTime end) {
  final first = dateOnly(start);
  final last = dateOnly(end);
  if (last.isBefore(first)) return endBeforeStartMessage;
  if (last.year != first.year) return rangeAcrossYearsMessage;
  return null;
}

/// The error for "Amount", or null. Empty is valid (no amount).
String? entryAmountError(String text) => positiveNumberError(
  text,
  notPositiveMessage: 'Enter an amount greater than 0',
);

/// The error for "Hours worked", or null. Empty is valid.
String? entryHoursError(String text) => positiveNumberError(
  text,
  notPositiveMessage: 'Enter hours greater than 0',
  max: maxHours,
);

/// "Cost" in whole cents, or null when it is empty or invalid (see
/// [entryCostError]).
int? readCostCents(String text) {
  if (entryCostError(text) != null) return null;
  final number = readDecimal(text);
  return number == null ? null : (number.value * 100).round();
}

/// The error for "Cost", or null: a number from 0 to [maxCostDollars] with
/// at most 2 decimal places, commas ignored. Empty is valid.
String? entryCostError(String text) {
  if (text.replaceAll(',', '').trim().isEmpty) return null;
  final number = readDecimal(text);
  if (number == null || number.value < 0) return 'Enter a cost of 0 or more';
  if (!isWithinMax(number.value, maxCostDollars)) {
    return tooLargeMessage(maxCostDollars);
  }
  if (number.decimalPlaces > 2) return tooManyDecimalsMessage;
  return null;
}

/// A cost in whole cents as the text "Cost" would hold: "1250.50" for
/// 125050, "" for null, and "-0.01" (refused) for -1.
String costText(int? cents) =>
    cents == null ? '' : (cents / 100).toStringAsFixed(2);

/// The error for "Performed by", or null. Empty is valid.
String? performedByError(String text) =>
    maxLengthError(text, maxPerformedByLength);

/// The error for "What was done" (unplanned work), or null.
String? whatWasDoneError(String text) {
  if (text.trim().isEmpty) return 'Describe the work';
  return maxLengthError(text, maxWhatWasDoneLength);
}

/// The error for "Notes", or null. Empty is valid.
String? notesError(String text) => maxLengthError(text, maxNotesLength);

/// The error for the unplanned "Unit": "Choose a unit" when an amount is
/// entered without one, else null.
String? entryUnitError(String amountText, PracticeUnit? unit) =>
    amountText.replaceAll(',', '').trim().isNotEmpty && unit == null
    ? 'Choose a unit'
    : null;

/// Checks the "Log work" form and reads its values.
///
/// [today] is today's local calendar date. Every field except the date is
/// optional, apart from "What was done" (and a unit with an amount) for
/// unplanned work. A planned practice dated in a year the plan doesn't
/// include it isn't refused: see [entryPlanYearAdvice] (S02-19 AC17).
EntryValidation validateEntry(EntryInput input, {required DateTime today}) {
  final errors = <EntryField, String>{};
  void check(EntryField field, String? error) {
    if (error != null) errors[field] = error;
  }

  final start = dateOnly(input.startDate);
  final end = input.endDate == null ? start : dateOnly(input.endDate!);
  check(EntryField.startDate, entryDateError(start, today));
  if (input.endDate != null) {
    check(
      EntryField.endDate,
      entryDateError(end, today) ?? entryRangeError(start, end),
    );
  }
  check(EntryField.amount, entryAmountError(input.amount));
  if (input.isUnplanned) {
    check(EntryField.whatWasDone, whatWasDoneError(input.whatWasDone));
    check(EntryField.unit, entryUnitError(input.amount, input.unit));
  }
  check(EntryField.hours, entryHoursError(input.hours));
  check(EntryField.cost, entryCostError(input.cost));
  check(EntryField.performedBy, performedByError(input.performedBy));
  check(EntryField.notes, notesError(input.notes));

  if (errors.isNotEmpty) return EntryValidation._(errors, null);
  return EntryValidation._(
    errors,
    EntryValues(
      startDate: start,
      endDate: end,
      unit: input.unit,
      amount: readPositiveNumber(input.amount).value,
      hours: readPositiveNumber(input.hours, max: maxHours).value,
      costCents: readCostCents(input.cost),
      performedBy: trimToNull(input.performedBy),
      notes: trimToNull(input.notes),
      description: input.isUnplanned ? trimToNull(input.whatWasDone) : null,
    ),
  );
}
