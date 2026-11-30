import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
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

  // S02-19 AC11 replaces S01-9 AC11's refusal with this advice.
  test('S02-19 AC11: the missing practices advice for one, two and three, based on the 3-of-7 rule', () {
    expect(missingPracticesAdvice(const []), isNull);
    final one = missingPracticesAdvice([Activity.supplementalWater])!;
    expect(
      one.text,
      "Supplemental water has no practice yet, so it can't count toward "
      '3-of-7. Add one, or go back and untick it.',
    );
    expect(one.kind, AdviceKind.recommendation);
    expect(one.level, AdviceLevel.caution);
    expect(one.referenceId, ReferenceIds.threeOfSevenRule);
    expect(
      missingPracticesAdvice([Activity.supplementalWater, Activity.census])!
          .text,
      'Supplemental water and Census counts have no practices yet, so they '
      "can't count toward 3-of-7. Add practices, or go back and untick them.",
    );
    expect(
      missingPracticesAdvice([
        Activity.habitatControl,
        Activity.supplementalWater,
        Activity.census,
      ])!.text,
      'Habitat control, Supplemental water and Census counts have no '
      "practices yet, so they can't count toward 3-of-7. Add practices, or go "
      'back and untick them.',
    );
  });

  test('S02-23 AC6: the Plan screen\'s missing practices advice for none, '
      'one, two and three, based on the 3-of-7 rule', () {
    expect(planScreenMissingPracticesAdvice(const []), isNull);
    final one = planScreenMissingPracticesAdvice([Activity.supplementalWater])!;
    expect(
      one.text,
      "Supplemental water has no practice yet, so it can't count toward "
      '3-of-7. Edit the plan to add one, or untick it.',
    );
    expect(one.kind, AdviceKind.recommendation);
    expect(one.level, AdviceLevel.caution);
    expect(one.referenceId, ReferenceIds.threeOfSevenRule);
    expect(
      planScreenMissingPracticesAdvice([
        Activity.supplementalWater,
        Activity.census,
      ])!.text,
      'Supplemental water and Census counts have no practices yet, so they '
      "can't count toward 3-of-7. Edit the plan to add practices, or untick "
      'them.',
    );
    expect(
      planScreenMissingPracticesAdvice([
        Activity.habitatControl,
        Activity.supplementalWater,
        Activity.census,
      ])!.text,
      'Habitat control, Supplemental water and Census counts have no '
      "practices yet, so they can't count toward 3-of-7. Edit the plan to "
      'add practices, or untick them.',
    );
    // The wizard's texts don't change.
    expect(
      missingPracticesAdvice([Activity.supplementalWater])!.text,
      endsWith('Add one, or go back and untick it.'),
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
