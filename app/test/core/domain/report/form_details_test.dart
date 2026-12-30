// S10-3 (with S10-10's placing): the form worked out from what entries say
// about their work (core/domain/report/form_values.dart;
// docs/design/log-details.md F2, F3 and 6.3 to 6.6; D86, D87).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/answer_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';

import '../../../support/forms/form_fonts.dart';
import '../../../support/report_fixtures.dart';

DateTime _d(int month, int day) => DateTime.utc(2026, month, day);

/// What the form prints in [key].
String _v(FilledForm form, String key) => form['pwd888.$key']!.value;

FilledItem _item(FilledForm form, String key) =>
    form.items.singleWhere((item) => item.item.key == key);

/// The items that have [practice]'s work, and those it may belong in.
List<String> _worked(FilledForm form) => [
  for (final item in form.items)
    if (item.hasWork) item.item.key,
];
List<String> _marked(FilledForm form) => [
  for (final item in form.items)
    if (item.candidates.isNotEmpty) item.item.key,
];

PlannedPracticeInfo _practice(
  String catalogKey,
  Activity activity, {
  PracticeUnit unit = PracticeUnit.acres,
}) => planPractice(
  catalogKey,
  activity,
  catalogKey: catalogKey,
  description: 'My $catalogKey',
  unit: unit,
);

final _warm = planPractice(
  'warm',
  Activity.supplementalFood,
  catalogKey: 'food_plots_warm_season',
  description: 'Warm-season food plots',
);
final _cool = planPractice(
  'cool',
  Activity.supplementalFood,
  catalogKey: 'food_plots_cool_season',
  description: 'Cool-season food plots',
  order: 1,
);

/// The owner's 2026 (log-details.md 6.6): 2 acres in each season.
FilledForm _foodPlots({
  Map<String, Map<String, String>> details = const {},
  Map<String, String?> answers = const {},
}) => reportOf(
  practices: [_warm, _cool],
  entries: [
    workEntry('w', _d(4, 12), practice: _warm, amount: 2),
    workEntry('c', _d(10, 3), practice: _cool, amount: 2),
  ],
  details: details,
  answers: answers,
  today: _d(12, 22),
).filledForm;

const _crops = {
  'w': {'food_plot.crops': 'Milo, cowpeas'},
  'c': {'food_plot.crops': 'Wheat, oats, clover'},
};

void main() {
  group('S10-3: the food plots (log-details.md 6.6)', () {
    const summary =
        'Warm-season food plots: 1 entry, 2 acres, Apr 12, 2026. '
        'Cool-season food plots: 1 entry, 2 acres, Oct 3, 2026. '
        'See Work by activity.';
    Map<String, String> printed(FilledForm form) => {
      for (final MapEntry(:key, :value) in form.printedValues.entries)
        if (key.startsWith('pwd888.food.food_plots.'))
          key.substring('pwd888.food.food_plots.'.length): value,
    };

    test('S10-3: before details are added, the "Before" column: size 2, both '
        'seasons checked, nothing planted', () {
      expect(printed(_foodPlots()), {
        'checked': answerYes,
        'size': '2',
        'cool_season': answerYes,
        'warm_season': answerYes,
        'additional': summary,
      });
    });

    test('S10-3: with details and the year\'s setup, the "After" column', () {
      final form = _foodPlots(
        details: _crops,
        answers: {
          'pwd888.food.food_plots.fenced': answerNo,
          'pwd888.food.food_plots.irrigated': answerYes,
        },
      );
      expect(printed(form), {
        'checked': answerYes,
        'size': '2',
        'fenced': answerNo,
        'irrigated': answerYes,
        'cool_season': answerYes,
        'cool_season.crops': 'Wheat, oats, clover (2 acres, Oct 3)',
        'warm_season': answerYes,
        'warm_season.crops': 'Milo, cowpeas (2 acres, Apr 12)',
        'additional': summary,
      });
      expect(
        form['pwd888.food.food_plots.warm_season.crops']!.source,
        FormValueSource.log,
      );
    });

    test('S10-3: each example line fits on one line of its blank: no row '
        'grows for it', () {
      final fonts = bundledFormFonts();
      Set<String> grown(Map<String, Map<String, String>> details) => {
        for (final row in layoutForm(
          pwd888,
          _foodPlots(details: details).printedValues,
          fonts,
        ).grown)
          ...row.fields,
      };
      const crops = [
        'pwd888.food.food_plots.warm_season.crops',
        'pwd888.food.food_plots.cool_season.crops',
      ];
      expect(grown(_crops).intersection(crops.toSet()), isEmpty);
      // The check sees a line that is too long.
      final long = {
        'w': {'food_plot.crops': 'Milo, cowpeas, lablab and sunflowers'},
      };
      expect(grown(long), contains(crops.first));
    });

    test('S10-3: several plantings of one season are one phrase each, in '
        'date order; one that says nothing is left out', () {
      final form = reportOf(
        practices: [_warm, _cool],
        entries: [
          workEntry('w3', _d(6, 1), practice: _warm, amount: 3),
          workEntry('w1', _d(4, 12), practice: _warm, amount: 2),
          workEntry('w2', _d(5, 1), practice: _warm, amount: 2),
        ],
        details: {
          'w1': {'food_plot.crops': 'Milo'},
          'w3': {'food_plot.crops': 'Cowpeas'},
        },
      ).filledForm;
      expect(
        _v(form, 'food.food_plots.warm_season.crops'),
        'Milo (2 acres, Apr 12); Cowpeas (3 acres, Jun 1)',
      );
      expect(_v(form, 'food.food_plots.cool_season.crops'), '');
      // Within one practice amounts add, as on Home.
      expect(_v(form, 'food.food_plots.size'), '7');
    });

    test('S10-3: what a person wrote on the review wins, the app\'s value '
        'beside it (D50)', () {
      final form = _foodPlots(
        details: _crops,
        answers: {
          'pwd888.food.food_plots.size': '6',
          'pwd888.food.food_plots.warm_season.crops': 'Sunflowers',
        },
      );
      final size = form['pwd888.food.food_plots.size']!;
      expect((size.value, size.appValue), ('6', '2'));
      final crops = form['pwd888.food.food_plots.warm_season.crops']!;
      expect(crops.value, 'Sunflowers');
      expect(crops.appValue, 'Milo, cowpeas (2 acres, Apr 12)');
      expect(crops.isAnswered, isTrue);
    });
  });

  group('S10-3: lines filled from what entries say', () {
    final brush = _practice('brush_management', Activity.habitatControl);

    test('S10-3 (D86): two brush jobs that differ both print; a hidden or '
        'unknown answer doesn\'t', () {
      final form = reportOf(
        practices: [brush],
        entries: [
          workEntry('b1', _d(2, 3), practice: brush, amount: 5),
          workEntry('b2', _d(3, 3), practice: brush, amount: 5),
          workEntry('b3', _d(4, 3), practice: brush, amount: 5),
        ],
        details: {
          'b1': {
            'brush.method': '["dozer","laser"]',
            'brush.pattern': 'strips',
            'brush.strip_width': '100 ft',
            // Not read: Herbicide isn't chosen on this entry.
            'brush.rate': '1 pint an acre',
          },
          'b2': {
            'brush.method': '["chemical"]',
            'brush.herbicide': 'Remedy',
            'brush.color': 'green',
          },
        },
      ).filledForm;
      const item = 'habitat.brush_management';
      expect(
        {
          for (final MapEntry(:key, :value) in form.printedValues.entries)
            if (key.startsWith('pwd888.$item.'))
              key.substring('pwd888.$item.'.length): value,
        },
        {
          'checked': answerYes,
          'acres': '15',
          'mechanical': answerYes,
          'mechanical.dozer': answerYes,
          'chemical': answerYes,
          'chemical.kind': 'Remedy',
          'design': answerYes,
          'design.strips': answerYes,
          'design.strips.width': '100 ft',
          'additional':
              '3 entries, 15 acres, Feb 3 to Apr 3, 2026. '
              'See Work by activity.',
        },
      );
    });

    test('S10-3: miles by technique and mowed acres count only the entries '
        'that chose them; half-cuts add; an entry says yes over no', () {
      final fence = _practice(
        'fence_modification',
        Activity.habitatControl,
        unit: PracticeUnit.miles,
      );
      final hay = _practice(
        'hay_meadow_pasture_cover',
        Activity.supplementalShelter,
      );
      final cuts = _practice('half_cutting', Activity.supplementalShelter);
      final line = _practice(
        'fence_line_management',
        Activity.supplementalShelter,
      );
      final form = reportOf(
        practices: [fence, hay, cuts, line],
        entries: [
          workEntry('f1', _d(1, 5), practice: fence, amount: 1.5),
          workEntry('f2', _d(1, 6), practice: fence, amount: 2),
          workEntry('m1', _d(7, 1), practice: hay, amount: 10),
          workEntry('m2', _d(7, 2), practice: hay, amount: 4),
          workEntry('h1', _d(8, 1), practice: cuts, amount: 1),
          workEntry('h2', _d(8, 2), practice: cuts, amount: 1),
          workEntry('l1', _d(9, 1), practice: line),
          workEntry('l2', _d(9, 2), practice: line),
        ],
        details: {
          'f1': {'fence_mod.technique': '["replace_sections"]'},
          'f2': {'fence_mod.technique': '["fold_up_bottom"]'},
          'm1': {'hay_meadow.work': '["mowing"]'},
          'm2': {'hay_meadow.work': '["field_borders"]'},
          'h1': {'half_cutting.cuts': '12'},
          'h2': {'half_cutting.cuts': '8'},
          'l1': {'fence_line.initial': 'no'},
          'l2': {'fence_line.initial': 'yes'},
        },
      ).filledForm;
      const mod = 'habitat.fence_modification';
      expect(_v(form, '$mod.replace_sections.miles'), '1.5');
      expect(_v(form, '$mod.replace_entire.miles'), '');
      expect(_v(form, 'shelter.hay_meadow.mowing.acres'), '10');
      expect(_v(form, 'shelter.hay_meadow.acres'), '14');
      expect(_v(form, 'shelter.half_cutting.half_cuts'), '20');
      expect(_v(form, 'shelter.fence_line.initial_establishment'), 'yes');
    });

    test('S10-3: with no questions file, answers fill nothing and work '
        'prints as it did', () {
      FilledForm filled({required bool withQuestions}) => reportOf(
        practices: [brush],
        entries: [workEntry('b1', _d(2, 3), practice: brush, amount: 5)],
        details: {
          'b1': {'brush.method': '["dozer"]'},
        },
        withQuestions: withQuestions,
      ).filledForm;
      const dozer = 'habitat.brush_management.mechanical.dozer';
      expect(_v(filled(withQuestions: true), dozer), answerYes);
      final without = filled(withQuestions: false);
      expect(_v(without, dozer), '');
      expect(_v(without, 'habitat.brush_management.acres'), '5');
    });

    test('S10-3: unplanned work\'s answers fill nothing', () {
      final form = reportOf(
        practices: [brush],
        entries: [workEntry('u', _d(2, 3), activity: Activity.habitatControl)],
        details: {
          'u': {'brush.method': '["dozer"]'},
        },
      ).filledForm;
      expect(_v(form, 'habitat.brush_management.mechanical'), '');
    });
  });

  group('S10-3 (S10-10, D87): an entry\'s answer places its work', () {
    final predators = _practice(
      'predator_management',
      Activity.predatorControl,
      unit: PracticeUnit.each,
    );
    final hogs = _practice(
      'feral_hog_control',
      Activity.predatorControl,
      unit: PracticeUnit.each,
    );
    String itemFor(String item) =>
        itemForKey(pwd888, 'predator_management', item);
    final work = [
      workEntry('p1', _d(1, 9), practice: predators, amount: 2),
      workEntry('p2', _d(2, 9), practice: predators, amount: 3),
    ];

    test('S10-3: a trapping job that names two animals ticks both, with '
        'nothing to choose on the review, and its method', () {
      final form = reportOf(
        practices: [predators, hogs],
        entries: [
          work.first,
          workEntry('h1', _d(3, 1), practice: hogs, amount: 4),
        ],
        details: {
          'p1': {
            'predator.species': '["bobcat","coyotes"]',
            'predator.method': '["trapping"]',
          },
          'h1': {
            'hog.method': '["other","shooting"]',
            'hog.other_method': 'Dogs',
          },
        },
      ).filledForm;
      expect(_worked(form), [
        'predator.coyotes',
        'predator.feral_hogs',
        'predator.bobcat',
      ]);
      expect(_marked(form), isEmpty);
      expect(form.ownLines, isEmpty);
      const method = 'predator.predator_control_method';
      expect(_v(form, '$method.trapping'), answerYes);
      expect(_v(form, '$method.shooting'), answerYes);
      expect(_v(form, '$method.m44'), '');
      expect(_v(form, '$method.other.describe'), 'Dogs');
      expect(_v(form, 'part2.predator_control'), answerYes);
    });

    test('S10-3: an entry that doesn\'t say follows the practice\'s '
        'item_for answers, and the one that does stays where it says', () {
      final form = reportOf(
        practices: [predators],
        entries: work,
        details: {
          'p1': {'predator.species': '["coyotes"]'},
        },
        answers: {
          itemFor('predator.raccoon'): answerYes,
          itemFor('predator.coyotes'): answerNo,
        },
      ).filledForm;
      expect(_worked(form), ['predator.coyotes', 'predator.raccoon']);
      expect(form.ownLines, isEmpty);
      final marked = {
        for (final item in form.items)
          for (final candidate in item.candidates)
            item.item.key: candidate.placed,
      };
      expect(marked, hasLength(7));
      expect(marked['predator.raccoon'], isTrue);
      expect(marked['predator.coyotes'], isFalse);
    });

    test('S10-3: "may belong here" and the line of its own show for only the '
        'work that has neither', () {
      final form = reportOf(
        practices: [predators],
        entries: work,
        details: {
          'p1': {'predator.species': '["coyotes"]'},
          // An animal this build doesn't know says nothing it can place.
          'p2': {'predator.species': '["jaguar"]'},
        },
      ).filledForm;
      expect(_worked(form), ['predator.coyotes']);
      expect(_marked(form), hasLength(7));
      final line = form.ownLines.single;
      expect(line.reason, OwnLineReason.severalCandidates);
      expect(line.checked, isTrue);
      expect(line.amount, '3 done');
      expect(line.dates, 'Feb 9, 2026');
    });

    test('S10-3: creek and wetland: each item reads only the entries placed '
        'in it', () {
      final riparian = _practice(
        'riparian_wetland_management',
        Activity.habitatControl,
      );
      final form = reportOf(
        practices: [riparian],
        entries: [
          workEntry('r1', _d(4, 1), practice: riparian, amount: 5),
          workEntry('r2', _d(5, 1), practice: riparian, amount: 2),
        ],
        details: {
          'r1': {
            'riparian.where': '["riparian"]',
            'riparian.work': '["deferred_part","planted_trees"]',
            'riparian.season': 'Summer',
            'riparian.trees': 'Pecan',
          },
          'r2': {
            'riparian.where': '["wetland"]',
            'riparian.wetland_work': '["moist_soil"]',
          },
        },
      ).filledForm;
      const creek = 'habitat.riparian_management';
      const wetland = 'habitat.wetland_enhancement';
      expect(_v(form, '$creek.deferment'), answerYes);
      expect(_v(form, '$creek.deferment.partial'), answerYes);
      expect(_v(form, '$creek.deferment.complete'), '');
      expect(_v(form, '$creek.deferment.season'), 'Summer');
      expect(_v(form, '$creek.vegetation.trees.species'), 'Pecan');
      expect(_v(form, '$creek.fencing'), '');
      expect(
        _v(form, '$creek.additional'),
        '1 entry, 5 acres, Apr 1, 2026. See Work by activity.',
      );
      expect(_v(form, '$wetland.moist_soil'), answerYes);
      expect(
        _v(form, '$wetland.additional'),
        '1 entry, 2 acres, May 1, 2026. See Work by activity.',
      );
      expect(_item(form, creek).practices, [riparian]);
    });

    test('S10-3: a nongame survey prints its method and date in the item it '
        'is placed in; forage work in the food item it names', () {
      final nongame = _practice('nongame_species_surveys', Activity.census);
      final forage = _practice(
        'forage_grazing_burning_reseeding',
        Activity.supplementalFood,
      );
      final form = reportOf(
        practices: [nongame, forage],
        entries: [
          workEntry('n1', _d(5, 3), practice: nongame),
          workEntry('g1', _d(6, 3), practice: forage),
        ],
        details: {
          'n1': {
            'nongame.kind': '["nongame"]',
            'nongame.method': 'Point count',
          },
          'g1': {'forage.work': '["prescribed_burning"]'},
        },
      ).filledForm;
      expect(_v(form, 'census.nongame.method_dates'), 'Point count (May 3)');
      expect(_v(form, 'census.protected_species.method_dates'), '');
      expect(_worked(form), ['food.prescribed_burning', 'census.nongame']);
    });

    test('S17-4: nest box checks tick the nongame census, with no question '
        'and no place to choose', () {
      final checks = _practice(
        'nest_box_checks',
        Activity.census,
        unit: PracticeUnit.each,
      );
      final form = reportOf(
        practices: [checks],
        entries: [workEntry('c1', _d(3, 3), practice: checks)],
      ).filledForm;
      expect(_worked(form), ['census.nongame']);
      expect(_v(form, 'census.nongame.checked'), answerYes);
      expect(_marked(form), isEmpty);
      expect(form.ownLines, isEmpty);
    });

    test('S10-3: a done mark follows item_for, and asks for no place once an '
        'entry has said where the work was', () {
      final noTarget = _practice(
        'predator_management',
        Activity.predatorControl,
      );
      FilledForm filled({
        Map<String, Map<String, String>> details = const {},
        Map<String, String?> answers = const {},
        bool logged = true,
      }) => reportOf(
        practices: [noTarget],
        entries: [if (logged) workEntry('p1', _d(1, 9), practice: noTarget)],
        completions: [
          CompletionInfo(practiceKey: noTarget.practiceKey, year: 2026),
        ],
        details: details,
        answers: answers,
      ).filledForm;
      const said = {
        'p1': {'predator.species': '["coyotes"]'},
      };

      final placed = filled(details: said);
      expect(_worked(placed), ['predator.coyotes']);
      expect(placed.ownLines, isEmpty);
      expect(_marked(placed), isEmpty);

      final both = filled(
        details: said,
        answers: {itemFor('predator.skunk'): answerYes},
      );
      expect(_worked(both), ['predator.coyotes', 'predator.skunk']);
      expect(_marked(both), ['predator.skunk']);

      final markOnly = filled(logged: false);
      expect(_worked(markOnly), isEmpty);
      expect(markOnly.ownLines.single.checked, isTrue);
    });

    test('S10-3: a person\'s own answer to an item\'s box wins over where an '
        'entry places its work (D50)', () {
      final form = reportOf(
        practices: [predators],
        entries: [work.first],
        details: {
          'p1': {'predator.species': '["coyotes"]'},
        },
        answers: {'pwd888.predator.coyotes.checked': answerNo},
      ).filledForm;
      expect(form['pwd888.predator.coyotes.checked']!.isChecked, isFalse);
      expect(_v(form, 'part2.predator_control'), '');
    });
  });

  test('S10-3 (O89): two practices of one line\'s item name their amounts, '
      'never added', () {
    final north = planPractice(
      'north',
      Activity.habitatControl,
      catalogKey: 'brush_management',
    );
    final south = planPractice(
      'south',
      Activity.habitatControl,
      catalogKey: 'brush_management',
      order: 1,
    );
    final form = reportOf(
      practices: [north, south],
      entries: [
        workEntry('n', _d(2, 1), practice: north, amount: 10),
        workEntry('s', _d(3, 1), practice: south, amount: 5),
      ],
    ).filledForm;
    expect(_v(form, 'habitat.brush_management.acres'), '10 acres; 5 acres');
  });
}
