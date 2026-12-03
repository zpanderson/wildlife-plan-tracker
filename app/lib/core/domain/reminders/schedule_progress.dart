/// The practice progress the reminder rules read (S03-5): what the data
/// layer puts in `PropertyScheduleInput.progressByYear`.
library;

import '../dashboard.dart';
import '../entry_rules.dart';
import '../plan_rules.dart';
import '../practice_progress.dart';

/// Every practice's progress in [year] from that year's [entries] and done
/// marks ([completions]), by practice key, for each key in any of the
/// property's saved [plans].
///
/// A practice of the year's plan (`plans.forYear(year, today)`) is measured
/// against that plan's target, as Home's dashboard does, so a reminder says
/// what Home says. Any other key (a practice of a version that takes effect
/// later in the year, or that ended) is measured against its newest saved
/// version, since a reminder's date may fall in that version.
List<PracticeProgress> scheduleProgress({
  required PropertyPlans plans,
  required int year,
  required DateTime today,
  required Iterable<EntryInfo> entries,
  Iterable<CompletionInfo> completions = const [],
}) {
  final practices = <String, PlannedPracticeInfo>{
    for (final practice
        in plans.forYear(year, today)?.practices ??
            const <PlannedPracticeInfo>[])
      practice.practiceKey: practice,
  };
  for (final version in plans.versions) {
    for (final practice in plans.practicesOf(version.id)) {
      final key = practice.practiceKey;
      if (practices.containsKey(key)) continue;
      practices[key] = plans.latestPractice(key) ?? practice;
    }
  }
  return evaluatePractices(
    practices: practices.values,
    year: year,
    entries: entries,
    completions: completions,
  );
}
