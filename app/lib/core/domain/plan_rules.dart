import 'activity.dart';
import 'formatting.dart';
import 'frequency.dart';
import 'practice_unit.dart';
import 'timing_window.dart';

/// Where a plan version is in its life. Persist by [name], never by index.
enum PlanVersionStatus {
  /// Being entered in the guided import; never in effect.
  draft,

  /// The property's current plan.
  active,

  /// Replaced by a later version; still in effect for its own dates.
  superseded;

  /// The status whose [name] is [name].
  ///
  /// Throws a [FormatException] for an unknown name.
  static PlanVersionStatus fromName(String name) {
    final status = values.asNameMap()[name];
    if (status == null) {
      throw FormatException('Unknown plan version status "$name"', name);
    }
    return status;
  }
}

/// The parts of a plan version the year and version rules need.
///
/// The data layer maps its rows to this, so the rules never import Drift.
final class PlanVersionInfo {
  const PlanVersionInfo({
    required this.id,
    required this.versionNumber,
    required this.status,
    this.effectiveFrom,
    this.effectiveTo,
    this.startYear,
    this.endYear,
  });

  final String id;
  final int versionNumber;
  final PlanVersionStatus status;

  /// First day the version is in effect, a date-only UTC value. Null for a
  /// draft.
  final DateTime? effectiveFrom;

  /// Last day the version is in effect (inclusive), or null when it has no
  /// end yet.
  final DateTime? effectiveTo;

  /// First plan year. Null only for a draft that has not reached step 2.
  final int? startYear;

  /// Last plan year, or null for an ongoing plan.
  final int? endYear;

  /// Whether the plan covers [year] (PLN-6): from [startYear] through
  /// [endYear], or every year from [startYear] on when it is ongoing.
  bool appliesInYear(int year) {
    final start = startYear;
    if (start == null || year < start) return false;
    final end = endYear;
    return end == null || year <= end;
  }

  /// "2026 onward", "2024–2028" or "2026"; null while there is no start year.
  String? get yearsLabel {
    final start = startYear;
    return start == null ? null : formatPlanYears(start, endYear);
  }

  /// Whether the version is in effect on the calendar date [date]. Drafts
  /// never are.
  bool isInEffectOn(DateTime date) {
    final from = effectiveFrom;
    if (status == PlanVersionStatus.draft || from == null) return false;
    final day = dateOnly(date);
    if (day.isBefore(dateOnly(from))) return false;
    final to = effectiveTo;
    return to == null || !day.isAfter(dateOnly(to));
  }

  @override
  String toString() => 'PlanVersionInfo(v$versionNumber ${status.name}, $id)';
}

/// The parts of a planned practice the year and progress rules need.
final class PlannedPracticeInfo {
  PlannedPracticeInfo({
    required this.practiceKey,
    required this.activity,
    required this.description,
    required this.unit,
    this.targetAmount,
    List<int> years = const [],
    TimingWindow? window,
    this.frequency = Frequency.once,
    this.location,
    this.catalogKey,
    this.sortOrder = 0,
  }) : years = List.unmodifiable(years),
       window = window ?? TimingWindow.yearRound;

  /// Stable across plan versions (PLN-8); entries point to this, not the row.
  final String practiceKey;
  final Activity activity;
  final String description;
  final PracticeUnit unit;

  /// Planned amount in [unit]; null (or 0) means no target, so the practice
  /// is marked done by hand (LOG-5).
  final double? targetAmount;

  /// The plan years this practice is limited to; empty means every year the
  /// plan applies in (PLN-6).
  final List<int> years;
  final TimingWindow window;
  final Frequency frequency;

  /// The plan's "area or location" text.
  final String? location;

  /// The catalog entry it was picked from, or null for a custom practice.
  final String? catalogKey;
  final int sortOrder;

  /// Whether the practice applies in [year] under [plan]: the plan must
  /// apply in that year and, when [years] is set, the year must be listed.
  bool appliesInYear(int year, {required PlanVersionInfo plan}) =>
      plan.appliesInYear(year) && (years.isEmpty || years.contains(year));

  @override
  String toString() => 'PlannedPracticeInfo($practiceKey, ${activity.name})';
}

/// The practices of [plan] that apply in [year], in the given order.
List<PlannedPracticeInfo> practicesForYear(
  PlanVersionInfo plan,
  Iterable<PlannedPracticeInfo> practices,
  int year,
) => [
  for (final practice in practices)
    if (practice.appliesInYear(year, plan: plan)) practice,
];

/// The years the year selector offers, newest first (LOG-8, Q14): from the
/// current year back to the plan's start year. With no active plan
/// ([planStartYear] null) or a plan that starts after this year, only the
/// current year.
List<int> selectableYears(int? planStartYear, DateTime today) {
  final current = today.year;
  final oldest = planStartYear == null || planStartYear > current
      ? current
      : planStartYear;
  return [for (var year = current; year >= oldest; year--) year];
}

/// The version in effect on the calendar date [date] (PLN-9): an active or
/// superseded version whose effective dates include it (both ends
/// inclusive). Drafts are never returned. If versions overlap, the highest
/// version number wins.
PlanVersionInfo? versionInEffectOn(
  Iterable<PlanVersionInfo> versions,
  DateTime date,
) {
  PlanVersionInfo? found;
  for (final version in versions) {
    if (!version.isInEffectOn(date)) continue;
    if (found == null || version.versionNumber > found.versionNumber) {
      found = version;
    }
  }
  return found;
}

/// The version whose targets count for [year] ("Mid-year changes"): the one
/// in effect today for the current year, and the one in effect on Dec 31
/// for any other year.
///
/// This only looks at effective dates. Callers still check
/// [PlanVersionInfo.appliesInYear], since a version can be in effect while
/// its plan years have ended.
PlanVersionInfo? versionForYear(
  Iterable<PlanVersionInfo> versions,
  int year,
  DateTime today,
) {
  final date = year == today.year ? today : DateTime.utc(year, 12, 31);
  return versionInEffectOn(versions, date);
}

/// The calendar date of [value] as a date-only UTC value, read from its own
/// year, month and day fields.
DateTime dateOnly(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

/// The chosen activities that have no practice, in enum order.
List<Activity> activitiesWithoutPractices(
  Iterable<Activity> chosen,
  Iterable<Activity> practiceActivities,
) {
  final covered = practiceActivities.toSet();
  final chosenSet = chosen.toSet();
  return [
    for (final activity in Activity.values)
      if (chosenSet.contains(activity) && !covered.contains(activity)) activity,
  ];
}

/// Thrown when a draft can't be saved as a plan.
final class PlanValidationException implements Exception {
  const PlanValidationException({
    this.missingStartYear = false,
    this.endYearBeforeStartYear = false,
    this.noActivities = false,
    this.activitiesWithoutPractices = const [],
  });

  /// The draft has no start year.
  final bool missingStartYear;

  /// The end year is before the start year.
  final bool endYearBeforeStartYear;

  /// No activity is chosen.
  final bool noActivities;

  /// Chosen activities with no practice, in enum order.
  final List<Activity> activitiesWithoutPractices;

  @override
  String toString() {
    final problems = [
      if (missingStartYear) 'no start year',
      if (endYearBeforeStartYear) 'end year before start year',
      if (noActivities) 'no activities chosen',
      if (activitiesWithoutPractices.isNotEmpty)
        'no practice under '
            '${activitiesWithoutPractices.map((a) => a.label).join(', ')}',
    ];
    return 'PlanValidationException: ${problems.join('; ')}';
  }
}

/// Checks that a draft is complete enough to save as a plan: it has a start
/// year, an end year (if any) not before it, at least one chosen activity
/// and at least one practice under every chosen activity.
///
/// Throws a [PlanValidationException] listing every problem found.
void checkDraftComplete({
  required int? startYear,
  required int? endYear,
  required Iterable<Activity> activities,
  required Iterable<Activity> practiceActivities,
}) {
  final missing = activitiesWithoutPractices(activities, practiceActivities);
  final exception = PlanValidationException(
    missingStartYear: startYear == null,
    endYearBeforeStartYear:
        startYear != null && endYear != null && endYear < startYear,
    noActivities: activities.isEmpty,
    activitiesWithoutPractices: missing,
  );
  if (exception.missingStartYear ||
      exception.endYearBeforeStartYear ||
      exception.noActivities ||
      missing.isNotEmpty) {
    throw exception;
  }
}
