// S07-3 AC12: design 6.6's blocks, one pure function per field, each at
// both ends of its range, one step past each, with too many decimals and
// with text ("Fields and their rules").
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/number_input.dart';

/// Checks [error] gives null for every [valid] text and [message] for every
/// [invalid] one.
void _check(
  String? Function(String text) error, {
  required List<String> valid,
  required Map<String, String> invalid,
}) {
  for (final text in valid) {
    expect(error(text), isNull, reason: '"$text"');
  }
  for (final MapEntry(key: text, value: message) in invalid.entries) {
    expect(error(text), message, reason: '"$text"');
  }
}

void main() {
  group('S07-3 AC12: whole-number fields', () {
    test('S07-3 AC12: a count: 0 to 9,999, an empty cell is 0', () {
      const message = 'Enter a whole number from 0 to 9,999';
      _check(
        censusCountError,
        valid: ['', '  ', '0', '9999', '9,999', ' 14 '],
        invalid: {
          '-1': message,
          '10000': message,
          '10,000': message,
          '12.0': message,
          '12.5': message,
          'twelve': message,
          '1e3': message,
          '+5': message,
          '99999999999999999999': message,
        },
      );
    });

    test('S07-3 AC12: temperature: -60 to 140, and only its reader takes '
        'a "-"', () {
      const message = 'Enter a whole number from -60 to 140';
      _check(
        temperatureError,
        valid: ['', '-60', '140', '-5', '-0', '72', '0'],
        invalid: {
          '-61': message,
          '141': message,
          '72.0': message,
          '72.5': message,
          'warm': message,
          '--5': message,
          '5-': message,
          '- 5': message,
        },
      );
      expect(readWholeNumber('-5', signed: true), -5);
      expect(readWholeNumber('-0', signed: true), 0);
      expect(readWholeNumber('-5'), isNull);
      expect(readWholeNumber('1,234'), 1234);
    });

    test('S07-3 AC12: wind: 0 to 200', () {
      const message = 'Enter a whole number from 0 to 200';
      _check(
        windError,
        valid: ['', '0', '200'],
        invalid: {'-1': message, '201': message, '8.5': message, 'S': message},
      );
    });

    test('S07-3 AC12: cloud cover: 0 to 100', () {
      const message = 'Enter a whole number from 0 to 100';
      _check(
        cloudCoverError,
        valid: ['', '0', '100'],
        invalid: {'-1': message, '101': message, '20.0': message, '%': message},
      );
    });

    test('S07-3 AC12: number harvested: 1 to 999, required', () {
      const message = 'Enter a whole number from 1 to 999';
      _check(
        harvestQuantityError,
        valid: ['1', '999', '12'],
        invalid: {
          '': message,
          '0': message,
          '1000': message,
          '1.5': message,
          'a dozen': message,
          '-1': message,
        },
      );
    });

    test('S07-3 AC12: antler points: 0 to 50', () {
      const message = 'Enter a whole number from 0 to 50';
      _check(
        antlerPointsError,
        valid: ['', '0', '50'],
        invalid: {
          '-1': message,
          '51': message,
          '4.0': message,
          'four': message,
        },
      );
    });

    test('S07-3 AC12: a visibility reading: 0 to 999 yards', () {
      const message = 'Enter a whole number from 0 to 999';
      _check(
        readingYardsError,
        valid: ['', '0', '999', '250'],
        invalid: {
          '-1': message,
          '1000': message,
          '60.5': message,
          'far': message,
        },
      );
    });
  });

  group('S07-3 AC12: decimal fields', () {
    test('S07-3 AC12: age: 0 to 40, at most one decimal (Q258)', () {
      const range = 'Enter a number from 0 to 40';
      _check(
        ageError,
        valid: ['', '0', '40', '3.5', '0.5', '40.0'],
        invalid: {
          '-0.1': range,
          '40.1': range,
          '3.25': 'Use at most 1 decimal place',
          'old': range,
        },
      );
    });

    test('S07-3 AC12: weight: over 0, up to 3,000, at most one decimal', () {
      _check(
        weightError,
        valid: ['', '0.1', '3000', '3,000', '142.5'],
        invalid: {
          '0': 'Enter a weight greater than 0',
          '-1': 'Enter a weight greater than 0',
          '3000.1': 'Use 3,000 or less',
          '142.25': 'Use at most 1 decimal place',
          'heavy': 'Enter a weight greater than 0',
        },
      );
    });

    test('S07-3 AC12: spread, beams and bases: 0 to 99.9, at most three '
        'decimals', () {
      const range = 'Enter a number from 0 to 99.9';
      _check(
        antlerInchesError,
        valid: ['', '0', '99.9', '16.25', '16.125', '99.900'],
        invalid: {
          '-0.001': range,
          '99.901': range,
          '100': range,
          '16.1255': 'Use at most 3 decimal places',
          'wide': range,
        },
      );
    });

    test('S07-3 AC12: gross score: 0 to 500, at most three decimals '
        '(Q258)', () {
      const range = 'Enter a number from 0 to 500';
      _check(
        grossScoreError,
        valid: ['', '0', '500', '142.625'],
        invalid: {
          '-0.001': range,
          '500.001': range,
          '142.6251': 'Use at most 3 decimal places',
          'big': range,
        },
      );
    });

    test('S07-3 AC12: visible acres: over 0, up to 999,999, at most two '
        'decimals', () {
      _check(
        visibleAcresError,
        valid: ['', '0.01', '999999', '999,999', '420.00'],
        invalid: {
          '0': 'Enter acres greater than 0',
          '999999.01': 'Use 999,999 or less',
          '420.001': 'Use at most 2 decimal places',
          'lots': 'Enter acres greater than 0',
        },
      );
      expect(tooManyDecimalsMessage, 'Use at most 2 decimal places');
    });

    test('S07-3 AC12: miles driven: over 0, up to 999, at most two '
        'decimals', () {
      _check(
        routeMilesError,
        valid: ['', '0.01', '999', '7.7'],
        invalid: {
          '0': 'Enter miles greater than 0',
          '999.01': 'Use 999 or less',
          '7.701': 'Use at most 2 decimal places',
          'far': 'Enter miles greater than 0',
        },
      );
    });
  });

  group('S07-3 AC12: text fields', () {
    test('S07-3 AC12: survey name: required, 100 characters at most', () {
      _check(
        surveyNameError,
        valid: ['Stand count', 'a' * 100],
        invalid: {
          '': 'Enter a survey name',
          '   ': 'Enter a survey name',
          'a' * 101: 'Use 100 characters or fewer',
        },
      );
    });

    test('S07-3 AC12: weather notes: 200 characters at most', () {
      _check(
        weatherNotesError,
        valid: ['', 'Light dew', 'a' * 200],
        invalid: {'a' * 201: 'Use 200 characters or fewer'},
      );
    });

    test('S07-3 AC12: a custom species\' name: required, 60 characters at '
        'most', () {
      _check(
        customSpeciesNameError,
        valid: ['Red stag', 'a' * 60],
        invalid: {'': 'Enter a name', 'a' * 61: 'Use 60 characters or fewer'},
      );
    });

    test('S07-3 AC12: observers or hunter (100) and notes (2,000) are the '
        'entry\'s existing rules', () {
      expect(performedByError('a' * 100), isNull);
      expect(performedByError('a' * 101), 'Use 100 characters or fewer');
      expect(notesError('a' * 2000), isNull);
      expect(notesError('a' * 2001), 'Use 2,000 characters or fewer');
    });
  });

  group('S07-3 AC12: dates, times and the species', () {
    final today = DateTime.utc(2026, 12, 12);

    test('S07-3 AC12: the date is the entry\'s rule: not in the future', () {
      expect(entryDateError(today, today), isNull);
      expect(
        entryDateError(DateTime.utc(2026, 12, 13), today),
        "Date can't be in the future",
      );
    });

    test('S07-3 AC12: a measurement\'s date: not in the future, or from the '
        'beginning', () {
      expect(measurementDateError(null, today), isNull);
      expect(measurementDateError(today, today), isNull);
      expect(
        measurementDateError(DateTime.utc(2026, 12, 13), today),
        "Date can't be in the future",
      );
    });

    test('S07-3 AC12: each time a time of day or empty; an end earlier than '
        'the start is valid (O78)', () {
      for (final minute in [null, 0, 1439, 22 * 60 + 40, 50]) {
        expect(countTimeError(minute), isNull, reason: '$minute');
      }
      expect(countTimeError(-1), 'Enter a time of day');
      expect(countTimeError(1440), 'Enter a time of day');
      // 10:40 PM to 12:50 AM: each valid alone, and never checked together.
      expect(countTimeError(22 * 60 + 40), isNull);
      expect(countTimeError(50), isNull);
    });

    test('S07-3 AC12: a harvest\'s species is required', () {
      expect(harvestSpeciesError('white_tailed_deer'), isNull);
      expect(harvestSpeciesError('custom.1'), isNull);
      expect(harvestSpeciesError(null), 'Choose a species');
      expect(harvestSpeciesError(''), 'Choose a species');
    });

    test('S07-3 AC12: a repository checks a stored value by its text', () {
      expect(temperatureError(numberText(-60)), isNull);
      expect(censusCountError(numberText(9999)), isNull);
      expect(weightError(numberText(142.0)), isNull);
      expect(ageError(numberText(3.5)), isNull);
      expect(censusCountError(numberText(10000)), isNotNull);
    });
  });

  test('S17-3: a box takes whole numbers in its range, blank for not '
      'counted, and a note of 500 characters', () {
    _check(
      boxAdultsError,
      valid: ['', '0', '99,999'],
      invalid: {
        for (final text in ['100000', '-1', '2.5', 'many'])
          text: 'Enter a whole number from 0 to 99,999',
      },
    );
    _check(
      boxEggsOrYoungError,
      valid: ['', '0', '999'],
      invalid: {
        for (final text in ['1000', '-1', '4.0', 'four'])
          text: 'Enter a whole number from 0 to 999',
      },
    );
    _check(
      boxNotesError,
      valid: ['', 'x' * 500],
      invalid: {'x' * 501: 'Use 500 characters or fewer'},
    );
  });
}
