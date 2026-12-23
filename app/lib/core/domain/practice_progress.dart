import 'activity.dart';
import 'count_word.dart';
import 'entry_rules.dart';
import 'formatting.dart' as formatting;
import 'plan_rules.dart';

/// A planned practice's status for a year (LOG-5). Persist by [name].
enum PracticeStatus {
  notStarted('Not started'),
  inProgress('In progress'),
  done('Done');

  const PracticeStatus(this.label);

  /// User-facing label, e.g. "In progress".
  final String label;
}

/// A manual "Done" mark for a practice without a target (LOG-5, Q5).
final class CompletionInfo {
  const CompletionInfo({
    required this.practiceKey,
    required this.year,
    this.deletedAt,
  });

  final String practiceKey;
  final int year;

  /// Set when the mark was undone (soft delete).
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;
}

/// An activity and the status of one of its practices, the input to the
/// 3-of-7 evaluation.
typedef ActivityStatus = ({Activity activity, PracticeStatus status});

/// A practice's status, logged amount and labels for one year.
final class PracticeProgress {
  const PracticeProgress._({
    required this.practice,
    required this.year,
    required this.status,
    required this.entryCount,
    required this.loggedTotal,
    required this.markedDone,
    required this.workedAgain,
  });

  final PlannedPracticeInfo practice;
  final int year;
  final PracticeStatus status;

  /// The year's entries for the practice, whatever their unit or amount.
  final int entryCount;

  /// The sum of the year's amounts logged in the practice's unit, rounded to
  /// 2 decimal places. Amounts in another unit are left out. A place worked
  /// again counts once (S13-1; [EntryInfo.yearAmount]).
  final double loggedTotal;

  /// Whether an entry worked a place that had counted already, so
  /// [loggedTotal] is less than the entries' amounts and says why.
  final bool workedAgain;

  /// Whether a no-target practice is marked done for [year]. Always false
  /// for a practice with a target, whose marks are ignored.
  final bool markedDone;

  /// Whether the practice has a target amount greater than 0.
  bool get hasTarget => _hasTarget(practice);

  /// Only practices without a target are marked done by hand (Q5).
  bool get canMarkDone => !hasTarget;

  /// [loggedTotal] over the target, capped at 1.0; null without a target.
  double? get fraction {
    final target = practice.targetAmount;
    if (!hasTarget || target == null) return null;
    final value = loggedTotal / target;
    return value > 1.0 ? 1.0 : value;
  }

  /// "40 of 60 acres" (LOG-6), "12 of 12 boxes" or "2 of 3 done" for
  /// `each` (S08-9); null without a target. With a place worked again,
  /// "12 of 12 boxes · 2 entries" (S13-1).
  String? get progressLabel {
    final target = practice.targetAmount;
    if (!hasTarget || target == null) return null;
    return '${formatting.formatNumber(loggedTotal)} of '
        '${formatting.formatNumber(target)} '
        '${amountWord(practice.unit, target, word: practice.countWord)}'
        '${workedAgain ? ' · $entryCountLabel' : ''}';
  }

  /// "No entries", "1 entry" or `"<n> entries"`.
  String get entryCountLabel => formatting.entryCountLabel(entryCount);

  /// The practice's activity and status, for the 3-of-7 evaluation.
  ActivityStatus get activityStatus =>
      (activity: practice.activity, status: status);

  @override
  String toString() =>
      'PracticeProgress(${practice.practiceKey}, $year, ${status.name})';
}

bool _hasTarget(PlannedPracticeInfo practice) {
  final target = practice.targetAmount;
  return target != null && target > 0;
}

/// Hundredths, so totals are compared after rounding to 2 decimal places.
int _hundredths(double value) => (value * 100).round();

/// The status and progress of [practice] in [year] (LOG-5, LOG-6).
///
/// Counts the [entries] for the practice's key that start in [year] and are
/// not deleted. They come from `countedOnce` (S13-1, D91), so that a place
/// worked twice counts once. Amounts in another unit are not added to the
/// total but the entry still counts as work logged.
///
/// With a target: Not started with no entries, Done when the rounded total
/// reaches the rounded target, otherwise In progress. Manual marks are
/// ignored. Without a target (null or 0): Done when an active mark in
/// [completions] exists for that key and year, otherwise In progress with at
/// least one entry, otherwise Not started.
PracticeProgress evaluatePractice({
  required PlannedPracticeInfo practice,
  required int year,
  required Iterable<EntryInfo> entries,
  Iterable<CompletionInfo> completions = const [],
}) {
  var entryCount = 0;
  var sum = 0.0;
  var workedAgain = false;
  for (final entry in entries) {
    if (entry.isDeleted ||
        entry.year != year ||
        entry.practiceKey != practice.practiceKey) {
      continue;
    }
    entryCount++;
    final amount = entry.yearAmount;
    if (amount != null && entry.unit == practice.unit) {
      sum += amount;
      workedAgain |= entry.counted?.again ?? false;
    }
  }
  // Round once, after summing, so 0.7 + 0.1 (0.7999…) reaches 0.8.
  final hundredths = _hundredths(sum);
  final loggedTotal = hundredths / 100;

  final hasTarget = _hasTarget(practice);
  final markedDone =
      !hasTarget &&
      completions.any(
        (c) =>
            !c.isDeleted &&
            c.year == year &&
            c.practiceKey == practice.practiceKey,
      );

  final PracticeStatus status;
  if (hasTarget) {
    status = entryCount == 0
        ? PracticeStatus.notStarted
        : hundredths >= _hundredths(practice.targetAmount!)
        ? PracticeStatus.done
        : PracticeStatus.inProgress;
  } else {
    status = markedDone
        ? PracticeStatus.done
        : entryCount > 0
        ? PracticeStatus.inProgress
        : PracticeStatus.notStarted;
  }

  return PracticeProgress._(
    practice: practice,
    year: year,
    status: status,
    entryCount: entryCount,
    loggedTotal: loggedTotal,
    markedDone: markedDone,
    workedAgain: workedAgain,
  );
}

/// [evaluatePractice] for each of [practices], in the given order.
List<PracticeProgress> evaluatePractices({
  required Iterable<PlannedPracticeInfo> practices,
  required int year,
  required Iterable<EntryInfo> entries,
  Iterable<CompletionInfo> completions = const [],
}) {
  final entriesByKey = <String, List<EntryInfo>>{};
  for (final entry in entries) {
    final key = entry.practiceKey;
    if (key != null) entriesByKey.putIfAbsent(key, () => []).add(entry);
  }
  final completionList = completions.toList();
  return [
    for (final practice in practices)
      evaluatePractice(
        practice: practice,
        year: year,
        entries: entriesByKey[practice.practiceKey] ?? const [],
        completions: completionList,
      ),
  ];
}
