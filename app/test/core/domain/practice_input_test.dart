import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_input.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

void main() {
  test('S01-9 AC6: description is required and at most 200 characters', () {
    expect(practiceDescriptionError(''), 'Enter a description');
    expect(practiceDescriptionError('  '), 'Enter a description');
    expect(practiceDescriptionError('a' * 201), 'Use 200 characters or fewer');
    expect(practiceDescriptionError('a' * 200), isNull);
  });

  test('S01-9 AC6: target amount is empty or greater than 0', () {
    for (final text in ['0', '-3', 'abc']) {
      expect(
        targetAmountError(text),
        'Enter an amount greater than 0',
        reason: text,
      );
    }
    expect(targetAmountError(''), isNull);
    expect(targetAmountError('1,250'), isNull);
    expect(targetAmountError('1.234'), 'Use at most 2 decimal places');
  });

  test('S01-9 AC6: times a year is a whole number from 2 to 99', () {
    for (final text in ['1', '100', '', 'abc', '2.5']) {
      expect(
        timesAYearError(text),
        'Enter a number from 2 to 99',
        reason: text,
      );
    }
    expect(timesAYearError('2'), isNull);
    expect(timesAYearError('99'), isNull);
  });

  test('S01-9 AC7: window preview marks windows that cross the year end', () {
    expect(
      windowPreview(TimingWindow(12, 2)),
      'Dec–Feb (crosses the year end)',
    );
    expect(windowPreview(TimingWindow(3, 5)), 'Mar–May');
    expect(windowPreview(TimingWindow(1, 12)), 'Year-round');
    expect(windowPreview(TimingWindow(5, 5)), 'May');
  });

  test('S01-9 AC8: practice subtitle with and without a target', () {
    expect(
      practiceSummary(
        targetAmount: 200,
        unit: PracticeUnit.acres,
        window: TimingWindow(12, 3),
        frequency: Frequency.once,
      ),
      // S08-8 P1 (2026-12-21): "a year", and no "Once".
      '200 acres a year · Dec–Mar',
    );
    expect(
      practiceSummary(
        targetAmount: null,
        unit: PracticeUnit.acres,
        window: TimingWindow(12, 3),
        frequency: Frequency.once,
      ),
      'No target amount · Dec–Mar',
    );
    expect(targetLabel(0, PracticeUnit.each), 'No target amount');
    expect(targetLabel(1250.5, PracticeUnit.gallons), '1,250.5 gallons');
  });

  test('S01-9 AC2: catalog subtitle is unit, window and frequency', () {
    expect(
      catalogPracticeSummary(
        unit: PracticeUnit.acres,
        window: TimingWindow(12, 3),
        frequency: Frequency.once,
      ),
      'acres · Dec–Mar · Once',
    );
    expect(
      catalogPracticeSummary(
        unit: PracticeUnit.each,
        window: TimingWindow(8, 10),
        frequency: Frequency.times(3),
      ),
      'each · Aug–Oct · 3 times a year',
    );
  });
}
