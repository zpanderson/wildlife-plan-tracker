// S02-16 AC1–AC6: retired practices after a mid-year change (pure Dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_list.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/retired_practices.dart';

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

/// AC1's plans: v1 (Jan 1 to Jun 30, 2026) with K1 and K2, and v2 (from
/// Jul 1, 2026) with K2 and K3.
final v1 = version('v1', 1, from: d(2026, 1, 1), to: d(2026, 6, 30));
final v2 = version('v2', 2, from: d(2026, 7, 1));
final ac1Practices = {
  'v1': [burning, brush],
  'v2': [brush, foodPlots],
};

EntryInfo entry(
  String id,
  String? key,
  Activity activity,
  DateTime date, {
  double? amount,
  PracticeUnit? unit = PracticeUnit.acres,
}) => EntryInfo(
  id: id,
  practiceKey: key,
  activity: activity,
  startDate: date,
  amount: amount,
  unit: unit,
);

void main() {
  group('retiredPractices (AC1–AC4)', () {
    test('S02-16 AC1: K1, dropped by v2 from Jul 1, is retired in 2026 with v1\'s description and activity, dropped on 2026-07-01', () {
      final retired = retiredPractices(
        year: 2026,
        today: d(2026, 11, 29),
        versions: [v1, v2],
        practicesByVersion: ac1Practices,
      );
      expect(retired, hasLength(1));
      final [k1] = retired;
      expect(k1.practiceKey, 'K1');
      expect(k1.practice.description, 'Prescribed burning');
      expect(k1.practice.activity, Activity.habitatControl);
      expect(k1.practice.targetAmount, 200);
      expect(k1.droppedOn, d(2026, 7, 1));
      expect(k1.droppedOn.isUtc, isTrue);
    });

    test(
      'S02-16 AC1: 2027 (today 2027-02-01) and 2025 have no retired practices',
      () {
        expect(
          retiredPractices(
            year: 2027,
            today: d(2027, 2, 1),
            versions: [v1, v2],
            practicesByVersion: ac1Practices,
          ),
          isEmpty,
        );
        for (final today in [d(2026, 11, 29), d(2027, 2, 1)]) {
          expect(
            retiredPractices(
              year: 2025,
              today: today,
              versions: [v1, v2],
              practicesByVersion: ac1Practices,
            ),
            isEmpty,
          );
        }
      },
    );

    test('S02-16 AC1: the versions\' order doesn\'t matter, and a past year runs to Dec 31', () {
      final retired = retiredPractices(
        year: 2026,
        today: d(2027, 2, 1),
        versions: [v2, v1],
        practicesByVersion: ac1Practices,
      );
      expect([for (final r in retired) r.practiceKey], ['K1']);
      expect(retired.single.droppedOn, d(2026, 7, 1));
    });

    test('S02-16 AC2: a change at the year boundary retires nothing', () {
      final old = version(
        'v1',
        1,
        from: d(2025, 1, 1),
        to: d(2025, 12, 31),
        startYear: 2025,
      );
      final next = version('v2', 2, from: d(2026, 1, 1), startYear: 2025);
      final byVersion = {
        'v1': [burning, brush],
        'v2': [brush],
      };
      for (final year in [2025, 2026]) {
        expect(
          retiredPractices(
            year: year,
            today: d(2026, 11, 29),
            versions: [old, next],
            practicesByVersion: byVersion,
          ),
          isEmpty,
          reason: '$year',
        );
      }
    });

    test('S02-16 AC3: K1 kept in v2 but limited to [2027], having applied every year in v1, is retired in 2026, dropped on 2026-07-01', () {
      final limited = practice(
        'K1',
        'Prescribed burning (north)',
        Activity.habitatControl,
        target: 200,
        years: [2027],
      );
      final retired = retiredPractices(
        year: 2026,
        today: d(2026, 11, 29),
        versions: [v1, v2],
        practicesByVersion: {
          'v1': [burning, brush],
          'v2': [limited, brush],
        },
      );
      expect([for (final r in retired) r.practiceKey], ['K1']);
      expect(retired.single.droppedOn, d(2026, 7, 1));
      // Described as v1, the version under which it applied in 2026.
      expect(retired.single.practice.description, 'Prescribed burning');
    });

    test('S02-16 AC4: v2 taking effect 2027-03-01, today 2026-11-29: 2026 has no retired practices', () {
      final early = version('v1', 1, from: d(2026, 1, 1), to: d(2027, 2, 28));
      final later = version('v2', 2, from: d(2027, 3, 1));
      final byVersion = {
        'v1': [burning, brush],
        'v2': [brush],
      };
      expect(
        retiredPractices(
          year: 2026,
          today: d(2026, 11, 29),
          versions: [early, later],
          practicesByVersion: byVersion,
        ),
        isEmpty,
      );
      // In 2027, once v2 is in effect, K1 is retired from Mar 1.
      expect(
        retiredPractices(
          year: 2027,
          today: d(2027, 3, 1),
          versions: [early, later],
          practicesByVersion: byVersion,
        ).single.droppedOn,
        d(2027, 3, 1),
      );
      // Before then, v1 is 2027's version and nothing is retired.
      expect(
        retiredPractices(
          year: 2027,
          today: d(2027, 2, 28),
          versions: [early, later],
          practicesByVersion: byVersion,
        ),
        isEmpty,
      );
    });

    test('S02-16 AC4: a version in effect only after today doesn\'t count, even when it is the latest', () {
      // v2 from Jul 1, v3 from Dec 1 drops K2; today is Nov 29.
      final second = version('v2', 2, from: d(2026, 7, 1), to: d(2026, 11, 30));
      final third = version('v3', 3, from: d(2026, 12, 1));
      final byVersion = {
        'v1': [burning, brush],
        'v2': [brush, foodPlots],
        'v3': [foodPlots],
      };
      final retired = retiredPractices(
        year: 2026,
        today: d(2026, 11, 29),
        versions: [v1, second, third],
        practicesByVersion: byVersion,
      );
      expect([for (final r in retired) r.practiceKey], ['K1']);
      // On Dec 31 (or looking back from 2027), v3 is the year's version.
      final yearEnd = retiredPractices(
        year: 2026,
        today: d(2027, 1, 5),
        versions: [v1, second, third],
        practicesByVersion: byVersion,
      );
      expect(
        {for (final r in yearEnd) r.practiceKey: r.droppedOn},
        {'K1': d(2026, 7, 1), 'K2': d(2026, 12, 1)},
      );
    });

    test('S02-16 AC4: a version that starts and ends after today, before the year ends, counts only once today reaches it', () {
      // v2 from Jul 1 to Nov 30, then v3 from Dec 1 to Dec 15 adds
      // "Water troughs" (K5), and v4 from Dec 16 drops it.
      final second = version('v2', 2, from: d(2026, 7, 1), to: d(2026, 11, 30));
      final third = version('v3', 3, from: d(2026, 12, 1), to: d(2026, 12, 15));
      final fourth = version('v4', 4, from: d(2026, 12, 16));
      final troughs = practice(
        'K5',
        'Water troughs',
        Activity.supplementalWater,
        unit: PracticeUnit.each,
      );
      final versions = [v1, second, third, fourth];
      final byVersion = {
        'v1': [burning, brush],
        'v2': [brush],
        'v3': [brush, troughs],
        'v4': [brush],
      };
      List<String> keys(DateTime today) => [
        for (final r in retiredPractices(
          year: 2026,
          today: today,
          versions: versions,
          practicesByVersion: byVersion,
        ))
          r.practiceKey,
      ];
      expect(keys(d(2026, 11, 29)), ['K1']);
      expect(keys(d(2026, 12, 20)), ['K1', 'K5']);
    });

    test('S02-16: dropped by the latest of several versions, a practice takes that version\'s description and its day', () {
      final second = version('v2', 2, from: d(2026, 4, 1), to: d(2026, 8, 31));
      final third = version('v3', 3, from: d(2026, 9, 1));
      final renamed = practice(
        'K1',
        'Prescribed burning, east pasture',
        Activity.habitatControl,
        target: 150,
      );
      final retired = retiredPractices(
        year: 2026,
        today: d(2026, 11, 29),
        versions: [
          version('v1', 1, from: d(2026, 1, 1), to: d(2026, 3, 31)),
          second,
          third,
        ],
        practicesByVersion: {
          'v1': [burning],
          'v2': [renamed],
          'v3': [brush],
        },
      );
      expect(retired.single.practice.description, renamed.description);
      expect(retired.single.droppedOn, d(2026, 9, 1));
    });

    test('S02-16: a practice that didn\'t apply in the year under the earlier version isn\'t retired', () {
      final limitedTo2027 = practice(
        'K1',
        'Prescribed burning',
        Activity.habitatControl,
        years: [2027],
      );
      expect(
        retiredPractices(
          year: 2026,
          today: d(2026, 11, 29),
          versions: [v1, v2],
          practicesByVersion: {
            'v1': [limitedTo2027, brush],
            'v2': [brush],
          },
        ),
        isEmpty,
      );
    });

    test('S02-16: drafts and a property with no plan give nothing; retired practices are in activity order', () {
      final draft = PlanVersionInfo(
        id: 'd',
        versionNumber: 3,
        status: PlanVersionStatus.draft,
        startYear: 2026,
      );
      expect(
        retiredPractices(
          year: 2026,
          today: d(2026, 11, 29),
          versions: [draft],
          practicesByVersion: {
            'd': [burning],
          },
        ),
        isEmpty,
      );
      final census = practice(
        'K4',
        'Spotlight counts',
        Activity.census,
        unit: PracticeUnit.each,
      );
      final retired = retiredPractices(
        year: 2026,
        today: d(2026, 11, 29),
        versions: [v1, v2, draft],
        practicesByVersion: {
          'v1': [census, burning, brush],
          'v2': [brush],
          'd': [foodPlots],
        },
      );
      expect([for (final r in retired) r.practiceKey], ['K1', 'K4']);
    });

    test(
      'S02-16 AC7: the subtitle reads "Habitat control · Dropped Jul 1, 2026"',
      () {
        final retired = RetiredPractice(
          practice: burning,
          droppedOn: d(2026, 7, 1),
        );
        expect(retired.subtitle, 'Habitat control · Dropped Jul 1, 2026');
      },
    );
  });

  group(
    'S02-23 AC12 (observation 101): a version that ends before it begins',
    () {
      // QA's case: v1 Jan 1 to Jun 30 with K1; v2 from Jul 1 ending Jun 30
      // (a tie on the effective date, as a merge could leave it) with K1 and
      // K5; v3 from Jul 1 with K1. Built by hand: the app can't make a tie.
      final k5 = practice('K5', 'Water guzzler', Activity.supplementalWater);
      final tiedV1 = version('v1', 1, from: d(2026, 1, 1), to: d(2026, 6, 30));
      final tiedV2 = version('v2', 2, from: d(2026, 7, 1), to: d(2026, 6, 30));
      final tiedV3 = version('v3', 3, from: d(2026, 7, 1));
      final tiedPractices = {
        'v1': [burning],
        'v2': [burning, k5],
        'v3': [burning],
      };

      test('S02-23 AC12: v2 was never in effect, so 2026 has no retired '
          'practice, in any order of the versions', () {
        final orders = [
          [tiedV1, tiedV2, tiedV3],
          [tiedV3, tiedV2, tiedV1],
          [tiedV2, tiedV1, tiedV3],
          [tiedV2, tiedV3, tiedV1],
          [tiedV1, tiedV3, tiedV2],
          [tiedV3, tiedV1, tiedV2],
        ];
        for (final versions in orders) {
          expect(
            retiredPractices(
              year: 2026,
              today: d(2026, 11, 30),
              versions: versions,
              practicesByVersion: tiedPractices,
            ),
            isEmpty,
            reason: '${[for (final v in versions) v.id]}',
          );
        }
      });

      test('S02-23 AC12: isEverInEffect is false only for a draft, a version '
          'with no effective date, or one ending before it begins', () {
        expect(tiedV1.isEverInEffect, isTrue);
        expect(tiedV2.isEverInEffect, isFalse);
        expect(tiedV3.isEverInEffect, isTrue);
        // One day long: in effect on that day.
        final oneDay = version('v4', 4, from: d(2026, 7, 1), to: d(2026, 7, 1));
        expect(oneDay.isEverInEffect, isTrue);
        expect(oneDay.isInEffectOn(d(2026, 7, 1)), isTrue);
        for (final day in [d(2026, 6, 30), d(2026, 7, 1), d(2026, 12, 31)]) {
          expect(tiedV2.isInEffectOn(day), isFalse, reason: '$day');
        }
        expect(
          const PlanVersionInfo(
            id: 'draft',
            versionNumber: 5,
            status: PlanVersionStatus.draft,
          ).isEverInEffect,
          isFalse,
        );
      });
    },
  );

  group('Classifying entries (AC5)', () {
    final retired = retiredPractices(
      year: 2026,
      today: d(2026, 11, 29),
      versions: [v1, v2],
      practicesByVersion: ac1Practices,
    );
    final plans = PropertyPlans(
      versions: [v1, v2],
      practicesByVersion: ac1Practices,
    );
    final entries = [
      entry('e1', 'K1', Activity.habitatControl, d(2026, 3, 10), amount: 40),
      entry('e2', 'K3', Activity.supplementalFood, d(2026, 8, 1), amount: 2),
      entry('e3', 'K9', Activity.erosionControl, d(2026, 4, 1)),
      entry('e4', null, Activity.census, d(2026, 5, 1)),
    ];

    test('S02-16 AC5: K1\'s entries go to a retired group for K1, K3\'s to K3, and a key in no version and no key are unplanned', () {
      final classified = classifyEntries(
        year: 2026,
        practices: [brush, foodPlots],
        entries: entries,
        savedPractice: plans.latestPractice,
        retired: retired,
      );
      expect(classified.retired, hasLength(1));
      expect(classified.retired.single.retired.practiceKey, 'K1');
      expect([for (final e in classified.retired.single.entries) e.id], ['e1']);
      expect([for (final e in classified.forPractice('K3')) e.id], ['e2']);
      expect([for (final e in classified.unplannedEntries) e.id], ['e3', 'e4']);
      // Retired is checked before "Outside plan years" (S02-19 AC18).
      expect(classified.outsidePlanYears, isEmpty);
      expect(classified.forPractice('K1'), isEmpty);
    });

    test('S02-16 AC5: without the retired input, K1\'s entries are outside the plan\'s years, as before', () {
      final classified = classifyEntries(
        year: 2026,
        practices: [brush, foodPlots],
        entries: entries,
        savedPractice: plans.latestPractice,
      );
      expect(classified.retired, isEmpty);
      expect(
        [for (final g in classified.outsidePlanYears) g.practice.practiceKey],
        ['K1'],
      );
    });

    test('S02-16 AC5: a retired practice with no entries still has its group; a retired key that is also a year\'s practice stays planned', () {
      final none = classifyEntries(
        year: 2026,
        practices: [brush, foodPlots],
        entries: const [],
        retired: retired,
      );
      expect(none.retired.single.entries, isEmpty);
      final both = classifyEntries(
        year: 2026,
        practices: [burning, brush],
        entries: entries,
        retired: retired,
      );
      expect(both.retired, isEmpty);
      expect([for (final e in both.forPractice('K1')) e.id], ['e1']);
    });

    test('S02-16 AC5: retired practices are never part of the 3-of-7 input or the year\'s progress (Q24)', () {
      final plan = plans.forYear(2026, d(2026, 11, 29))!;
      expect(plan.version.id, 'v2');
      // Habitat control's only practice under v2 is K2, with no work: K1's
      // 200 acres must not make the activity count.
      final withK1Done = [
        ...entries,
        entry('e5', 'K1', Activity.habitatControl, d(2026, 5, 1), amount: 160),
      ];
      final dashboard = buildYearDashboard(
        year: 2026,
        today: d(2026, 11, 29),
        plan: plan,
        entries: withK1Done,
        savedPractice: plans.latestPractice,
        retired: plans.retiredIn(2026, d(2026, 11, 29)),
      );
      final withoutK1 = buildYearDashboard(
        year: 2026,
        today: d(2026, 11, 29),
        plan: plan,
        entries: [
          for (final e in withK1Done)
            if (e.practiceKey != 'K1') e,
        ],
      );
      expect(
        dashboard.threeOfSeven!.metCount,
        withoutK1.threeOfSeven!.metCount,
      );
      expect(dashboard.threeOfSeven!.states, withoutK1.threeOfSeven!.states);
      expect(
        [for (final p in dashboard.practices) p.practice.practiceKey],
        ['K2', 'K3'],
      );
      expect(dashboard.progressOf('K2')!.loggedTotal, 0);
      expect(
        [for (final e in dashboard.retired.single.entries) e.id],
        ['e1', 'e5'],
      );
      expect(dashboard.outsidePlanYears, isEmpty);
      expect(
        [for (final g in dashboard.unplanned) g.activity],
        [Activity.erosionControl, Activity.census],
      );
    });

    test('S02-16 AC8: the Entries list marks K1\'s entries "Retired", not unplanned or outside the plan\'s years', () {
      final rows = entryRows(
        year: 2026,
        localTime: (t) => t.toLocal(),
        plan: plans.forYear(2026, d(2026, 11, 29)),
        plans: plans,
        entries: entries,
        retired: retired,
      );
      final byId = {for (final r in rows) r.entry.id: r};
      expect(byId['e1']!.isRetired, isTrue);
      expect(byId['e1']!.isUnplanned, isFalse);
      expect(byId['e1']!.isOutsidePlanYears, isFalse);
      expect(byId['e1']!.title, 'Prescribed burning');
      for (final id in ['e2', 'e3', 'e4']) {
        expect(byId[id]!.isRetired, isFalse, reason: id);
      }
      expect(byId['e3']!.isUnplanned, isTrue);
    });
  });

  group('Retired progress (AC6)', () {
    final retired = RetiredPractice(
      practice: burning,
      droppedOn: d(2026, 7, 1),
    );

    test('S02-16 AC6: K1 (target 200 acres) with 40 acres logged in 2026 reads "40 of 200 acres"', () {
      expect(
        retiredProgressLabel(retired, 2026, [
          entry('a', 'K1', Activity.habitatControl, d(2026, 3, 10), amount: 25),
          entry('b', 'K1', Activity.habitatControl, d(2026, 5, 2), amount: 15),
          // Another year's work isn't this year's.
          entry('c', 'K1', Activity.habitatControl, d(2025, 5, 2), amount: 99),
        ]),
        '40 of 200 acres',
      );
    });

    test('S02-16 AC6: a no-target retired practice reads "No entries", "1 entry" or "<n> entries"', () {
      final noTarget = RetiredPractice(
        practice: practice(
          'K4',
          'Spotlight counts',
          Activity.census,
          unit: PracticeUnit.each,
        ),
        droppedOn: d(2026, 7, 1),
      );
      EntryInfo count(String id) => entry(
        id,
        'K4',
        Activity.census,
        d(2026, 3, 1),
        unit: PracticeUnit.each,
      );
      expect(retiredProgressLabel(noTarget, 2026, const []), 'No entries');
      expect(retiredProgressLabel(noTarget, 2026, [count('a')]), '1 entry');
      expect(
        retiredProgressLabel(noTarget, 2026, [
          count('a'),
          count('b'),
          count('c'),
        ]),
        '3 entries',
      );
    });

    test('S13-1: a retired practice counts what its entries add', () {
      EntryInfo burn(String id, double adds, {required bool again}) => entry(
        id,
        'K1',
        Activity.habitatControl,
        d(2026, 3, 10),
        amount: 25,
      ).countedAs((adds: adds, again: again));
      expect(
        retiredProgressLabel(retired, 2026, [
          burn('a', 25, again: false),
          burn('b', 0, again: true),
        ]),
        '25 of 200 acres · 2 entries',
      );
    });
  });
}
