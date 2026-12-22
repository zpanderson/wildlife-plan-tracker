import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_list.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

PlannedPracticeInfo practice(String key, String description) =>
    PlannedPracticeInfo(
      practiceKey: key,
      activity: Activity.habitatControl,
      description: description,
      unit: PracticeUnit.acres,
    );

final v1 = PlanVersionInfo(
  id: 'v1',
  versionNumber: 1,
  status: PlanVersionStatus.active,
  effectiveFrom: DateTime.utc(2025),
  startYear: 2025,
);

void main() {
  group('formats (AC12)', () {
    test('S01-11 AC12: dates use the shared date and range formats', () {
      expect(formatDate(DateTime.utc(2026, 3, 14)), 'Mar 14, 2026');
      expect(
        formatDateRange(DateTime.utc(2026, 3, 14), DateTime.utc(2026, 3, 16)),
        'Mar 14, 2026 – Mar 16, 2026',
      );
      expect(
        formatDateRange(DateTime.utc(2026, 3, 14), DateTime.utc(2026, 3, 14)),
        'Mar 14, 2026',
      );
      expect(formatDate(DateTime.utc(2025, 12, 31)), 'Dec 31, 2025');
    });

    test('S01-11 AC12: an amount shows with its unit', () {
      expect(formatAmount(12.5, PracticeUnit.acres), '12.5 acres');
      expect(formatAmount(1250, PracticeUnit.gallons), '1,250 gallons');
      expect(formatAmount(1, PracticeUnit.head), '1 head');
      expect(formatAmount(3, null), '3');
    });
  });

  group('entry rows (AC12, AC14)', () {
    final brush = practice('brush', 'Brush management');
    final plan = YearPlan(year: 2026, version: v1, practices: [brush]);
    final plans = PropertyPlans(
      versions: [v1],
      practicesByVersion: {
        'v1': [brush, practice('dropped', 'Dropped practice')],
      },
    );

    test('S01-11 AC12: rows show the date, title, activity, amount and '
        'chips, in the given order', () {
      final planned = EntryInfo(
        id: 'a',
        practiceKey: 'brush',
        activity: Activity.habitatControl,
        startDate: DateTime.utc(2026, 3, 14),
        endDate: DateTime.utc(2026, 3, 16),
        amount: 12.5,
        unit: PracticeUnit.acres,
        createdAt: DateTime(2026, 3, 16, 18),
      );
      final unplanned = EntryInfo(
        id: 'b',
        activity: Activity.census,
        startDate: DateTime.utc(2026, 2, 1),
        description: 'Counted turkeys',
        createdAt: DateTime(2026, 2, 1, 20),
      );
      final rows = entryRows(
        year: 2026,
        localTime: (t) => t.toLocal(),
        plan: plan,
        plans: plans,
        entries: [planned, unplanned],
      );
      expect(rows.map((r) => r.entry.id), ['a', 'b']);
      final first = rows.first;
      expect(first.dateLabel, 'Mar 14, 2026 – Mar 16, 2026');
      expect(first.title, 'Brush management');
      expect(first.activity.label, 'Habitat control');
      expect(first.amountLabel, '12.5 acres');
      expect(first.isUnplanned, isFalse);
      expect(first.isLate, isFalse);
      final second = rows.last;
      expect(second.dateLabel, 'Feb 1, 2026');
      expect(second.title, 'Counted turkeys');
      expect(second.activity, Activity.census);
      expect(second.amountLabel, isNull);
      expect(second.isUnplanned, isTrue);
    });

    test('S07-7 AC10: a census entry\'s row carries its line from the '
        "list's lines; an entry with none has none", () {
      final survey = EntryInfo(
        id: 'c',
        activity: Activity.census,
        startDate: DateTime.utc(2026, 8, 3),
        description: 'Census survey',
        createdAt: DateTime(2026, 8, 3, 20),
      );
      final plain = EntryInfo(
        id: 'd',
        activity: Activity.census,
        startDate: DateTime.utc(2026, 8, 4),
        description: 'Counted turkeys',
        createdAt: DateTime(2026, 8, 4, 20),
      );
      final rows = entryRows(
        year: 2026,
        localTime: (t) => t.toLocal(),
        plan: plan,
        plans: plans,
        entries: [survey, plain],
        censusLines: const {'c': '2 white-tailed deer: 2 does'},
      );
      expect(rows.first.censusLine, '2 white-tailed deer: 2 does');
      expect(rows.last.censusLine, isNull);
    });

    // S02-19 AC18 changes S01-11 AC12: a practice of a saved plan that
    // isn't in the year's plan is "Outside plan years", not unplanned.
    test('S01-11 AC12 (S02-19 AC18): an entry for a practice outside the '
        "year's plan is outside the plan's years and keeps its practice name; "
        'an unknown key is unplanned', () {
      final rows = entryRows(
        year: 2026,
        localTime: (t) => t.toLocal(),
        plan: plan,
        plans: plans,
        entries: [
          EntryInfo(
            id: 'c',
            practiceKey: 'dropped',
            activity: Activity.habitatControl,
            startDate: DateTime.utc(2026, 5, 1),
          ),
          EntryInfo(
            id: 'd',
            practiceKey: 'unknown',
            activity: Activity.erosionControl,
            startDate: DateTime.utc(2026, 5, 1),
          ),
        ],
      );
      expect(rows.map((r) => (r.title, r.isUnplanned, r.isOutsidePlanYears)), [
        ('Dropped practice', false, true),
        ('Erosion control', true, false),
      ]);
      final noPlan = entryRows(
        year: 2026,
        localTime: (t) => t.toLocal(),
        plan: null,
        plans: null,
        entries: [
          EntryInfo(
            id: 'e',
            practiceKey: 'brush',
            activity: Activity.habitatControl,
            startDate: DateTime.utc(2026, 5, 1),
          ),
        ],
      );
      expect(noPlan.single.isUnplanned, isTrue);
    });

    test('S01-11 AC14: an entry saved after its year ended is late', () {
      EntryInfo saved(DateTime start, DateTime createdAtLocal) => EntryInfo(
        id: '$start',
        practiceKey: 'brush',
        activity: Activity.habitatControl,
        startDate: start,
        createdAt: createdAtLocal,
      );
      final late2025 = entryRows(
        year: 2025,
        localTime: (t) => t.toLocal(),
        plan: null,
        plans: plans,
        entries: [
          saved(DateTime.utc(2025, 12, 31), DateTime(2026, 1, 5, 9)),
          saved(DateTime.utc(2025, 12, 30), DateTime(2025, 12, 31, 23, 59)),
        ],
      );
      expect(late2025.map((r) => r.isLate), [true, false]);
      final onTime = entryRows(
        year: 2026,
        localTime: (t) => t.toLocal(),
        plan: plan,
        plans: plans,
        entries: [saved(DateTime.utc(2026, 1, 2), DateTime(2026, 1, 5, 9))],
      );
      expect(onTime.single.isLate, isFalse);
      expect(onTime.single.isUnplanned, isFalse);
    });

    test('S01-11 AC12: entries from other years and deleted entries are left '
        'out', () {
      final rows = entryRows(
        year: 2026,
        localTime: (t) => t.toLocal(),
        plan: plan,
        plans: plans,
        entries: [
          EntryInfo(
            id: 'old',
            activity: Activity.census,
            startDate: DateTime.utc(2025, 12, 31),
          ),
          EntryInfo(
            id: 'gone',
            activity: Activity.census,
            startDate: DateTime.utc(2026, 1, 1),
            deletedAt: DateTime.utc(2026, 1, 2),
          ),
          EntryInfo(
            id: 'kept',
            activity: Activity.census,
            startDate: DateTime.utc(2026, 1, 1),
          ),
        ],
      );
      expect(rows.map((r) => r.entry.id), ['kept']);
    });
  });

  group('recent practices (AC2)', () {
    final practices = [
      for (final key in ['a', 'b', 'c', 'd', 'e', 'f', 'g'])
        practice(key, key.toUpperCase()),
    ];

    test("S01-11 AC2: Recent keeps the year's practices in newest-entry "
        'order, at most 3 (S09-8, L5; was 5)', () {
      final recent = recentPractices([
        'f',
        'gone',
        'a',
        'e',
        'd',
        'c',
        'b',
      ], practices);
      // S09-8 (2026-12-21): three, so Recent doesn't repeat the list.
      expect(recent.map((p) => p.practiceKey), ['f', 'a', 'e']);
    });

    test('S01-11 AC2: with no entries there are no recent practices', () {
      expect(recentPractices(const [], practices), isEmpty);
      expect(
        recentPractices(['x', 'a', 'a'], practices).map((p) => p.practiceKey),
        ['a'],
      );
      expect(maxRecentPractices, 3);
    });
  });

  group('S09-5: the Entries list by month (E1)', () {
    EntryRow row(String id, DateTime start, [DateTime? end]) => EntryRow(
      entry: EntryInfo(
        id: id,
        activity: Activity.census,
        startDate: start,
        endDate: end,
      ),
      dateLabel: '',
      title: 'Spotlight counts',
      amountLabel: null,
      isUnplanned: false,
      isLate: false,
    );

    test('S09-5: one gray line "Aug 12 · Census counts"; a range "Aug 12 – '
        'Aug 14"; the month header "August 2026"', () {
      final one = row('a', DateTime.utc(2026, 8, 12));
      expect(one.shortDateLabel, 'Aug 12');
      expect(one.detailLine, 'Aug 12 · Census counts');
      expect(one.monthTitle, 'August 2026');
      final range = row(
        'b',
        DateTime.utc(2026, 8, 12),
        DateTime.utc(2026, 8, 14),
      );
      expect(range.shortDateLabel, 'Aug 12 – Aug 14');
      expect(range.monthTitle, 'August 2026');
    });

    test('S09-5 (D2): a date-only value is read by its fields, so Jan 1 and '
        'Dec 31 head their own months in every zone', () {
      expect(row('a', DateTime.utc(2026, 1, 1)).monthTitle, 'January 2026');
      expect(row('b', DateTime.utc(2026, 12, 31)).monthTitle, 'December 2026');
      expect(row('b', DateTime.utc(2026, 12, 31)).shortDateLabel, 'Dec 31');
    });

    test('S09-5: entryMonths keeps the list\'s order and starts a group '
        'wherever the month changes', () {
      final rows = [
        row('d', DateTime.utc(2026, 9, 3)),
        row('c', DateTime.utc(2026, 8, 30)),
        row('b', DateTime.utc(2026, 8, 1)),
        row('a', DateTime.utc(2026, 3, 14)),
      ];
      final months = entryMonths(rows);
      expect(
        [for (final m in months) m.title],
        ['September 2026', 'August 2026', 'March 2026'],
      );
      expect([for (final r in months[1].rows) r.entry.id], ['c', 'b']);
      expect(entryMonths(const []), isEmpty);
    });
  });
}
