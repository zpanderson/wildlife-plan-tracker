/// The S03-2 and S03-3 fixture: "Hilltop Ranch" (`P1`), default settings,
/// and v1 active from 2026-01-01, ongoing.
library;

import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_input.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

const notStarted = PracticeStatus.notStarted;
const inProgress = PracticeStatus.inProgress;
const done = PracticeStatus.done;

/// A wall-clock value, or a date when only [y], [m] and [d] are given.
DateTime at(int y, int m, int d, [int h = 0, int min = 0]) =>
    DateTime.utc(y, m, d, h, min);

PlanVersionInfo version({
  String id = 'v1',
  int number = 1,
  PlanVersionStatus status = PlanVersionStatus.active,
  int startYear = 2026,
  int? endYear,
  DateTime? from,
  DateTime? to,
}) => PlanVersionInfo(
  id: id,
  versionNumber: number,
  status: status,
  effectiveFrom: from ?? DateTime.utc(startYear),
  effectiveTo: to,
  startYear: startYear,
  endYear: endYear,
);

PlannedPracticeInfo practice(
  String description,
  Activity activity,
  int startMonth,
  int endMonth, {
  String? key,
  double? target,
  List<int> years = const [],
  Frequency frequency = Frequency.once,
}) => PlannedPracticeInfo(
  practiceKey: key ?? 'key-$description',
  activity: activity,
  description: description,
  unit: PracticeUnit.acres,
  targetAmount: target,
  years: years,
  window: TimingWindow(startMonth, endMonth),
  frequency: frequency,
);

// S03-2 and S03-3's practices, in v1's plan order.
final burn = practice(
  'Prescribed burning',
  Activity.habitatControl,
  12,
  3,
  target: 200,
  key: 'burn',
);
final brush = practice(
  'Brush management',
  Activity.habitatControl,
  8,
  2,
  target: 60,
  key: 'brush',
);
final water = practice(
  'Water source checks',
  Activity.supplementalWater,
  5,
  9,
  frequency: Frequency.monthly,
  key: 'water',
);
final feeders = practice(
  'Feeders and mineral supplements',
  Activity.supplementalFood,
  1,
  12,
  frequency: Frequency.weekly,
  key: 'feeders',
);
final harvest = practice(
  'Harvest records',
  Activity.census,
  11,
  1,
  key: 'harvest',
);
final spotlight = practice(
  'Spotlight counts',
  Activity.census,
  8,
  10,
  key: 'spotlight',
);

/// S03-3's v1 practices, in plan order.
List<PlannedPracticeInfo> get s033Practices => [
  burn,
  brush,
  water,
  feeders,
  harvest,
  spotlight,
];

var _entryId = 0;

/// [p]'s progress in [year] with [status]. In progress with a target logs
/// [amount] (default half the target); Done logs the target, or marks a
/// practice without one done.
PracticeProgress progress(
  PlannedPracticeInfo p,
  int year,
  PracticeStatus status, {
  double? amount,
}) {
  final target = p.targetAmount;
  final entries = <EntryInfo>[];
  final completions = <CompletionInfo>[];
  EntryInfo entry(double? value) => EntryInfo(
    id: 'e${_entryId++}',
    activity: p.activity,
    practiceKey: p.practiceKey,
    startDate: DateTime.utc(year, 6, 1),
    amount: value,
    unit: PracticeUnit.acres,
  );
  switch (status) {
    case PracticeStatus.notStarted:
      break;
    case PracticeStatus.inProgress:
      entries.add(entry(target == null ? null : (amount ?? target / 2)));
    case PracticeStatus.done:
      if (target == null) {
        completions.add(CompletionInfo(practiceKey: p.practiceKey, year: year));
      } else {
        entries.add(entry(target));
      }
  }
  final result = evaluatePractice(
    practice: p,
    year: year,
    entries: entries,
    completions: completions,
  );
  assert(result.status == status);
  return result;
}

/// Hilltop Ranch with [practices] in v1 (or [versions] and
/// [practicesByVersion]), and [progressByYear].
PropertyScheduleInput hilltop({
  String id = 'P1',
  String name = 'Hilltop Ranch',
  List<PlannedPracticeInfo> practices = const [],
  List<PlanVersionInfo>? versions,
  Map<String, List<PlannedPracticeInfo>>? practicesByVersion,
  Map<int, List<PracticeProgress>> progressByYear = const {},
  ReportRequirement reportRequirement = ReportRequirement.unknown,
  MonthDay? reportDue,
  String? districtName,
  List<ChoreInfo> chores = const [],
}) => PropertyScheduleInput(
  id: id,
  name: name,
  plans: PropertyPlans(
    versions: versions ?? [version()],
    practicesByVersion: practicesByVersion ?? {'v1': practices},
  ),
  progressByYear: progressByYear,
  reportRequirement: reportRequirement,
  reportDue: reportDue,
  districtName: districtName,
  chores: chores,
);

/// The `fireAt`s of [notifications] as "2026-12-01 08:00", for readable
/// failures.
List<String> times(Iterable<PlannedNotification> notifications) => [
  for (final n in notifications) _text(n.fireAt),
];

String _text(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')} '
    '${t.hour.toString().padLeft(2, '0')}:'
    '${t.minute.toString().padLeft(2, '0')}';
