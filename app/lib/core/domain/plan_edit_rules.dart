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
/// The one check both writers of a saved plan call (D11): saving an
/// import draft as the plan (`activateDraft`) and saving an edit
/// (`saveEdit`). It replaces Sprint 1's `checkDraftComplete` (S03-21,
/// observation 6a-2).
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

/// A saved version as [planTimeline] reads it: only what decides its
/// place. Its status and number aren't read, since they are what the
/// timeline works out (D7).
final class TimelineVersion {
  const TimelineVersion({
    required this.id,
    required this.effectiveFrom,
    required this.createdAt,
  });

  final String id;

  /// The first day it is in effect; its calendar day is what counts.
  final DateTime effectiveFrom;

  /// When the row was made, to break a tie on [effectiveFrom].
  final DateTime createdAt;
}

/// A version's place in its property's timeline: the values derived from
/// the set of saved versions (D7, F4).
final class VersionPlace {
  const VersionPlace({
    required this.id,
    required this.versionNumber,
    required this.status,
    required this.effectiveTo,
  });

  final String id;

  /// 1 for the earliest, counting up.
  final int versionNumber;

  /// Active for the latest; superseded for the others.
  final PlanVersionStatus status;

  /// The day before the next version begins; null for the latest.
  final DateTime? effectiveTo;

  @override
  bool operator ==(Object other) =>
      other is VersionPlace &&
      other.id == id &&
      other.versionNumber == versionNumber &&
      other.status == status &&
      other.effectiveTo == effectiveTo;

  @override
  int get hashCode => Object.hash(id, versionNumber, status, effectiveTo);

  @override
  String toString() =>
      'VersionPlace($id, v$versionNumber, ${status.name}, to $effectiveTo)';
}

/// Each saved version's number, status and `effective_to`, worked out from
/// the set of [versions] alone (S02-12 AC7, D7). Versions are ordered by
/// the calendar day of `effective_from`, then `created_at`, then id. They
/// are numbered from 1 in that order; the last is active and the others
/// superseded, each ending the day before the next begins (a date-only UTC
/// value).
///
/// The same versions in any order give the same result, whatever their
/// rows say about their own status or number, so it can be rerun after any
/// change, or after a merge. Drafts aren't saved versions and aren't passed
/// in. Two versions starting on the same day leave the first ending the
/// day before it began, so it is never in effect.
List<VersionPlace> planTimeline(Iterable<TimelineVersion> versions) {
  final ordered = [...versions]
    ..sort((a, b) {
      final byDay = dateOnly(a.effectiveFrom)
          .compareTo(dateOnly(b.effectiveFrom));
      if (byDay != 0) return byDay;
      final byCreated = a.createdAt.compareTo(b.createdAt);
      return byCreated != 0 ? byCreated : a.id.compareTo(b.id);
    });
  final last = ordered.length - 1;
  return [
    for (final (i, version) in ordered.indexed)
      VersionPlace(
        id: version.id,
        versionNumber: i + 1,
        status: i == last
            ? PlanVersionStatus.active
            : PlanVersionStatus.superseded,
        effectiveTo: i == last
            ? null
            : _dayBefore(ordered[i + 1].effectiveFrom),
      ),
  ];
}

DateTime _dayBefore(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day - 1);
