import 'activity.dart';
import 'advice.dart';
import 'three_of_seven.dart';

/// How serious a plan coverage warning is (PLN-12).
enum CoverageSeverity {
  /// Exactly 3 activities: missing any one drops below the minimum.
  caution,

  /// Fewer than 3: the plan doesn't meet the minimum.
  error,
}

/// A warning that a plan covers fewer than 4 of the 7 activities.
final class CoverageWarning {
  const CoverageWarning._(this.activityCount, this.severity);

  /// The number of distinct activities the plan covers.
  final int activityCount;
  final CoverageSeverity severity;

  /// The text shown on the plan and home screens.
  String get message {
    final covers =
        'This plan covers $activityCount of the '
        '${Activity.values.length} activities.';
    return switch (severity) {
      CoverageSeverity.caution =>
        '$covers If any one of them is missed in a year, the property drops '
            'below the minimum of $minimumActivities.',
      CoverageSeverity.error =>
        "$covers It doesn't meet the minimum of $minimumActivities.",
    };
  }

  /// The warning as advice (S02-19 AC7): a Recommendation, at error level
  /// for 0 to 2 activities and caution for 3, based on the 3-of-7 rule.
  Advice get advice => Advice.recommendation(
    message,
    level: switch (severity) {
      CoverageSeverity.caution => AdviceLevel.caution,
      CoverageSeverity.error => AdviceLevel.error,
    },
    referenceId: ReferenceIds.threeOfSevenRule,
  );

  @override
  String toString() => 'CoverageWarning($activityCount, ${severity.name})';
}

/// The coverage warning for a plan covering [activities] (PLN-12), or null
/// when it covers 4 or more.
///
/// Activities are counted, not practices: pass a set, such as the ticked
/// activities in the wizard or the activities of the practices that apply in
/// the selected year.
CoverageWarning? coverageWarning(Set<Activity> activities) {
  final count = activities.length;
  if (count > minimumActivities) return null;
  return CoverageWarning._(
    count,
    count == minimumActivities
        ? CoverageSeverity.caution
        : CoverageSeverity.error,
  );
}
