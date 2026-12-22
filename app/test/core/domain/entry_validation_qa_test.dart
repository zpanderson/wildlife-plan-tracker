// QA probes for S01-11's entry validator and entry list rules (pure Dart):
// dates around today and Dec 31, amounts, hours and cost at their limits,
// cost in cents, text limits, the late flag around Jan 1 and Recent.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_list.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/number_input.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

final today = DateTime.utc(2026, 11, 28);

const acrossYears =
    "A date range must stay within one year. Log each year's part "
    'separately.';

EntryValidation check(
  DateTime start, {
  DateTime? end,
  String amount = '',
  String hours = '',
  String cost = '',
  DateTime? on,
}) => validateEntry(
  EntryInput(
    startDate: start,
    endDate: end,
    unit: PracticeUnit.acres,
    amount: amount,
    hours: hours,
    cost: cost,
  ),
  today: on ?? today,
);

PlannedPracticeInfo practice(String key, {List<int> years = const []}) =>
    PlannedPracticeInfo(
      practiceKey: key,
      activity: Activity.habitatControl,
      description: 'Practice $key',
      unit: PracticeUnit.acres,
      years: years,
    );

void main() {
  group('dates (AC7)', () {
    test('QA S01-11 AC7: today is allowed; tomorrow and Dec 31 of this year '
        'are in the future', () {
      expect(check(today).isValid, isTrue);
      expect(
        check(DateTime.utc(2026, 11, 29))[EntryField.startDate],
        "Date can't be in the future",
      );
      expect(
        check(DateTime.utc(2026, 12, 31))[EntryField.startDate],
        "Date can't be in the future",
      );
      // A local value late on today's date is still today.
      expect(check(DateTime(2026, 11, 28, 23, 59, 59)).isValid, isTrue);
    });

    test('QA S01-11 AC7: on Jan 1 a range from Dec 31 to Jan 1 crosses the '
        'year end; Dec 30 to Dec 31 does not', () {
      final jan1 = DateTime.utc(2027, 1, 1);
      final crossing = check(DateTime.utc(2026, 12, 31), end: jan1, on: jan1);
      expect(crossing[EntryField.endDate], acrossYears);
      expect(crossing[EntryField.startDate], isNull);
      expect(crossing.values, isNull);

      final within = check(
        DateTime.utc(2026, 12, 30),
        end: DateTime.utc(2026, 12, 31),
        on: jan1,
      );
      expect(within.isValid, isTrue);
      expect(within.values!.startDate, DateTime.utc(2026, 12, 30));
      expect(within.values!.endDate, DateTime.utc(2026, 12, 31));

      // A whole year, Jan 1 to Dec 31, is one year.
      expect(
        check(
          DateTime.utc(2025, 1, 1),
          end: DateTime.utc(2025, 12, 31),
        ).isValid,
        isTrue,
      );
    });

    test('QA S01-11 AC7: an end before the start in the year before gives '
        'the end-before-start message, not the one-year message', () {
      final result = check(
        DateTime.utc(2026, 1, 2),
        end: DateTime.utc(2025, 12, 30),
      );
      expect(
        result[EntryField.endDate],
        "End date can't be before the start date",
      );
    });

    test('QA S01-11 AC7: a future end is reported before the range rule, and '
        'a future start on its own field', () {
      final futureEnd = check(today, end: DateTime.utc(2027, 1, 3));
      expect(futureEnd[EntryField.endDate], "Date can't be in the future");
      expect(futureEnd[EntryField.startDate], isNull);

      final bothFuture = check(
        DateTime.utc(2026, 12, 1),
        end: DateTime.utc(2026, 12, 2),
      );
      expect(bothFuture[EntryField.startDate], "Date can't be in the future");
      expect(bothFuture[EntryField.endDate], "Date can't be in the future");
    });

    test('QA S01-11 AC7: a single day ignores any end date left from a range '
        'that was switched off', () {
      // The form passes endDate only while "Date range" is on.
      final single = check(DateTime.utc(2026, 3, 14));
      expect(single.values!.endDate, DateTime.utc(2026, 3, 14));
    });
  });

  group('amounts, hours and cost (AC8)', () {
    test('QA S01-11 AC8: amounts from 0.01 to the maximum are saved; over it '
        'gets the maximum message', () {
      expect(check(today, amount: '0.01').values!.amount, 0.01);
      expect(check(today, amount: '10,000,000').values!.amount, 10000000);
      expect(check(today, amount: '9,999,999.99').values!.amount, 9999999.99);
      expect(
        check(today, amount: '10,000,000.01')[EntryField.amount],
        'Use 10,000,000 or less',
      );
      expect(
        check(today, amount: '1e3')[EntryField.amount],
        'Enter an amount greater than 0',
      );
      for (final text in ['Infinity', 'NaN', '-Infinity', '0x10']) {
        expect(
          check(today, amount: text)[EntryField.amount],
          'Enter an amount greater than 0',
          reason: text,
        );
      }
    });

    test('QA S01-11 AC8: hours from 0.01 to 10,000; negative, too many '
        'decimals and over the maximum are refused', () {
      expect(check(today, hours: '0.25').values!.hours, 0.25);
      expect(check(today, hours: '10,000').values!.hours, 10000);
      expect(
        check(today, hours: '10,000.01')[EntryField.hours],
        'Use 10,000 or less',
      );
      expect(
        check(today, hours: '-1')[EntryField.hours],
        'Enter hours greater than 0',
      );
      expect(
        check(today, hours: '1.234')[EntryField.hours],
        'Use at most 2 decimal places',
      );
    });

    test('QA S01-11 AC8: every cost from 0.00 to 99.99 is stored as exact '
        'cents', () {
      for (var cents = 0; cents < 10000; cents++) {
        final text =
            '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';
        expect(readCostCents(text), cents, reason: text);
      }
    });

    test('QA S01-11 AC8: cost in cents at the edges', () {
      expect(check(today, cost: '0').values!.costCents, 0);
      // S02-7: a sign isn't accepted, so "-0" gets the cost message.
      expect(
        check(today, cost: '-0')[EntryField.cost],
        'Enter a cost of 0 or more',
      );
      expect(check(today, cost: '0.01').values!.costCents, 1);
      expect(check(today, cost: '1.15').values!.costCents, 115);
      expect(check(today, cost: '1,250.5').values!.costCents, 125050);
      expect(check(today, cost: '9,999,999.99').values!.costCents, 999999999);
      expect(check(today, cost: '10,000,000').values!.costCents, 1000000000);
      expect(
        check(today, cost: '10,000,000.01')[EntryField.cost],
        'Use 10,000,000 or less',
      );
      expect(
        check(today, cost: '1.005')[EntryField.cost],
        'Use at most 2 decimal places',
      );
      expect(
        check(today, cost: '-0.01')[EntryField.cost],
        'Enter a cost of 0 or more',
      );
      // The "$" is the field's prefix; typing one is not a number.
      expect(
        check(today, cost: r'$5')[EntryField.cost],
        'Enter a cost of 0 or more',
      );
      // An empty cost is no cost.
      expect(check(today, cost: '  ').values!.costCents, isNull);
    });

    test('QA S01-11 AC8: every field error shows at once', () {
      final result = validateEntry(
        EntryInput(
          startDate: DateTime.utc(2026, 12, 1),
          unit: PracticeUnit.acres,
          amount: '0',
          hours: '0',
          cost: '-5',
          performedBy: 'x' * 101,
        ),
        today: today,
      );
      expect(result.errors.keys, {
        EntryField.startDate,
        EntryField.amount,
        EntryField.hours,
        EntryField.cost,
        EntryField.performedBy,
      });
      expect(result.values, isNull);
    });
  });

  group('text limits (AC8, AC11)', () {
    test('QA S01-11 AC11: "What was done" of 200 characters (after trimming) '
        'is saved; 201 is refused (developer assumption)', () {
      EntryValidation unplanned(String text) => validateEntry(
        EntryInput(startDate: today, isUnplanned: true, whatWasDone: text),
        today: today,
      );
      expect(unplanned('  ${'w' * 200}  ').values!.description, 'w' * 200);
      expect(
        unplanned('w' * 201)[EntryField.whatWasDone],
        'Use 200 characters or fewer',
      );
      expect(unplanned(' \n\t ')[EntryField.whatWasDone], 'Describe the work');
    });

    test('QA S01-11 AC8: "Performed by" of 100 characters is saved; 101 is '
        'refused', () {
      EntryValidation by(String text) => validateEntry(
        EntryInput(startDate: today, performedBy: text),
        today: today,
      );
      expect(by(' ${'p' * 100} ').values!.performedBy, 'p' * 100);
      expect(
        by('p' * 101)[EntryField.performedBy],
        'Use 100 characters or fewer',
      );
      expect(by('   ').values!.performedBy, isNull);
    });
  });

  // S02-19 AC17 changes S01-11 AC9: the plan's years no longer refuse a
  // date (NFR-15); the form shows entryPlanYearAdvice instead.
  group('the plan for the date (AC9)', () {
    test('QA S01-11 AC9 (S02-19 AC17): a date in a year outside the plan is accepted, also for a range', () {
      final result = validateEntry(
        EntryInput(
          startDate: DateTime.utc(2025, 12, 30),
          endDate: DateTime.utc(2025, 12, 31),
          unit: PracticeUnit.acres,
        ),
        today: today,
      );
      expect(result[EntryField.startDate], isNull);
      expect(result.isValid, isTrue);
    });

    test('QA S01-11 AC9: a future date is still refused', () {
      final result = validateEntry(
        EntryInput(
          startDate: DateTime.utc(2027, 1, 1),
          unit: PracticeUnit.acres,
        ),
        today: today,
      );
      expect(result[EntryField.startDate], "Date can't be in the future");
    });
  });

  group('late flag and Recent (AC2, AC14)', () {
    final plan = YearPlan(
      year: 2025,
      version: PlanVersionInfo(
        id: 'v1',
        versionNumber: 1,
        status: PlanVersionStatus.active,
        effectiveFrom: DateTime.utc(2025),
        startYear: 2025,
      ),
      practices: [practice('a')],
    );

    EntryRow rowFor(DateTime start, DateTime createdAtLocal) => entryRows(
      year: start.year,
      localTime: (t) => t.toLocal(),
      plan: plan,
      plans: null,
      entries: [
        EntryInfo(
          id: 'e',
          practiceKey: 'a',
          activity: Activity.habitatControl,
          startDate: start,
          createdAt: createdAtLocal.toUtc(),
        ),
      ],
    ).single;

    test('QA S01-11 AC14: a Dec 31 entry saved one second before local '
        'midnight is not late; one second after, it is', () {
      final dec31 = DateTime.utc(2025, 12, 31);
      expect(rowFor(dec31, DateTime(2025, 12, 31, 23, 59, 59)).isLate, isFalse);
      expect(rowFor(dec31, DateTime(2026, 1, 1, 0, 0, 1)).isLate, isTrue);
      // A Jan 1 entry saved on Jan 1 is on time.
      expect(
        rowFor(DateTime.utc(2026, 1, 1), DateTime(2026, 1, 1, 0, 0, 1)).isLate,
        isFalse,
      );
      // Saved years later: still late, once.
      expect(rowFor(dec31, DateTime(2028, 6, 1)).isLate, isTrue);
    });

    test(
      'QA S01-11 AC14: an entry with no createdAt is never flagged late',
      () {
        final row = entryRows(
          year: 2025,
          localTime: (t) => t.toLocal(),
          plan: plan,
          plans: null,
          entries: [
            EntryInfo(
              id: 'e',
              practiceKey: 'a',
              activity: Activity.habitatControl,
              startDate: DateTime.utc(2025, 6, 1),
            ),
          ],
        ).single;
        expect(row.isLate, isFalse);
      },
    );

    test('QA S01-11 AC2: Recent keeps the newest-first order, skips keys not '
        "in the year's plan and repeats, and stops at 3 (S09-8; was 5)", () {
      final yearPractices = [
        for (final key in ['a', 'b', 'c', 'd', 'e', 'f', 'g']) practice(key),
      ];
      final recent = recentPractices([
        'g',
        'gone',
        'a',
        'g',
        'f',
        'other-year',
        'b',
        'c',
        'd',
        'e',
      ], yearPractices);
      // S09-8 (2026-12-21; L5): three.
      expect(recent.map((p) => p.practiceKey), ['g', 'a', 'f']);
      expect(
        recentPractices(['a', 'b'], yearPractices).map((p) => p.practiceKey),
        ['a', 'b'],
      );
      expect(recentPractices(['x'], yearPractices), isEmpty);
      expect(recentPractices(['a'], const []), isEmpty);
    });

    test('QA S01-11 AC2: a practice limited to another year is not offered '
        'in Recent for this year', () {
      final plans = PropertyPlans(
        versions: [
          PlanVersionInfo(
            id: 'v1',
            versionNumber: 1,
            status: PlanVersionStatus.active,
            effectiveFrom: DateTime.utc(2025),
            startYear: 2025,
          ),
        ],
        practicesByVersion: {
          'v1': [
            practice('every-year'),
            practice('only-2025', years: [2025]),
          ],
        },
      );
      final practices2026 = plans.forYear(2026, today)!.practices;
      expect(
        recentPractices([
          'only-2025',
          'every-year',
        ], practices2026).map((p) => p.practiceKey),
        ['every-year'],
      );
    });
  });

  test('QA S01-7 D01-3: text that Dart could read as a special number is not '
      'a number in any field', () {
    for (final text in ['Infinity', 'NaN', '1e400', '1E3', '0x7EA', '١٢']) {
      expect(readPositiveNumber(text).isValid, isFalse, reason: text);
      expect(readPositiveNumber(text).value, isNull, reason: text);
      expect(entryCostError(text), 'Enter a cost of 0 or more', reason: text);
    }
  });
}
