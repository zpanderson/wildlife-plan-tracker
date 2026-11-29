import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

var _ids = 0;

EntryInfo entry(
  DateTime start, {
  Activity activity = Activity.habitatControl,
  String? key,
  double? amount,
  PracticeUnit? unit = PracticeUnit.acres,
  DateTime? end,
  DateTime? deletedAt,
}) => EntryInfo(
  id: 'e${_ids++}',
  activity: activity,
  startDate: start,
  endDate: end,
  practiceKey: key,
  amount: amount,
  unit: unit,
  deletedAt: deletedAt,
);

PlannedPracticeInfo practice(
  String key, {
  Activity activity = Activity.habitatControl,
  double? target,
  List<int> years = const [],
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: key,
  unit: PracticeUnit.acres,
  targetAmount: target,
  years: years,
);

void main() {
  group('entry year (AC6)', () {
    test('QA S01-4 AC6: the first and last day of a year and a leap day', () {
      expect(entry(d(2026, 1, 1)).year, 2026);
      expect(entry(d(2026, 12, 31)).year, 2026);
      expect(entry(d(2027, 1, 1)).year, 2027);
      expect(entry(d(2028, 2, 29)).year, 2028);
    });

    test('QA S01-4 AC6: a range takes the year of its start date', () {
      final range = entry(d(2026, 12, 1), end: d(2026, 12, 31));
      expect(range.year, 2026);
      expect(range.endDate, d(2026, 12, 31));
    });
  });

  group('isLate (AC7)', () {
    test('QA S01-4 AC7: the last millisecond of Dec 31 is not late and the '
        'first of Jan 1 is', () {
      expect(
        isLate(d(2025, 12, 31), DateTime(2025, 12, 31, 23, 59, 59, 999)),
        isFalse,
      );
      expect(isLate(d(2025, 12, 31), DateTime(2026, 1, 1)), isTrue);
      expect(isLate(d(2025, 1, 1), DateTime(2026, 1, 1)), isTrue);
    });

    test('QA S01-4 AC7: work logged later in the same year is never late', () {
      expect(isLate(d(2026, 1, 1), DateTime(2026, 12, 31, 23, 59)), isFalse);
      expect(isLate(d(2026, 6, 1), DateTime(2026, 6, 1)), isFalse);
    });

    test('QA S01-4 AC7: an entry dated after it was saved is not late', () {
      expect(isLate(d(2027, 1, 2), DateTime(2026, 12, 31)), isFalse);
    });

    test(
      'QA S01-4 AC7 (Q3): a late entry still counts toward its own year',
      () {
        final brush = practice('brush', target: 60);
        final late = entry(d(2025, 6, 1), key: 'brush', amount: 60);
        expect(isLate(late.startDate, DateTime(2026, 2, 1)), isTrue);
        final classified = classifyEntries(
          year: 2025,
          practices: [brush],
          entries: [late],
        );
        expect(classified.forPractice('brush'), [late]);
        final progress = evaluatePractice(
          practice: brush,
          year: 2025,
          entries: [late],
        );
        expect(progress.status, PracticeStatus.done);
        expect(progress.progressLabel, '60 of 60 acres');
        expect(
          evaluatePractice(practice: brush, year: 2026, entries: [late]).status,
          PracticeStatus.notStarted,
        );
      },
    );
  });

  group('classifyEntries (AC8)', () {
    test('QA S01-4 AC8: a practice limited to 2027 makes its 2026 entries '
        'unplanned and its 2027 entries planned', () {
      final plan = PlanVersionInfo(
        id: 'v1',
        versionNumber: 1,
        status: PlanVersionStatus.active,
        effectiveFrom: d(2024, 1, 1),
        startYear: 2024,
        endYear: 2028,
      );
      final everyYear = practice('brush');
      final only2027 = practice(
        'water',
        activity: Activity.supplementalWater,
        years: [2027],
      );
      final in2026 = entry(
        d(2026, 4, 1),
        key: 'water',
        activity: Activity.supplementalWater,
      );
      final in2027 = entry(
        d(2027, 4, 1),
        key: 'water',
        activity: Activity.supplementalWater,
      );
      final all = [everyYear, only2027];

      final y2026 = classifyEntries(
        year: 2026,
        practices: practicesForYear(plan, all, 2026),
        entries: [in2026, in2027],
      );
      expect(y2026.forPractice('water'), isEmpty);
      expect(y2026.unplannedEntries, [in2026]);
      expect(y2026.unplanned.single.activity, Activity.supplementalWater);

      final y2027 = classifyEntries(
        year: 2027,
        practices: practicesForYear(plan, all, 2027),
        entries: [in2026, in2027],
      );
      expect(y2027.forPractice('water'), [in2027]);
      expect(y2027.unplanned, isEmpty);
    });

    test('QA S01-4 AC8: unplanned groups follow enum order for all 7 '
        'activities, whatever the input order', () {
      final reversed = [
        for (final activity in Activity.values.reversed)
          entry(d(2026, 5, 1), activity: activity),
      ];
      final result = classifyEntries(
        year: 2026,
        practices: const [],
        entries: reversed,
      );
      expect(result.unplanned.map((g) => g.activity), Activity.values);
      expect(result.unplanned.every((g) => g.entries.length == 1), isTrue);
      expect(
        () => result.unplanned.first.entries.add(reversed.first),
        throwsUnsupportedError,
      );
    });

    test('QA S01-4 AC8: the key decides, not the activity on the entry', () {
      final brush = practice('brush');
      final odd = entry(d(2026, 5, 1), key: 'brush', activity: Activity.census);
      final result = classifyEntries(
        year: 2026,
        practices: [brush],
        entries: [odd],
      );
      expect(result.forPractice('brush'), [odd]);
      expect(result.unplanned, isEmpty);
    });

    test('QA S01-4 AC8: no entries, or entries only in other years, give empty '
        'groups', () {
      final brush = practice('brush');
      final empty = classifyEntries(
        year: 2026,
        practices: [brush],
        entries: const [],
      );
      expect(empty.forPractice('brush'), isEmpty);
      expect(empty.unplanned, isEmpty);
      final others = classifyEntries(
        year: 2026,
        practices: [brush],
        entries: [
          entry(d(2025, 12, 31), key: 'brush'),
          entry(d(2027, 1, 1), key: 'brush'),
          entry(d(2025, 12, 31)),
          entry(d(2027, 1, 1)),
        ],
      );
      expect(others.forPractice('brush'), isEmpty);
      expect(others.unplanned, isEmpty);
    });

    test('QA S01-4 AC8 (PLN-8): entries logged under v1 group under the v2 '
        'practice with the same key', () {
      // v1 had brush (key K) and spotlight (key S); v2 keeps K and drops S.
      final v2Brush = practice('K', target: 60);
      final underV1 = entry(d(2026, 3, 1), key: 'K', amount: 40);
      final underV2 = entry(d(2026, 8, 1), key: 'K', amount: 30);
      final dropped = entry(d(2026, 5, 1), key: 'S', activity: Activity.census);
      final result = classifyEntries(
        year: 2026,
        practices: [v2Brush],
        entries: [underV1, underV2, dropped],
      );
      expect(result.forPractice('K'), [underV1, underV2]);
      expect(result.unplannedEntries, [dropped]);
      final progress = evaluatePractice(
        practice: v2Brush,
        year: 2026,
        entries: [underV1, underV2, dropped],
      );
      expect(progress.loggedTotal, 70);
      expect(progress.status, PracticeStatus.done);
      expect(progress.progressLabel, '70 of 60 acres');
    });

    test('QA S01-4 AC8 (Q1): unplanned work under a planned activity never '
        'counts toward its practice', () {
      final brush = practice('brush', target: 60);
      final unplanned = entry(d(2026, 5, 1), amount: 60);
      final result = classifyEntries(
        year: 2026,
        practices: [brush],
        entries: [unplanned],
      );
      expect(result.forPractice('brush'), isEmpty);
      expect(result.unplanned.single.activity, Activity.habitatControl);
      final progress = evaluatePractice(
        practice: brush,
        year: 2026,
        entries: [unplanned],
      );
      expect(progress.status, PracticeStatus.notStarted);
      expect(progress.loggedTotal, 0);
      expect(progress.entryCount, 0);
    });
  });
}
