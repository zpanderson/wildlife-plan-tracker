// S07-1 AC7, AC9: the census values' tolerant reads (D16, D17; census
// design 6.2, "Reading tolerantly") and the stored words they know (D6).
// Pure: the rows' text as it could be stored, read without a database.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';

void main() {
  group('S07-1 AC9: readVisibilityReadings', () {
    test('S07-1 AC9: a list of pairs of numbers reads as the readings, in '
        'order', () {
      expect(readVisibilityReadings('[[120, 80], [95.5, 0], [0, 999]]'), [
        (left: 120, right: 80),
        (left: 95.5, right: 0),
        (left: 0, right: 999),
      ]);
    });

    test("S07-1 AC9: anything that isn't a list of pairs of numbers of yards "
        'reads as no readings (null), and never throws', () {
      for (final text in [
        null,
        '',
        'abc',
        '[[120, 80],',
        'null',
        '{"left": 120}',
        '"x"',
        '5',
        '[]',
        '[120, 80]',
        '[[120]]',
        '[[120, 80, 60]]',
        '[[120, "80"]]',
        '[[120, null]]',
        '[[120, 80], {"l": 1}]',
        '[[120, -0.5]]',
        '[[1e999, 80]]',
      ]) {
        expect(readVisibilityReadings(text), isNull, reason: '$text');
      }
    });
  });

  group('S07-1 AC9: HarvestMeasurements', () {
    test('S07-1 AC9: an object keeps every key as stored; a finite number is '
        'its measure, anything else is not recorded; unknown keys are '
        'listed in stored order', () {
      const text =
          '{"gross_score_in": 145.625, "z_new": 3, "points_left": "8", '
          '"points_right": 8, "spread": {"a": 1}, "base_left_in": 1e999}';
      final measures = HarvestMeasurements.read(text);
      expect(measures.text, text);
      expect(measures.readable, isTrue);
      expect(measures.stored.keys, [
        'gross_score_in',
        'z_new',
        'points_left',
        'points_right',
        'spread',
        'base_left_in',
      ]);
      expect(measures[HarvestMeasureKeys.grossScoreIn], 145.625);
      expect(measures[HarvestMeasureKeys.pointsLeft], isNull);
      expect(measures[HarvestMeasureKeys.pointsRight], 8);
      expect(measures[HarvestMeasureKeys.baseLeftIn], isNull);
      expect(measures['missing'], isNull);
      expect(measures.numbers, {
        'gross_score_in': 145.625,
        'z_new': 3,
        'points_right': 8,
      });
      expect(measures.unknownKeys, ['z_new', 'spread']);
    });

    test("S07-1 AC9: text that isn't a JSON object (which the CHECK refuses) "
        'still reads, as no measures, keeping its text', () {
      for (final text in ['', 'abc', '[]', '[1, 2]', '5', 'null', '{']) {
        final measures = HarvestMeasurements.read(text);
        expect(measures.readable, isFalse, reason: text);
        expect(measures.stored, isEmpty, reason: text);
        expect(measures.text, text);
        expect(measures.numbers, isEmpty);
      }
      expect(HarvestMeasurements.none.text, '{}');
      expect(HarvestMeasurements.none.readable, isTrue);
      expect(HarvestMeasurements.read('{}').stored, isEmpty);
    });
  });

  group('S07-1 AC7: the stored words (D6)', () {
    test('S07-1 AC7: the words and keys are design 6.2\'s, letter for '
        'letter', () {
      expect(CensusMethods.all, ['spotlight', 'incidental', 'custom']);
      expect(CensusClassKeys.all, [
        'adultMale',
        'adultFemale',
        'young',
        'adult',
        'unidentified',
      ]);
      expect(ObservedFromWords.all, [
        'feeder',
        'foodPlot',
        'blind',
        'vehicle',
        'other',
      ]);
      expect(WindDirections.all, [
        'N',
        'NE',
        'E',
        'SE',
        'S',
        'SW',
        'W',
        'NW',
        'calm',
        'variable',
      ]);
      expect(HarvestSexes.all, ['male', 'female']);
      expect(AgeClasses.all, ['juvenile', 'adult']);
      expect(WeightKinds.all, ['fieldDressed', 'live']);
      expect(HarvestMeasureKeys.all, [
        'points_left',
        'points_right',
        'inside_spread_in',
        'main_beam_left_in',
        'main_beam_right_in',
        'base_left_in',
        'base_right_in',
        'gross_score_in',
      ]);
      expect(customSpeciesKeyPrefix, 'custom.');
    });

    test('S07-1 AC9: a custom species key is one that starts with '
        '"custom."', () {
      expect(isCustomSpeciesKey('custom.0b6f1f0e-7777-4aaa-8bbb-0'), isTrue);
      expect(isCustomSpeciesKey('custom.'), isTrue);
      expect(isCustomSpeciesKey('Custom.x'), isFalse);
      expect(isCustomSpeciesKey('custom'), isFalse);
      expect(isCustomSpeciesKey('white_tailed_deer'), isFalse);
    });
  });
}
