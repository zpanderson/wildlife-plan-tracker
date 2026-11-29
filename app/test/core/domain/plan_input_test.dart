import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_input.dart';
import 'package:wildlife_plan_tracker/core/domain/text_input.dart';

void main() {
  final today = DateTime(2026, 11, 28);

  test('S01-8 AC15: start year is required, 1990 to next year', () {
    expect(planStartYearError('', today: today), "Enter the plan's start year");
    for (final text in ['26', '1989', '2028', 'abc', '2026.5']) {
      expect(
        planStartYearError(text, today: today),
        'Enter a year between 1990 and 2027',
        reason: text,
      );
    }
    for (final text in ['1990', '2026', '2027', ' 2024 ']) {
      expect(planStartYearError(text, today: today), isNull, reason: text);
    }
  });

  test("S01-8 AC15: end year can't be before the start year", () {
    expect(
      planEndYearError('2025', startYear: 2026),
      "End year can't be before the start year",
    );
    expect(planEndYearError('2026', startYear: 2026), isNull);
    expect(planEndYearError('2030', startYear: 2026), isNull);
    expect(planEndYearError('', startYear: 2026), "Enter the plan's end year");
    expect(
      planEndYearError('30', startYear: 2026),
      'Enter a year between 1990 and 2100',
    );
    expect(planEndYearError('2030', startYear: null), isNull);
  });

  test(
    'S01-8 AC16: target species are split on commas, trimmed, no blanks',
    () {
      expect(splitCommaList(' White-tailed deer, ,Bobwhite quail '), [
        'White-tailed deer',
        'Bobwhite quail',
      ]);
      expect(splitCommaList(''), isEmpty);
    },
  );

  test('S01-9 AC11: missing practices message for one, two and three', () {
    expect(
      missingPracticesMessage([Activity.supplementalWater]),
      'Add at least one practice under Supplemental water, or go back and '
      'untick it.',
    );
    expect(
      missingPracticesMessage([Activity.supplementalWater, Activity.census]),
      'Add at least one practice under Supplemental water and Census counts, '
      'or go back and untick them.',
    );
    expect(
      missingPracticesMessage([
        Activity.habitatControl,
        Activity.supplementalWater,
        Activity.census,
      ]),
      'Add at least one practice under Habitat control, Supplemental water '
      'and Census counts, or go back and untick them.',
    );
  });

  test('S01-9 AC12: remove question uses practice or practices', () {
    expect(
      removePracticesQuestion(Activity.habitatControl, 2),
      'Remove 2 practices under Habitat control?',
    );
    expect(
      removePracticesQuestion(Activity.habitatControl, 1),
      'Remove 1 practice under Habitat control?',
    );
  });

  test('joinWithAnd joins with commas and a final "and"', () {
    expect(joinWithAnd(const []), '');
    expect(joinWithAnd(['A']), 'A');
    expect(joinWithAnd(['A', 'B']), 'A and B');
    expect(joinWithAnd(['A', 'B', 'C', 'D']), 'A, B, C and D');
  });
}
