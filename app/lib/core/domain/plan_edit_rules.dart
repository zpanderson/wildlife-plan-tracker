/// The rules for saving an edit of a saved plan (S02-12, PLN-7, PLN-9,
/// Q26): when a new version may take effect, its change note, and the
/// checks every saved plan needs.
library;

import 'activity.dart';
import 'advice.dart';
import 'formatting.dart';
import 'plan_labels.dart';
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

/// What an "Edit plan" draft, or the version it is based on, says about
/// the plan (S03-30 AC1): its fields, its practices and its files in order.
/// Row ids, stamps, version number, status, effective dates, change note,
/// wizard step and `based_on_version_id` aren't part of it.
final class PlanEditContent {
  PlanEditContent({
    required this.startYear,
    required this.endYear,
    required List<String> targetSpecies,
    required this.preparer,
    required this.preparedByOwner,
    required Iterable<Activity> activities,
    required List<PlannedPracticeInfo> practices,
    required List<String> documentIds,
  }) : targetSpecies = List.unmodifiable(targetSpecies),
       activities = Set.unmodifiable(activities),
       practices = List.unmodifiable(practices),
       documentIds = List.unmodifiable(documentIds);

  final int? startYear;

  /// Null for an ongoing plan.
  final int? endYear;
  final List<String> targetSpecies;
  final String? preparer;

  /// "I prepared this plan myself".
  final bool preparedByOwner;

  /// The ticked activities, compared as a set.
  final Set<Activity> activities;

  /// The practices in plan order.
  final List<PlannedPracticeInfo> practices;

  /// The ids of the linked files, in the list's order.
  final List<String> documentIds;
}

/// Whether the "Edit plan" [draft] says the same about the plan as the
/// version it is [base]d on (S03-30 AC1, Q106), so closing the wizard can
/// offer to discard it.
///
/// Compares the plan years and "Ongoing", the target species (names and
/// order), the preparer and "I prepared this plan myself", the activities
/// (as a set), the files (ids in order) and the practices, matched by
/// `practiceKey`: each one's activity, catalog entry, description, target,
/// unit, location, years (as a set), window, frequency and sort order. A
/// practice deleted and added again has a new key, so it is a change. A
/// change undone by hand is no change.
bool editDraftUnchanged({
  required PlanEditContent base,
  required PlanEditContent draft,
}) {
  if (base.startYear != draft.startYear ||
      base.endYear != draft.endYear ||
      base.preparer != draft.preparer ||
      base.preparedByOwner != draft.preparedByOwner ||
      !_sameList(base.targetSpecies, draft.targetSpecies) ||
      !_sameList(base.documentIds, draft.documentIds) ||
      !_sameSet(base.activities, draft.activities) ||
      base.practices.length != draft.practices.length) {
    return false;
  }
  final baseByKey = {for (final p in base.practices) p.practiceKey: p};
  if (baseByKey.length != base.practices.length) return false;
  for (final practice in draft.practices) {
    final kept = baseByKey.remove(practice.practiceKey);
    if (kept == null || !_samePractice(kept, practice)) return false;
  }
  return baseByKey.isEmpty;
}

bool _sameList<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _sameSet<T>(Iterable<T> a, Iterable<T> b) {
  final setA = a.toSet();
  final setB = b.toSet();
  return setA.length == setB.length && setA.containsAll(setB);
}

bool _samePractice(PlannedPracticeInfo a, PlannedPracticeInfo b) =>
    a.activity == b.activity &&
    a.catalogKey == b.catalogKey &&
    a.description == b.description &&
    a.targetAmount == b.targetAmount &&
    a.unit == b.unit &&
    a.location == b.location &&
    _sameSet(a.years, b.years) &&
    a.window == b.window &&
    a.frequency == b.frequency &&
    a.sortOrder == b.sortOrder;

/// The date a new version's advice suggests (S03-30 AC6): Jan 1 of its
/// first plan year, a date-only UTC value.
DateTime suggestedEffectiveDate(int startYear) => DateTime.utc(startYear);

/// A caution Recommendation, with no link, when a new version takes effect
/// in a year before its plan years start (S03-30 AC5, Q107), so the years
/// from [effectiveFrom] up to [startYear] would have no plan: "Version 2's
/// plan years start in 2027, so 2026 will have no plan from Jul 1. To keep
/// version 1 for the rest of 2026, choose Jan 1, 2027."
///
/// Null when [effectiveFrom] is in [startYear] or later, or either is
/// null. Advice only: it never blocks a save (NFR-15), and neither
/// [validateNewVersion] nor `saveEdit` calls it.
Advice? effectiveDateAdvice({
  required DateTime? effectiveFrom,
  required int? startYear,
  required int newVersionNumber,
  required int previousVersionNumber,
}) {
  if (effectiveFrom == null || startYear == null) return null;
  final from = dateOnly(effectiveFrom);
  if (from.year >= startYear) return null;
  return Advice.recommendation(
    noPlanBeforeStartYearMessage(
      effectiveFrom: from,
      startYear: startYear,
      newVersionNumber: newVersionNumber,
      previousVersionNumber: previousVersionNumber,
    ),
  );
}
