// S10-2: the bundled questions file, `assets/catalog/work_details.json`,
// against the practice catalog, TPWD's form and the design's table
// (docs/design/log-details.md 5 and 6.2).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/catalog/work_details_file.dart';

/// The catalog practices asked nothing about a job, each with why
/// (log-details.md 5).
const _askedNothing = {
  'grazing_management': 'an entry\'s acres and dates say it',
  'prescribed_burning': 'acres and the burn date come from the entry',
  'forest_management': 'the form has no item for it',
  'fire_ant_control': 'the form has only its box',
  'water_source_checks': 'a check is its date',
  'pond_tank_improvements': 'the form has no item for it',
  'feeders_and_minerals': 'filling feeders is the same every week',
  'nest_boxes': 'the boxes are the entry\'s amount',
  'spotlight_counts': 'the count\'s own form fills every line',
  'incidental_observations': 'the observation\'s form fills the item',
  'stand_counts': 'the number of stands is the year\'s',
  'harvest_records': 'the harvest record fills every line',
  'browse_surveys': 'the form has only its box',
  'camera_survey': 'the work ticks its box',
  'nest_box_checks': 'each box\'s check says what was found',
};

void main() {
  final details = parseWorkDetails(
    File('assets/catalog/work_details.json').readAsStringSync(),
  );
  final catalogKeys = {
    for (final practice in parseCatalog(
      File('assets/catalog/practices.json').readAsStringSync(),
    ).practices)
      practice.key,
  };
  final form = parseFormDefinition(
    File('assets/forms/pwd_888.json').readAsStringSync(),
  );
  final questions = [for (final set in details.sets) ...set.questions];

  // S11-4 (2026-12-23): version 2 adds help and rewords three labels; the
  // questions are version 1's.
  test('S10-2: version 2 asks 91 questions about a job, 41 of them first, '
      '17 folded and 33 with an option (O90)', () {
    expect(details.version, 2);
    expect(questions, hasLength(91));
    expect(questions.where((q) => q.isAskedFirst), hasLength(41));
    expect(
      questions.where((q) => q.showWhen == null && q.ask == DetailAsk.more),
      hasLength(17),
    );
    expect(questions.where((q) => q.showWhen != null), hasLength(33));
    expect(questions.map((q) => q.kind), isNot(contains(null)));
  });

  test('S11-4: every text and number question has help, or is named as '
      'needing none; "Method" on nongame surveys asks "How did you '
      'survey?"', () {
    /// The questions whose label says enough, each with why. None today.
    const needNone = <String, String>{};
    expect({
      for (final q in questions)
        if (q.help == null &&
            (q.kind == DetailKind.text || q.kind == DetailKind.number))
          q.detailKey,
    }, needNone.keys.toSet());
    expect(questions.where((q) => q.help != null), hasLength(73));
    final method = details.questionFor('nongame.method')!;
    expect(method.label, 'How did you survey?');
    expect(
      method.help,
      'What you did to find them, such as walking a route, listening for '
      'calls or checking nest boxes.',
    );
  });

  test("S10-2: version 1's keys, kinds and options, written out once, are "
      'all in the file, so one can only be added (D6)', () {
    final v1 = [
      for (final line in File(
        'test/support/forms/work_details_keys_v1.txt',
      ).readAsLinesSync())
        if (line.isNotEmpty && !line.startsWith('#')) line.split(' '),
    ];
    expect(v1, hasLength(91));
    for (final [key, kind, ...options] in v1) {
      final question = details.questionFor(key);
      expect(question?.kind?.name, kind, reason: key);
      if (question!.kind != DetailKind.yesNo) {
        expect(
          question.options.map((o) => o.key),
          containsAll(options),
          reason: key,
        );
      }
    }
  });

  test('S10-2: keys are well formed and unique, and every practice named is '
      'in the catalog and in one set', () {
    final detailKeys = [for (final q in questions) q.detailKey];
    expect(detailKeys.toSet(), hasLength(detailKeys.length));
    expect(detailKeys.where((key) => !isWellFormedDetailKey(key)), isEmpty);
    final named = [for (final set in details.sets) ...set.catalogKeys];
    expect(named.toSet(), hasLength(named.length));
    expect(named.toSet().difference(catalogKeys), isEmpty);
  });

  test('S10-2: each of the 52 catalog practices is asked something about a '
      'job, or is one of those asked nothing', () {
    expect(catalogKeys, hasLength(52));
    final asked = {
      for (final key in catalogKeys)
        if (details.setFor(key)?.questions.isNotEmpty ?? false) key,
    };
    expect(asked.intersection(_askedNothing.keys.toSet()), isEmpty);
    expect(asked.union(_askedNothing.keys.toSet()), catalogKeys);
  });

  test('S10-2: a set asks at most three questions first, and no two of its '
      'questions read the same', () {
    for (final set in details.sets) {
      expect(
        set.questions.where((q) => q.isAskedFirst).length,
        lessThanOrEqualTo(3),
        reason: set.key,
      );
      final labels = [for (final q in set.questions) q.label];
      expect(labels.toSet(), hasLength(labels.length), reason: set.key);
    }
  });

  test('S10-2: every showWhen names a question of its set and options it '
      'has', () {
    for (final set in details.sets) {
      for (final question in set.questions) {
        final condition = question.showWhen;
        if (condition == null) continue;
        expect(
          set.question(condition.question)?.options.map((o) => o.key),
          containsAll(condition.options),
          reason: question.detailKey,
        );
      }
    }
  });

  test('S10-2: yearFirst names the 48 lines of the form the design asks '
      "first, each in the form and in an item of the set's practices", () {
    expect(details.form, form.form);
    final all = <String>{};
    for (final set in details.sets) {
      final ofItems = {
        for (final item in form.allItems)
          if (item.catalogKeys.any(set.catalogKeys.contains))
            '${form.form}.${item.key}.',
      };
      for (final lines in set.yearFirst) {
        for (final field in lines.fields) {
          all.add(field);
          expect(form.fieldByKey(field), isNotNull, reason: field);
          expect(ofItems.any(field.startsWith), isTrue, reason: field);
        }
        // With no label of its own, the form's is used.
        if (lines.label == null) {
          expect(form.fieldByKey(lines.fields.single)!.label, isNotNull);
        }
      }
    }
    // The design's 47, and the food plots' "Size:", which has a rule.
    expect(all, hasLength(48));
    // The two sets about watering facilities ask the same lines.
    List<String> fields(String key) => [
      for (final lines in details.setFor(key)!.yearFirst) ...lines.fields,
    ];
    expect(fields('water_source_checks'), fields('troughs_and_drinkers'));
  });

  test('S10-2: the owner\'s two food plot practices are asked what was '
      'planted, and about size, fencing and irrigation once a year', () {
    final warm = details.setFor('food_plots_warm_season')!;
    expect(details.setFor('food_plots_cool_season'), same(warm));
    final crops = warm.questions.single;
    expect(crops.detailKey, 'food_plot.crops');
    expect(crops.label, 'What did you plant?');
    expect(crops.isAskedFirst, isTrue);
    expect(warm.about, 'your food plots');
    expect(warm.yearFirst.expand((lines) => lines.fields), [
      'pwd888.food.food_plots.size',
      'pwd888.food.food_plots.fenced',
      'pwd888.food.food_plots.irrigated',
    ]);
  });
}
