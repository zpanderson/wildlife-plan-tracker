import 'activity.dart';
import 'advice.dart';
import 'practice_progress.dart';

/// The fewest activities that must be met in a year (the 3-of-7 rule).
const minimumActivities = 3;

/// The month from which the on-track warning can show: October, leaving
/// Oct 1 to Dec 31 of the current year (Q2).
const onTrackWarningFromMonth = 10;

/// The months left in [today]'s year, counting the current month as one
/// (S02-17, Q2): 13 − the month, so 3 in October, 1 in December and 12 in
/// January. Reads [today]'s own month field.
int monthsLeftInYear(DateTime today) => 13 - today.month;

/// "3 months", "2 months" or "1 month" (the shared label for months left,
/// LOG-7).
String monthsLeftLabel(int months) =>
    months == 1 ? '1 month' : '$months months';

/// An activity's state in the 3-of-7 card (LOG-7).
enum ActivityState {
  /// At least one practice is Done.
  met('Met'),

  /// None Done, at least one In progress.
  inProgress('In progress'),

  /// Has practices, all Not started.
  notStarted('Not started'),

  /// No practice under it applies in the year.
  notInPlan('Not in plan');

  const ActivityState(this.label);

  /// User-facing label, e.g. "Not in plan".
  final String label;

  /// Met or In progress (Q2).
  bool get isOnTrack => this == met || this == inProgress;
}

/// The 3-of-7 result for one year.
final class ThreeOfSeven {
  ThreeOfSeven._({
    required this.year,
    required this.isCurrentYear,
    required this.isPastYear,
    required this.states,
    required this.showOnTrackWarning,
    required this._monthsLeft,
  });

  final int year;

  /// Whether [year] is the year of "today".
  final bool isCurrentYear;

  /// Whether [year] has ended.
  final bool isPastYear;

  /// A state for each of the 7 activities, in enum order.
  final Map<Activity, ActivityState> states;

  /// Whether the "on track" warning shows: the current year, on or after
  /// Oct 1, with fewer than [minimumActivities] activities on track.
  final bool showOnTrackWarning;

  /// [monthsLeftInYear] of the evaluation's today.
  final int _monthsLeft;

  /// Activities with at least one Done practice. Activities are counted,
  /// not practices, and unplanned work never counts (Q1).
  int get metCount => states.values.where((s) => s == ActivityState.met).length;

  /// Activities that are Met or In progress.
  int get onTrackCount => states.values.where((s) => s.isOnTrack).length;

  /// Whether at least [minimumActivities] activities are met.
  bool get minimumMet => metCount >= minimumActivities;

  /// "Minimum met"; for the current year "Not met yet, 1 more needed"; for a
  /// past year "Minimum not met".
  String get statusLine {
    if (minimumMet) return 'Minimum met';
    if (isPastYear) return 'Minimum not met';
    return 'Not met yet, ${minimumActivities - metCount} more needed';
  }

  /// The warning text when [showOnTrackWarning], else null. It counts the
  /// months left, the current one included (S02-17 AC1): "with 3 months
  /// left" in October, "with 2 months left" in November and "with 1 month
  /// left" in December.
  String? get onTrackWarning => showOnTrackWarning
      ? 'On track: $onTrackCount of ${Activity.values.length} activities, '
            'with ${monthsLeftLabel(_monthsLeft)} left in $year. '
            'At least $minimumActivities are needed.'
      : null;

  /// [onTrackWarning] as advice (S02-19 AC7): a caution-level
  /// Recommendation based on the 3-of-7 rule, never in the error color.
  Advice? get onTrackAdvice {
    final warning = onTrackWarning;
    return warning == null
        ? null
        : Advice.recommendation(
            warning,
            referenceId: ReferenceIds.threeOfSevenRule,
          );
  }
}

/// Evaluates the 3-of-7 rule for [year] (LOG-7).
///
/// [statuses] holds the activity and status of each practice that applies
/// in [year] (from S01-4); unplanned work is not part of it. [today] is
/// today's local date.
ThreeOfSeven evaluateThreeOfSeven({
  required int year,
  required DateTime today,
  required Iterable<ActivityStatus> statuses,
}) {
  final byActivity = <Activity, Set<PracticeStatus>>{};
  for (final (:activity, :status) in statuses) {
    byActivity.putIfAbsent(activity, () => {}).add(status);
  }
  final states = <Activity, ActivityState>{
    for (final activity in Activity.values)
      activity: switch (byActivity[activity]) {
        null => ActivityState.notInPlan,
        final s when s.contains(PracticeStatus.done) => ActivityState.met,
        final s when s.contains(PracticeStatus.inProgress) =>
          ActivityState.inProgress,
        _ => ActivityState.notStarted,
      },
  };
  final isCurrentYear = year == today.year;
  final onTrack = states.values.where((s) => s.isOnTrack).length;
  return ThreeOfSeven._(
    year: year,
    isCurrentYear: isCurrentYear,
    isPastYear: year < today.year,
    states: Map.unmodifiable(states),
    showOnTrackWarning:
        isCurrentYear &&
        today.month >= onTrackWarningFromMonth &&
        onTrack < minimumActivities,
    monthsLeft: monthsLeftInYear(today),
  );
}
