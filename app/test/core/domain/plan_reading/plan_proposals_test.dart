// S14-3: from a filled plan form's answers to proposals
// (core/domain/plan_reading/plan_proposals.dart; plan-reading design 3 and
// 6.4; D94 to D96, D101). Every answer is invented.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_proposals.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../../support/plan_answer_fixtures.dart';

/// A value as the tests write it: null when it starts ticked, else why not.
typedef Said = (String? value, String? why);

/// What [reading] has for [target].
List<Said> of(PlanReading reading, PlanField target) => [
  for (final v in reading.values)
    if (v.target == target) (v.value, v.why),
];

/// What one answer in the field [key] gives [target].
List<Said> one(String key, String text, PlanField target) =>
    of(readWord({key: text}), target);

/// Part V's box for [activity].
String partV(Activity activity) => planForm.fields
    .firstWhere(
      (f) =>
          f.target?.fill.contains(PlanField.planActivities) == true &&
          f.target?.option == activity.name,
    )
    .key;

/// The practices of [filled], with every activity ticked in Part V.
List<ReadPractice> practices(Map<String, String> filled) => readWord({
  for (final activity in Activity.values) partV(activity): 'X',
  ...filled,
}).practices;

/// The one practice of [filled].
ReadPractice practice(Map<String, String> filled) => practices(filled).single;

List<String> shown(Iterable<ReadWords> words) => [for (final w in words) '$w'];

void main() {
  test('S14-3: a blank form gives nothing', () {
    final reading = readWord({});
    expect(reading.outcome, PlanReadOutcome.read);
    expect(reading.form, same(planForm));
    expect(reading.answered, 0);
    expect(reading.values, isEmpty);
    expect(reading.practices, isEmpty);
    expect(reading.mismatches, isEmpty);
    expect(reading.alsoWritten, isEmpty);
    expect(reading.partsNotRead, isEmpty);
  });

  test('S14-3: a Word file that is another form gives nothing', () {
    final reading = readAnswers(
      wordAnswers(
        {'part2.total_acreage': '200'},
        wording: {1: 'Wildlife Management Annual Report'},
      ),
    );
    expect(reading.outcome, PlanReadOutcome.otherForm);
    expect(reading.form, isNull);
    expect(reading.values, isEmpty);
  });

  group("S14-3: the plan's and the property's values", () {
    test('S14-3: county, when it is one name in the county list', () {
      List<Said> county(String text) =>
          one('part1.majority_county', text, PlanField.propertyCounty);
      expect(county('Llano'), [('48299', null)]);
      expect(county('LLANO COUNTY'), [('48299', null)]);
      for (final text in ['Lano', 'Llano and Burnet', 'Travis?']) {
        expect(county(text), [(null, ReadDoubts.notOneCounty)], reason: text);
      }
      final value = readWord({'part1.majority_county': 'llano'}).values.single;
      expect(value.shown, 'Llano');
      expect(value.asWritten, 'llano');
      expect(value.field.label, 'Majority County:');
      expect(value.certainty, ReadCertainty.exact);
    });

    test('S14-3: total acres, when the blank holds only a number', () {
      List<Said> acres(String text) =>
          one('part2.total_acreage', text, PlanField.propertyTotalAcres);
      expect(acres('212.5'), [('212.5', null)]);
      expect(acres('1,250 acres'), [('1250', null)]);
      for (final text in ['about 200', '200 +/-', '12,13', '200-250']) {
        expect(acres(text), [(null, ReadDoubts.notANumber)], reason: text);
      }
      // The field's own validation.
      expect(acres('212.555'), [(null, 'Use at most 2 decimal places')]);
      expect(acres('99,000,000'), [(null, 'Use 10,000,000 or less')]);
      expect(acres('N/A'), [(null, ReadDoubts.saysNothing)]);
      final value = readWord({'part2.total_acreage': 'about 200'})
          .values
          .single;
      expect(value.asWritten, 'about 200');
      expect(value.certainty, ReadCertainty.asWritten);
    });

    test("S14-3: wildlife acres, frequency and season aren't on the form, so "
        'nothing gives them', () {
      expect(
        PlanField.values.map((f) => f.column),
        isNot(contains('property.wildlifeAcres')),
      );
    });

    test("S14-3: ecoregion, when it is on TPWD's list", () {
      List<Said> ecoregion(String text) =>
          one('part2.ecoregion', text, PlanField.propertyEcoregion);
      expect(ecoregion('edwards plateau'), [('edwards_plateau', null)]);
      expect(ecoregion('Hill Country'), [(null, ReadDoubts.notAnEcoregion)]);
    });

    test('S14-3: plan years, one or two; anything else is only shown', () {
      List<Said> years(String text) {
        final reading = readWord({'part1.year': text});
        return [
          ...of(reading, PlanField.planStartYear),
          ...of(reading, PlanField.planEndYear),
        ];
      }

      expect(years('2027'), [('2027', null), ('2027', null)]);
      for (final text in [
        '2026-2030',
        '2026 – 2030',
        '2026 to 2030',
        '2026 through 2030',
      ]) {
        expect(years(text), [('2026', null), ('2030', null)], reason: text);
      }
      for (final text in ['2026, 2027', '2026 & 2027', '2026 and 2027']) {
        expect(years(text), [('2026', null), ('2027', null)], reason: text);
      }
      for (final text in [
        '2026, 2028', // not every year between
        '2026-27',
        'Ongoing',
        '2026 and on',
        '2026, 2027, 2028',
      ]) {
        expect(years(text), [(null, ReadDoubts.notYears)], reason: text);
      }
      // The step's own rules: at most next year, and in order.
      expect(years('2029'), [(null, 'Enter a year between 1990 and 2027')]);
      expect(years('2027-2026'), [
        (null, "End year can't be before the start year"),
      ]);
    });

    test('S14-3: target species, as written, each once', () {
      final reading = readWord({
        'part3.deer': 'X',
        'part3.quail': 'x',
        'part3.bats': 'N/A',
        'part3.reptiles': 'X',
        'part3.reptiles.list': 'Texas horned lizard; box turtle',
        'part3.insects': 'X',
        'part3.other_species.list': 'deer, Kit  fox',
      });
      expect(of(reading, PlanField.planTargetSpecies), [
        ('Deer', null),
        ('Quail', null),
        (null, ReadDoubts.notATick),
        ('Texas horned lizard', null),
        ('box turtle', null),
        ('Kit fox', null),
      ]);
      // "Insects" ticked with no list names no species.
      expect(shown(reading.alsoWritten), ['[x] Insects (list)']);
    });

    test('S14-3: a species list past the limit gives no more names', () {
      final reading = readWord({
        'part3.other_species.list': [for (var i = 1; i <= 21; i++) 'Species $i']
            .join(', '),
      });
      final species = of(reading, PlanField.planTargetSpecies);
      expect(species, hasLength(21));
      expect(species[19], ('Species 20', null));
      expect(species[20], (null, 'List 20 species or fewer'));
    });

    test('S14-3: preparer, from the company; who prepared it is never '
        'assumed', () {
      expect(
        one(
          'preparer.company',
          'Example Wildlife Services',
          PlanField.planPreparer,
        ),
        [('Example Wildlife Services', null)],
      );
      expect(of(readWord({}), PlanField.planPreparer), isEmpty);
    });

    test("S14-3: the activities, from Part V's boxes", () {
      for (final activity in Activity.values) {
        final value = readWord({partV(activity): 'X'}).values.single;
        expect(value.value, activity.name);
        expect(value.shown, activity.label);
        expect(value.certainty, ReadCertainty.exact);
      }
      final odd = readWord({partV(Activity.census): 'N/A'}).values.single;
      expect(
        (odd.value, odd.asWritten, odd.why),
        (null, 'N/A', ReadDoubts.notATick),
      );
    });

    test('S14-3: the property details', () {
      final reading = readWord({
        'part1.account_number': 'R000123',
        'part1.owner_name': 'Pat  Example',
        'part1.mailing_address': '100 Example Road',
        'part1.city_state_zip': 'San Exampleville, tx 78000-1234',
        'part1.phone': '555-0100 ext. 2',
        'part1.tract_name': 'Test Tract',
        'part1.additional_counties': 'Burnet County, San Saba & Nowhere',
        'part2.legal_description': 'Abstract 999\r\nSurvey 9',
        'part2.location': '9 miles west of Exampleville',
        'part2.high_fence.partial': 'X',
        'part2.high_fence.partial.describe': 'North side only',
      });
      String? value(PlanField f) => of(reading, f).single.$1;
      expect(value(PlanField.accountNumber), 'R000123');
      expect(value(PlanField.ownerName), 'Pat Example');
      expect(value(PlanField.ownerMailingStreet), '100 Example Road');
      expect(value(PlanField.ownerMailingCity), 'San Exampleville');
      expect(value(PlanField.ownerMailingState), 'TX');
      expect(value(PlanField.ownerMailingZip), '78000-1234');
      expect(value(PlanField.ownerPhone), '555-0100 ext. 2');
      expect(value(PlanField.propertyName), 'Test Tract');
      expect(of(reading, PlanField.propertyAdditionalCounties), [
        ('48053', null),
        ('48411', null),
        (null, ReadDoubts.notOneCounty),
      ]);
      expect(
        value(PlanField.propertyLegalDescription),
        'Abstract 999\nSurvey 9',
      );
      expect(
        value(PlanField.propertyLocationDescription),
        '9 miles west of Exampleville',
      );
      expect(value(PlanField.propertyHighFence), 'partial');
      expect(value(PlanField.propertyHighFenceNote), 'North side only');
    });

    test('S14-3: a property detail its field would refuse is only shown', () {
      expect(
        one('part1.account_number', 'R1, R2', PlanField.accountNumber).single,
        (
          null,
          'Use only letters, numbers, spaces, hyphens, periods and slashes',
        ),
      );
      expect(one('part1.phone', '5' * 31, PlanField.ownerPhone).single, (
        null,
        'Use 30 characters or fewer',
      ));
      for (final text in [
        'Exampleville',
        'Exampleville TX',
        'Exampleville, ZZ 78000',
        '78000',
      ]) {
        final reading = readWord({'part1.city_state_zip': text});
        expect(of(reading, PlanField.ownerMailingCity), [
          (null, ReadDoubts.notCityStateZip),
        ], reason: text);
        expect(reading.values.single.asWritten, text);
      }
      // The county isn't one of its own additional counties.
      expect(
        of(
          readWord({
            'part1.majority_county': 'Llano',
            'part1.additional_counties': 'Llano, Burnet, Burnet',
          }),
          PlanField.propertyAdditionalCounties,
        ),
        [('48053', null)],
      );
    });

    test('S14-3: high fence, from one ticked box', () {
      List<Said> fence(Map<String, String> filled) =>
          of(readWord(filled), PlanField.propertyHighFence);
      expect(fence({'part2.high_fence.no': 'X'}), [('no', null)]);
      expect(fence({'part2.high_fence.no': 'N/A'}), [
        (null, ReadDoubts.notATick),
      ]);
      final both = readWord({
        'part2.high_fence.yes': 'X',
        'part2.high_fence.no': 'X',
      }).values.single;
      expect(
        (both.value, both.asWritten, both.why),
        (null, 'Yes and No', ReadDoubts.twoBoxes),
      );
    });
  });

  group('S14-3: practices', () {
    test('S14-3: each item of one practice ticks it; one of two or three '
        'offers the choice', () {
      for (final item in planForm.items) {
        if (item.catalogKeys.isEmpty) continue;
        final read = practice({'${item.key}.checked': 'X'});
        expect(read.activity, item.activity, reason: item.key);
        expect(read.items, [item], reason: item.key);
        expect(read.choices, item.catalogKeys, reason: item.key);
        expect(read.amount, isNull);
        if (item.catalogKeys.length > 1) {
          expect(read.catalogKey, isNull);
          expect(read.why, ReadDoubts.pickPractice);
          expect(read.certainty, ReadCertainty.asWritten);
        } else if (item.key == 'census.miscellaneous') {
          expect(read.why, ReadDoubts.notNamed);
        } else {
          expect(read.catalogKey, item.catalogKeys.single);
          expect(read.why, isNull, reason: item.key);
          expect(read.certainty, ReadCertainty.exact);
        }
      }
    });

    test('S17-4: a nongame census may be a survey or nest box checks, so it '
        'asks which', () {
      final census = practice({'census.nongame.checked': 'X'});
      expect(census.choices, ['nongame_species_surveys', 'nest_box_checks']);
      expect(census.why, ReadDoubts.pickPractice);
    });

    test('S14-3: miscellaneous counts are the camera survey only when '
        'cameras are ticked', () {
      final cameras = practice({
        'census.miscellaneous.checked': 'X',
        'census.miscellaneous.remote_detection': 'X',
      });
      expect((cameras.catalogKey, cameras.why), ('camera_survey', null));
      final quail = practice({
        'census.miscellaneous.checked': 'X',
        planForm.fields[530].key: 'X',
      });
      expect(quail.why, ReadDoubts.notNamed);
      expect(shown(quail.words), ['[x] Quail call and covey counts']);
    });

    test('S14-3: a filled blank under an item settles which practice it '
        'is', () {
      final cool = practice({
        'food.food_plots.checked': 'X',
        'food.food_plots.cool_season': 'X',
        'food.food_plots.cool_season.crops': 'Oats',
      });
      expect((cool.catalogKey, cool.why), ('food_plots_cool_season', null));
      expect(shown(cool.words), ['Cool season annual crops: "Oats"']);

      final both = practices({
        'food.food_plots.checked': 'X',
        'food.food_plots.size': '3',
        'food.food_plots.cool_season.crops': 'Oats',
        'food.food_plots.warm_season': 'X',
        'food.food_plots.additional': 'By the tank',
      });
      expect(both.map((p) => (p.catalogKey, p.why)), [
        ('food_plots_warm_season', null),
        ('food_plots_cool_season', null),
      ]);
      // One size for two practices is neither's.
      for (final read in both) {
        expect(read.amount!.value, isNull);
        expect(read.amount!.why, ReadDoubts.twoPractices);
        expect(shown(read.amount!.written), ['Size: "3"']);
      }
      expect(shown(both.first.words), [
        '[x] Warm season annual crops:',
        'Additional Information: "By the tank"',
      ]);

      final troughs = practice({
        'water.watering_facilities.checked': 'X',
        'water.watering_facilities.drum.number': '2',
      });
      expect(troughs.catalogKey, 'troughs_and_drinkers');
      // "N/A" and "0" name nothing.
      for (final text in ['N/A', '0', 'None']) {
        final read = practice({
          'water.watering_facilities.checked': 'X',
          'water.watering_facilities.drum.number': text,
        });
        expect(read.catalogKey, isNull, reason: text);
        expect(read.amount!.value, isNull, reason: text);
      }
    });

    test('S14-3: items that are one practice in the app are read as one', () {
      final forage = practice({
        'food.grazing_management.checked': 'X',
        'food.range_enhancement.checked': 'X',
      });
      expect(forage.catalogKey, 'forage_grazing_burning_reseeding');
      expect(forage.items.map((i) => i.key), [
        'food.grazing_management',
        'food.range_enhancement',
      ]);
      final predators = practice({
        'predator.coyotes.checked': 'X',
        'predator.raccoon.checked': 'X',
        'predator.skunk.checked': 'N/A',
      });
      expect(predators.items, hasLength(3));
      expect(predators.why, ReadDoubts.pickPractice);
    });

    test('S14-3: an amount, when the blank is only a number in the '
        "practice's unit", () {
      ReadAmount burn(String text) => practice({
        'habitat.prescribed_burning.checked': 'X',
        'habitat.prescribed_burning.acres': text,
      }).amount!;
      for (final text in ['40', '40 acres']) {
        expect((burn(text).value, burn(text).why), (40.0, null));
        expect(burn(text).unit, PracticeUnit.acres);
        expect(burn(text).certainty, ReadCertainty.exact);
      }
      for (final text in ['about 40', '40 miles', '40-60', 'N/A']) {
        final amount = burn(text);
        expect(
          (amount.value, amount.why),
          (null, ReadDoubts.notANumber),
          reason: text,
        );
        expect(amount.written.single.text, text);
      }
      expect(burn('0').why, 'Enter an amount greater than 0');
    });

    test("S14-3: an amount whose blank doesn't say its unit starts "
        'unticked', () {
      for (final (item, key, unit) in [
        ('food.food_plots', 'food.food_plots.size', PracticeUnit.acres),
        ('shelter.fence_line', 'shelter.fence_line.length', PracticeUnit.miles),
        (
          'shelter.woody_plant',
          'shelter.woody_plant.acreage',
          PracticeUnit.acres,
        ),
      ]) {
        final amount = practice({'$item.checked': 'X', key: '3'}).amount!;
        expect(
          (amount.value, amount.unit, amount.why),
          (3.0, unit, ReadDoubts.unitNotSaid),
        );
        expect(amount.certainty, ReadCertainty.unsure);
      }
    });

    test('S14-3: several amounts add up only when every one is a number', () {
      ReadAmount boxes(String cavity, String bats) => practice({
        'shelter.nest_boxes.checked': 'X',
        'shelter.nest_boxes.cavity.number': cavity,
        'shelter.nest_boxes.bat_boxes.number': bats,
      }).amount!;
      expect((boxes('12', '3').value, boxes('12', '3').why), (15.0, null));
      for (final text in ['a few', 'N/A', '3 or 4']) {
        final amount = boxes('12', text);
        expect(
          (amount.value, amount.why),
          (null, ReadDoubts.oneIsNotANumber),
          reason: text,
        );
        expect(amount.written.map((w) => w.text), ['12', text]);
      }
      // No rounding shows: 0.1 and 0.2 miles are 0.3.
      expect(
        practice({
          'habitat.fence_modification.checked': 'X',
          'habitat.fence_modification.replace_sections.miles': '0.1',
          'habitat.fence_modification.replace_entire.miles': '0.2 mi',
        }).amount!.value,
        0.3,
      );
      expect(boxes('9,999,999', '2').why, 'Use 10,000,000 or less');
    });

    test('S14-3: a box with other words ticks nothing, and says so', () {
      final read = practice({'food.feeders_minerals.checked': 'N/A'});
      expect(read.catalogKey, 'feeders_and_minerals');
      expect(read.certainty, ReadCertainty.unsure);
      expect(read.why, '${ReadDoubts.notATick} It says "N/A".');
    });

    test('S14-3: something under an item whose box is empty offers it, '
        'unticked; "N/A" under it is only shown', () {
      final read = practice({'habitat.prescribed_burning.acres': '40'});
      expect(read.catalogKey, 'prescribed_burning');
      expect(read.why, ReadDoubts.boxEmpty);
      expect(read.amount!.value, 40.0);

      final reading = readWord({'habitat.prescribed_burning.acres': 'N/A'});
      expect(reading.practices, isEmpty);
      expect(shown(reading.alsoWritten), ['Acres to be burned: "N/A"']);
    });

    test('S14-3: an activity of Part VIII not ticked in Part V is a '
        'mismatch, not resolved (O18)', () {
      final reading = readWord({
        partV(Activity.census): 'X',
        'census.spotlight.checked': 'X',
        'habitat.brush_management.checked': 'X',
        'shelter.nest_boxes.cavity.number': '12',
      });
      // Nest boxes aren't ticked, so shelter is no mismatch.
      expect(reading.mismatches, [Activity.habitatControl]);
      expect(of(reading, PlanField.planActivities), [('census', null)]);
      expect(reading.practices.map((p) => (p.catalogKey, p.why)), [
        ('brush_management', ReadDoubts.activityNotTicked),
        ('nest_boxes', ReadDoubts.boxEmpty),
        ('spotlight_counts', null),
      ]);
    });

    test("S14-3: a practice's dates, notes and other words are beside it, "
        'and fill nothing', () {
      final read = practice({
        'habitat.prescribed_burning.checked': 'X',
        'habitat.prescribed_burning.burn_date': 'January to February',
        'habitat.prescribed_burning.additional': 'In strips, by a crew.',
      });
      expect(read.words.map((w) => (w.kind, w.text)), [
        (PracticeWords.dates, 'January to February'),
        (PracticeWords.notes, 'In strips, by a crew.'),
      ]);
      expect(read.why, isNull);
    });

    test('S14-3: a row of methods is beside each practice it names, or under '
        'its part when there is none', () {
      const methods = {
        'predator.bird_control_method.trapping': 'X',
        'predator.predator_control_method.shooting': 'X',
        'predator.general.additional': 'When sign is seen',
      };
      final reading = readWord({
        partV(Activity.predatorControl): 'X',
        'predator.cowbirds.checked': 'X',
        'predator.feral_hogs.checked': 'X',
        'predator.coyotes.checked': 'X',
        ...methods,
      });
      expect(
        {for (final p in reading.practices) p.choices.first: shown(p.words)},
        {
          'cowbird_control': ['[x] Trapping'],
          'predator_management': ['[x] Shooting'],
          'feral_hog_control': ['[x] Shooting'],
        },
      );
      // One note for all of an activity is no one practice's.
      expect(shown(reading.alsoWritten), [
        'Additional Information: "When sign is seen"',
      ]);
      final alone = readWord(methods);
      expect(alone.practices, isEmpty);
      expect(shown(alone.alsoWritten), [
        '[x] Trapping',
        '[x] Shooting',
        'Additional Information: "When sign is seen"',
      ]);
    });
  });

  group('S14-3: what is held back', () {
    test('S14-3: nothing is read from a part with a field deleted; the '
        'others are', () {
      final reading = readAnswers(
        wordAnswers(
          {
            'part1.majority_county': 'Llano',
            'part2.total_acreage': '212.5',
            'part2.ecoregion': 'Edwards Plateau',
            partV(Activity.census): 'X',
            'census.spotlight.checked': 'X',
          },
          deleted: {13},
        ),
      );
      expect(reading.partsNotRead.map((p) => p.title), [
        'Part II. Property Description',
      ]);
      expect(reading.values.map((v) => v.value), ['48299', 'census']);
      expect(reading.practices.single.why, isNull);
      expect(reading.answered, 3);
      // Changed on 2026-12-23 (D14-2): the app has fields for these, so they
      // are "Couldn't be read", not "no place for".
      expect(reading.alsoWritten, isEmpty);
      expect(shown(reading.unplaced), [
        'Total Acreage: "212.5"',
        'Ecoregion "Edwards Plateau"',
      ]);
      expect(reading.partsPartlyRead, isEmpty);
    });

    for (final readBy in [PlanReadBy.pdf, PlanReadBy.scan]) {
      test('S14-4 D14-2: from a ${readBy.name}, words in no field are '
          'unplaced, each with its part, and a part read only partly is '
          'named', () {
        int n(String key) => planForm.fieldByKey(key)!.number;
        final reading = readAnswers(
          foundAnswers(
            readBy,
            const {'part2.total_acreage': '500', 'part4.goals': 'More grass.'},
            unread: {
              n('part5.habitat_control'),
              n('part5.erosion_control'),
              n('part1.phone'),
            },
            loose: [
              // The first row of Part V, after the last field of Part IV.
              PlanLooseText('X Habitat control', after: n('part4.goals')),
              PlanLooseText('N/A', after: n('part5.erosion_control')),
              PlanLooseText('555 0100', after: n('part1.phone')),
              const PlanLooseText('Draft'),
            ],
          ),
        );
        expect(
          [for (final w in reading.unplaced) (w.part?.key, w.text)],
          [
            ('part1', '555 0100'),
            ('part5', 'X Habitat control'),
            ('part5', 'N/A'),
            (null, 'Draft'),
          ],
        );
        expect(reading.partsPartlyRead.map((p) => p.key), ['part1', 'part5']);
        expect(reading.partsNotRead, isEmpty);
        // Read, but with no field in the app.
        expect(shown(reading.alsoWritten).single, contains('More grass.'));
      });
    }

    test('S14-3: with Part V not read, no mismatch is claimed', () {
      final reading = readAnswers(
        wordAnswers(
          {
            partV(Activity.census): 'X',
            'habitat.brush_management.checked': 'X',
          },
          deleted: {65},
        ),
      );
      expect(reading.mismatches, isEmpty);
      expect(of(reading, PlanField.planActivities), isEmpty);
      expect(reading.practices.single.why, isNull);
    });

    test('S14-3: an answer with other writing beside it starts unticked, and '
        'the writing is shown under its part', () {
      final reading = readAnswers(
        wordAnswers(
          {
            'part2.total_acreage': '212.5',
            'part2.legal_description': 'Abstract 999',
          },
          wording: {18: 'Total Acreage: more or less'},
        ),
      );
      expect(of(reading, PlanField.propertyTotalAcres), [
        ('212.5', ReadDoubts.besideOther),
      ]);
      expect(of(reading, PlanField.propertyLegalDescription), [
        ('Abstract 999', null),
      ]);
      final words = reading.alsoWritten.single;
      expect(
        (words.part?.key, words.field, words.text),
        ('part2', null, 'more or less'),
      );
    });

    test('S14-3: everything the app has no field for is shown, in the '
        "form's order", () {
      final reading = readWord({
        'part2.native_range': 'X',
        'part2.native_range.acres': '200',
        'part4.goals': 'More native grass.',
        'part6.hunting.yes': 'X',
        'part7.association_name': 'Example Co-op',
        'certification.date': '1/15/2027',
        planForm.fields[2].key: 'typed in a one-point field',
      });
      expect(
        [for (final w in reading.alsoWritten) (w.part?.key, w.text)],
        [
          ('part1', 'typed in a one-point field'),
          ('part2', '200'),
          ('part4', 'More native grass.'),
          ('part6', 'X'),
          ('part7', 'Example Co-op'),
          ('certification', '1/15/2027'),
        ],
      );
      expect(reading.values, isEmpty);
    });

    test('S14-3: from a scan nothing starts ticked (D101); from a PDF, no '
        'answer over several lines does', () {
      const filled = {
        'part2.total_acreage': '212.5',
        'part2.legal_description': 'Abstract 999,\nSurvey 9',
        'habitat.prescribed_burning.checked': 'X',
        'habitat.prescribed_burning.acres': '40',
      };
      final scan = readAnswers(foundAnswers(PlanReadBy.scan, filled));
      expect(scan.values.map((v) => v.certainty).toSet(), {
        ReadCertainty.unsure,
      });
      expect(scan.values.first.why, ReadDoubts.fromPicture);
      expect(scan.practices.single.certainty, ReadCertainty.unsure);
      expect(scan.practices.single.amount!.why, ReadDoubts.fromPicture);

      final pdf = readAnswers(foundAnswers(PlanReadBy.pdf, filled));
      expect(pdf.values.map((v) => v.why), [ReadDoubts.severalLines, null]);
    });

    test("S14-6: a PDF's answer over several lines is never a number or a "
        'name on a list, only its words', () {
      final reading = readAnswers(
        foundAnswers(PlanReadBy.pdf, {
          'part1.year': '2026 -\n2030',
          'part1.majority_county': 'Palo\nPinto',
          'part1.additional_counties': 'Llano,\nMason',
          'part2.total_acreage': '212.5\nacres',
          'part2.ecoregion': 'Edwards\nPlateau',
          'part3.other_species.list': 'White-tailed\ndeer',
          partV(Activity.habitatControl): 'X',
          'habitat.prescribed_burning.checked': 'X',
          'habitat.prescribed_burning.acres': '40\nacres',
        }),
      );
      final wrapped = [
        for (final value in reading.values)
          if (value.target != PlanField.planActivities) value,
      ];
      expect(wrapped, hasLength(6));
      final amount = reading.practices.single.amount!;
      for (final (value, why) in [
        for (final value in wrapped) (value.value, value.why),
        (amount.value, amount.why),
      ]) {
        expect((value, why), (null, ReadDoubts.severalLines));
      }
    });

    test("S14-3: a sum with an amount that couldn't be read starts "
        'unticked', () {
      final reading = readAnswers(
        foundAnswers(
          PlanReadBy.pdf,
          {
            partV(Activity.supplementalShelter): 'X',
            'shelter.nest_boxes.checked': 'X',
            'shelter.nest_boxes.cavity.number': '12',
          },
          unread: {397},
        ),
      );
      final amount = reading.practices.single.amount!;
      expect((amount.value, amount.why), (12.0, ReadDoubts.oneNotRead));
    });
  });

  test('S14-3: one whole invented plan, value by value', () {
    final reading = readAnswers(
      wordAnswers(
        {
          'part1.year': '2026-2030',
          'part1.account_number': 'R000123',
          'part1.owner_name': 'Pat Example',
          'part1.mailing_address': '100 Example Road',
          'part1.city_state_zip': 'Exampleville, TX 78000',
          'part1.phone': '555-0100',
          'part1.tract_name': 'Test Tract',
          'part1.majority_county': 'Llano',
          'part1.additional_counties': 'Burnet',
          'part2.legal_description': 'Abstract 999, Survey 9',
          'part2.location': '9 miles west of Exampleville on FM 9999',
          'part2.high_fence.no': 'X',
          'part2.total_acreage': '212.5',
          'part2.ecoregion': 'Edwards Plateau',
          'part2.native_range': 'X',
          'part2.native_range.acres': '200',
          'part3.deer': 'X',
          'part3.turkey': 'X',
          'part3.reptiles': 'X',
          'part3.reptiles.list': 'Texas horned lizard',
          'part4.goals': 'More native grass and forbs.',
          partV(Activity.habitatControl): 'X',
          partV(Activity.supplementalWater): 'X',
          partV(Activity.supplementalFood): 'X',
          partV(Activity.census): 'X',
          'habitat.prescribed_burning.checked': 'X',
          'habitat.prescribed_burning.acres': '40',
          'habitat.prescribed_burning.burn_date': 'January to February',
          'habitat.brush_management.checked': 'X',
          'habitat.brush_management.acres': 'about 25',
          'predator.fire_ants.checked': 'X',
          'water.watering_facilities.checked': 'X',
          'water.watering_facilities.drum.number': '2',
          'water.watering_facilities.big_game_guzzler.number': '1',
          'food.food_plots.checked': 'X',
          'food.food_plots.size': '3',
          'food.feeders_minerals.checked': 'N/A',
          'census.spotlight.checked': 'X',
          'census.spotlight.additional': 'Same route each year.',
          'preparer.company': 'Example Wildlife Services',
        },
        wording: {
          544:
              'IX. Additional Supporting Information. (Optional) '
              'Map attached.',
        },
      ),
    );
    expect(reading.answered, 40);
    expect(reading.partsNotRead, isEmpty);
    expect(
      [for (final v in reading.values) (v.target.column, v.value)],
      [
        ('plan.startYear', '2026'),
        ('plan.endYear', '2030'),
        ('account.accountNumber', 'R000123'),
        ('owner.name', 'Pat Example'),
        ('owner.mailingStreet', '100 Example Road'),
        ('owner.mailingCity', 'Exampleville'),
        ('owner.mailingState', 'TX'),
        ('owner.mailingZip', '78000'),
        ('owner.phone', '555-0100'),
        ('property.name', 'Test Tract'),
        ('property.county', '48299'),
        ('property.additionalCounties', '48053'),
        ('property.legalDescription', 'Abstract 999, Survey 9'),
        (
          'property.locationDescription',
          '9 miles west of Exampleville on FM 9999',
        ),
        ('property.highFence', 'no'),
        ('property.totalAcres', '212.5'),
        ('property.ecoregion', 'edwards_plateau'),
        ('plan.targetSpecies', 'Deer'),
        ('plan.targetSpecies', 'Turkey'),
        ('plan.targetSpecies', 'Texas horned lizard'),
        ('plan.activities', 'habitatControl'),
        ('plan.activities', 'supplementalWater'),
        ('plan.activities', 'supplementalFood'),
        ('plan.activities', 'census'),
        ('plan.preparer', 'Example Wildlife Services'),
      ],
    );
    expect(reading.values.map((v) => v.why).toSet(), {null});
    expect(
      [
        for (final p in reading.practices)
          (p.choices, p.why, p.amount?.value, p.amount?.why, shown(p.words)),
      ].map((r) => '$r'),
      [
        (
          ['prescribed_burning'],
          null,
          40.0,
          null,
          ['Planned burn date: "January to February"'],
        ),
        (['brush_management'], null, null, ReadDoubts.notANumber, <String>[]),
        (
          ['fire_ant_control'],
          ReadDoubts.activityNotTicked,
          null,
          null,
          <String>[],
        ),
        (['troughs_and_drinkers'], null, 3.0, null, <String>[]),
        (
          ['food_plots_warm_season', 'food_plots_cool_season'],
          ReadDoubts.pickPractice,
          3.0,
          ReadDoubts.unitNotSaid,
          <String>[],
        ),
        (
          ['feeders_and_minerals'],
          '${ReadDoubts.notATick} It says "N/A".',
          null,
          null,
          <String>[],
        ),
        (
          ['spotlight_counts'],
          null,
          null,
          null,
          ['Additional Information: "Same route each year."'],
        ),
      ].map((r) => '$r'),
    );
    expect(reading.mismatches, [Activity.predatorControl]);
    expect(
      [for (final w in reading.alsoWritten) (w.part?.key, w.text)],
      [
        ('part2', '200'),
        ('part4', 'More native grass and forbs.'),
        ('part9', 'Map attached.'),
      ],
    );
  });
}
