/// What is due and when (S02-17, SCH-1, SCH-3): a month's agenda, the
/// practices whose window has ended without being done, and what is left
/// to do this month.
///
/// The inputs are S01-4's models: the version that counts for the year
/// (`versionForYear`), its practices in plan order and their
/// [PracticeProgress] for that year by practice key. Nothing here reads the
/// database. S02-18's Agenda and Home sections use these, and so does
/// Sprint 3's monthly plan notification (S03-3).
library;

import 'activity.dart';
import 'plan_rules.dart';
import 'practice_progress.dart';
import 'timing_window.dart';

/// The tag an agenda item gets in its month (the shared labels' "Agenda
/// tags").
enum AgendaTag {
  /// The month is the window's first month.
  opensThisMonth('Opens this month'),

  /// The month is the window's last month.
  closesThisMonth('Closes this month'),

  /// The window is this one month (e.g. May–May).
  thisMonthOnly('This month only');

  const AgendaTag(this.label);

  /// User-facing label, e.g. "Opens this month".
  final String label;
}

/// The tag [window] gets in [month] (1–12): "Opens this month" in its first
/// month, "Closes this month" in its last, "This month only" when it is one
/// month. A window covering all 12 months (Jan–Dec, Feb–Jan) never gets a
/// tag, and neither does a month outside the window.
///
/// Throws a [RangeError] when [month] is outside 1–12.
AgendaTag? agendaTag(TimingWindow window, int month) {
  if (!window.containsMonth(month) || window.coversWholeYear) return null;
  final opens = month == window.startMonth;
  final closes = month == window.endMonth;
  if (opens && closes) return AgendaTag.thisMonthOnly;
  if (opens) return AgendaTag.opensThisMonth;
  if (closes) return AgendaTag.closesThisMonth;
  return null;
}

/// The last day of [window] in [year], a date-only UTC value: the end of
/// the last of its [TimingWindow.periodsInYear]. A window that wraps the
/// year end has a December part, so this is Dec 31 for it, as for any
/// year-round window.
DateTime windowEndInYear(TimingWindow window, int year) =>
    window.periodsInYear(year).last.end;

/// [progress] keyed by practice key, for the functions below.
Map<String, PracticeProgress> progressByKey(
  Iterable<PracticeProgress> progress,
) => {for (final p in progress) p.practice.practiceKey: p};

/// A practice in a month's agenda (SCH-3).
final class AgendaItem {
  const AgendaItem._({
    required this.month,
    required this.practice,
    required this.progress,
    required this.tag,
  });

  /// The agenda's month, 1–12.
  final int month;

  /// The practice, as the year's version has it.
  final PlannedPracticeInfo practice;

  /// The practice's status and progress in the agenda's year.
  final PracticeProgress progress;

  /// "Opens this month", "Closes this month", "This month only", or null.
  final AgendaTag? tag;

  /// The agenda's year.
  int get year => progress.year;

  PracticeStatus get status => progress.status;

  /// "40 of 60 acres"; null when the practice has no target.
  String? get progressLabel => progress.progressLabel;

  @override
  String toString() =>
      'AgendaItem(${practice.practiceKey}, $year-$month, ${status.name}, '
      '${tag?.name})';
}

/// A practice whose window has ended this year without it being Done.
final class OverduePractice {
  const OverduePractice._({
    required this.practice,
    required this.progress,
    required this.windowEndedOn,
    this.addedAfterWindow = false,
  });

  /// The practice, as the year's version has it.
  final PlannedPracticeInfo practice;

  /// The practice's status and progress in today's year.
  final PracticeProgress progress;

  /// The last day of the practice's window in today's year
  /// ([windowEndInYear]), a date-only UTC value.
  final DateTime windowEndedOn;

  /// Whether the plan added the practice only after its window had ended
  /// (S02-23 AC10): no saved version in effect on [windowEndedOn] had it
  /// for that year. It is still overdue; only its label differs. False
  /// unless set by [addedAfterItsWindow].
  final bool addedAfterWindow;

  /// This overdue practice, marked as added after its window.
  OverduePractice addedAfterItsWindow() => OverduePractice._(
    practice: practice,
    progress: progress,
    windowEndedOn: windowEndedOn,
    addedAfterWindow: true,
  );

  /// Not started or In progress; never Done.
  PracticeStatus get status => progress.status;

  /// "40 of 60 acres"; null when the practice has no target.
  String? get progressLabel => progress.progressLabel;

  @override
  String toString() =>
      'OverduePractice(${practice.practiceKey}, ended $windowEndedOn, '
      '${status.name}${addedAfterWindow ? ', added after' : ''})';
}

/// The agenda for [month] (1–12) of [year] (SCH-3): every one of
/// [practices] that applies in [year] under [version] and whose window
/// contains [month], in activity enum order and then plan order (the order
/// of [practices]). Done practices are included, with their status.
///
/// [version] is the version that counts for [year] (`versionForYear`), and
/// [practices] are its practices. With no version, or none of its practices
/// applying in [year], the agenda is empty.
///
/// [progress] holds each practice's [PracticeProgress] for [year] by
/// practice key. A practice missing from it has nothing logged: Not
/// started, with "0 of 60 acres" for a 60-acre target.
///
/// Throws a [RangeError] when [month] is outside 1–12, and an
/// [ArgumentError] when a progress used is for another year.
List<AgendaItem> agendaForMonth({
  required int year,
  required int month,
  required PlanVersionInfo? version,
  required Iterable<PlannedPracticeInfo> practices,
  required Map<String, PracticeProgress> progress,
}) {
  RangeError.checkValueInInterval(month, 1, 12, 'month');
  if (version == null) return const [];
  final inMonth = [
    for (final practice in practices)
      if (practice.appliesInYear(year, plan: version) &&
          practice.window.containsMonth(month))
        practice,
  ];
  return [
    for (final activity in Activity.values)
      for (final practice in inMonth)
        if (practice.activity == activity)
          AgendaItem._(
            month: month,
            practice: practice,
            progress: practiceProgressIn(practice, year, progress),
            tag: agendaTag(practice.window, month),
          ),
  ];
}

/// The practices whose window has ended in [today]'s year without being
/// Done (Q17): each of [practices] that applies in that year under
/// [version], whose [windowEndInYear] is before [today], and whose status
/// isn't Done. Not started and In progress are both overdue.
///
/// Oldest [OverduePractice.windowEndedOn] first, then plan order (the order
/// of [practices]). A window that wraps the year end, or covers the whole
/// year, ends on Dec 31, so it is never overdue during the year.
///
/// [today] is today's local date (its time of day is ignored). [version]
/// is the version that counts for today's year, [practices] its practices,
/// and [progress] their progress for today's year by practice key, as for
/// [agendaForMonth].
///
/// Throws an [ArgumentError] when a progress used is for another year.
List<OverduePractice> overduePractices({
  required DateTime today,
  required PlanVersionInfo? version,
  required Iterable<PlannedPracticeInfo> practices,
  required Map<String, PracticeProgress> progress,
}) {
  if (version == null) return const [];
  final year = today.year;
  final day = dateOnly(today);
  final overdue = <(int, OverduePractice)>[];
  for (final (index, practice) in practices.indexed) {
    if (!practice.appliesInYear(year, plan: version)) continue;
    final endedOn = windowEndInYear(practice.window, year);
    if (!endedOn.isBefore(day)) continue;
    final itsProgress = practiceProgressIn(practice, year, progress);
    if (itsProgress.status == PracticeStatus.done) continue;
    overdue.add((
      index,
      OverduePractice._(
        practice: practice,
        progress: itsProgress,
        windowEndedOn: endedOn,
      ),
    ));
  }
  // The plan index breaks ties, since List.sort isn't stable.
  overdue.sort((a, b) {
    final byDay = a.$2.windowEndedOn.compareTo(b.$2.windowEndedOn);
    return byDay != 0 ? byDay : a.$1.compareTo(b.$1);
  });
  return [for (final (_, item) in overdue) item];
}

/// What is left to do this month: [agendaForMonth] for [today]'s year and
/// month without the Done items, in the same order. [today] is today's
/// local date; the other inputs are as for [agendaForMonth], for today's
/// year.
List<AgendaItem> scheduledThisMonth({
  required DateTime today,
  required PlanVersionInfo? version,
  required Iterable<PlannedPracticeInfo> practices,
  required Map<String, PracticeProgress> progress,
}) => [
  for (final item in agendaForMonth(
    year: today.year,
    month: today.month,
    version: version,
    practices: practices,
    progress: progress,
  ))
    if (item.status != PracticeStatus.done) item,
];

/// [practice]'s progress for [year] from [progress] (keyed by practice
/// key), or, when it has none, its progress with nothing logged: Not
/// started. The reminder rules (S03-2, S03-3) use it too.
///
/// Throws an [ArgumentError] when the progress found is for another year.
PracticeProgress practiceProgressIn(
  PlannedPracticeInfo practice,
  int year,
  Map<String, PracticeProgress> progress,
) {
  final found = progress[practice.practiceKey];
  if (found == null) {
    return evaluatePractice(practice: practice, year: year, entries: const []);
  }
  if (found.year != year) {
    throw ArgumentError.value(
      found,
      'progress',
      'is for ${found.year}, not $year',
    );
  }
  return found;
}
