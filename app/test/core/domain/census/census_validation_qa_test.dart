// QA for S07-3 AC12 (`census_validation.dart`): Temperature alone takes a
// "-" ("Fields and their rules", the architect's note of 2026-12-12); every
// other field refuses a sign, "-0" included; and each range's two ends and
// one step past, as the forms and the repositories (D11) will call them.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_validation.dart';

void main() {
  group('QA S07-3 AC12 (round 1): only Temperature takes a "-"', () {
    test('QA S07-3 AC12 (round 1): "-0" and "-1" are refused by every whole '
        'number field but Temperature', () {
      for (final (name, error, message) in [
        ('count', censusCountError, 'Enter a whole number from 0 to 9,999'),
        ('wind', windError, 'Enter a whole number from 0 to 200'),
        ('cloud cover', cloudCoverError, 'Enter a whole number from 0 to 100'),
        (
          'number harvested',
          harvestQuantityError,
          'Enter a whole number from 1 to 999',
        ),
        (
          'antler points',
          antlerPointsError,
          'Enter a whole number from 0 to 50',
        ),
        ('a reading', readingYardsError, 'Enter a whole number from 0 to 999'),
      ]) {
        for (final text in ['-0', '-1', ' -0 ', '-0,000']) {
          expect(error(text), message, reason: '$name "$text"');
        }
      }
      expect(temperatureError('-0'), isNull);
      expect(temperatureError(' -0 '), isNull);
      expect(temperatureError('-1'), isNull);
      expect(temperatureError('-6,0'), isNull); // commas are ignored: -60
    });

    test('QA S07-3 AC12 (round 1): "-0" is refused by every decimal field', () {
      expect(ageError('-0'), 'Enter a number from 0 to 40');
      expect(antlerInchesError('-0'), 'Enter a number from 0 to 99.9');
      expect(grossScoreError('-0'), 'Enter a number from 0 to 500');
      expect(weightError('-0'), 'Enter a weight greater than 0');
      expect(visibleAcresError('-0'), 'Enter acres greater than 0');
      expect(routeMilesError('-0'), 'Enter miles greater than 0');
    });

    test('QA S07-3 AC12 (round 1): Temperature at -60 and 140, and one step '
        'past each, with and without the sign\'s neighbors', () {
      const message = 'Enter a whole number from -60 to 140';
      for (final valid in ['-60', '140', '-59', '139', '0']) {
        expect(temperatureError(valid), isNull, reason: valid);
      }
      for (final invalid in [
        '-61',
        '141',
        '-',
        '+5',
        '-5.0',
        '\u{2212}5',
        '5e1',
      ]) {
        expect(temperatureError(invalid), message, reason: invalid);
      }
    });
  });

  group('QA S07-3 AC12 (round 1): each range\'s ends and one step past', () {
    test('QA S07-3 AC12 (round 1): whole-number fields', () {
      for (final (error, low, high, message) in [
        (censusCountError, 0, 9999, 'Enter a whole number from 0 to 9,999'),
        (windError, 0, 200, 'Enter a whole number from 0 to 200'),
        (cloudCoverError, 0, 100, 'Enter a whole number from 0 to 100'),
        (harvestQuantityError, 1, 999, 'Enter a whole number from 1 to 999'),
        (antlerPointsError, 0, 50, 'Enter a whole number from 0 to 50'),
        (readingYardsError, 0, 999, 'Enter a whole number from 0 to 999'),
      ]) {
        expect(error('$low'), isNull, reason: '$low');
        expect(error('$high'), isNull, reason: '$high');
        expect(error('${high + 1}'), message, reason: '${high + 1}');
        expect(error('$high.0'), message, reason: '$high.0');
        if (low > 0) expect(error('${low - 1}'), message);
      }
    });

    test('QA S07-3 AC12 (round 1): decimal fields at their ends, one step '
        'past (in their last decimal) and one decimal too many', () {
      expect(ageError('40'), isNull);
      expect(ageError('40.1'), 'Enter a number from 0 to 40');
      expect(ageError('0.5'), isNull);
      expect(ageError('0.05'), 'Use at most 1 decimal place');
      expect(weightError('0.1'), isNull);
      expect(weightError('3000.0'), isNull);
      expect(weightError('3000.1'), 'Use 3,000 or less');
      expect(weightError('0.05'), 'Use at most 1 decimal place');
      expect(antlerInchesError('99.9'), isNull);
      expect(antlerInchesError('99.901'), 'Enter a number from 0 to 99.9');
      expect(antlerInchesError('0.125'), isNull);
      expect(antlerInchesError('0.0625'), 'Use at most 3 decimal places');
      expect(grossScoreError('500'), isNull);
      expect(grossScoreError('500.001'), 'Enter a number from 0 to 500');
      expect(grossScoreError('0.0005'), 'Use at most 3 decimal places');
      expect(visibleAcresError('0.01'), isNull);
      expect(visibleAcresError('999,999.00'), isNull);
      expect(visibleAcresError('999999.01'), 'Use 999,999 or less');
      expect(visibleAcresError('0.005'), 'Use at most 2 decimal places');
      expect(routeMilesError('0.01'), isNull);
      expect(routeMilesError('999'), isNull);
      expect(routeMilesError('999.01'), 'Use 999 or less');
      expect(routeMilesError('7.705'), 'Use at most 2 decimal places');
    });

    test('QA S07-3 AC12 (round 1): text limits count user-perceived '
        'characters', () {
      // 100 deer emoji are 100 characters (and 200 UTF-16 units).
      expect(surveyNameError('\u{1F98C}' * 100), isNull);
      expect(surveyNameError('\u{1F98C}' * 101), 'Use 100 characters or fewer');
      expect(weatherNotesError('\u{1F327}' * 200), isNull);
      expect(customSpeciesNameError('\u{1F417}' * 60), isNull);
      expect(
        customSpeciesNameError('\u{1F417}' * 61),
        'Use 60 characters or fewer',
      );
    });
  });
}
