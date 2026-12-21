import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/schedule.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

const done = PracticeStatus.done;
const inProgress = PracticeStatus.inProgress;
const notStarted = PracticeStatus.notStarted;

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
  PracticeUnit unit = PracticeUnit.acres,
  List<int> years = const [],
}) => PlannedPracticeInfo(
  practiceKey: key ?? description,
  activity: activity,
  description: description,
  unit: unit,
  targetAmount: target,
  years: years,
  window: TimingWindow(startMonth, endMonth),
);

var _id = 0;

EntryInfo entry(
  PlannedPracticeInfo practice,
  DateTime date, {
  double? amount,
}) => EntryInfo(
  id: 'e${_id++}',
  practiceKey: practice.practiceKey,
  activity: practice.activity,
  startDate: date,
  amount: amount,
  unit: amount == null ? null : practice.unit,
);

/// The year's progress of [practices] by key, from [entries] and the done
/// marks for the keys in [markedDone].
Map<String, PracticeProgress> progressFor(
  int year,
  List<PlannedPracticeInfo> practices, {
  List<EntryInfo> entries = const [],
  Set<String> markedDone = const {},
}) => progressByKey(
  evaluatePractices(
    practices: practices,
    year: year,
    entries: entries,
    completions: [
      for (final key in markedDone)
        CompletionInfo(practiceKey: key, year: year),
    ],
  ),
);

/// One practice's progress for [year] with the given [status]: Not started
/// with nothing logged, In progress with one entry, Done with a done mark.
Map<String, PracticeProgress> withStatus(
  PlannedPracticeInfo practice,
  PracticeStatus status, {
  int year = 2026,
}) => progressFor(
  year,
  [practice],
  entries: [
    if (status == inProgress) entry(practice, DateTime.utc(year, 6, 1)),
  ],
  markedDone: {if (status == done) practice.practiceKey},
);

List<OverduePractice> overdueOn(
  DateTime today,
  List<PlannedPracticeInfo> practices, {
  PlanVersionInfo? plan,
  Map<String, PracticeProgress>? progress,
}) => overduePractices(
  today: today,
  version: plan ?? version(startYear: 2024),
  practices: practices,
  progress: progress ?? progressFor(today.year, practices),
);

/// Every day of [year], as local dates like Home's clock gives.
Iterable<DateTime> daysOf(int year) sync* {
  for (
    var day = DateTime.utc(year);
    day.year == year;
    day = day.add(const Duration(days: 1))
  ) {
    yield DateTime(day.year, day.month, day.day);
  }
}

typedef AgendaSummary = (
  PlannedPracticeInfo,
  int,
  int,
  PracticeStatus,
  String?,
  AgendaTag?,
);

void main() {
  group('agenda month (SCH-3)', () {
    // In plan order, mixing activities, so the enum order shows.
    final harvest = practice('Harvest records', Activity.census, 11, 1);
    final burning = practice(
      'Prescribed burning',
      Activity.habitatControl,
      12,
      3,
      target: 200,
    );
    final coolSeason = practice(
      'Cool-season food plots',
      Activity.supplementalFood,
      9,
      10,
      target: 5,
    );
    final brush = practice(
      'Brush management',
      Activity.habitatControl,
      8,
      2,
      target: 60,
    );
    final nestBoxes = practice(
      'Nest box setup',
      Activity.supplementalShelter,
      1,
      2,
      target: 10,
      unit: PracticeUnit.each,
    );
    final feeders = practice(
      'Feeders and mineral supplements',
      Activity.supplementalFood,
      1,
      12,
    );
    final practices = [harvest, burning, coolSeason, brush, nestBoxes, feeders];
    final plan = version(startYear: 2026);

    /// 2026: burning 40 of 200 acres, brush Done at 60 of 60, feeders marked
    /// done, harvest records one entry.
    final progress2026 = progressFor(
      2026,
      practices,
      entries: [
        entry(burning, DateTime.utc(2026, 2, 10), amount: 40),
        entry(brush, DateTime.utc(2026, 8, 20), amount: 60),
        entry(harvest, DateTime.utc(2026, 11, 20)),
      ],
      markedDone: {feeders.practiceKey},
    );

    test('S02-17 AC3: December 2026 lists the practices whose window '
        'contains December, in activity enum order and then plan order, with '
        'status, progress label and tag', () {
      final items = agendaForMonth(
        year: 2026,
        month: 12,
        version: plan,
        practices: practices,
        progress: progress2026,
      );

      expect(items.map((i) => i.practice.description), [
        'Prescribed burning',
        'Brush management',
        'Feeders and mineral supplements',
        'Harvest records',
      ]);
      expect(items.map((i) => i.tag), [
        AgendaTag.opensThisMonth,
        null,
        null,
        null,
      ]);
      expect(items.first.tag!.label, 'Opens this month');
      expect(items.map((i) => i.status), [inProgress, done, done, inProgress]);
      expect(items.map((i) => i.progressLabel), [
        '40 of 200 acres',
        '60 of 60 acres',
        null,
        null,
      ]);
      expect(items.every((i) => i.year == 2026 && i.month == 12), isTrue);
      expect(
        items.map((i) => i.practice.description),
        isNot(contains('Nest box setup')),
      );
      expect(
        items.map((i) => i.practice.description),
        isNot(contains('Cool-season food plots')),
      );
    });

    test('S02-17 AC4: January 2027 with 2027 progress tags Harvest records '
        '"Closes this month" and Nest box setup "Opens this month"', () {
      final progress2027 = progressFor(
        2027,
        practices,
        entries: [entry(nestBoxes, DateTime.utc(2027, 1, 5), amount: 4)],
      );
      final items = agendaForMonth(
        year: 2027,
        month: 1,
        version: plan,
        practices: practices,
        progress: progress2027,
      );

      final tags = {for (final i in items) i.practice.description: i.tag};
      expect(tags, {
        'Prescribed burning': null,
        'Brush management': null,
        'Feeders and mineral supplements': null,
        'Nest box setup': AgendaTag.opensThisMonth,
        'Harvest records': AgendaTag.closesThisMonth,
      });
      expect(items.map((i) => i.practice.description), [
        'Prescribed burning',
        'Brush management',
        'Feeders and mineral supplements',
        'Nest box setup',
        'Harvest records',
      ]);
      // 2027's statuses, not 2026's.
      expect(items.map((i) => i.status), [
        notStarted,
        notStarted,
        notStarted,
        inProgress,
        notStarted,
      ]);
      expect(items.map((i) => i.progressLabel), [
        '0 of 200 acres',
        '0 of 60 acres',
        null,
        // S08-9 (2026-12-21, Q283): `each` with no word reads "done".
        '4 of 10 done',
        null,
      ]);
      expect(AgendaTag.closesThisMonth.label, 'Closes this month');
    });

    test('S02-17 AC4: a May–May window in May is "This month only"', () {
      final mayOnly = practice('Fawn survey', Activity.census, 5, 5);
      final items = agendaForMonth(
        year: 2026,
        month: 5,
        version: plan,
        practices: [mayOnly],
        progress: const {},
      );
      expect(items.single.tag, AgendaTag.thisMonthOnly);
      expect(items.single.tag!.label, 'This month only');
      for (var month = 1; month <= 12; month++) {
        if (month == 5) continue;
        expect(
          agendaForMonth(
            year: 2026,
            month: month,
            version: plan,
            practices: [mayOnly],
            progress: const {},
          ),
          isEmpty,
          reason: 'month $month',
        );
      }
    });

    test('S02-17 AC4: a window covering all 12 months (Jan–Dec or Feb–Jan) '
        'is in every month and never gets a tag', () {
      final yearRound = practice('Feeders', Activity.supplementalFood, 1, 12);
      final febJan = practice('Water checks', Activity.supplementalWater, 2, 1);
      for (var month = 1; month <= 12; month++) {
        final items = agendaForMonth(
          year: 2026,
          month: month,
          version: plan,
          practices: [febJan, yearRound],
          progress: const {},
        );
        expect(items.map((i) => i.practice.description), [
          'Water checks',
          'Feeders',
        ], reason: 'month $month');
        expect(items.map((i) => i.tag), [null, null], reason: 'month $month');
      }
    });

    test('S02-17 AC4: agendaTag over every window and month: opens in the '
        'first month, closes in the last, none in between or outside', () {
      for (var start = 1; start <= 12; start++) {
        for (var end = 1; end <= 12; end++) {
          final window = TimingWindow(start, end);
          for (var month = 1; month <= 12; month++) {
            final expected =
                !window.containsMonth(month) || window.coversWholeYear
                ? null
                : start == end
                ? AgendaTag.thisMonthOnly
                : month == start
                ? AgendaTag.opensThisMonth
                : month == end
                ? AgendaTag.closesThisMonth
                : null;
            expect(
              agendaTag(window, month),
              expected,
              reason: '${window.label} in $month',
            );
          }
        }
      }
    });

    test('S02-17 AC4: wrapping windows across the year end: Dec–Feb opens '
        'in December, closes in February, and has no tag in January', () {
      final decFeb = TimingWindow(12, 2);
      expect(agendaTag(decFeb, 12), AgendaTag.opensThisMonth);
      expect(agendaTag(decFeb, 1), isNull);
      expect(agendaTag(decFeb, 2), AgendaTag.closesThisMonth);
      expect(agendaTag(decFeb, 3), isNull);
      final novJan = TimingWindow(11, 1);
      expect(agendaTag(novJan, 11), AgendaTag.opensThisMonth);
      expect(agendaTag(novJan, 12), isNull);
      expect(agendaTag(novJan, 1), AgendaTag.closesThisMonth);
    });

    test('S02-17 AC4: in February of a leap year, Dec–Feb is in the agenda '
        'with "Closes this month"', () {
      final burn = practice('Winter burn', Activity.habitatControl, 12, 2);
      final items = agendaForMonth(
        year: 2028,
        month: 2,
        version: plan,
        practices: [burn],
        progress: progressFor(2028, [burn]),
      );
      expect(items.single.tag, AgendaTag.closesThisMonth);
      expect(items.single.year, 2028);
    });

    test('S02-17 AC5: a practice limited to [2027] is in no 2026 month, and '
        'in its 2027 months', () {
      final limited = practice(
        'Brush management',
        Activity.habitatControl,
        8,
        2,
        years: [2027],
      );
      for (var month = 1; month <= 12; month++) {
        expect(
          agendaForMonth(
            year: 2026,
            month: month,
            version: plan,
            practices: [limited],
            progress: const {},
          ),
          isEmpty,
          reason: '2026-$month',
        );
      }
      expect(
        agendaForMonth(
          year: 2027,
          month: 8,
          version: plan,
          practices: [limited],
          progress: const {},
        ).single.tag,
        AgendaTag.opensThisMonth,
      );
    });

    test('S02-17 AC5: no version (null) gives an empty agenda', () {
      for (var month = 1; month <= 12; month++) {
        expect(
          agendaForMonth(
            year: 2026,
            month: month,
            version: null,
            practices: practices,
            progress: progress2026,
          ),
          isEmpty,
        );
      }
    });

    test('S02-17 AC5: a version whose practices don\'t apply in the year '
        'gives an empty agenda', () {
      // The plan years ended (2020–2024), or every practice is limited to
      // another year.
      final ended = version(startYear: 2020, endYear: 2024);
      final onlyIn2030 = [
        for (final p in [burning, brush, feeders])
          practice(
            p.description,
            p.activity,
            p.window.startMonth,
            p.window.endMonth,
            years: [2030],
          ),
      ];
      for (var month = 1; month <= 12; month++) {
        expect(
          agendaForMonth(
            year: 2026,
            month: month,
            version: ended,
            practices: practices,
            progress: const {},
          ),
          isEmpty,
        );
        expect(
          agendaForMonth(
            year: 2026,
            month: month,
            version: plan,
            practices: onlyIn2030,
            progress: const {},
          ),
          isEmpty,
        );
      }
    });

    test('S02-17 AC5: a plan with no practices gives an empty agenda', () {
      for (var month = 1; month <= 12; month++) {
        expect(
          agendaForMonth(
            year: 2026,
            month: month,
            version: plan,
            practices: const [],
            progress: const {},
          ),
          isEmpty,
        );
      }
    });

    test(
      'S02-17 AC3: a practice with no progress given has nothing logged',
      () {
        final items = agendaForMonth(
          year: 2026,
          month: 12,
          version: plan,
          practices: [burning, harvest],
          progress: const {},
        );
        expect(items.map((i) => i.status), [notStarted, notStarted]);
        expect(items.map((i) => i.progressLabel), ['0 of 200 acres', null]);
      },
    );

    test('S02-17 AC3: progress for another year is refused, and a month '
        'outside 1–12 is a RangeError', () {
      expect(
        () => agendaForMonth(
          year: 2027,
          month: 1,
          version: plan,
          practices: practices,
          progress: progress2026,
        ),
        throwsArgumentError,
      );
      for (final month in [0, 13]) {
        expect(
          () => agendaForMonth(
            year: 2026,
            month: month,
            version: plan,
            practices: practices,
            progress: progress2026,
          ),
          throwsRangeError,
        );
      }
    });
  });

  group('overdue practices', () {
    final water = practice(
      'Water source checks',
      Activity.supplementalWater,
      5,
      9,
    );

    test('S02-17 AC6: May–Sep, Not started, isn\'t overdue on 2026-09-30 and '
        'is on 2026-10-01, with windowEndedOn 2026-09-30', () {
      expect(overdueOn(DateTime(2026, 9, 30), [water]), isEmpty);
      expect(overdueOn(DateTime(2026, 9, 30, 23, 59, 59), [water]), isEmpty);

      final overdue = overdueOn(DateTime(2026, 10, 1), [water]);
      expect(overdue.single.practice, same(water));
      expect(overdue.single.windowEndedOn, DateTime.utc(2026, 9, 30));
      expect(overdue.single.status, notStarted);
      expect(overdueOn(DateTime(2026, 12, 31), [water]), hasLength(1));
    });

    test('S02-17 AC6: In progress is still overdue; Done is not', () {
      final today = DateTime(2026, 10, 1);
      final started = overdueOn(today, [
        water,
      ], progress: withStatus(water, inProgress));
      expect(started.single.status, inProgress);
      expect(
        overdueOn(today, [water], progress: withStatus(water, done)),
        isEmpty,
      );
    });

    test('S02-17 AC6: a practice with a target is overdue until its target '
        'is reached, and shows its progress', () {
      final plots = practice(
        'Warm-season food plots',
        Activity.supplementalFood,
        3,
        5,
        target: 5,
      );
      final today = DateTime(2026, 7, 1);
      final partly = overdueOn(
        today,
        [plots],
        progress: progressFor(
          2026,
          [plots],
          entries: [entry(plots, DateTime.utc(2026, 4, 1), amount: 2)],
        ),
      );
      expect(partly.single.progressLabel, '2 of 5 acres');
      expect(
        overdueOn(
          today,
          [plots],
          progress: progressFor(
            2026,
            [plots],
            entries: [entry(plots, DateTime.utc(2026, 4, 1), amount: 5)],
          ),
        ),
        isEmpty,
      );
    });

    test('S02-17 AC7: windows that wrap the year end (Dec–Feb, Nov–Jan, '
        'Aug–Feb) are never overdue on any day of the year', () {
      final wrapping = [
        practice('Dec–Feb', Activity.habitatControl, 12, 2),
        practice('Nov–Jan', Activity.census, 11, 1),
        practice('Aug–Feb', Activity.habitatControl, 8, 2),
      ];
      expect(overdueOn(DateTime(2026, 3, 15), wrapping), isEmpty);
      expect(overdueOn(DateTime(2026, 11, 30), wrapping), isEmpty);
      for (final year in [2026, 2028]) {
        for (final day in daysOf(year)) {
          expect(overdueOn(day, wrapping), isEmpty, reason: '$day');
        }
      }
      for (final p in wrapping) {
        expect(windowEndInYear(p.window, 2026), DateTime.utc(2026, 12, 31));
      }
    });

    test('S02-17 AC7: Jan–Dec and Feb–Jan are never overdue (Q17)', () {
      final yearRound = [
        practice('Jan–Dec', Activity.supplementalFood, 1, 12),
        practice('Feb–Jan', Activity.supplementalWater, 2, 1),
      ];
      for (final year in [2026, 2028]) {
        for (final day in daysOf(year)) {
          expect(overdueOn(day, yearRound), isEmpty, reason: '$day');
        }
      }
    });

    test('S02-17 AC8: on 2026-11-29, Mar–May and Aug–Oct (Not started) are '
        'overdue, oldest windowEndedOn first', () {
      // Spotlight counts first in plan order, so the dates decide.
      final spotlight = practice('Spotlight counts', Activity.census, 8, 10);
      final foodPlots = practice(
        'Warm-season food plots',
        Activity.supplementalFood,
        3,
        5,
      );
      final overdue = overdueOn(DateTime(2026, 11, 29), [spotlight, foodPlots]);
      expect(overdue.map((o) => o.practice.description), [
        'Warm-season food plots',
        'Spotlight counts',
      ]);
      expect(overdue.map((o) => o.windowEndedOn), [
        DateTime.utc(2026, 5, 31),
        DateTime.utc(2026, 10, 31),
      ]);
    });

    test('S02-17 AC8: practices whose windows end on the same day keep plan '
        'order, not activity order', () {
      final census = practice('Spotlight counts', Activity.census, 8, 10);
      final habitat = practice(
        'Brush management',
        Activity.habitatControl,
        9,
        10,
      );
      final water = practice(
        'Trough repair',
        Activity.supplementalWater,
        10,
        10,
      );
      final overdue = overdueOn(DateTime(2026, 11, 29), [
        census,
        habitat,
        water,
      ]);
      expect(overdue.map((o) => o.practice.description), [
        'Spotlight counts',
        'Brush management',
        'Trough repair',
      ]);
    });

    test('S02-17 AC9: Jan–Feb in 2028 isn\'t overdue on Feb 29 and is on '
        'Mar 1, with windowEndedOn 2028-02-29; in 2027 it ends Feb 28', () {
      final janFeb = practice(
        'Nest box setup',
        Activity.supplementalShelter,
        1,
        2,
      );
      expect(overdueOn(DateTime(2028, 2, 29), [janFeb]), isEmpty);
      expect(
        overdueOn(DateTime(2028, 3, 1), [janFeb]).single.windowEndedOn,
        DateTime.utc(2028, 2, 29),
      );
      expect(overdueOn(DateTime(2027, 2, 28), [janFeb]), isEmpty);
      expect(
        overdueOn(DateTime(2027, 3, 1), [janFeb]).single.windowEndedOn,
        DateTime.utc(2027, 2, 28),
      );
      expect(windowEndInYear(janFeb.window, 2027), DateTime.utc(2027, 2, 28));
    });

    test('S02-17 AC10: a practice limited to other years is never overdue '
        'in a year it doesn\'t apply in', () {
      final limited = practice(
        'Water source checks',
        Activity.supplementalWater,
        5,
        9,
        years: [2027],
      );
      for (final day in daysOf(2026)) {
        expect(overdueOn(day, [limited]), isEmpty, reason: '$day');
      }
      expect(overdueOn(DateTime(2027, 10, 1), [limited]), hasLength(1));
      expect(overdueOn(DateTime(2028, 10, 1), [limited]), isEmpty);
    });

    test('S02-17 AC10: nothing is overdue with no version, a plan whose '
        'years have ended, or a plan with no practices', () {
      final today = DateTime(2026, 11, 29);
      expect(
        overduePractices(
          today: today,
          version: null,
          practices: [water],
          progress: const {},
        ),
        isEmpty,
      );
      expect(
        overdueOn(today, [
          water,
        ], plan: version(startYear: 2020, endYear: 2025)),
        isEmpty,
      );
      expect(overdueOn(today, const []), isEmpty);
    });

    test('S02-17 AC6: progress for another year is refused', () {
      expect(
        () => overdueOn(DateTime(2027, 10, 1), [
          water,
        ], progress: withStatus(water, done)),
        throwsArgumentError,
      );
    });

    test('S02-17 AC6 (S02-16, Q24): a practice the year\'s version dropped '
        'is neither overdue nor scheduled, even with work logged', () {
      // v1 (Jan 1 – Jun 30) has K1 and K2; v2 (from Jul 1) has K2 and K3.
      final v1 = version(
        status: PlanVersionStatus.superseded,
        to: DateTime.utc(2026, 6, 30),
      );
      final v2 = version(id: 'v2', number: 2, from: DateTime.utc(2026, 7, 1));
      final k1 = practice(
        'Prescribed burning',
        Activity.habitatControl,
        2,
        3,
        key: 'K1',
        target: 200,
      );
      final k2 = practice(
        'Water source checks',
        Activity.supplementalWater,
        5,
        9,
        key: 'K2',
      );
      final k3 = practice(
        'Food plots',
        Activity.supplementalFood,
        12,
        12,
        key: 'K3',
      );
      final plans = PropertyPlans(
        versions: [v1, v2],
        practicesByVersion: {
          'v1': [k1, k2],
          'v2': [k2, k3],
        },
      );
      final today = DateTime(2026, 12, 5);
      final yearVersion = versionForYear(plans.versions, 2026, today)!;
      expect(yearVersion.id, 'v2');
      final yearPractices = plans.practicesOf(yearVersion.id);
      // K1 has work from v1's time in the progress map too.
      final progress = progressFor(
        2026,
        [k1, ...yearPractices],
        entries: [entry(k1, DateTime.utc(2026, 3, 1), amount: 40)],
      );

      final overdue = overduePractices(
        today: today,
        version: yearVersion,
        practices: yearPractices,
        progress: progress,
      );
      expect(overdue.map((o) => o.practice.practiceKey), ['K2']);
      final scheduled = scheduledThisMonth(
        today: today,
        version: yearVersion,
        practices: yearPractices,
        progress: progress,
      );
      expect(scheduled.map((i) => i.practice.practiceKey), ['K3']);
      expect(scheduled.single.tag, AgendaTag.thisMonthOnly);
    });
  });

  group('this month', () {
    final burning = practice(
      'Prescribed burning',
      Activity.habitatControl,
      12,
      3,
      target: 200,
    );
    final brush = practice(
      'Brush management',
      Activity.habitatControl,
      8,
      2,
      target: 60,
    );
    final feeders = practice(
      'Feeders and mineral supplements',
      Activity.supplementalFood,
      1,
      12,
    );
    final harvest = practice('Harvest records', Activity.census, 11, 1);
    final water = practice(
      'Water source checks',
      Activity.supplementalWater,
      5,
      9,
    );
    final practices = [harvest, feeders, water, brush, burning];
    final plan = version(startYear: 2026);

    test('S02-17 AC11: scheduledThisMonth is the month\'s agenda without '
        'Done items, in the same order', () {
      final today = DateTime(2026, 12, 10);
      final progress = progressFor(
        2026,
        practices,
        entries: [
          entry(burning, DateTime.utc(2026, 2, 10), amount: 40),
          entry(brush, DateTime.utc(2026, 9, 1), amount: 60),
        ],
        markedDone: {feeders.practiceKey},
      );
      final agenda = agendaForMonth(
        year: 2026,
        month: 12,
        version: plan,
        practices: practices,
        progress: progress,
      );
      expect(agenda.map((i) => i.practice.description), [
        'Brush management',
        'Prescribed burning',
        'Feeders and mineral supplements',
        'Harvest records',
      ]);

      final scheduled = scheduledThisMonth(
        today: today,
        version: plan,
        practices: practices,
        progress: progress,
      );
      expect(scheduled.map((i) => i.practice.description), [
        'Prescribed burning',
        'Harvest records',
      ]);
      expect(scheduled.map((i) => i.status), [inProgress, notStarted]);
      expect(scheduled.map((i) => i.tag), [AgendaTag.opensThisMonth, null]);
      // The same items as the agenda's, less the Done ones.
      AgendaSummary summary(AgendaItem i) =>
          (i.practice, i.year, i.month, i.status, i.progressLabel, i.tag);
      expect(scheduled.map(summary), [
        for (final item in agenda)
          if (item.status != done) summary(item),
      ]);
    });

    test('S02-17 AC11: on a Feb 29 it uses February of the leap year, and '
        'the time of day doesn\'t matter', () {
      final today = DateTime(2028, 2, 29, 23, 59);
      final scheduled = scheduledThisMonth(
        today: today,
        version: plan,
        practices: practices,
        progress: progressFor(2028, practices),
      );
      expect(scheduled.map((i) => i.practice.description), [
        'Brush management',
        'Prescribed burning',
        'Feeders and mineral supplements',
      ]);
      expect(scheduled.map((i) => i.tag), [
        AgendaTag.closesThisMonth,
        null,
        null,
      ]);
    });

    test('S02-17 AC11: with every item Done, no version or no practices, '
        'nothing is scheduled', () {
      final today = DateTime(2026, 12, 10);
      expect(
        scheduledThisMonth(
          today: today,
          version: plan,
          practices: [feeders],
          progress: withStatus(feeders, done),
        ),
        isEmpty,
      );
      expect(
        scheduledThisMonth(
          today: today,
          version: null,
          practices: practices,
          progress: const {},
        ),
        isEmpty,
      );
      expect(
        scheduledThisMonth(
          today: today,
          version: plan,
          practices: const [],
          progress: const {},
        ),
        isEmpty,
      );
    });

    test('S02-17 AC11 (Q17): a practice is never both scheduled this month '
        'and overdue, on any day of the year', () {
      for (final day in daysOf(2026)) {
        final progress = progressFor(2026, practices);
        final scheduled = scheduledThisMonth(
          today: day,
          version: plan,
          practices: practices,
          progress: progress,
        ).map((i) => i.practice.practiceKey).toSet();
        final overdue = overduePractices(
          today: day,
          version: plan,
          practices: practices,
          progress: progress,
        ).map((o) => o.practice.practiceKey).toSet();
        expect(scheduled.intersection(overdue), isEmpty, reason: '$day');
      }
    });
  });
}
