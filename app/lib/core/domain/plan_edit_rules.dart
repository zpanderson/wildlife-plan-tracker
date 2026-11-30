/// The rules for saving an edit of a saved plan (S02-12, PLN-7, PLN-9,
/// Q26): when a new version may take effect, its change note, and the
/// checks every saved plan needs.
library;

import 'formatting.dart';
import 'plan_rules.dart';
import 'text_input.dart';

/// The most characters a new version's change note may have.
const maxChangeNoteLength = 500;

/// "Choose the date the new version takes effect".
const effectiveDateRequiredMessage =
    'Choose the date the new version takes effect';

/// "Describe what changed".
const changeNoteRequiredMessage = 'Describe what changed';

/// "The new version must take effect after Jan 1, 2026."
String effectiveDateNotAfterMessage(DateTime previousEffectiveFrom) =>
    'The new version must take effect after '
    '${formatDate(previousEffectiveFrom)}.';

/// "Choose a date no later than Dec 31, 2027."
String effectiveDateTooLateMessage(DateTime latest) =>
    'Choose a date no later than ${formatDate(latest)}.';

/// The last day a new version may take effect on: Dec 31 of the year after
/// [today]'s (Q26).
DateTime latestEffectiveDate(DateTime today) =>
    DateTime.utc(today.year + 1, 12, 31);

/// The date a new version's "Takes effect" starts at: [today], or the day
/// after [previousEffectiveFrom] when today isn't after it. A date-only UTC
/// value.
DateTime defaultEffectiveDate(DateTime today, DateTime previousEffectiveFrom) {
  final day = dateOnly(today);
  final previous = dateOnly(previousEffectiveFrom);
  return day.isAfter(previous)
      ? day
      : DateTime.utc(previous.year, previous.month, previous.day + 1);
}

/// The messages for a new version's two fields; null where a field is
/// valid.
final class NewVersionErrors {
  const NewVersionErrors({this.effectiveFrom, this.changeNote});

  /// The message under "Takes effect", or null.
  final String? effectiveFrom;

  /// The message under "What changed", or null.
  final String? changeNote;

  bool get isValid => effectiveFrom == null && changeNote == null;

  /// The messages, the date's first.
  List<String> get messages => [?effectiveFrom, ?changeNote];

  @override
  bool operator ==(Object other) =>
      other is NewVersionErrors &&
      other.effectiveFrom == effectiveFrom &&
      other.changeNote == changeNote;

  @override
  int get hashCode => Object.hash(effectiveFrom, changeNote);

  @override
  String toString() => 'NewVersionErrors($effectiveFrom, $changeNote)';
}

/// Checks a new version's effective date and change note (S02-12 AC9).
/// These are data validations, so they block (NFR-15):
/// - no date: "Choose the date the new version takes effect";
/// - a date on or before [previousEffectiveFrom]: "The new version must
///   take effect after Jan 1, 2026.";
/// - a date after Dec 31 of the year after [today]: "Choose a date no later
///   than Dec 31, 2027.";
/// - a blank note: "Describe what changed";
/// - a note over [maxChangeNoteLength] characters (trimmed, as the user
///   sees them): "Use 500 characters or fewer".
///
/// Dates are compared by their calendar day. [today] is today's local date.
NewVersionErrors validateNewVersion({
  required DateTime? effectiveFrom,
  required DateTime previousEffectiveFrom,
  required String? changeNote,
  required DateTime today,
}) {
  String? dateError;
  if (effectiveFrom == null) {
    dateError = effectiveDateRequiredMessage;
  } else {
    final day = dateOnly(effectiveFrom);
    final previous = dateOnly(previousEffectiveFrom);
    final latest = latestEffectiveDate(today);
    if (!day.isAfter(previous)) {
      dateError = effectiveDateNotAfterMessage(previous);
    } else if (day.isAfter(latest)) {
      dateError = effectiveDateTooLateMessage(latest);
    }
  }
  final note = changeNote ?? '';
  final noteError = trimToNull(note) == null
      ? changeNoteRequiredMessage
      : maxLengthError(note, maxChangeNoteLength);
  return NewVersionErrors(effectiveFrom: dateError, changeNote: noteError);
}

/// Thrown when an edit can't be saved as a new version because its
/// effective date or change note isn't valid (S02-12 AC9). Nothing is saved.
final class PlanEditException implements Exception {
  const PlanEditException(this.errors);

  final NewVersionErrors errors;

  /// The messages to show, the date's first.
  List<String> get messages => errors.messages;

  @override
  String toString() => 'PlanEditException: ${messages.join('; ')}';
}

/// Checks the plan years a saved plan needs: a start year, and an end year
/// (if any) not before it. These are data validations, so they block
/// (NFR-15). A plan with no activities, or an activity with no practice,
/// isn't refused: that is advice (S02-19 AC12).
///
/// Throws a [PlanValidationException] listing the problems found.
void checkPlanYears({required int? startYear, required int? endYear}) {
  final missingStart = startYear == null;
  final endBeforeStart =
      startYear != null && endYear != null && endYear < startYear;
  if (missingStart || endBeforeStart) {
    throw PlanValidationException(
      missingStartYear: missingStart,
      endYearBeforeStartYear: endBeforeStart,
    );
  }
}
