// S07-11: a harvest record's rules and words (core/domain/census/harvest
// .dart): which fields show by the species' group facts and the sex (AC3,
// AC4), the measures a Save writes (AC5), and the Entry screen's lines
// (AC8).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/data/census_fields.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/harvest.dart';

/// A stored harvest record of [speciesKey].
HarvestInfo _record(
  String speciesKey, {
  int quantity = 1,
  String? sex,
  double? ageYears,
  String? ageClass,
  double? weightLb,
  String? weightKind,
  bool? lactating,
  String measurements = '{}',
}) => HarvestInfo(
  stamps: CensusRowStamps(
    id: 'h1',
    createdAt: DateTime.utc(2026, 11, 14),
    createdBy: 'local:test-user',
    updatedAt: DateTime.utc(2026, 11, 14),
    updatedBy: 'local:test-user',
  ),
  propertyId: 'p1',
  logEntryId: 'e1',
  speciesKey: speciesKey,
  quantity: quantity,
  sex: sex,
  ageYears: ageYears,
  ageClass: ageClass,
  weightLb: weightLb,
  weightKind: weightKind,
  lactating: lactating,
  measurements: HarvestMeasurements.read(measurements),
);

void main() {
  final catalog = parseSpeciesCatalog(
    File('assets/catalog/species.json').readAsStringSync(),
  );
  SpeciesInfo info(String key, {Map<String, PropertySpeciesChoice>? own}) =>
      resolveSpecies(key, catalog, custom: own ?? const {});

  group('S07-11 AC2: the sex chips', () {
    test("S07-11 AC2: the species' labels for its adult male and female, "
        'else "Male" and "Female"', () {
      final labels = {
        for (final key in [
          'white_tailed_deer',
          'rio_grande_turkey',
          'feral_hog',
          'pronghorn',
          'mourning_dove',
          'not_in_this_build',
        ])
          key: harvestSexChips(info(key)),
      };
      expect(labels['white_tailed_deer'], (male: 'Buck', female: 'Doe'));
      expect(labels['rio_grande_turkey'], (male: 'Gobbler', female: 'Hen'));
      expect(labels['feral_hog'], (male: 'Boar', female: 'Sow'));
      expect(labels['pronghorn'], (male: 'Male', female: 'Female'));
      expect(labels['mourning_dove'], (male: 'Male', female: 'Female'));
      expect(labels['not_in_this_build'], (male: 'Male', female: 'Female'));
      expect(harvestSexChips(null), (male: 'Male', female: 'Female'));
    });
  });

  group("S07-11 AC3: which fields show, by the group's facts and the sex", () {
    test('S07-11 AC3: the antler fields for a male of a group with antler '
        'measures, "Lactating" for a female of a group with lactation', () {
      final deer = catalog.groupByKey(SpeciesGroups.deer)!;
      expect(deer.antlers, isTrue);
      expect(deer.lactation, isTrue);
      expect(harvestShowsAntlers(deer, HarvestSexes.male), isTrue);
      expect(harvestShowsAntlers(deer, HarvestSexes.female), isFalse);
      expect(harvestShowsAntlers(deer, null), isFalse);
      expect(harvestShowsLactation(deer, HarvestSexes.female), isTrue);
      expect(harvestShowsLactation(deer, HarvestSexes.male), isFalse);
      expect(harvestShowsLactation(deer, null), isFalse);
      for (final group in catalog.groups) {
        if (group.antlers || group.lactation) continue;
        for (final sex in [HarvestSexes.male, HarvestSexes.female, null]) {
          expect(harvestShowsAntlers(group, sex), isFalse, reason: group.key);
          expect(harvestShowsLactation(group, sex), isFalse, reason: group.key);
        }
      }
      expect(harvestShowsAntlers(null, HarvestSexes.male), isFalse);
      expect(harvestShowsLactation(null, HarvestSexes.female), isFalse);
    });

    test("S07-11 AC3: it is the group's facts, not the species' name: the "
        "property's own species of kind Deer has them", () {
      const own = PropertySpeciesChoice(
        key: 'custom.6f1c8e1e-0000-4000-8000-000000000001',
        name: 'Red stag',
        group: SpeciesGroups.deer,
      );
      final stag = info(own.key, own: {own.key: own});
      expect(harvestShowsAntlers(stag.group, HarvestSexes.male), isTrue);
      expect(harvestShowsLactation(stag.group, HarvestSexes.female), isTrue);
    });
  });

  group('S07-11 AC4, AC5: the measures a Save writes', () {
    const opened = {
      HarvestMeasureKeys.pointsLeft: 4,
      HarvestMeasureKeys.insideSpreadIn: 16.25,
    };
    final openedTexts = {
      for (final measure in harvestMeasures)
        measure.key: harvestFieldText(opened[measure.key], measure.decimals),
    };

    test('S07-11 AC4: hidden, the measures are as opened, whatever was '
        'typed', () {
      expect(
        harvestMeasuresNow(
          opened: opened,
          openedTexts: openedTexts,
          typed: {...openedTexts, HarvestMeasureKeys.pointsLeft: '6'},
          shown: false,
        ),
        opened,
      );
    });

    test('S07-11 AC5: shown, a changed measure has its new value; one as '
        'opened keeps its stored value; a cleared one is absent', () {
      final now = harvestMeasuresNow(
        opened: opened,
        openedTexts: openedTexts,
        typed: {
          ...openedTexts,
          HarvestMeasureKeys.pointsLeft: '',
          HarvestMeasureKeys.pointsRight: '5',
          HarvestMeasureKeys.grossScoreIn: '142.625',
        },
        shown: true,
      );
      expect(now, {
        HarvestMeasureKeys.pointsRight: 5,
        HarvestMeasureKeys.insideSpreadIn: 16.25,
        HarvestMeasureKeys.grossScoreIn: 142.625,
      });
      // The point counts are whole numbers; inches are decimals.
      expect(now[HarvestMeasureKeys.pointsRight], isA<int>());
      expect(now[HarvestMeasureKeys.grossScoreIn], isA<double>());
    });

    test('S07-11 AC5 (D59, Q258): the stored object with the changed key set, '
        'the cleared key removed, an unknown key kept, every value a JSON '
        'number', () {
      const stored =
          '{"points_left":4,"inside_spread_in":16.25,'
          '"beard_length_in":10.5,"tusk_in":"long"}';
      final read = HarvestMeasurements.read(stored);
      final openedHere = knownHarvestMeasures(read);
      expect(openedHere, {
        HarvestMeasureKeys.pointsLeft: 4,
        HarvestMeasureKeys.insideSpreadIn: 16.25,
      });
      final texts = {
        for (final measure in harvestMeasures)
          measure.key: harvestFieldText(
            openedHere[measure.key],
            measure.decimals,
          ),
      };
      final now = harvestMeasuresNow(
        opened: openedHere,
        openedTexts: texts,
        typed: {
          ...texts,
          HarvestMeasureKeys.pointsLeft: '',
          HarvestMeasureKeys.pointsRight: '5',
        },
        shown: true,
      );
      final changes =
          HarvestFields(
            speciesKey: 'white_tailed_deer',
            measurements: now,
          ).measuresChangedFrom(
            HarvestFields(
              speciesKey: 'white_tailed_deer',
              measurements: openedHere,
            ),
          );
      expect(changes, {
        HarvestMeasureKeys.pointsLeft: null,
        HarvestMeasureKeys.pointsRight: 5,
      });
      expect(
        applyMeasureChanges(stored, changes),
        '{"inside_spread_in":16.25,"beard_length_in":10.5,"tusk_in":"long",'
        '"points_right":5}',
      );
    });

    test('S07-11 AC5: the fields show a stored value to its decimals, '
        'trailing zeros dropped, no grouping', () {
      expect(harvestFieldText(16.25, 3), '16.25');
      expect(harvestFieldText(142.625, 3), '142.625');
      expect(harvestFieldText(16.0, 3), '16');
      expect(harvestFieldText(1250.0, 1), '1250');
      expect(harvestFieldText(3.5, 1), '3.5');
      expect(harvestFieldText(4, 0), '4');
      expect(harvestFieldText(null, 3), '');
    });

    test(
      "S07-11 AC5: a measure's text reads as the field's kind of number",
      () {
        final points = harvestMeasures.first;
        final spread = harvestMeasures[2];
        expect(points.read('4'), 4);
        expect(points.read('4.0'), isNull);
        expect(spread.read('16.125'), 16.125);
        expect(spread.read('1,6'), 16);
        expect(spread.read(''), isNull);
        expect(spread.read('-1'), isNull);
      },
    );
  });

  group("S07-11 AC8: a harvest record's lines on the Entry screen", () {
    test('S07-11 AC8: every line, in order, with the CSV headers\' words', () {
      final lines = harvestRecordLines(
        _record(
          'white_tailed_deer',
          sex: HarvestSexes.male,
          ageYears: 3.5,
          ageClass: AgeClasses.adult,
          weightLb: 142,
          weightKind: WeightKinds.fieldDressed,
          measurements:
              '{"points_left":4,"points_right":4,"inside_spread_in":16.25,'
              '"main_beam_left_in":17.5,"main_beam_right_in":17.375,'
              '"base_left_in":4.5,"base_right_in":4.625,'
              '"gross_score_in":142.625}',
        ),
        info('white_tailed_deer'),
      );
      expect(lines, [
        'White-tailed deer · Buck',
        'Age: 3.5 years · Adult',
        'Weight: 142 lb, field dressed',
        'Antler points: 4 left, 4 right',
        'Inside spread: 16.25 in',
        'Main beam left: 17.5 in',
        'Main beam right: 17.375 in',
        'Base circumference left: 4.5 in',
        'Base circumference right: 4.625 in',
        'Gross score: 142.625 in',
      ]);
    });

    test('S07-11 AC8: "Lactating: Yes", "Number harvested: 12", a part not '
        'recorded left out', () {
      expect(
        harvestRecordLines(
          _record(
            'white_tailed_deer',
            sex: HarvestSexes.female,
            weightLb: 98.5,
            weightKind: WeightKinds.live,
            lactating: true,
          ),
          info('white_tailed_deer'),
        ),
        ['White-tailed deer · Doe', 'Weight: 98.5 lb, live', 'Lactating: Yes'],
      );
      expect(
        harvestRecordLines(
          _record('white_tailed_deer', lactating: false, ageYears: 1),
          info('white_tailed_deer'),
        ),
        ['White-tailed deer', 'Age: 1 year', 'Lactating: No'],
      );
      expect(
        harvestRecordLines(
          _record('mourning_dove', quantity: 12),
          info('mourning_dove'),
        ),
        ['Mourning dove', 'Number harvested: 12'],
      );
      expect(
        harvestRecordLines(
          _record('white_tailed_deer', ageClass: AgeClasses.juvenile),
          info('white_tailed_deer'),
        ),
        ['White-tailed deer', 'Age: Juvenile'],
      );
    });

    test("S07-11 AC8 (D16): a key or a word this build doesn't know, and a "
        "measure that isn't a number, are shown as stored", () {
      expect(
        harvestRecordLines(
          _record(
            'not_in_this_build',
            sex: HarvestSexes.male,
            ageClass: 'subadult',
            weightLb: 12,
            weightKind: 'dressedAndSkinned',
            measurements:
                '{"beard_length_in":10.5,"spur_in":1,'
                '"inside_spread_in":"wide","points_left":3}',
          ),
          info('not_in_this_build'),
        ),
        [
          'Unknown species · Male',
          'Age: subadult',
          'Weight: 12 lb, dressedAndSkinned',
          'Antler points: 3 left',
          'beard_length_in: 10.5',
          'spur_in: 1',
          'inside_spread_in: "wide"',
        ],
      );
    });

    test('S07-11 AC8: numbers to the field\'s decimals, trailing zeros '
        'dropped', () {
      expect(harvestNumberText(16.250, 3), '16.25');
      expect(harvestNumberText(142.625, 3), '142.625');
      expect(harvestNumberText(142.0, 1), '142');
      expect(harvestNumberText(1250, 1), '1,250');
      expect(harvestNumberText(3.5, 1), '3.5');
    });
  });

  group("S07-28: the Entry screen's lines with what each says", () {
    test('S07-28: `harvestRecordLineParts` gives `harvestRecordLines`\' '
        'lines in its order, each with its kind and a measure\'s key', () {
      final record = _record(
        'white_tailed_deer',
        sex: HarvestSexes.male,
        ageYears: 3.5,
        weightLb: 142,
        lactating: false,
        quantity: 2,
        measurements:
            '{"points_left":4,"inside_spread_in":16.25,'
            '"main_beam_left_in":17.5,"gross_score_in":142.625,'
            '"beard_length_in":10.5}',
      );
      final parts = harvestRecordLineParts(record, info('white_tailed_deer'));
      expect([
        for (final p in parts) p.text,
      ], harvestRecordLines(record, info('white_tailed_deer')));
      expect(
        [for (final p in parts) (p.kind, p.key)],
        [
          (HarvestLineKind.species, null),
          (HarvestLineKind.age, null),
          (HarvestLineKind.weight, null),
          (HarvestLineKind.points, null),
          (HarvestLineKind.measure, HarvestMeasureKeys.insideSpreadIn),
          (HarvestLineKind.measure, HarvestMeasureKeys.mainBeamLeftIn),
          (HarvestLineKind.measure, HarvestMeasureKeys.grossScoreIn),
          (HarvestLineKind.lactating, null),
          (HarvestLineKind.quantity, null),
          (HarvestLineKind.asStored, 'beard_length_in'),
        ],
      );
    });
  });
}
