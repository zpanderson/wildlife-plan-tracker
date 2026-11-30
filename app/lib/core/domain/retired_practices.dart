/// Retired practices after a mid-year change (S02-16, "Mid-year changes",
/// PLN-8, PLN-11): practices an earlier version of the year had and the
/// year's version dropped, shown with the work logged for them.
library;

import 'entry_rules.dart';
import 'formatting.dart';
import 'plan_rules.dart';
import 'practice_progress.dart';

/// The chip on a retired practice and its entries (S02-16 AC7, AC8).
const retiredLabel = 'Retired';

/// Home's section heading for retired practices (S02-16 AC7).
const retiredPracticesTitle = 'Retired practices';

/// The text under Home's "Retired practices" heading (S02-16 AC7).
const retiredPracticesText =
    'Dropped from your plan this year. Work logged for these is kept but '
    "doesn't count toward this year's targets.";

/// A practice dropped from the plan during a year.
final class RetiredPractice {
  const RetiredPractice({required this.practice, required this.droppedOn});

  /// The practice as the latest version that dropped it describes it.
  final PlannedPracticeInfo practice;

  /// The first day the practice was no longer in the plan: the day after
  /// that version's `effective_to`, a date-only UTC value.
  final DateTime droppedOn;

  String get practiceKey => practice.practiceKey;

  /// "Habitat control · Dropped Jul 1, 2026" (S02-16 AC7).
  String get subtitle =>
      '${practice.activity.label} · Dropped ${formatDate(droppedOn)}';

  @override
  String toString() => 'RetiredPractice($practiceKey, dropped $droppedOn)';
}

/// The practices retired in [year] on [today] (a local calendar date),
/// from the saved [versions] and their practices ([practicesByVersion],
/// keyed by version id). In activity order, then by when they were
/// dropped, then in plan order.
///
/// A practice is retired in [year] when its key applied in [year] under a
/// version W other than the year's version V ([versionForYear]), where W
/// was in effect on some day from Jan 1 of [year] to the earlier of Dec 31
/// of [year] and [today], and the key is not among V's practices that apply
/// in [year]. A version counts only from its effective date, so a change at
/// the year boundary, or one taking effect after [today], retires nothing,
/// and a version that ends before it begins counts not at all.
/// The description and activity come from the latest such W, and
/// [RetiredPractice.droppedOn] is the day after its `effective_to`.
List<RetiredPractice> retiredPractices({
  required int year,
  required DateTime today,
  required Iterable<PlanVersionInfo> versions,
  required Map<String, List<PlannedPracticeInfo>> practicesByVersion,
}) {
  // Saved versions that were in effect on some day: one that ends before
  // it begins (a tie a merge could leave) is never in effect, so it
  // retires nothing and its practices are never retired (S02-23 AC12).
  final saved = [
    for (final version in versions)
      if (version.isEverInEffect) version,
  ];
  final current = versionForYear(saved, year, today);
  if (current == null) return const [];
  final windowStart = DateTime.utc(year);
  final yearEnd = DateTime.utc(year, 12, 31);
  final day = dateOnly(today);
  final windowEnd = day.isBefore(yearEnd) ? day : yearEnd;
  if (windowEnd.isBefore(windowStart)) return const [];

  final keptKeys = {
    for (final practice
        in practicesByVersion[current.id] ?? const <PlannedPracticeInfo>[])
      if (practice.appliesInYear(year, plan: current)) practice.practiceKey,
  };

  // Earlier versions first, so a later one replaces what an earlier one
  // said about the same key.
  final earlier =
      [
        for (final version in saved)
          if (version.id != current.id &&
              version.effectiveTo != null &&
              _inEffectBetween(version, windowStart, windowEnd))
            version,
      ]..sort(
        (a, b) =>
            dateOnly(a.effectiveFrom!).compareTo(dateOnly(b.effectiveFrom!)),
      );

  final byKey = <String, RetiredPractice>{};
  for (final version in earlier) {
    final droppedOn = dateOnly(version.effectiveTo!)
        .add(const Duration(days: 1));
    for (final practice
        in practicesByVersion[version.id] ?? const <PlannedPracticeInfo>[]) {
      if (keptKeys.contains(practice.practiceKey)) continue;
      if (!practice.appliesInYear(year, plan: version)) continue;
      byKey[practice.practiceKey] = RetiredPractice(
        practice: practice,
        droppedOn: droppedOn,
      );
    }
  }
  return byKey.values.toList()..sort(_byActivityThenDropped);
}

int _byActivityThenDropped(RetiredPractice a, RetiredPractice b) {
  final activity = a.practice.activity.index.compareTo(
    b.practice.activity.index,
  );
  if (activity != 0) return activity;
  final dropped = a.droppedOn.compareTo(b.droppedOn);
  if (dropped != 0) return dropped;
  return a.practice.sortOrder.compareTo(b.practice.sortOrder);
}

/// Whether [version] is in effect on some day from [from] to [to], both
/// date-only and inclusive.
bool _inEffectBetween(PlanVersionInfo version, DateTime from, DateTime to) {
  final start = dateOnly(version.effectiveFrom!);
  final end = version.effectiveTo;
  if (start.isAfter(to)) return false;
  return end == null || !dateOnly(end).isBefore(from);
}

/// A retired practice's progress in a year (S02-16 AC6): "40 of 200 acres"
/// with a target, otherwise "No entries", "1 entry" or "`<n>` entries".
/// Done marks are not read: a retired practice has no target for the year.
String retiredProgressLabel(
  RetiredPractice retired,
  int year,
  Iterable<EntryInfo> entries,
) {
  final progress = evaluatePractice(
    practice: retired.practice,
    year: year,
    entries: entries,
  );
  return progress.progressLabel ?? progress.entryCountLabel;
}
