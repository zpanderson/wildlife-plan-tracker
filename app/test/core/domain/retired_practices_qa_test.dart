// QA round 9, S02-16 AC1–AC6 (pure Dart): retired practices at the edges
// of the year (versions from Jan 1, Jul 1 and Dec 31), two mid-year
// versions, a practice dropped and brought back, entries dated before and
// after the drop, and the 3-of-7 count with retired work.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_list.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/retired_practices.dart';
import 'package:wildlife_plan_tracker/core/domain/three_of_seven.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

PlanVersionInfo version(
  String id,
  int number, {
  required DateTime from,
  DateTime? to,
  int startYear = 2026,
  int? endYear,
}) => PlanVersionInfo(
  id: id,
  versionNumber: number,
  status: to == null ? PlanVersionStatus.active : PlanVersionStatus.superseded,
  effectiveFrom: from,
  effectiveTo: to,
  startYear: startYear,
  endYear: endYear,
);

PlannedPracticeInfo practice(
  String key,
  String description,
  Activity activity, {
  double? target,
  PracticeUnit unit = PracticeUnit.acres,
  List<int> years = const [],
  int sortOrder = 0,
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: description,
  unit: unit,
  targetAmount: target,
  years: years,
  sortOrder: sortOrder,
);

final burning = practice(
  'K1',
  'Prescribed burning',
  Activity.habitatControl,
  target: 200,
);
final brush = practice(
  'K2',
  'Brush management',
  Activity.habitatControl,
  target: 60,
  sortOrder: 1,
);
final foodPlots = practice(
  'K3',
  'Food plots',
  Activity.supplementalFood,
  target: 5,
);

EntryInfo entry(
  String id,
  String? key,
  Activity activity,
  DateTime date, {
  double? amount,
  bool deleted = false,
}) => EntryInfo(
  id: id,
  practiceKey: key,
  activity: activity,
  startDate: date,
  amount: amount,
  unit: PracticeUnit.acres,
  deletedAt: deleted ? d(2026, 11, 1) : null,
);

List<String> keysOf(List<RetiredPractice> retired) => [
  for (final r in retired) r.practiceKey,
];

void main() {
  group('Versions taking effect on Jan 1, Jul 1 and Dec 31', () {
    test('QA S02-16 AC2: v2 from Jan 1, 2026 retires nothing in 2025 or 2026, whatever today is', () {
      final versions = [
        version(
          'v1',
          1,
          from: d(2025, 1, 1),
          to: d(2025, 12, 31),
          startYear: 2025,
        ),
        version('v2', 2, from: d(2026, 1, 1), startYear: 2025),
      ];
      final byVersion = {
        'v1': [burning, brush],
        'v2': [brush],
      };
      for (final (year, today) in [
        (2025, d(2025, 12, 31)),
        (2025, d(2026, 1, 1)),
        (2025, d(2027, 6, 1)),
        (2026, d(2026, 1, 1)),
        (2026, d(2026, 12, 31)),
        (2026, d(2027, 2, 1)),
      ]) {
        expect(
          retiredPractices(
            year: year,
            today: today,
            versions: versions,
            practicesByVersion: byVersion,
          ),
          isEmpty,
          reason: '$year on $today',
        );
      }
    });

    test('QA S02-16 AC1 AC4: v2 from Jul 1 retires K1 from Jul 1 on, not on Jun 30', () {
      final versions = [
        version('v1', 1, from: d(2026, 1, 1), to: d(2026, 6, 30)),
        version('v2', 2, from: d(2026, 7, 1)),
      ];
      final byVersion = {
        'v1': [burning, brush],
        'v2': [brush, foodPlots],
      };
      List<RetiredPractice> on(DateTime today) => retiredPractices(
        year: 2026,
        today: today,
        versions: versions,
        practicesByVersion: byVersion,
      );
      // On Jun 30, v1 is still the year's version: nothing is retired.
      expect(on(d(2026, 6, 30)), isEmpty);
      for (final today in [d(2026, 7, 1), d(2026, 12, 31), d(2027, 1, 1)]) {
        final [k1] = on(today);
        expect(k1.practiceKey, 'K1', reason: '$today');
        expect(k1.droppedOn, d(2026, 7, 1), reason: '$today');
        expect(k1.subtitle, 'Habitat control · Dropped Jul 1, 2026');
      }
    });

    test('QA S02-16 AC1 AC4: v2 from Dec 31 retires K1 only from Dec 31, dropped Dec 31; 2027 has none', () {
      final versions = [
        version('v1', 1, from: d(2026, 1, 1), to: d(2026, 12, 30)),
        version('v2', 2, from: d(2026, 12, 31)),
      ];
      final byVersion = {
        'v1': [burning, brush],
        'v2': [brush],
      };
      List<RetiredPractice> on(int year, DateTime today) => retiredPractices(
        year: year,
        today: today,
        versions: versions,
        practicesByVersion: byVersion,
      );
      expect(on(2026, d(2026, 12, 30)), isEmpty);
      for (final today in [d(2026, 12, 31), d(2027, 3, 1)]) {
        final [k1] = on(2026, today);
        expect(k1.practiceKey, 'K1');
        expect(k1.droppedOn, d(2026, 12, 31));
        expect(k1.subtitle, 'Habitat control · Dropped Dec 31, 2026');
      }
      expect(on(2027, d(2027, 3, 1)), isEmpty);
      expect(on(2027, d(2027, 1, 1)), isEmpty);
    });
  });

  group('Several versions in one year', () {
    // v1 Jan–Apr (K1, K2), v2 May–Aug (K2, K3), v3 from Sep 1 (K3).
    final versions = [
      version('v1', 1, from: d(2026, 1, 1), to: d(2026, 4, 30)),
      version('v2', 2, from: d(2026, 5, 1), to: d(2026, 8, 31)),
      version('v3', 3, from: d(2026, 9, 1)),
    ];
    final byVersion = {
      'v1': [burning, brush],
      'v2': [brush, foodPlots],
      'v3': [foodPlots],
    };

    test('QA S02-16: two mid-year versions: K1 dropped May 1 by v2, K2 dropped Sep 1 by v3, each with its own day', () {
      final retired = retiredPractices(
        year: 2026,
        today: d(2026, 11, 29),
        versions: versions,
        practicesByVersion: byVersion,
      );
      expect(keysOf(retired), ['K1', 'K2']);
      expect(retired[0].droppedOn, d(2026, 5, 1));
      expect(retired[1].droppedOn, d(2026, 9, 1));
    });

    test('QA S02-16 AC4: in June, while v2 is in effect and v3 is still to come, only K1 is retired', () {
      // v3 is saved ahead of time (S02-12 allows up to Dec 31 of next year).
      final retired = retiredPractices(
        year: 2026,
        today: d(2026, 6, 15),
        versions: versions,
        practicesByVersion: byVersion,
      );
      expect(keysOf(retired), ['K1']);
      expect(retired.single.droppedOn, d(2026, 5, 1));
    });

    test('QA S02-16: a practice dropped by v2 and brought back by v3 is not retired once v3 is in effect, and its earlier work counts again', () {
      final versions = [
        version('v1', 1, from: d(2026, 1, 1), to: d(2026, 4, 30)),
        version('v2', 2, from: d(2026, 5, 1), to: d(2026, 8, 31)),
        version('v3', 3, from: d(2026, 9, 1)),
      ];
      final byVersion = {
        'v1': [burning, brush],
        'v2': [brush],
        'v3': [burning, brush],
      };
      // While v2 is in effect, K1 is retired.
      final inJune = retiredPractices(
        year: 2026,
        today: d(2026, 6, 15),
        versions: versions,
        practicesByVersion: byVersion,
      );
      expect(keysOf(inJune), ['K1']);
      expect(inJune.single.droppedOn, d(2026, 5, 1));

      // Once v3 is in effect, K1 is one of the year's practices again.
      final inNovember = retiredPractices(
        year: 2026,
        today: d(2026, 11, 29),
        versions: versions,
        practicesByVersion: byVersion,
      );
      expect(inNovember, isEmpty);
      final plans = PropertyPlans(
        versions: versions,
        practicesByVersion: byVersion,
      );
      final plan = plans.forYear(2026, d(2026, 11, 29))!;
      expect(plan.version.id, 'v3');
      final dashboard = buildYearDashboard(
        year: 2026,
        today: d(2026, 11, 29),
        plan: plan,
        entries: [
          entry(
            'e1',
            'K1',
            Activity.habitatControl,
            d(2026, 3, 10),
            amount: 40,
          ),
          entry(
            'e2',
            'K1',
            Activity.habitatControl,
            d(2026, 6, 10),
            amount: 60,
          ),
        ],
        savedPractice: plans.latestPractice,
        retired: inNovember,
      );
      expect(dashboard.retired, isEmpty);
      expect(dashboard.unplanned, isEmpty);
      expect(dashboard.outsidePlanYears, isEmpty);
      final k1 = dashboard.practices.singleWhere(
        (p) => p.practice.practiceKey == 'K1',
      );
      expect(k1.progressLabel, '100 of 200 acres');
    });

    test('QA S02-16: dropped, brought back and dropped again, a practice is retired from the last drop', () {
      final versions = [
        version('v1', 1, from: d(2026, 1, 1), to: d(2026, 3, 31)),
        version('v2', 2, from: d(2026, 4, 1), to: d(2026, 6, 30)),
        version('v3', 3, from: d(2026, 7, 1), to: d(2026, 9, 30)),
        version('v4', 4, from: d(2026, 10, 1)),
      ];
      final renamed = practice(
        'K1',
        'Prescribed burning, south',
        Activity.habitatControl,
        target: 120,
      );
      final retired = retiredPractices(
        year: 2026,
        today: d(2026, 11, 29),
        versions: versions,
        practicesByVersion: {
          'v1': [burning, brush],
          'v2': [brush],
          'v3': [renamed, brush],
          'v4': [brush],
        },
      );
      final [k1] = retired;
      expect(k1.droppedOn, d(2026, 10, 1));
      expect(k1.practice.description, 'Prescribed burning, south');
      expect(k1.practice.targetAmount, 120);
    });
  });

  group('Entries before and after the drop, and what counts (AC5, AC6)', () {
    final versions = [
      version('v1', 1, from: d(2026, 1, 1), to: d(2026, 6, 30)),
      version('v2', 2, from: d(2026, 7, 1)),
    ];
    final byVersion = {
      'v1': [burning, brush],
      'v2': [brush, foodPlots],
    };
    final plans = PropertyPlans(
      versions: versions,
      practicesByVersion: byVersion,
    );
    final today = d(2026, 11, 29);
    final retired = plans.retiredIn(2026, today);
    final entries = [
      entry(
        'before',
        'K1',
        Activity.habitatControl,
        d(2026, 3, 10),
        amount: 40,
      ),
      entry('dropDay', 'K1', Activity.habitatControl, d(2026, 7, 1), amount: 5),
      entry('after', 'K1', Activity.habitatControl, d(2026, 8, 10), amount: 15),
      entry(
        'deleted',
        'K1',
        Activity.habitatControl,
        d(2026, 4, 1),
        amount: 99,
        deleted: true,
      ),
      entry(
        'lastYear',
        'K1',
        Activity.habitatControl,
        d(2025, 10, 1),
        amount: 70,
      ),
      entry(
        'nextYear',
        'K1',
        Activity.habitatControl,
        d(2027, 1, 5),
        amount: 70,
      ),
      entry('brush', 'K2', Activity.habitatControl, d(2026, 9, 1), amount: 10),
    ];

    test('QA S02-16 AC5: K1 entries dated before, on and after the drop all go to its retired group; deleted and other years\' don\'t', () {
      final classified = classifyEntries(
        year: 2026,
        practices: plans.forYear(2026, today)!.practices,
        entries: entries,
        savedPractice: plans.latestPractice,
        retired: retired,
      );
      final [group] = classified.retired;
      expect(
        [for (final e in group.entries) e.id],
        ['before', 'dropDay', 'after'],
      );
      expect(classified.unplanned, isEmpty);
      expect(classified.outsidePlanYears, isEmpty);
      expect([for (final e in classified.forPractice('K2')) e.id], ['brush']);
      expect(
        retiredProgressLabel(group.retired, 2026, group.entries),
        '60 of 200 acres',
      );
    });

    test('QA S02-16 AC5 AC8: the Entries rows for K1 in 2026 are all "Retired"; in 2025 and 2027 they are not', () {
      final rows2026 = entryRows(
        year: 2026,
        localTime: (t) => t.toLocal(),
        plan: plans.forYear(2026, today),
        plans: plans,
        entries: entries,
        retired: retired,
      );
      expect(
        {for (final r in rows2026) r.entry.id: r.isRetired},
        {'before': true, 'dropDay': true, 'after': true, 'brush': false},
      );
      for (final row in rows2026) {
        expect(row.isUnplanned, isFalse, reason: row.entry.id);
        expect(row.isOutsidePlanYears, isFalse, reason: row.entry.id);
      }
      // 2025 has no plan (v1 starts in 2026): the entry is outside the
      // plan's years, never retired.
      final [lastYear] = entryRows(
        year: 2025,
        localTime: (t) => t.toLocal(),
        plan: plans.forYear(2025, today),
        plans: plans,
        entries: entries,
        retired: plans.retiredIn(2025, today),
      );
      expect(lastYear.isRetired, isFalse);
      expect(lastYear.isOutsidePlanYears, isTrue);
      // 2027 is v2's: K1 isn't in it, and nothing was dropped during 2027.
      final [nextYear] = entryRows(
        year: 2027,
        localTime: (t) => t.toLocal(),
        plan: plans.forYear(2027, d(2027, 2, 1)),
        plans: plans,
        entries: entries,
        retired: plans.retiredIn(2027, d(2027, 2, 1)),
      );
      expect(nextYear.isRetired, isFalse);
      expect(nextYear.isOutsidePlanYears, isTrue);
    });

    test('QA S02-16 AC5 (Q24): 200 acres of retired K1 work don\'t make Habitat control met; K2 alone sets its state', () {
      final dashboard = buildYearDashboard(
        year: 2026,
        today: today,
        plan: plans.forYear(2026, today),
        entries: [
          // 200 acres of retired burning would meet K1's old target.
          entry(
            'big',
            'K1',
            Activity.habitatControl,
            d(2026, 3, 10),
            amount: 200,
          ),
        ],
        savedPractice: plans.latestPractice,
        retired: retired,
      );
      // Brush (K2, 60 acres) has no work: Habitat control is Not started.
      expect(
        dashboard.threeOfSeven!.states[Activity.habitatControl],
        ActivityState.notStarted,
      );
      expect(dashboard.threeOfSeven!.metCount, 0);
      expect(
        [for (final p in dashboard.practices) p.practice.practiceKey],
        ['K2', 'K3'],
      );
      final k2 = dashboard.practices.first;
      expect(k2.progressLabel, '0 of 60 acres');
      expect(dashboard.retired.single.entries.single.id, 'big');
    });
  });
}
