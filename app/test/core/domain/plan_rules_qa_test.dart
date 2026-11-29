import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

PlanVersionInfo version(
  String id, {
  int number = 1,
  PlanVersionStatus status = PlanVersionStatus.active,
  DateTime? from,
  DateTime? to,
  int? startYear = 2024,
  int? endYear,
}) => PlanVersionInfo(
  id: id,
  versionNumber: number,
  status: status,
  effectiveFrom: from,
  effectiveTo: to,
  startYear: startYear,
  endYear: endYear,
);

PlannedPracticeInfo practice(
  String key, {
  Activity activity = Activity.habitatControl,
  List<int> years = const [],
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: key,
  unit: PracticeUnit.acres,
  years: years,
);

List<int> yearsWhere(bool Function(int year) applies, int from, int to) => [
  for (var year = from; year <= to; year++)
    if (applies(year)) year,
];

void main() {
  group('plan years (AC1, AC2)', () {
    test('QA S01-4 AC1: a plan that starts and ends in one year applies only '
        'in that year', () {
      final single = version('v', startYear: 2026, endYear: 2026);
      expect(yearsWhere(single.appliesInYear, 2000, 2050), [2026]);
    });

    test('QA S01-4 AC1: an ongoing plan applies far into the future and never '
        'before its start', () {
      final ongoing = version('v', startYear: 2026);
      expect(ongoing.appliesInYear(2025), isFalse);
      expect(ongoing.appliesInYear(2026), isTrue);
      expect(ongoing.appliesInYear(2100), isTrue);
      expect(ongoing.appliesInYear(9999), isTrue);
    });

    test(
      'QA S01-4 AC1: an end year before the start year applies in no year',
      () {
        final broken = version('v', startYear: 2026, endYear: 2025);
        expect(yearsWhere(broken.appliesInYear, 2000, 2050), isEmpty);
      },
    );

    test('QA S01-4 AC2: limited years on an ongoing plan keep only listed '
        'years from the start on', () {
      final ongoing = version('v', startYear: 2026);
      final limited = practice('p', years: [2025, 2027, 2040]);
      expect(
        yearsWhere((y) => limited.appliesInYear(y, plan: ongoing), 2000, 2060),
        [2027, 2040],
      );
    });

    test(
      'QA S01-4 AC2: limited years at the plan edges and repeated years',
      () {
        final fixed = version('v', startYear: 2024, endYear: 2028);
        final edges = practice('p', years: [2023, 2024, 2028, 2029, 2028]);
        expect(
          yearsWhere((y) => edges.appliesInYear(y, plan: fixed), 2000, 2050),
          [2024, 2028],
        );
      },
    );

    test('QA S01-4 AC2: a practice keeps its own copy of the years list', () {
      final source = [2027];
      final limited = practice('p', years: source);
      source.add(2026);
      final fixed = version('v', startYear: 2024, endYear: 2028);
      expect(limited.years, [2027]);
      expect(limited.appliesInYear(2026, plan: fixed), isFalse);
      expect(() => limited.years.add(2025), throwsUnsupportedError);
    });

    test('QA S01-4 AC2: practicesForYear with an empty plan and a plan with no '
        'start year', () {
      final fixed = version('v', startYear: 2024, endYear: 2028);
      expect(practicesForYear(fixed, const [], 2026), isEmpty);
      final draft = version(
        'd',
        status: PlanVersionStatus.draft,
        startYear: null,
      );
      expect(practicesForYear(draft, [practice('p')], 2026), isEmpty);
    });
  });

  group('selectableYears (AC3)', () {
    test('QA S01-4 AC3: around the year boundary, the current year comes from '
        'today', () {
      expect(selectableYears(2024, DateTime(2025, 12, 31, 23, 59, 59)), [
        2025,
        2024,
      ]);
      expect(selectableYears(2024, DateTime(2026, 1, 1)), [2026, 2025, 2024]);
      expect(selectableYears(2026, DateTime.utc(2026, 1, 1)), [2026]);
      expect(selectableYears(2027, DateTime(2026, 12, 31)), [2026]);
      expect(selectableYears(null, DateTime(2027, 1, 1)), [2027]);
    });

    test('QA S01-4 AC3: a plan from 1990 lists every year back to 1990, newest '
        'first', () {
      final years = selectableYears(1990, DateTime(2026, 11, 28));
      expect(years, hasLength(37));
      expect(years.first, 2026);
      expect(years.last, 1990);
      for (var i = 1; i < years.length; i++) {
        expect(years[i], years[i - 1] - 1);
      }
    });
  });

  group('versionInEffectOn (AC4)', () {
    test(
      'QA S01-4 AC4: dates are inclusive at both ends across a year end',
      () {
        final v1 = version(
          'v1',
          status: PlanVersionStatus.superseded,
          from: d(2024, 1, 1),
          to: d(2025, 12, 31),
        );
        final v2 = version('v2', number: 2, from: d(2026, 1, 1));
        expect(versionInEffectOn([v1, v2], d(2023, 12, 31)), isNull);
        expect(versionInEffectOn([v1, v2], d(2024, 1, 1)), same(v1));
        expect(versionInEffectOn([v1, v2], d(2025, 12, 31)), same(v1));
        expect(versionInEffectOn([v1, v2], d(2026, 1, 1)), same(v2));
        expect(versionInEffectOn([v2, v1], d(2099, 12, 31)), same(v2));
      },
    );

    test('QA S01-4 AC4: a change on a leap day', () {
      final v1 = version(
        'v1',
        status: PlanVersionStatus.superseded,
        from: d(2024, 1, 1),
        to: d(2028, 2, 29),
      );
      final v2 = version('v2', number: 2, from: d(2028, 3, 1));
      expect(versionInEffectOn([v1, v2], d(2028, 2, 28)), same(v1));
      expect(versionInEffectOn([v1, v2], d(2028, 2, 29)), same(v1));
      expect(versionInEffectOn([v1, v2], d(2028, 3, 1)), same(v2));
    });

    test('QA S01-4 AC4: a gap between versions gives null and an overlap gives '
        'the higher version, in any order', () {
      final v1 = version(
        'v1',
        status: PlanVersionStatus.superseded,
        from: d(2024, 1, 1),
        to: d(2026, 6, 30),
      );
      final v2 = version('v2', number: 2, from: d(2026, 7, 15));
      expect(versionInEffectOn([v1, v2], d(2026, 7, 10)), isNull);
      final openV1 = version(
        'v1',
        status: PlanVersionStatus.superseded,
        from: d(2024, 1, 1),
      );
      final v2b = version('v2', number: 2, from: d(2026, 7, 1));
      expect(versionInEffectOn([openV1, v2b], d(2026, 8, 1)), same(v2b));
      expect(versionInEffectOn([v2b, openV1], d(2026, 8, 1)), same(v2b));
      expect(versionInEffectOn([v2b, openV1], d(2026, 6, 30)), same(openV1));
    });

    test('QA S01-4 AC4: a draft is never returned, even with effective dates, '
        'and an empty list gives null', () {
      final draft = version(
        'd',
        number: 9,
        status: PlanVersionStatus.draft,
        from: d(2000, 1, 1),
      );
      final noDates = version('x');
      expect(versionInEffectOn([draft], d(2026, 6, 1)), isNull);
      expect(versionInEffectOn([noDates], d(2026, 6, 1)), isNull);
      expect(versionInEffectOn(const [], d(2026, 6, 1)), isNull);
      final v1 = version('v1', from: d(2024, 1, 1));
      expect(versionInEffectOn([draft, v1], d(2026, 6, 1)), same(v1));
    });

    test('QA S01-4 AC4: an instant near midnight is read by its own calendar '
        'fields', () {
      final v1 = version(
        'v1',
        status: PlanVersionStatus.superseded,
        from: d(2024, 1, 1),
        to: d(2026, 6, 30),
      );
      final v2 = version('v2', number: 2, from: d(2026, 7, 1));
      expect(
        versionInEffectOn([v1, v2], DateTime.utc(2026, 6, 30, 23, 59, 59, 999)),
        same(v1),
      );
      expect(versionInEffectOn([v1, v2], DateTime(2026, 7, 1)), same(v2));
    });
  });

  group('versionForYear (AC5)', () {
    final v1 = version(
      'v1',
      status: PlanVersionStatus.superseded,
      from: d(2024, 1, 1),
      to: d(2026, 6, 30),
    );
    final v2 = version('v2', number: 2, from: d(2026, 7, 1));
    final versions = [v1, v2];

    test(
      'QA S01-4 AC5: on Jan 1 the year just ended uses its Dec 31 version',
      () {
        final jan1 = DateTime(2027, 1, 1);
        expect(versionForYear(versions, 2026, jan1), same(v2));
        expect(versionForYear(versions, 2027, jan1), same(v2));
        expect(versionForYear(versions, 2025, jan1), same(v1));
        expect(versionForYear(versions, 2024, jan1), same(v1));
      },
    );

    test('QA S01-4 AC5: the current year follows today on each side of the '
        'change', () {
      expect(versionForYear(versions, 2026, DateTime(2026, 1, 1)), same(v1));
      expect(versionForYear(versions, 2026, DateTime(2026, 6, 30)), same(v1));
      expect(versionForYear(versions, 2026, DateTime(2026, 7, 1)), same(v2));
      expect(versionForYear(versions, 2026, DateTime(2026, 12, 31)), same(v2));
    });

    test('QA S01-4 AC5: a change on Jan 1 gives the old version for the year '
        'before', () {
      final old = version(
        'v1',
        status: PlanVersionStatus.superseded,
        from: d(2024, 1, 1),
        to: d(2025, 12, 31),
      );
      final next = version('v2', number: 2, from: d(2026, 1, 1));
      expect(
        versionForYear([old, next], 2025, DateTime(2026, 3, 1)),
        same(old),
      );
      expect(
        versionForYear([old, next], 2026, DateTime(2026, 3, 1)),
        same(next),
      );
    });

    test(
      'QA S01-4 AC5: a version whose plan years have ended is still in '
      'effect, and appliesInYear leaves no practices (accepted decision)',
      () {
        final ended = version(
          'v1',
          from: d(2020, 1, 1),
          startYear: 2020,
          endYear: 2024,
        );
        final found = versionForYear([ended], 2026, DateTime(2026, 3, 1));
        expect(found, same(ended));
        expect(found!.appliesInYear(2026), isFalse);
        expect(practicesForYear(found, [practice('p')], 2026), isEmpty);
      },
    );
  });

  group('checkDraftComplete (used by S01-6 AC11)', () {
    test('QA S01-4: a one-year plan and a practice under an unchosen activity '
        'pass', () {
      expect(
        () => checkDraftComplete(
          startYear: 2026,
          endYear: 2026,
          activities: [Activity.census],
          practiceActivities: [Activity.census, Activity.habitatControl],
        ),
        returnsNormally,
      );
    });

    test('QA S01-4: each single problem is reported on its own', () {
      Matcher fails(String name, Object? Function(PlanValidationException) f) =>
          throwsA(isA<PlanValidationException>().having(f, name, isTrue));
      expect(
        () => checkDraftComplete(
          startYear: null,
          endYear: null,
          activities: [Activity.census],
          practiceActivities: [Activity.census],
        ),
        fails('missingStartYear', (e) => e.missingStartYear),
      );
      expect(
        () => checkDraftComplete(
          startYear: 2026,
          endYear: 2025,
          activities: [Activity.census],
          practiceActivities: [Activity.census],
        ),
        fails('endYearBeforeStartYear', (e) => e.endYearBeforeStartYear),
      );
      expect(
        () => checkDraftComplete(
          startYear: 2026,
          endYear: null,
          activities: const [],
          practiceActivities: [Activity.census],
        ),
        fails('noActivities', (e) => e.noActivities),
      );
      try {
        checkDraftComplete(
          startYear: 2026,
          endYear: null,
          activities: [Activity.census, Activity.erosionControl],
          practiceActivities: const [],
        );
        fail('expected a PlanValidationException');
      } on PlanValidationException catch (e) {
        expect(e.missingStartYear, isFalse);
        expect(e.noActivities, isFalse);
        expect(e.activitiesWithoutPractices, [
          Activity.erosionControl,
          Activity.census,
        ]);
        expect(
          e.toString(),
          'PlanValidationException: no practice under Erosion control, '
          'Census counts',
        );
      }
    });
  });
}
