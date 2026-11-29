import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

EntryInfo entry(
  String id,
  Activity activity,
  DateTime start, {
  String? practiceKey,
  DateTime? deletedAt,
}) => EntryInfo(
  id: id,
  activity: activity,
  startDate: start,
  practiceKey: practiceKey,
  deletedAt: deletedAt,
);

PlannedPracticeInfo practice(String key, Activity activity) =>
    PlannedPracticeInfo(
      practiceKey: key,
      activity: activity,
      description: key,
      unit: PracticeUnit.acres,
    );

void main() {
  test('S01-4 AC6: an entry belongs to the year of its start date', () {
    final single = entry('e1', Activity.census, DateTime.utc(2026, 12, 31));
    expect(single.year, 2026);
    expect(single.endDate, single.startDate);
    final range = EntryInfo(
      id: 'e2',
      activity: Activity.habitatControl,
      startDate: DateTime.utc(2025, 1, 1),
      endDate: DateTime.utc(2025, 1, 3),
    );
    expect(range.year, 2025);
  });

  group('isLate', () {
    test('S01-4 AC7: Dec 31 entry created Dec 31 23:59 is not late', () {
      expect(
        isLate(DateTime.utc(2025, 12, 31), DateTime(2025, 12, 31, 23, 59)),
        isFalse,
      );
    });

    test('S01-4 AC7: Dec 31 entry created Jan 1 00:01 is late', () {
      expect(
        isLate(DateTime.utc(2025, 12, 31), DateTime(2026, 1, 1, 0, 1)),
        isTrue,
      );
    });

    test('S01-4 AC7: 2024-06-01 entry created 2026-02-01 is late', () {
      expect(isLate(DateTime.utc(2024, 6, 1), DateTime(2026, 2, 1)), isTrue);
    });

    test('S01-4 AC7: 2026-03-01 entry created 2026-03-02 is not late', () {
      expect(isLate(DateTime.utc(2026, 3, 1), DateTime(2026, 3, 2)), isFalse);
    });
  });

  group('classifyEntries', () {
    final brush = practice('brush', Activity.habitatControl);
    final spotlight = practice('spotlight', Activity.census);
    final day = DateTime.utc(2026, 5, 1);

    test('S01-4 AC8: entries matching a practice of the year go under it', () {
      final e1 = entry(
        'e1',
        Activity.habitatControl,
        day,
        practiceKey: 'brush',
      );
      final e2 = entry('e2', Activity.census, day, practiceKey: 'spotlight');
      final e3 = entry(
        'e3',
        Activity.habitatControl,
        day,
        practiceKey: 'brush',
      );
      final result = classifyEntries(
        year: 2026,
        practices: [brush, spotlight],
        entries: [e1, e2, e3],
      );
      expect(result.forPractice('brush'), [e1, e3]);
      expect(result.forPractice('spotlight'), [e2]);
      expect(result.unplanned, isEmpty);
    });

    test('S01-4 AC8: an entry with no practiceKey is unplanned', () {
      final e1 = entry('e1', Activity.supplementalWater, day);
      final result = classifyEntries(
        year: 2026,
        practices: [brush],
        entries: [e1],
      );
      expect(result.forPractice('brush'), isEmpty);
      expect(result.unplanned, hasLength(1));
      expect(result.unplanned.single.activity, Activity.supplementalWater);
      expect(result.unplanned.single.entries, [e1]);
    });

    test(
      "S01-4 AC8: an entry for none of the year's practices is unplanned",
      () {
        // "retired" belongs to a practice that does not apply this year.
        final e1 = entry('e1', Activity.census, day, practiceKey: 'retired');
        final result = classifyEntries(
          year: 2026,
          practices: [brush, spotlight],
          entries: [e1],
        );
        expect(result.forPractice('retired'), isEmpty);
        expect(result.forPractice('spotlight'), isEmpty);
        expect(result.unplannedEntries, [e1]);
        expect(result.unplanned.single.activity, Activity.census);
      },
    );

    test(
      'S01-4 AC8: unplanned entries are grouped by activity in enum order',
      () {
        final census = entry('c', Activity.census, day);
        final water1 = entry('w1', Activity.supplementalWater, day);
        final habitat = entry(
          'h',
          Activity.habitatControl,
          day,
          practiceKey: 'x',
        );
        final water2 = entry('w2', Activity.supplementalWater, day);
        final result = classifyEntries(
          year: 2026,
          practices: [brush],
          entries: [census, water1, habitat, water2],
        );
        expect(result.unplanned.map((g) => g.activity), [
          Activity.habitatControl,
          Activity.supplementalWater,
          Activity.census,
        ]);
        expect(result.unplanned[1].entries, [water1, water2]);
        expect(result.unplannedEntries, [habitat, water1, water2, census]);
      },
    );

    test('entries from other years and deleted entries are left out', () {
      final old = entry(
        'old',
        Activity.habitatControl,
        DateTime.utc(2025, 12, 31),
        practiceKey: 'brush',
      );
      final deleted = entry(
        'deleted',
        Activity.census,
        day,
        deletedAt: DateTime.utc(2026, 6, 1),
      );
      final result = classifyEntries(
        year: 2026,
        practices: [brush],
        entries: [old, deleted],
      );
      expect(result.forPractice('brush'), isEmpty);
      expect(result.unplanned, isEmpty);
    });
  });
}
