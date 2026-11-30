import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

final today = DateTime.utc(2026, 3, 14);

EntryValidation check(EntryInput input) => validateEntry(input, today: today);

EntryInput planned({
  DateTime? start,
  DateTime? end,
  String amount = '',
  String hours = '',
  String cost = '',
  String performedBy = '',
  String notes = '',
}) => EntryInput(
  startDate: start ?? today,
  endDate: end,
  unit: PracticeUnit.acres,
  amount: amount,
  hours: hours,
  cost: cost,
  performedBy: performedBy,
  notes: notes,
);

void main() {
  group('dates (AC7)', () {
    test('S01-11 AC7: an end before the start is refused', () {
      final result = check(
        planned(
          start: DateTime.utc(2026, 3, 10),
          end: DateTime.utc(2026, 3, 9),
        ),
      );
      expect(
        result[EntryField.endDate],
        "End date can't be before the start date",
      );
      expect(result.isValid, isFalse);
      expect(result.values, isNull);
      expect(
        entryRangeError(DateTime.utc(2026, 3, 10), DateTime.utc(2026, 3, 9)),
        endBeforeStartMessage,
      );
    });

    test('S01-11 AC7: a range across Dec 31 is refused', () {
      final result = check(
        planned(
          start: DateTime.utc(2025, 12, 30),
          end: DateTime.utc(2026, 1, 2),
        ),
      );
      expect(
        result[EntryField.endDate],
        'A date range must stay within one year. Log each year\'s part '
        'separately.',
      );
      expect(result[EntryField.startDate], isNull);
    });

    test('S01-11 AC7: a date after today is refused, for the date, the start '
        'and the end', () {
      final tomorrow = DateTime.utc(2026, 3, 15);
      expect(
        check(planned(start: tomorrow))[EntryField.startDate],
        "Date can't be in the future",
      );
      final range = check(planned(start: today, end: tomorrow));
      expect(range[EntryField.endDate], "Date can't be in the future");
      expect(range[EntryField.startDate], isNull);
      expect(entryDateError(today, today), isNull);
      // A local time of day on today is still today.
      expect(entryDateError(DateTime(2026, 3, 14, 23, 59), today), isNull);
    });

    test('S01-11 AC7: a valid range and a single day are saved as date-only '
        'values', () {
      final range = check(
        planned(start: DateTime(2026, 3, 1, 9), end: DateTime(2026, 3, 3, 17)),
      ).values!;
      expect(range.startDate, DateTime.utc(2026, 3, 1));
      expect(range.endDate, DateTime.utc(2026, 3, 3));
      final single = check(planned(start: DateTime.utc(2026, 1, 1))).values!;
      expect(single.startDate, DateTime.utc(2026, 1, 1));
      expect(single.endDate, DateTime.utc(2026, 1, 1));
      final sameDay = check(planned(start: today, end: today)).values!;
      expect(sameDay.endDate, today);
    });
  });

  group('amounts, hours and cost (AC8)', () {
    test(
      'S01-11 AC8: amount 0, -1 or abc asks for an amount greater than 0',
      () {
        for (final amount in ['0', '-1', 'abc']) {
          expect(
            check(planned(amount: amount))[EntryField.amount],
            'Enter an amount greater than 0',
            reason: amount,
          );
        }
      },
    );

    test('S01-11 AC8: amount 1.234 has too many decimals; 1,250 is 1250', () {
      expect(
        check(planned(amount: '1.234'))[EntryField.amount],
        'Use at most 2 decimal places',
      );
      expect(check(planned(amount: '1,250')).values!.amount, 1250);
      expect(check(planned(amount: ' 12.5 ')).values!.amount, 12.5);
    });

    test('S01-11 AC8: hours 0 asks for hours greater than 0', () {
      expect(
        check(planned(hours: '0'))[EntryField.hours],
        'Enter hours greater than 0',
      );
      expect(check(planned(hours: '2.5')).values!.hours, 2.5);
    });

    test('S01-11 AC8: cost -5 or abc asks for 0 or more; 1,250.5 is 125050 '
        'cents', () {
      for (final cost in ['-5', 'abc']) {
        expect(
          check(planned(cost: cost))[EntryField.cost],
          'Enter a cost of 0 or more',
          reason: cost,
        );
      }
      expect(check(planned(cost: '1,250.5')).values!.costCents, 125050);
      expect(check(planned(cost: '0')).values!.costCents, 0);
      expect(check(planned(cost: '0.1')).values!.costCents, 10);
      expect(check(planned(cost: '19.99')).values!.costCents, 1999);
      expect(
        check(planned(cost: '1.005'))[EntryField.cost],
        'Use at most 2 decimal places',
      );
      expect(readCostCents('abc'), isNull);
      expect(readCostCents(''), isNull);
    });

    test('S01-11 AC8: every field except the date is optional', () {
      final result = check(planned());
      expect(result.isValid, isTrue);
      final values = result.values!;
      expect(values.amount, isNull);
      expect(values.hours, isNull);
      expect(values.costCents, isNull);
      expect(values.performedBy, isNull);
      expect(values.notes, isNull);
      expect(values.description, isNull);
      expect(values.unit, PracticeUnit.acres);
    });

    test('S01-11 AC8: "Performed by" is at most 100 characters; text is '
        'trimmed', () {
      expect(
        check(planned(performedBy: 'a' * 101))[EntryField.performedBy],
        'Use 100 characters or fewer',
      );
      final values = check(
        planned(performedBy: '  ${'a' * 100}  ', notes: '  Burned the east  '),
      ).values!;
      expect(values.performedBy, 'a' * 100);
      expect(values.notes, 'Burned the east');
    });
  });

  // S02-19 AC17 changes S01-11 AC9: a planned practice dated in a year the
  // plan doesn't include it is saved, with advice (NFR-15, Q87).
  group('a practice outside the plan\'s years (S02-19 AC17)', () {
    test('S02-19 AC17: the date is no longer refused for the plan', () {
      final result = check(planned(start: DateTime.utc(2025, 6, 1)));
      expect(result[EntryField.startDate], isNull);
      expect(result.isValid, isTrue);
      expect(result.values!.startDate, DateTime.utc(2025, 6, 1));
    });

    test('S02-19 AC17: entryPlanYearAdvice gives the caution Recommendation based on 96-354, or null in a plan year', () {
      final advice = entryPlanYearAdvice(
        description: 'Brush management',
        year: 2029,
        practiceAppliesInYear: false,
      )!;
      expect(
        advice.text,
        "Brush management isn't in your plan for 2029, so this entry won't "
        "count toward 2029's progress or 3-of-7. It's kept with the practice "
        'and marked "Outside plan years". If the work is part of your plan, '
        'update the plan.',
      );
      expect(advice.kind, AdviceKind.recommendation);
      expect(advice.level, AdviceLevel.caution);
      expect(advice.referenceId, ReferenceIds.comptroller96354);
      expect(
        entryPlanYearAdvice(
          description: 'Brush management',
          year: 2026,
          practiceAppliesInYear: true,
        ),
        isNull,
      );
    });
  });

  group('unplanned work (AC11)', () {
    test('S01-11 AC11: "What was done" is required', () {
      for (final text in ['', '   ']) {
        expect(
          check(
            EntryInput(startDate: today, isUnplanned: true, whatWasDone: text),
          )[EntryField.whatWasDone],
          'Describe the work',
        );
      }
      expect(
        check(
          EntryInput(
            startDate: today,
            isUnplanned: true,
            whatWasDone: 'a' * 201,
          ),
        )[EntryField.whatWasDone],
        'Use 200 characters or fewer',
      );
    });

    test('S01-11 AC11: an amount needs a unit', () {
      final input = EntryInput(
        startDate: today,
        isUnplanned: true,
        whatWasDone: 'Hauled water',
        amount: '300',
      );
      expect(check(input)[EntryField.unit], 'Choose a unit');
      expect(
        check(
          EntryInput(
            startDate: today,
            isUnplanned: true,
            whatWasDone: 'Hauled water',
          ),
        ).isValid,
        isTrue,
      );
      final values = check(
        EntryInput(
          startDate: today,
          isUnplanned: true,
          whatWasDone: ' Hauled water ',
          amount: '300',
          unit: PracticeUnit.gallons,
        ),
      ).values!;
      expect(values.description, 'Hauled water');
      expect(values.amount, 300);
      expect(values.unit, PracticeUnit.gallons);
    });

    test('S01-11 AC11: a planned practice ignores "What was done"', () {
      final values = check(EntryInput(startDate: today, whatWasDone: 'ignored'))
          .values!;
      expect(values.description, isNull);
    });
  });
}
