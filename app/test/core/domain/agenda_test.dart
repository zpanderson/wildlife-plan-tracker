import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/agenda.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/schedule.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

PlannedPracticeInfo _practice(
  String description,
  Activity activity,
  int startMonth,
  int endMonth, {
  double? target,
  List<int> years = const [],
}) => PlannedPracticeInfo(
  practiceKey: description,
  activity: activity,
  description: description,
  unit: PracticeUnit.acres,
  targetAmount: target,
  years: years,
  window: TimingWindow(startMonth, endMonth),
);

final _burning = _practice(
  'Prescribed burning',
  Activity.habitatControl,
  12,
  3,
  target: 200,
);
final _brush = _practice(
  'Brush management',
  Activity.habitatControl,
  8,
  2,
  target: 60,
);
final _water = _practice(
  'Water source checks',
  Activity.supplementalWater,
  5,
  9,
);
final _plots = _practice(
  'Cool-season food plots',
  Activity.supplementalFood,
  9,
  10,
);
final _harvest = _practice('Harvest records', Activity.census, 11, 1);
final _nestBox = _practice(
  'Nest box setup',
  Activity.supplementalShelter,
  1,
  2,
);

/// v1, 2026–2026 by default, with [_burning], [_brush], [_water], [_plots],
/// [_harvest] and [_nestBox].
PropertyPlans _plans({int? endYear}) {
  final v1 = PlanVersionInfo(
    id: 'v1',
    versionNumber: 1,
    status: PlanVersionStatus.active,
    effectiveFrom: DateTime.utc(2026),
    startYear: 2026,
    endYear: endYear,
  );
  return PropertyPlans(
    versions: [v1],
    practicesByVersion: {
      'v1': [_burning, _brush, _water, _plots, _harvest, _nestBox],
    },
  );
}

YearDashboard _dashboard(
  int year, {
  PropertyPlans? plans,
  List<EntryInfo> entries = const [],
  DateTime? today,
}) {
  final day = today ?? DateTime.utc(2026, 12, 10);
  return buildYearDashboard(
    year: year,
    today: day,
    plan: (plans ?? _plans()).forYear(year, day),
    entries: entries,
  );
}

EntryInfo _entry(PlannedPracticeInfo practice, DateTime date, double amount) =>
    EntryInfo(
      id: '${practice.practiceKey}-$date',
      practiceKey: practice.practiceKey,
      activity: practice.activity,
      startDate: date,
      amount: amount,
      unit: practice.unit,
    );

void main() {
  group('S02-18 AC1: the agenda months', () {
    test('S02-18 AC1: monthOf and monthAfter give December 2026 and '
        'January 2027', () {
      final december = monthOf(DateTime.utc(2026, 12, 10));
      expect(december, (year: 2026, month: 12));
      expect(monthAfter(december), (year: 2027, month: 1));
      expect(monthAfter((year: 2027, month: 1)), (year: 2027, month: 2));
      expect(monthAfter((year: 2026, month: 11)), (year: 2026, month: 12));
    });

    test('S02-18 AC1: a month\'s title is "December 2026"', () {
      expect(formatMonthYear(2026, 12), 'December 2026');
      expect(formatMonthYear(2027, 1), 'January 2027');
      expect(() => formatMonthYear(2026, 13), throwsRangeError);
      expect(formatMonthName(12), 'December');
      expect(formatMonthName(5), 'May');
      expect(() => formatMonthName(0), throwsRangeError);
    });

    test('S02-18 AC1: December uses 2026\'s statuses; January 2027\'s', () {
      final entries = [_entry(_brush, DateTime.utc(2026, 11, 2), 60)];
      final december = agendaMonthOf(_dashboard(2026, entries: entries), 12);
      final january = agendaMonthOf(
        _dashboard(2027, plans: _plans(endYear: 2027), entries: entries),
        1,
      );
      expect(december.title, 'December 2026');
      expect(january.title, 'January 2027');
      expect(
        [for (final item in december.items) item.practice.description],
        ['Prescribed burning', 'Brush management', 'Harvest records'],
      );
      expect(december.items[1].status, PracticeStatus.done);
      expect(december.items[1].progressLabel, '60 of 60 acres');
      expect(
        [for (final item in january.items) item.practice.description],
        [
          'Prescribed burning',
          'Brush management',
          'Nest box setup',
          'Harvest records',
        ],
      );
      expect(january.items[1].status, PracticeStatus.notStarted);
      expect(january.items[1].progressLabel, '0 of 60 acres');
      expect(december.emptyMessage, isNull);
      expect(january.emptyMessage, isNull);
    });
  });

  test('S02-18 AC2: an agenda row\'s subtitle is "<activity> · <window>", '
      'then " · <tag>"', () {
    final december = agendaMonthOf(_dashboard(2026), 12).items;
    expect(
      [for (final item in december) agendaSubtitle(item)],
      [
        'Habitat control · Dec–Mar · Opens this month',
        'Habitat control · Aug–Feb',
        'Census counts · Nov–Jan',
      ],
    );
    final yearRound = _practice('Feeders', Activity.supplementalFood, 1, 12);
    final plans = PropertyPlans(
      versions: _plans().versions,
      practicesByVersion: {
        'v1': [yearRound],
      },
    );
    expect(
      agendaSubtitle(
        agendaMonthOf(_dashboard(2026, plans: plans), 12).items.single,
      ),
      // S08-8 H7 (2026-12-21): no "Year-round"; the window only when there is one.
      'Supplemental food',
    );
  });

  group('S02-18 AC4 AC9: overdue', () {
    test('S02-18 AC4 AC9: overduePracticesOf gives today\'s overdue '
        'practices with "Window ended <MMM d>"', () {
      final today = DateTime.utc(2026, 12, 10);
      final overdue = overduePracticesOf(
        _dashboard(2026),
        today,
        plans: _plans(),
      );
      expect(
        [for (final item in overdue) item.practice.description],
        ['Nest box setup', 'Water source checks', 'Cool-season food plots'],
      );
      expect(
        [for (final item in overdue) windowEndedLabel(item)],
        ['Window ended Feb 28', 'Window ended Sep 30', 'Window ended Oct 31'],
      );
    });

    test('S02-18 AC4 AC9: "Window ended" reads the date\'s own fields', () {
      expect(formatMonthDay(DateTime.utc(2028, 2, 29)), 'Feb 29');
      expect(formatMonthDay(DateTime.utc(2026, 9, 30)), 'Sep 30');
    });

    test('S02-18 AC4 AC8: another year\'s dashboard is refused', () {
      final today = DateTime.utc(2026, 12, 10);
      final dashboard2027 = _dashboard(2027, plans: _plans(endYear: 2027));
      expect(
        () => overduePracticesOf(
          dashboard2027,
          today,
          plans: _plans(endYear: 2027),
        ),
        throwsArgumentError,
      );
      expect(
        () => scheduledThisMonthOf(dashboard2027, today),
        throwsArgumentError,
      );
    });
  });

  group('S02-23 AC9 AC10: a practice added after its window ended', () {
    // v1 from 2026-01-01 (to 2026-06-30) and v2 from 2026-07-01. v1 has
    // the carried practice (Mar–May) and the Apr–May food plots of AC9's
    // second case; v2 keeps both and adds the rest.
    final carried = _practice('Carried', Activity.habitatControl, 3, 5);
    final v1Plots = _practice('Old plots', Activity.supplementalFood, 4, 5);
    final warmPlots = _practice(
      'Warm-season food plots',
      Activity.supplementalFood,
      4,
      5,
    );
    final aprJun = _practice('Added Apr-Jun', Activity.supplementalWater, 4, 6);
    final junAug = _practice('Added Jun-Aug', Activity.census, 6, 8);
    final v1 = PlanVersionInfo(
      id: 'v1',
      versionNumber: 1,
      status: PlanVersionStatus.superseded,
      effectiveFrom: DateTime.utc(2026),
      effectiveTo: DateTime.utc(2026, 6, 30),
      startYear: 2026,
    );
    final v2 = PlanVersionInfo(
      id: 'v2',
      versionNumber: 2,
      status: PlanVersionStatus.active,
      effectiveFrom: DateTime.utc(2026, 7, 1),
      startYear: 2026,
    );
    final plans = PropertyPlans(
      versions: [v2, v1],
      practicesByVersion: {
        'v1': [carried, v1Plots],
        'v2': [carried, v1Plots, warmPlots, aprJun, junAug],
      },
    );

    List<OverduePractice> overdueOn(DateTime today, PropertyPlans using) =>
        overduePracticesOf(
          _dashboard(2026, plans: using, today: today),
          today,
          plans: using,
        );

    Map<String, String> labelsOn(DateTime today) => {
      for (final item in overdueOn(today, plans))
        item.practice.description: windowEndedLabel(item),
    };

    test('S02-23 AC9: on 2026-07-02, food plots v2 added with an Apr–May '
        'window read "Window ended May 31, before it was added to your '
        'plan"; v1\'s Apr–May practice reads "Window ended May 31"', () {
      final labels = labelsOn(DateTime.utc(2026, 7, 2));
      expect(
        labels['Warm-season food plots'],
        'Window ended May 31, before it was added to your plan',
      );
      expect(labels['Old plots'], 'Window ended May 31');
      expect(labels['Carried'], 'Window ended May 31');
    });

    test('S02-23 AC10: carried over Mar–May is not added after its window; '
        'added Apr–Jun (ended Jun 30, v1\'s last day) is; added Jun–Aug '
        '(overdue from Sep 1) is not', () {
      final today = DateTime.utc(2026, 9, 2);
      final overdue = overdueOn(today, plans);
      expect(
        {
          for (final item in overdue)
            item.practice.description: item.addedAfterWindow,
        },
        {
          'Carried': false,
          'Old plots': false,
          'Warm-season food plots': true,
          'Added Apr-Jun': true,
          'Added Jun-Aug': false,
        },
      );
      expect(
        [for (final item in overdue) windowEndedLabel(item)],
        [
          'Window ended May 31',
          'Window ended May 31',
          'Window ended May 31, before it was added to your plan',
          'Window ended Jun 30, before it was added to your plan',
          'Window ended Aug 31',
        ],
      );
      // Still overdue, in S02-17 AC8's order, with the same statuses.
      final plain = overduePractices(
        today: today,
        version: v2,
        practices: plans.practicesOf('v2'),
        progress: const <String, PracticeProgress>{},
      );
      expect(
        [for (final item in overdue) item.practice.practiceKey],
        [for (final item in plain) item.practice.practiceKey],
      );
      expect(
        [for (final item in overdue) item.status],
        [for (final item in plain) item.status],
      );
      expect(
        [for (final item in overdue) item.windowEndedOn],
        [for (final item in plain) item.windowEndedOn],
      );
    });

    test('S02-23 AC10: on Jul 1 the Apr–Jun practice is overdue and added '
        'after its window', () {
      final overdue = overdueOn(DateTime.utc(2026, 7, 1), plans);
      final added = overdue.singleWhere(
        (item) => item.practice.description == 'Added Apr-Jun',
      );
      expect(added.windowEndedOn, DateTime.utc(2026, 6, 30));
      expect(added.addedAfterWindow, isTrue);
    });

    test('S02-23 AC10: a version in effect on the window\'s end whose '
        'practice doesn\'t apply that year doesn\'t count', () {
      final limited = _practice(
        'Warm-season food plots',
        Activity.supplementalFood,
        4,
        5,
        years: [2027],
      );
      final using = PropertyPlans(
        versions: [v1, v2],
        practicesByVersion: {
          'v1': [limited],
          'v2': [warmPlots],
        },
      );
      final overdue = overdueOn(DateTime.utc(2026, 7, 2), using);
      expect(overdue.single.addedAfterWindow, isTrue);
    });

    test('S02-23 AC10 AC12: a version that ends before it begins is never in '
        'effect, so its practice doesn\'t count', () {
      // v2 ties v3 on Jun 1 and ends May 31, so only v1 was in effect on
      // May 31, and v1 has no food plots.
      final tieV1 = PlanVersionInfo(
        id: 'v1',
        versionNumber: 1,
        status: PlanVersionStatus.superseded,
        effectiveFrom: DateTime.utc(2026),
        effectiveTo: DateTime.utc(2026, 5, 31),
        startYear: 2026,
      );
      final tieV2 = PlanVersionInfo(
        id: 'v2',
        versionNumber: 2,
        status: PlanVersionStatus.superseded,
        effectiveFrom: DateTime.utc(2026, 6, 1),
        effectiveTo: DateTime.utc(2026, 5, 31),
        startYear: 2026,
      );
      final tieV3 = PlanVersionInfo(
        id: 'v3',
        versionNumber: 3,
        status: PlanVersionStatus.active,
        effectiveFrom: DateTime.utc(2026, 6, 1),
        startYear: 2026,
      );
      final using = PropertyPlans(
        versions: [tieV1, tieV2, tieV3],
        practicesByVersion: {
          'v1': [carried],
          'v2': [carried, warmPlots],
          'v3': [carried, warmPlots],
        },
      );
      final overdue = overdueOn(DateTime.utc(2026, 7, 2), using);
      expect(
        {
          for (final item in overdue)
            item.practice.description: item.addedAfterWindow,
        },
        {'Carried': false, 'Warm-season food plots': true},
      );
    });
  });

  group('S02-18 AC5: empty months', () {
    test('S02-18 AC5: a month with no items says "Nothing scheduled in '
        'January 2027."', () {
      final plans = PropertyPlans(
        versions: _plans().versions,
        practicesByVersion: {
          'v1': [_water],
        },
      );
      final january = agendaMonthOf(_dashboard(2027, plans: plans), 1);
      expect(january.planInEffect, isTrue);
      expect(january.items, isEmpty);
      expect(january.emptyMessage, 'Nothing scheduled in January 2027.');
      expect(
        nothingScheduledMessage(2027, 1),
        'Nothing scheduled in January 2027.',
      );
    });

    test('S02-18 AC5: no plan in effect says "No plan in effect for January '
        '2027."', () {
      final january = agendaMonthOf(
        _dashboard(2027, plans: _plans(endYear: 2026)),
        1,
      );
      expect(january.planInEffect, isFalse);
      expect(january.emptyMessage, 'No plan in effect for January 2027.');
      expect(
        noPlanInEffectForMonthMessage(2027, 1),
        'No plan in effect for January 2027.',
      );
    });
  });

  group('S02-18 AC6: the route\'s month', () {
    test('S02-18 AC6: "2027-01" is January 2027', () {
      expect(parseAgendaMonth('2027-01'), (year: 2027, month: 1));
      expect(parseAgendaMonth('2026-12'), (year: 2026, month: 12));
      expect(agendaMonthParam((year: 2027, month: 1)), '2027-01');
      expect(agendaMonthParam((year: 2026, month: 12)), '2026-12');
    });

    test('S02-18 AC6: an invalid month is null, so the agenda shows the '
        'current month', () {
      for (final text in [
        null,
        '',
        '2027-13',
        '2027-00',
        '2027-1',
        '27-01',
        '2027-01-15',
        ' 2027-01',
        '2027/01',
        'January',
      ]) {
        expect(parseAgendaMonth(text), isNull, reason: '$text');
      }
    });
  });

  test('S02-18 AC8: "Scheduled in December" lists scheduledThisMonth, '
      'Done items left out', () {
    final today = DateTime.utc(2026, 12, 10);
    final entries = [_entry(_brush, DateTime.utc(2026, 11, 2), 60)];
    final scheduled = scheduledThisMonthOf(
      _dashboard(2026, entries: entries),
      today,
    );
    expect(
      [for (final item in scheduled) item.practice.description],
      ['Prescribed burning', 'Harvest records'],
    );
    expect(scheduledInTitle(12), 'Scheduled in December');
    expect(scheduledInTitle(1), 'Scheduled in January');
    expect(maxScheduledOnHome, 5);
    expect(maxRecentEntries, 5);
  });
}
