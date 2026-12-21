// S08-9 (ux-review.md U1, L3; Q280, Q283, O87): amounts say what is
// counted. A practice counted `each` reads its catalog word ("12 of 12
// boxes"), else "done"; a census entry keeps S07-31's word ("1 count").
// Nothing stored changes: the unit is still `each` (D6).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/count_word.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_input.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

const _boxes = CountWord(one: 'box', other: 'boxes');

void main() {
  group('S08-9: amountWord', () {
    test('S08-9 U1: `each` reads the practice\'s word, singular for 1', () {
      expect(amountWord(PracticeUnit.each, 12, word: _boxes), 'boxes');
      expect(amountWord(PracticeUnit.each, 1, word: _boxes), 'box');
      expect(amountWord(PracticeUnit.each, 0, word: _boxes), 'boxes');
      expect(amountWord(PracticeUnit.each, 2.5, word: _boxes), 'boxes');
    });

    test('S08-9 Q283: `each` with no word reads "done", never "each"', () {
      expect(amountWord(PracticeUnit.each, 2), doneWord);
      expect(doneWord, 'done');
    });

    test('S08-9 (S07-31): a census record\'s word comes before the '
        'practice\'s', () {
      expect(
        amountWord(
          PracticeUnit.each,
          1,
          word: _boxes,
          census: CensusKind.count,
        ),
        'count',
      );
      expect(
        amountWord(PracticeUnit.each, 2, census: CensusKind.observation),
        'observations',
      );
    });

    test('S08-9: other units keep their own word', () {
      for (final unit in PracticeUnit.values) {
        if (unit == PracticeUnit.each) continue;
        expect(amountWord(unit, 3, word: _boxes), unit.label);
      }
    });

    test('S08-9: formatAmount reads the same words', () {
      expect(
        formatAmount(12, PracticeUnit.each, countWord: _boxes),
        '12 boxes',
      );
      expect(formatAmount(2, PracticeUnit.each), '2 done');
      expect(formatAmount(12.5, PracticeUnit.acres), '12.5 acres');
      expect(formatAmount(1, PracticeUnit.each, unitWord: 'count'), '1 count');
    });
  });

  group('S08-9: a practice\'s amounts', () {
    PlannedPracticeInfo nestBoxes({CountWord? word}) => PlannedPracticeInfo(
      practiceKey: 'k1',
      activity: Activity.supplementalShelter,
      description: 'Nest box setup and cleaning',
      unit: PracticeUnit.each,
      targetAmount: 12,
      catalogKey: 'nest_boxes',
      countWord: word,
    );

    PracticeProgress progressOf(PlannedPracticeInfo practice, double logged) =>
        evaluatePractice(
          practice: practice,
          year: 2026,
          entries: [
            EntryInfo(
              id: 'e1',
              practiceKey: practice.practiceKey,
              activity: practice.activity,
              startDate: DateTime.utc(2026, 4, 1),
              endDate: DateTime.utc(2026, 4, 1),
              amount: logged,
              unit: PracticeUnit.each,
            ),
          ],
        );

    test('S08-9 U1: Home\'s and the agenda\'s progress reads "12 of 12 '
        'boxes", or "12 of 12 done" with no word', () {
      expect(
        progressOf(nestBoxes(word: _boxes), 12).progressLabel,
        '12 of 12 boxes',
      );
      expect(progressOf(nestBoxes(), 12).progressLabel, '12 of 12 done');
    });

    test('S08-9 U1, S08-8 P1: the plan\'s line reads "12 boxes a year", the '
        'window only when there is one and the frequency only when it '
        'isn\'t once', () {
      expect(
        practiceSummary(
          targetAmount: 12,
          unit: PracticeUnit.each,
          window: TimingWindow.yearRound,
          frequency: Frequency.once,
          countWord: _boxes,
        ),
        '12 boxes a year',
      );
      expect(
        practiceSummary(
          targetAmount: 40,
          unit: PracticeUnit.acres,
          window: TimingWindow(11, 1),
          frequency: Frequency.monthly,
        ),
        '40 acres a year · Nov–Jan · Monthly',
      );
      expect(
        practiceSummary(
          targetAmount: 3,
          unit: PracticeUnit.each,
          window: TimingWindow.yearRound,
          frequency: Frequency.once,
        ),
        // 2026-12-21 (QA observation 1): the target drops the "done"
        // fallback; progress lines keep it.
        '3 a year',
      );
      expect(targetLabel(12, PracticeUnit.each, countWord: _boxes), '12 boxes');
      expect(
        targetLabel(0, PracticeUnit.each, countWord: _boxes),
        'No target amount',
      );
    });

    test('S08-9: the catalog picker reads the word in place of "each"', () {
      expect(
        catalogPracticeSummary(
          unit: PracticeUnit.each,
          window: TimingWindow.yearRound,
          frequency: Frequency.once,
          countWord: _boxes,
        ),
        'boxes · Year-round · Once',
      );
    });
  });

  test('D08-1 (S08-9, L3): the Log work amount\'s label is the unit\'s '
      'word, capitalized, the count word for each, else "How many times"', () {
    expect(amountFieldLabel(PracticeUnit.acres), 'Acres');
    expect(amountFieldLabel(PracticeUnit.miles), 'Miles');
    expect(amountFieldLabel(PracticeUnit.gallons), 'Gallons');
    expect(amountFieldLabel(PracticeUnit.hours), 'Hours');
    expect(amountFieldLabel(PracticeUnit.head), 'Head');
    expect(amountFieldLabel(PracticeUnit.each, word: _boxes), 'Boxes');
    expect(amountFieldLabel(PracticeUnit.each), 'How many times');
    // A word wins only for each.
    expect(amountFieldLabel(PracticeUnit.acres, word: _boxes), 'Acres');
  });
}
