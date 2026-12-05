/// The plan that counts for a year, and Home's dashboard for that year
/// (S01-10): practice progress, the 3-of-7 result and unplanned work.
library;

import 'activity.dart';
import 'entry_rules.dart';
import 'plan_rules.dart';
import 'practice_progress.dart';
import 'retired_practices.dart';
import 'three_of_seven.dart';

/// "No plan in effect for 2026." (S01-10 AC10).
String noPlanInEffectMessage(int year) => 'No plan in effect for $year.';

/// A property's saved plan versions (no drafts) and their practices.
final class PropertyPlans {
  PropertyPlans({
    required Iterable<PlanVersionInfo> versions,
    required Map<String, List<PlannedPracticeInfo>> practicesByVersion,
  }) : versions = List.unmodifiable(versions),
       _practicesByVersion = {
         for (final MapEntry(:key, :value) in practicesByVersion.entries)
           key: List.unmodifiable(value),
       };

  /// The saved versions, in any order.
  final List<PlanVersionInfo> versions;
  final Map<String, List<PlannedPracticeInfo>> _practicesByVersion;

  /// The practices of version [versionId], in plan order.
  List<PlannedPracticeInfo> practicesOf(String versionId) =>
      _practicesByVersion[versionId] ?? const [];

  /// Whether the property has an active plan.
  bool get hasActivePlan =>
      versions.any((v) => v.status == PlanVersionStatus.active);

  /// The earliest start year of any saved version, for the year selector
  /// (Q14); null when there is none.
  int? get oldestStartYear {
    int? oldest;
    for (final version in versions) {
      final start = version.startYear;
      if (start != null && (oldest == null || start < oldest)) oldest = start;
    }
    return oldest;
  }

  /// The plan that counts for [year] on [today] (a local calendar date):
  /// the version from [versionForYear], if its plan years include [year],
  /// with the practices that apply in that year. Null means "No plan in
  /// effect for `<year>`." (S01-10 AC10).
  YearPlan? forYear(int year, DateTime today) {
    final version = versionForYear(versions, year, today);
    if (version == null || !version.appliesInYear(year)) return null;
    return YearPlan(
      year: year,
      version: version,
      practices: practicesForYear(version, practicesOf(version.id), year),
    );
  }

  /// The version in effect on the calendar date [day] (PLN-9) and its
  /// practices that apply in [day]'s year (PLN-6), in plan order, or null
  /// when no saved version is in effect on it. The reminders read the plan
  /// this way on each reminder's date (S03-2 AC9, S03-3 AC4), and a chore's
  /// "Not in the current plan" reads it on today (S03-32 AC1).
  ({PlanVersionInfo version, List<PlannedPracticeInfo> practices})? planOn(
    DateTime day,
  ) {
    final version = versionInEffectOn(versions, day);
    if (version == null) return null;
    return (
      version: version,
      practices: practicesForYear(version, practicesOf(version.id), day.year),
    );
  }

  /// Whether [planOn] gives at least one practice on the calendar date
  /// [today] or some later day (S04-41 AC1, O40): a saved version with a
  /// practice is in effect on that day (PLN-9), in a year its plan covers
  /// and the practice applies in (PLN-6). A plan whose years are over, a
  /// draft, a version never in effect, or a version superseded before
  /// [today] by one with no practices gives false.
  ///
  /// It is worked out from the versions' dates and years, not by looping
  /// over days: the version in effect can change only on a version's first
  /// day or the day after its last, so between those days one version
  /// decides, over a range of years.
  bool hasPracticesFrom(DateTime today) => _hasPracticeFrom(today, (_) => true);

  /// Whether [planOn] gives the practice [practiceKey] on the calendar date
  /// [today] or some later day (S04-48 AC1, O48): [hasPracticesFrom]'s
  /// reading for that one practice, matched by its stable `practiceKey`
  /// across versions. A practice chore counts toward the last notification
  /// only while this holds.
  bool hasPracticeFrom(DateTime today, String practiceKey) => _hasPracticeFrom(
    today,
    (practice) => practice.practiceKey == practiceKey,
  );

  /// [hasPracticesFrom] and [hasPracticeFrom] share these segments, so the
  /// two can't disagree: whether [planOn] gives a practice passing [test]
  /// on [today] or some later day.
  bool _hasPracticeFrom(
    DateTime today,
    bool Function(PlannedPracticeInfo practice) test,
  ) {
    final first = dateOnly(today);
    final changes = <DateTime>{first};
    for (final version in versions) {
      if (!version.isEverInEffect) continue;
      final from = dateOnly(version.effectiveFrom!);
      if (from.isAfter(first)) changes.add(from);
      final to = version.effectiveTo;
      if (to != null) {
        final after = DateTime.utc(to.year, to.month, to.day + 1);
        if (after.isAfter(first)) changes.add(after);
      }
    }
    final starts = changes.toList()..sort();
    for (final (index, start) in starts.indexed) {
      final version = versionInEffectOn(versions, start);
      if (version == null) continue;
      final int? lastYear = index + 1 < starts.length
          ? starts[index + 1].subtract(const Duration(days: 1)).year
          : null;
      for (final practice in practicesOf(version.id)) {
        if (!test(practice)) continue;
        if (_appliesInSomeYear(practice, version, start.year, lastYear)) {
          return true;
        }
      }
    }
    return false;
  }

  /// Whether [practice] applies under [plan] in some year from [firstYear]
  /// through [lastYear] (every year on when null).
  static bool _appliesInSomeYear(
    PlannedPracticeInfo practice,
    PlanVersionInfo plan,
    int firstYear,
    int? lastYear,
  ) {
    final startYear = plan.startYear;
    if (startYear == null) return false;
    // With no years of its own, the practice applies in every plan year:
    // the earliest year in range is enough to ask.
    final candidates = practice.years.isEmpty
        ? [firstYear > startYear ? firstYear : startYear]
        : practice.years;
    return candidates.any(
      (year) =>
          year >= firstYear &&
          (lastYear == null || year <= lastYear) &&
          practice.appliesInYear(year, plan: plan),
    );
  }

  /// The practices retired in [year] on [today] (S02-16): dropped by a
  /// version that took effect during the year.
  List<RetiredPractice> retiredIn(int year, DateTime today) => retiredPractices(
    year: year,
    today: today,
    versions: versions,
    practicesByVersion: _practicesByVersion,
  );

  /// The practice with [practiceKey] in the newest version that has it, for
  /// naming entries whose practice is not in the year's plan.
  PlannedPracticeInfo? latestPractice(String practiceKey) {
    final byNumber = [...versions]
      ..sort((a, b) => b.versionNumber.compareTo(a.versionNumber));
    for (final version in byNumber) {
      for (final practice in practicesOf(version.id)) {
        if (practice.practiceKey == practiceKey) return practice;
      }
    }
    return null;
  }
}

/// The version that counts for [year] and the practices that apply in it.
final class YearPlan {
  YearPlan({
    required this.year,
    required this.version,
    required Iterable<PlannedPracticeInfo> practices,
  }) : practices = List.unmodifiable(practices);

  final int year;
  final PlanVersionInfo version;

  /// The practices that apply in [year], in plan order.
  final List<PlannedPracticeInfo> practices;

  /// The year's practice with [practiceKey], or null when it isn't one.
  PlannedPracticeInfo? practice(String practiceKey) {
    for (final practice in practices) {
      if (practice.practiceKey == practiceKey) return practice;
    }
    return null;
  }

  /// The year's practices grouped by activity, in enum order; plan order
  /// within each group. Activities without practices are left out.
  List<ActivityGroup<PlannedPracticeInfo>> get practiceGroups =>
      groupByActivity(practices, (p) => p.activity);
}

/// Items under one activity.
final class ActivityGroup<T> {
  ActivityGroup(this.activity, Iterable<T> items)
    : items = List.unmodifiable(items);

  final Activity activity;
  final List<T> items;

  @override
  String toString() => 'ActivityGroup(${activity.name}, ${items.length})';
}

/// [items] grouped by [activityOf], in activity enum order, keeping their
/// given order within each group. Activities with no items are left out.
List<ActivityGroup<T>> groupByActivity<T>(
  Iterable<T> items,
  Activity Function(T item) activityOf,
) {
  final byActivity = <Activity, List<T>>{};
  for (final item in items) {
    byActivity.putIfAbsent(activityOf(item), () => []).add(item);
  }
  return [
    for (final activity in Activity.values)
      if (byActivity[activity] case final group?)
        ActivityGroup(activity, group),
  ];
}

/// Home's dashboard for one year (S01-10).
final class YearDashboard {
  YearDashboard._({
    required this.year,
    required this.plan,
    required List<PracticeProgress> practices,
    required this.threeOfSeven,
    required List<UnplannedGroup> unplanned,
    List<OutsidePlanYearsGroup> outsidePlanYears = const [],
    List<RetiredGroup> retired = const [],
  }) : practices = List.unmodifiable(practices),
       unplanned = List.unmodifiable(unplanned),
       outsidePlanYears = List.unmodifiable(outsidePlanYears),
       retired = List.unmodifiable(retired);

  final int year;

  /// The plan that counts for [year]; null when none is in effect.
  final YearPlan? plan;

  /// Status and progress of each practice that applies in [year], in plan
  /// order. Empty without a plan.
  final List<PracticeProgress> practices;

  /// The 3-of-7 result; null without a plan.
  final ThreeOfSeven? threeOfSeven;

  /// Unplanned work, one group per activity that has any, in enum order.
  /// It never counts toward [threeOfSeven] (Q1).
  final List<UnplannedGroup> unplanned;

  /// Work for practices of the property's plans that don't apply in [year]
  /// (S02-19 AC18), one group per practice. It never counts toward
  /// [threeOfSeven] or the practices' progress.
  final List<OutsidePlanYearsGroup> outsidePlanYears;

  /// The practices retired during [year] with their entries (S02-16 AC7).
  /// They never count toward [threeOfSeven] or the practices' progress.
  final List<RetiredGroup> retired;

  /// "No plan in effect for `<year>`." when there is no plan, else null.
  String? get noPlanMessage =>
      plan == null ? noPlanInEffectMessage(year) : null;

  /// The activities of the practices that apply in [year], for the
  /// coverage warning (PLN-12).
  Set<Activity> get coveredActivities => {
    for (final progress in practices) progress.practice.activity,
  };

  /// [practices] grouped by activity, in enum order.
  List<ActivityGroup<PracticeProgress>> get practiceGroups =>
      groupByActivity(practices, (p) => p.practice.activity);

  /// The progress of the practice with [practiceKey], or null.
  PracticeProgress? progressOf(String practiceKey) {
    for (final progress in practices) {
      if (progress.practice.practiceKey == practiceKey) return progress;
    }
    return null;
  }
}

/// Builds the dashboard for [year] from the year's [plan] (null when none
/// is in effect), its [entries] and the manual done marks in
/// [completions]. [today] is today's local calendar date.
///
/// Deleted entries and entries from other years are left out. Entries for
/// the year's practices count toward them. Entries for the [retired]
/// practices (S02-16) go to their groups, and the rest are outside the
/// plan's years or unplanned; none of these count.
YearDashboard buildYearDashboard({
  required int year,
  required DateTime today,
  required YearPlan? plan,
  required Iterable<EntryInfo> entries,
  Iterable<CompletionInfo> completions = const [],
  PlannedPracticeInfo? Function(String practiceKey)? savedPractice,
  Iterable<RetiredPractice> retired = const [],
}) {
  if (plan == null) {
    return YearDashboard._(
      year: year,
      plan: null,
      practices: const [],
      threeOfSeven: null,
      unplanned: const [],
    );
  }
  final classified = classifyEntries(
    year: year,
    practices: plan.practices,
    entries: entries,
    savedPractice: savedPractice,
    retired: retired,
  );
  final progress = [
    for (final practice in plan.practices)
      evaluatePractice(
        practice: practice,
        year: year,
        entries: classified.forPractice(practice.practiceKey),
        completions: completions,
      ),
  ];
  return YearDashboard._(
    year: year,
    plan: plan,
    practices: progress,
    threeOfSeven: evaluateThreeOfSeven(
      year: year,
      today: today,
      statuses: [for (final p in progress) p.activityStatus],
    ),
    unplanned: classified.unplanned,
    outsidePlanYears: classified.outsidePlanYears,
    retired: classified.retired,
  );
}

/// Shown where Home's practice list would be when no practice of the plan
/// applies in [year] (S02-19 AC12): "No practices in your plan for 2026."
String noPracticesMessage(int year) => 'No practices in your plan for $year.';

/// The text under Home's "Outside the plan's years" heading (S02-19 AC18).
String outsidePlanYearsText(int year) =>
    "Logged for practices your plan doesn't include in $year. They don't "
    "count toward this year's targets or 3-of-7.";

/// The value of a practice's progress bar: null without a target, full
/// when the practice is Done, otherwise [PracticeProgress.fraction] kept
/// between 0 and 1.
///
/// Done is decided on amounts rounded to hundredths, while the fraction
/// divides the raw target, so a target with more than 2 decimals (60.004
/// with 60 logged) would leave a Done bar just short of full.
double? progressBarValue(PracticeProgress progress) {
  final fraction = progress.fraction;
  if (fraction == null) return null;
  if (progress.status == PracticeStatus.done) return 1.0;
  return fraction.clamp(0.0, 1.0);
}
