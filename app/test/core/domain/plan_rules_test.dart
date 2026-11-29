import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

PlanVersionInfo plan({
  String id = 'v1',
  int versionNumber = 1,
  PlanVersionStatus status = PlanVersionStatus.active,
  DateTime? effectiveFrom,
  DateTime? effectiveTo,
  int? startYear = 2024,
  int? endYear,
}) => PlanVersionInfo(
  id: id,
  versionNumber: versionNumber,
  status: status,
  effectiveFrom: effectiveFrom,
  effectiveTo: effectiveTo,
  startYear: startYear,
  endYear: endYear,
);

PlannedPracticeInfo practice({List<int> years = const []}) =>
    PlannedPracticeInfo(
      practiceKey: 'brush',
      activity: Activity.habitatControl,
      description: 'Brush management',
      unit: PracticeUnit.acres,
      years: years,
    );

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

void main() {
  group('plan years', () {
    test('S01-4 AC1: an ongoing plan from 2026 applies from 2026 on', () {
      final ongoing = plan(startYear: 2026);
      expect(ongoing.appliesInYear(2025), isFalse);
      expect(ongoing.appliesInYear(2026), isTrue);
      expect(ongoing.appliesInYear(2045), isTrue);
    });

    test('S01-4 AC1: a 2024-2028 plan applies from 2024 through 2028', () {
      final fixed = plan(startYear: 2024, endYear: 2028);
      expect(fixed.appliesInYear(2023), isFalse);
      expect(fixed.appliesInYear(2024), isTrue);
      expect(fixed.appliesInYear(2028), isTrue);
      expect(fixed.appliesInYear(2029), isFalse);
    });

    test('a draft with no start year applies in no year', () {
      final draft = plan(status: PlanVersionStatus.draft, startYear: null);
      expect(draft.appliesInYear(2026), isFalse);
      expect(draft.yearsLabel, isNull);
    });

    test('yearsLabel follows the shared plan years format', () {
      expect(plan(startYear: 2026).yearsLabel, '2026 onward');
      expect(plan(startYear: 2024, endYear: 2028).yearsLabel, '2024–2028');
      expect(plan(startYear: 2026, endYear: 2026).yearsLabel, '2026');
    });
  });

  group('practice years', () {
    final fixedPlan = plan(startYear: 2024, endYear: 2028);

    test('S01-4 AC2: a practice with no years applies in every plan year', () {
      final everyYear = practice();
      final ongoingPlan = plan(startYear: 2026);
      for (var year = 2024; year <= 2028; year++) {
        expect(everyYear.appliesInYear(year, plan: fixedPlan), isTrue);
      }
      expect(everyYear.appliesInYear(2023, plan: fixedPlan), isFalse);
      expect(everyYear.appliesInYear(2029, plan: fixedPlan), isFalse);
      expect(everyYear.appliesInYear(2025, plan: ongoingPlan), isFalse);
      expect(everyYear.appliesInYear(2040, plan: ongoingPlan), isTrue);
    });

    test(
      'S01-4 AC2: years [2027] on a 2024-2028 plan applies in 2027 only',
      () {
        final only2027 = practice(years: [2027]);
        final applying = [
          for (var year = 2020; year <= 2032; year++)
            if (only2027.appliesInYear(year, plan: fixedPlan)) year,
        ];
        expect(applying, [2027]);
      },
    );

    test('S01-4 AC2: years [2030] on a 2024-2028 plan applies in no year', () {
      final only2030 = practice(years: [2030]);
      final applying = [
        for (var year = 2020; year <= 2035; year++)
          if (only2030.appliesInYear(year, plan: fixedPlan)) year,
      ];
      expect(applying, isEmpty);
    });

    test('practicesForYear keeps the practices that apply, in order', () {
      final a = PlannedPracticeInfo(
        practiceKey: 'a',
        activity: Activity.census,
        description: 'A',
        unit: PracticeUnit.each,
      );
      final b = PlannedPracticeInfo(
        practiceKey: 'b',
        activity: Activity.census,
        description: 'B',
        unit: PracticeUnit.each,
        years: [2025],
      );
      final c = PlannedPracticeInfo(
        practiceKey: 'c',
        activity: Activity.habitatControl,
        description: 'C',
        unit: PracticeUnit.acres,
      );
      expect(
        practicesForYear(fixedPlan, [a, b, c], 2026).map((p) => p.practiceKey),
        ['a', 'c'],
      );
      expect(
        practicesForYear(fixedPlan, [a, b, c], 2025).map((p) => p.practiceKey),
        ['a', 'b', 'c'],
      );
      expect(practicesForYear(fixedPlan, [a, b, c], 2030), isEmpty);
    });
  });

  group('selectableYears', () {
    final today = DateTime(2026, 11, 28);

    test('S01-4 AC3: plan from 2024 on 2026-11-28 gives 2026, 2025, 2024', () {
      expect(selectableYears(2024, today), [2026, 2025, 2024]);
    });

    test('S01-4 AC3: plan from 2026 gives [2026]', () {
      expect(selectableYears(2026, today), [2026]);
    });

    test('S01-4 AC3: plan from 2027 (after this year) gives [2026]', () {
      expect(selectableYears(2027, today), [2026]);
    });

    test('S01-4 AC3: no active plan gives [2026]', () {
      expect(selectableYears(null, today), [2026]);
    });
  });

  group('versionInEffectOn', () {
    test('S01-4 AC4: a single active v1 from 2024-01-01 with no end', () {
      final v1 = plan(effectiveFrom: d(2024, 1, 1));
      expect(versionInEffectOn([v1], d(2024, 1, 1)), same(v1));
      expect(versionInEffectOn([v1], d(2030, 6, 15)), same(v1));
      expect(versionInEffectOn([v1], d(2023, 12, 31)), isNull);
    });

    final v1 = plan(
      id: 'v1',
      status: PlanVersionStatus.superseded,
      effectiveFrom: d(2024, 1, 1),
      effectiveTo: d(2026, 6, 30),
    );
    final v2 = plan(id: 'v2', versionNumber: 2, effectiveFrom: d(2026, 7, 1));

    test('S01-4 AC4: v1 to 2026-06-30 and v2 from 2026-07-01', () {
      expect(versionInEffectOn([v1, v2], d(2026, 6, 30)), same(v1));
      expect(versionInEffectOn([v1, v2], d(2026, 7, 1)), same(v2));
      expect(versionInEffectOn([v2, v1], d(2024, 1, 1)), same(v1));
    });

    test('S01-4 AC4: draft versions are never returned', () {
      final draft = plan(
        id: 'draft',
        versionNumber: 3,
        status: PlanVersionStatus.draft,
        effectiveFrom: d(2026, 1, 1),
      );
      expect(versionInEffectOn([draft], d(2026, 8, 1)), isNull);
      expect(versionInEffectOn([v1, v2, draft], d(2026, 8, 1)), same(v2));
    });

    test('a local DateTime is read by its calendar date', () {
      expect(versionInEffectOn([v1, v2], DateTime(2026, 6, 30, 23, 59)), v1);
      expect(versionInEffectOn([v1, v2], DateTime(2026, 7, 1, 0, 1)), v2);
    });
  });

  group('versionForYear', () {
    final v1 = plan(
      id: 'v1',
      status: PlanVersionStatus.superseded,
      effectiveFrom: d(2024, 1, 1),
      effectiveTo: d(2026, 6, 30),
    );
    final v2 = plan(id: 'v2', versionNumber: 2, effectiveFrom: d(2026, 7, 1));
    final versions = [v1, v2];

    test('S01-4 AC5: a past year uses the version in effect on Dec 31', () {
      expect(versionForYear(versions, 2025, d(2027, 2, 1)), same(v1));
      expect(versionForYear(versions, 2026, d(2027, 2, 1)), same(v2));
    });

    test('S01-4 AC5: the current year uses the version in effect today', () {
      expect(versionForYear(versions, 2026, d(2026, 3, 1)), same(v1));
      expect(versionForYear(versions, 2026, d(2026, 8, 1)), same(v2));
    });

    test('S01-4 AC5: 2023 gives null for any today', () {
      for (final today in [
        d(2023, 1, 1),
        d(2023, 12, 31),
        d(2024, 6, 1),
        d(2026, 3, 1),
        d(2027, 2, 1),
      ]) {
        expect(versionForYear(versions, 2023, today), isNull, reason: '$today');
      }
    });
  });

  group('checkDraftComplete', () {
    test('a complete draft passes', () {
      expect(
        () => checkDraftComplete(
          startYear: 2026,
          endYear: null,
          activities: [Activity.habitatControl, Activity.census],
          practiceActivities: [
            Activity.census,
            Activity.habitatControl,
            Activity.habitatControl,
          ],
        ),
        returnsNormally,
      );
    });

    test('lists every problem', () {
      expect(
        () => checkDraftComplete(
          startYear: null,
          endYear: 2025,
          activities: [Activity.census, Activity.supplementalWater],
          practiceActivities: [],
        ),
        throwsA(
          isA<PlanValidationException>()
              .having((e) => e.missingStartYear, 'missingStartYear', isTrue)
              .having((e) => e.activitiesWithoutPractices, 'missing', [
                Activity.supplementalWater,
                Activity.census,
              ]),
        ),
      );
      expect(
        () => checkDraftComplete(
          startYear: 2026,
          endYear: 2025,
          activities: [],
          practiceActivities: [],
        ),
        throwsA(
          isA<PlanValidationException>()
              .having((e) => e.endYearBeforeStartYear, 'endBefore', isTrue)
              .having((e) => e.noActivities, 'noActivities', isTrue),
        ),
      );
    });
  });

  test('PlanVersionStatus.fromName reads names and rejects others', () {
    expect(PlanVersionStatus.fromName('active'), PlanVersionStatus.active);
    expect(() => PlanVersionStatus.fromName('final'), throwsFormatException);
  });
}
