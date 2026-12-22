// S10-6: what the year's logged work leaves blank on the form
// (core/domain/report/missing_details.dart; docs/design/log-details.md F4,
// 6.8; D88), as the bundled form and questions give it.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_advice.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_review.dart';

import '../../../support/report_fixtures.dart';

DateTime _d(int month, int day) => DateTime.utc(2026, month, day);

PlannedPracticeInfo _practice(
  String catalogKey,
  Activity activity, {
  String? description,
  int order = 0,
}) => planPractice(
  catalogKey,
  activity,
  catalogKey: catalogKey,
  description: description ?? catalogKey,
  order: order,
);

final _warm = _practice(
  'food_plots_warm_season',
  Activity.supplementalFood,
  description: 'Warm-season food plots',
);
final _cool = _practice(
  'food_plots_cool_season',
  Activity.supplementalFood,
  description: 'Cool-season food plots',
  order: 1,
);
final _brush = _practice('brush_management', Activity.habitatControl);
final _predators = _practice('predator_management', Activity.predatorControl);
final _hogs = _practice('feral_hog_control', Activity.predatorControl);

FilledForm _form(
  List<PlannedPracticeInfo> practices,
  List<ReportEntry> entries, {
  Map<String, Map<String, String>> details = const {},
  Map<String, String?> answers = const {},
  List<CompletionInfo> completions = const [],
  bool withQuestions = true,
}) => reportOf(
  practices: practices,
  entries: entries,
  details: details,
  answers: answers,
  completions: completions,
  withQuestions: withQuestions,
  today: _d(12, 22),
).filledForm;

/// The owner's 2026: 2 acres in each season.
FilledForm _foodPlots({
  Map<String, Map<String, String>> details = const {},
  Map<String, String?> answers = const {},
  bool withQuestions = true,
}) => _form(
  [_warm, _cool],
  [
    workEntry('w', _d(4, 12), practice: _warm, amount: 2),
    workEntry('c', _d(10, 3), practice: _cool, amount: 2),
  ],
  details: details,
  answers: answers,
  withQuestions: withQuestions,
);

/// The missing lines as (item, first field, words the review shows).
List<(String, String, String)> _missing(FilledForm form) => [
  for (final item in form.items)
    for (final line in item.missing)
      (
        item.item.key,
        line.first.fullKey.substring('pwd888.${item.item.key}.'.length),
        missingLineLabel(line, item.item),
      ),
];

/// The entries to finish as (entry, what is asked).
List<(String, String)> _toFinish(FilledForm form) => [
  for (final item in form.entriesToFinish)
    (item.entry.id, questionsToAnswerText(item)),
];

const _food = 'food.food_plots';
const _warmLine = (_food, 'warm_season.crops', 'Warm season annual crops:');
const _coolLine = (_food, 'cool_season.crops', 'Cool season annual crops:');
const _fenced = (_food, 'fenced', 'Fenced:');
const _irrigated = (_food, 'irrigated', 'Irrigated:');

void main() {
  group('S10-6: the food plots', () {
    test('S10-6: logged without details, both crop lines, "Fenced" and '
        '"Irrigated" are missing, in the form\'s order; "Size" is not; both '
        'entries are to finish', () {
      final form = _foodPlots();
      expect(_missing(form), [_fenced, _irrigated, _coolLine, _warmLine]);
      expect(missingLineCount(form), 4);
      expect(_toFinish(form), [
        ('w', 'What did you plant?'),
        ('c', 'What did you plant?'),
      ]);
      expect(
        [for (final item in form.entriesToFinish) entryToFinishText(item)],
        [
          'Apr 12 · Warm-season food plots · 2 acres',
          'Oct 3 · Cool-season food plots · 2 acres',
        ],
      );
    });

    test('S10-6: each answer takes its line and its entry away', () {
      final one = _foodPlots(
        details: {
          'w': {'food_plot.crops': 'Milo, cowpeas'},
        },
        answers: {foodKey('fenced'): 'no'},
      );
      expect(_missing(one), [_irrigated, _coolLine]);
      expect(_toFinish(one), [('c', 'What did you plant?')]);
      final all = _foodPlots(
        details: {
          'w': {'food_plot.crops': 'Milo, cowpeas'},
          'c': {'food_plot.crops': 'Wheat, oats, clover'},
        },
        answers: {foodKey('fenced'): 'no', foodKey('irrigated'): 'yes'},
      );
      expect(_missing(all), isEmpty);
      expect(all.entriesToFinish, isEmpty);
    });

    test('S10-6: a line typed on the review, or left blank on purpose, is '
        'not missing, and its entry is not asked for again', () {
      for (final typed in ['Milo', '']) {
        final form = _foodPlots(answers: {foodKey('warm_season.crops'): typed});
        expect(_missing(form), [_fenced, _irrigated, _coolLine]);
        expect(_toFinish(form), [('c', 'What did you plant?')]);
      }
      // "Use the app's value" is no answer.
      expect(
        _missing(_foodPlots(answers: {foodKey('warm_season.crops'): null})),
        contains(_warmLine),
      );
    });

    test('S10-6: of two plantings in one season, the line is filled by one, '
        'and the other is still listed', () {
      final form = _form(
        [_warm],
        [
          workEntry('late', _d(5, 20), practice: _warm, amount: 3),
          workEntry('early', _d(4, 12), practice: _warm, amount: 2),
          workEntry('first', _d(3, 1), practice: _warm),
        ],
        details: {
          'early': {'food_plot.crops': 'Milo'},
        },
      );
      expect(_missing(form), [_fenced, _irrigated]);
      expect(
        [for (final e in form.entriesToFinish) entryToFinishText(e)],
        [
          'Mar 1 · Warm-season food plots',
          'May 20 · Warm-season food plots · 3 acres',
        ],
      );
    });

    test('S10-6: with no questions file, or no work, nothing is missing', () {
      expect(_missing(_foodPlots(withQuestions: false)), isEmpty);
      expect(_foodPlots(withQuestions: false).entriesToFinish, isEmpty);
      final planned = _form([_warm, _cool], const []);
      expect(_missing(planned), isEmpty);
      expect(planned.entriesToFinish, isEmpty);
      // A done mark ticks the item, but no work was logged.
      final done = _form(
        [_warm],
        const [],
        completions: const [
          CompletionInfo(practiceKey: 'food_plots_warm_season', year: 2026),
        ],
      );
      expect(done['pwd888.$_food.checked']!.isChecked, isTrue);
      expect(_missing(done), isEmpty);
    });
  });

  group('S10-6: several boxes', () {
    test('S10-6: a question\'s boxes, and the boxes under them, are one line '
        'with the form\'s heading; one ticked, none is missing', () {
      List<(String, String, String)> missing([String? method]) => _missing(
        _form(
          [_brush],
          [workEntry('b', _d(3, 1), practice: _brush)],
          details: {
            if (method != null) 'b': {'brush.method': method},
          },
        ),
      );
      expect(missing(), [
        (
          'habitat.brush_management',
          'mechanical',
          'Check method of brush management:',
        ),
      ]);
      expect(missing('["chemical"]'), isEmpty);
      expect(missing('["dozer"]'), isEmpty);
    });

    test('S10-6: boxes with no heading go by what is asked; a box with its '
        'blank goes by its own label', () {
      final control = _practice(
        'exotic_invasive_control',
        Activity.habitatControl,
      );
      final form = _form(
        [control],
        [workEntry('x', _d(3, 1), practice: control)],
      );
      const item = 'habitat.prescribed_control';
      expect(_missing(form), [
        (item, 'vegetation', 'What did you control?'),
        (item, 'species_controlled', 'Species being controlled:'),
        (item, 'method', 'Method of control:'),
      ]);
      expect(_toFinish(form), [
        ('x', 'What did you control? · Which species? · How?'),
      ]);
    });

    test('S10-6: "Method of control:" is missing for trapping and hog work '
        'placed in other items, once, and shows with the year\'s work', () {
      final form = _form(
        [_predators, _hogs],
        [
          workEntry('p', _d(2, 1), practice: _predators),
          workEntry('h', _d(2, 3), practice: _hogs),
        ],
        details: {
          'p': {'predator.species': '["coyotes"]'},
        },
      );
      const item = 'predator.predator_control_method';
      expect(_missing(form), [(item, 'trapping', 'How?')]);
      expect(
        showsOpen(form.items.singleWhere((i) => i.item.key == item)),
        isTrue,
      );
      expect(_toFinish(form), [('p', 'How?'), ('h', 'How?')]);
    });

    test('S10-6: the kinds of waterers are asked for once, whichever of the '
        'two water practices were logged', () {
      final troughs = _practice(
        'troughs_and_drinkers',
        Activity.supplementalWater,
      );
      final checks = _practice(
        'water_source_checks',
        Activity.supplementalWater,
      );
      final form = _form(
        [troughs, checks],
        [
          workEntry('t', _d(2, 1), practice: troughs),
          workEntry('s', _d(2, 2), practice: checks),
        ],
        details: {
          't': {'water_work.work': '["pump"]'},
        },
      );
      expect(_missing(form), [
        (
          'water.watering_facilities',
          'pvc_pipe',
          'Type of wildlife watering facility:',
        ),
      ]);
    });

    test('S10-6 (QA round 1, observation 1): putting in or fixing a trough is '
        'an answer, though the form has no box for it', () {
      final troughs = _practice(
        'troughs_and_drinkers',
        Activity.supplementalWater,
      );
      FilledForm form([String? work]) => _form(
        [troughs],
        [workEntry('t', _d(2, 1), practice: troughs)],
        details: {
          if (work != null) 't': {'water_work.work': work},
        },
      );
      expect(_toFinish(form()), [('t', 'What did you do?')]);
      expect(_missing(form()), hasLength(2));
      expect(_toFinish(form('["waterer"]')), isEmpty);
      expect(_missing(form('["waterer"]')), [
        (
          'water.watering_facilities',
          'pvc_pipe',
          'Type of wildlife watering facility:',
        ),
      ]);
    });
  });

  group('S10-6: what counts as an answer', () {
    test('S10-6: an answer only a newer version can read is not asked for '
        'again; an empty list is no answer', () {
      FilledForm form(String method) => _form(
        [_brush],
        [workEntry('b', _d(3, 1), practice: _brush)],
        details: {
          'b': {'brush.method': method},
        },
      );
      expect(_missing(form('["goats"]')), isEmpty);
      expect(form('["goats"]').entriesToFinish, isEmpty);
      expect(_toFinish(form('["dozer"]')), isEmpty);
    });

    test('S10-6: work no answer has placed yet is listed by the question '
        'that places it, with no line missing', () {
      final form = _form(
        [_predators],
        [workEntry('p', _d(2, 1), practice: _predators)],
        details: {
          'p': {'predator.method': '["trapping"]'},
        },
      );
      expect(_missing(form), isEmpty);
      expect(_toFinish(form), [('p', 'Which animals?')]);
    });

    test('S10-6: work outside the plan is not listed: it fills no line', () {
      final form = _form(
        [_warm],
        [workEntry('u', _d(3, 1), activity: Activity.supplementalFood)],
      );
      expect(_missing(form), isEmpty);
      expect(form.entriesToFinish, isEmpty);
    });
  });

  group('S10-6: the words', () {
    test('S10-6: a job of several days, and one counted in the practice\'s '
        'word', () {
      final boxes = planPractice(
        'boxes',
        Activity.supplementalShelter,
        catalogKey: 'snags',
        description: 'Snags',
        unit: PracticeUnit.acres,
      );
      final form = _form(
        [boxes],
        [workEntry('b', _d(3, 1), end: _d(3, 4), practice: boxes, amount: 3)],
      );
      expect(
        entryToFinishText(form.entriesToFinish.single),
        'Mar 1 to Mar 4 · Snags · 3 acres',
      );
    });

    test('S10-6: the setup lines of an item, without their colons', () {
      final item = _foodPlots().items.singleWhere((i) => i.item.key == _food);
      expect(setupLinesText(item), 'Fenced · Irrigated');
    });

    test('S10-6: with no line missing, the note counts the entries that '
        'could say more, "1 entry" and "3 entries"; none once every entry '
        'has, or a person typed the line', () {
      String? note({required List<String> answered, String? typed}) {
        final form = _form(
          [_warm],
          [
            for (final (i, id) in ['a', 'b', 'c', 'd'].indexed)
              workEntry(id, _d(4, 12 + i), practice: _warm, amount: 2),
          ],
          details: {
            for (final id in answered) id: {'food_plot.crops': 'Milo'},
          },
          answers: {
            foodKey('fenced'): 'no',
            foodKey('irrigated'): 'no',
            foodKey('warm_season.crops'): ?typed,
          },
        );
        expect(_missing(form), isEmpty);
        final advice = missingDetailsAdvice(form);
        if (advice != null) {
          // Never the advice amber: some work has no answer to give.
          expect(advice, Advice.note(advice.text));
          expect(advice.level, AdviceLevel.info);
        }
        return advice?.text;
      }

      expect(note(answered: ['a']), '3 entries could say more about the work.');
      expect(
        note(answered: ['a', 'b', 'd']),
        '1 entry could say more about the work.',
      );
      expect(note(answered: ['a', 'b', 'c', 'd']), isNull);
      for (final typed in ['Milo, all season', '']) {
        expect(note(answered: const [], typed: typed), isNull);
      }
    });

    test('S10-6: one note under Part I\'s, with how many lines; none when '
        'nothing is missing', () {
      expect(
        missingDetailsAdvice(_foodPlots()),
        const Advice.note(
          'Work you logged is missing details on 4 lines of the form.',
        ),
      );
      final one = _form([_brush], [workEntry('b', _d(3, 1), practice: _brush)]);
      expect(
        missingDetailsAdvice(one)!.text,
        'Work you logged is missing details on 1 line of the form.',
      );
      expect(missingDetailsAdvice(_foodPlots(withQuestions: false)), isNull);
      final report = reportOf(
        practices: [_warm],
        entries: [workEntry('w', _d(4, 12), practice: _warm)],
        county: null,
        today: _d(12, 22),
      );
      final texts = [
        for (final advice in reportAdvice(report, today: _d(12, 22)))
          advice.text,
      ];
      expect(
        texts.indexOf(
          // "Size:" too, with no amount logged.
          'Work you logged is missing details on 4 lines of the form.',
        ),
        texts.indexWhere((text) => text.startsWith('Part I has no county')) + 1,
      );
    });
  });
}

String foodKey(String field) => 'pwd888.$_food.$field';
