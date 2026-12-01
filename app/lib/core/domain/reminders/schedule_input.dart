/// What the reminder rules know about one property (S03-2, S03-3). The data
/// layer (S03-5) builds one per property from the database; the rules never
/// read it.
library;

import '../dashboard.dart';
import '../month_day.dart';
import '../plan_rules.dart';
import '../practice_progress.dart';
import '../report_requirement.dart';
import '../schedule.dart';
import 'chore_reminders.dart';

/// The plan in effect on a day: its version and the practices of that
/// version that apply in the day's year, in plan order.
typedef PlanOnDay = ({
  PlanVersionInfo version,
  List<PlannedPracticeInfo> practices,
});

/// One property's plan, progress, annual report and chores.
final class PropertyScheduleInput {
  PropertyScheduleInput({
    required this.id,
    required this.name,
    required this.plans,
    Map<int, Iterable<PracticeProgress>> progressByYear = const {},
    this.reportRequirement = ReportRequirement.unknown,
    this.reportDue,
    this.districtName,
    Iterable<ChoreInfo> chores = const [],
  }) : _progressByYear = {
         for (final MapEntry(key: year, value: progress)
             in progressByYear.entries)
           year: Map.unmodifiable(progressByKey(progress)),
       },
       chores = List.unmodifiable(chores);

  final String id;

  /// The property's name, which starts every reminder's body.
  final String name;

  /// The saved plan versions and their practices (drafts are never in
  /// effect).
  final PropertyPlans plans;

  /// Each year's practice progress by practice key.
  final Map<int, Map<String, PracticeProgress>> _progressByYear;

  /// "Report required" (CAD-2).
  final ReportRequirement reportRequirement;

  /// The annual report's due date, or null when it isn't set (SCH-7).
  final MonthDay? reportDue;

  /// The appraisal district's name, or null when it isn't known.
  final String? districtName;

  /// The current person's chores for this property (SCH-8, O5), deleted
  /// ones already left out by the data layer. Disabled ones are kept here
  /// and skipped by the rules.
  final List<ChoreInfo> chores;

  /// The progress of [year] by practice key; empty when none was given,
  /// so every practice is Not started.
  Map<String, PracticeProgress> progressIn(int year) =>
      _progressByYear[year] ?? const {};

  /// [practice]'s progress in [year]: Not started when none was given.
  ///
  /// Throws an [ArgumentError] when the given progress is for another year.
  PracticeProgress progressOf(PlannedPracticeInfo practice, int year) =>
      practiceProgressIn(practice, year, progressIn(year));

  /// The plan in effect on the calendar date [day] (PLN-9) and its
  /// practices that apply in [day]'s year (PLN-6), or null when no saved
  /// version is in effect on it. The version in effect on each reminder's
  /// date decides what it lists (S03-2 AC9).
  PlanOnDay? planOn(DateTime day) {
    final version = versionInEffectOn(plans.versions, day);
    if (version == null) return null;
    return (
      version: version,
      practices: practicesForYear(
        version,
        plans.practicesOf(version.id),
        day.year,
      ),
    );
  }
}
