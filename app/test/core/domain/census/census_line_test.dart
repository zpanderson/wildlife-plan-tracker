// S07-3 AC16 (and AC7's labels): an entry's census line on its tile.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_line.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';

void main() {
  final catalog = parseSpeciesCatalog(
    File('assets/catalog/species.json').readAsStringSync(),
  );

  group('S07-3 AC16: a survey\'s line', () {
    test('S07-3 AC16: the species most counted first, with its classes; the '
        'others as totals (Q252)', () {
      final totals = SurveyTotals({
        'coyote': {'unidentified': 1},
        'white_tailed_deer': {
          'adultMale': 14,
          'adultFemale': 36,
          'young': 22,
          'unidentified': 18,
        },
        'feral_hog': {'unidentified': 2},
      });
      expect(
        surveyCensusLine(totals, catalog),
        '90 white-tailed deer: 14 bucks, 36 does, 22 fawns, 18 unidentified; '
        '2 feral hogs; 1 coyote',
      );
    });

    test('S07-3 AC16: the singular after a count of 1, the plural otherwise, '
        'each the file\'s word', () {
      final totals = SurveyTotals({
        'white_tailed_deer': {'adultMale': 1, 'adultFemale': 1},
        'ducks': {'unidentified': 1},
        'rio_grande_turkey': {'unidentified': 1},
      });
      // Ties by name: Ducks, Rio Grande turkey.
      expect(
        surveyCensusLine(totals, catalog),
        '2 white-tailed deer: 1 buck, 1 doe; 1 duck; 1 Rio Grande turkey',
      );
    });

    test('S07-3 AC16: ties by name; a class of 0 is left out', () {
      final totals = SurveyTotals({
        'mourning_dove': {'unidentified': 3},
        'bobwhite_quail': {'unidentified': 3},
        'feral_hog': {'adultFemale': 3, 'young': 0},
      });
      expect(
        surveyCensusLine(totals, catalog),
        '3 bobwhite quail; 3 feral hogs; 3 mourning doves',
      );
      expect(
        surveyCensusLine(
          SurveyTotals({
            'feral_hog': {'adultFemale': 3, 'young': 0},
          }),
          catalog,
        ),
        '3 feral hogs: 3 sows',
      );
    });

    test('S07-3 AC16: a species with one class shows its total alone', () {
      expect(
        surveyCensusLine(
          SurveyTotals({
            'songbirds': {'unidentified': 12},
          }),
          catalog,
        ),
        '12 songbirds',
      );
    });

    test('S07-3 AC7: a class it doesn\'t know adds ", 2 other"; a species it '
        'doesn\'t know reads "unknown species"', () {
      expect(
        surveyCensusLine(
          SurveyTotals({
            'white_tailed_deer': {'adultMale': 3, 'yearling': 2, 'adult': 1},
            'beaver': {'unidentified': 3},
          }),
          catalog,
        ),
        '6 white-tailed deer: 3 bucks, 3 other; 3 unknown species',
      );
    });

    test('S07-3 AC16: a custom species\' name stands as typed', () {
      expect(
        surveyCensusLine(
          SurveyTotals({
            'custom.1': {'unidentified': 3},
          }),
          catalog,
          custom: {
            'custom.1': const PropertySpeciesChoice(
              key: 'custom.1',
              name: 'Red stag',
            ),
          },
        ),
        '3 Red stag',
      );
    });

    test('S07-3 AC16: nothing counted', () {
      expect(surveyCensusLine(SurveyTotals.empty, catalog), 'Nothing counted');
      expect(
        surveyCensusLine(
          SurveyTotals({
            'coyote': {'unidentified': 0},
          }),
          catalog,
        ),
        'Nothing counted',
      );
    });
  });

  group('S07-3 AC16: a harvest\'s line', () {
    test('S07-3 AC16: species, sex, age and weight', () {
      expect(
        harvestCensusLine(
          speciesKey: 'white_tailed_deer',
          quantity: 1,
          sex: 'male',
          ageYears: 3.5,
          weightLb: 142,
          catalog: catalog,
        ),
        'White-tailed deer · Buck · 3.5 years · 142 lb',
      );
    });

    test('S07-3 AC16: more than one, the number and the plural', () {
      expect(
        harvestCensusLine(
          speciesKey: 'mourning_dove',
          quantity: 12,
          catalog: catalog,
        ),
        '12 mourning doves',
      );
    });

    test('S07-3 AC16: a part not recorded is left out with its " · "', () {
      expect(
        harvestCensusLine(
          speciesKey: 'white_tailed_deer',
          quantity: 1,
          sex: 'female',
          weightLb: 98.5,
          catalog: catalog,
        ),
        'White-tailed deer · Doe · 98.5 lb',
      );
      expect(
        harvestCensusLine(
          speciesKey: 'feral_hog',
          quantity: 1,
          ageYears: 1,
          catalog: catalog,
        ),
        'Feral hog · 1 year',
      );
    });

    test('S07-3 AC16: the sex is the species\' label, else Male or '
        'Female', () {
      String sexOf(String species, String sex) =>
          harvestSexLabel(resolveSpecies(species, catalog), sex)!;
      expect(sexOf('rio_grande_turkey', 'male'), 'Gobbler');
      expect(sexOf('rio_grande_turkey', 'female'), 'Hen');
      expect(sexOf('feral_hog', 'male'), 'Boar');
      expect(sexOf('feral_hog', 'female'), 'Sow');
      expect(sexOf('javelina', 'male'), 'Male');
      expect(sexOf('bobwhite_quail', 'female'), 'Female');
      expect(sexOf('beaver', 'male'), 'Male');
      expect(
        harvestSexLabel(resolveSpecies('coyote', catalog), 'unknown'),
        isNull,
      );
      expect(harvestSexLabel(resolveSpecies('coyote', catalog), null), isNull);
    });

    test('S07-3 AC16: an unknown species', () {
      expect(
        harvestCensusLine(speciesKey: 'beaver', quantity: 1, catalog: catalog),
        'Unknown species',
      );
    });
  });

  group('S07-7 AC8: the Entry screen\'s counts', () {
    test('S07-7 AC8: one line a species, most counted first, the classes '
        'with the total', () {
      final totals = SurveyTotals({
        'coyote': {'unidentified': 1},
        'white_tailed_deer': {
          'adultMale': 14,
          'adultFemale': 36,
          'young': 22,
          'unidentified': 18,
        },
        'feral_hog': {'adultFemale': 2},
      });
      expect(surveyCountLines(totals, catalog), [
        'White-tailed deer: 14 bucks, 36 does, 22 fawns, 18 unidentified (90)',
        'Feral hog: 2 sows (2)',
        'Coyote: 1',
      ]);
    });

    test(
      'S07-7 AC8: a species with one class is its total: "Songbirds: 12"',
      () {
        expect(
          surveyCountLines(
            SurveyTotals({
              'songbirds': {'unidentified': 12},
            }),
            catalog,
          ),
          ['Songbirds: 12'],
        );
      },
    );

    test('S07-7 AC8: "Unknown species: 3", and a class it doesn\'t know adds '
        '", 2 other"', () {
      expect(
        surveyCountLines(
          SurveyTotals({
            'white_tailed_deer': {'adultMale': 3, 'yearling': 2},
            'beaver': {'unidentified': 3},
          }),
          catalog,
        ),
        ['White-tailed deer: 3 bucks, 2 other (5)', 'Unknown species: 3'],
      );
    });

    test('S07-7 AC8: nothing counted, or only zeros, is no line (the screen '
        'says "Nothing counted")', () {
      expect(surveyCountLines(SurveyTotals.empty, catalog), isEmpty);
      expect(
        surveyCountLines(
          SurveyTotals({
            'coyote': {'unidentified': 0},
          }),
          catalog,
        ),
        isEmpty,
      );
    });
  });

  group("S07-7 (QA round 1's observation 3): unknown species added up", () {
    test('S07-7: two species this build doesn\'t know are one part of the '
        'tile\'s line and one line on the Entry screen', () {
      final totals = SurveyTotals({
        'white_tailed_deer': {'adultFemale': 4},
        'beaver': {'unidentified': 3},
        'bison': {'unidentified': 2},
      });
      expect(
        surveyCensusLine(totals, catalog),
        '5 unknown species; 4 white-tailed deer',
      );
      expect(surveyCountLines(totals, catalog), [
        'Unknown species: 5',
        'White-tailed deer: 4 does (4)',
      ]);
    });
  });
}
