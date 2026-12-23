// S11-1: an item's lines about the year's standing setup, and the row's
// words (core/domain/report/setup_lines.dart; docs/design/log-details.md
// 6.7), as the bundled form and questions give them.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/details/work_details.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/domain/report/setup_lines.dart';

import '../../../support/forms/form_fonts.dart' show bundledForm;
import '../../../support/test_app.dart' show diskWorkDetails;

void main() {
  final form = bundledForm();
  final details = diskWorkDetails();
  FormItem item(String key) =>
      form.allItems.singleWhere((item) => item.key == key);

  test('S11-1: the lines are in the questions file\'s order and words, and '
      'two sets that ask the same lines give them once', () {
    final plots = setupLinesOf(item('food.food_plots'), details.sets);
    expect(plots.map((line) => line.words), [
      'Total acres in food plots',
      null,
      null,
    ]);
    expect(plots.map((line) => line.fields.single.fullKey), [
      'pwd888.food.food_plots.size',
      'pwd888.food.food_plots.fenced',
      'pwd888.food.food_plots.irrigated',
    ]);
    final water = setupLinesOf(item('water.watering_facilities'), details.sets);
    expect(water, hasLength(1));
    expect(water.single.fields, hasLength(22));
  });

  test('S11-1: every set with setup lines finds its item, and one without '
      'finds none', () {
    final found = {
      for (final set in details.sets) set.key: setupItemOf(form, set)?.key,
    }..removeWhere((_, key) => key == null);
    expect(found, {
      'grazing': 'habitat.grazing_management',
      'gully': 'erosion.gully_shaping',
      'water_work': 'water.watering_facilities',
      'water_checks': 'water.watering_facilities',
      'food_plot': 'food.food_plots',
      'feeders': 'food.feeders_minerals',
      'nest_boxes': 'shelter.nest_boxes',
      'stand_counts': 'census.stand_counts',
    });
  });

  test('S11-1: a field the form lacks is skipped, and a line with none left '
      'is no line', () {
    final set = DetailSet(
      key: 'test',
      catalogKeys: const ['food_plots_warm_season'],
      about: 'your plots',
      questions: const [],
      yearFirst: [
        YearLines(
          label: 'Both',
          fields: const [
            'pwd888.food.food_plots.gone',
            'pwd888.food.food_plots.size',
          ],
        ),
        YearLines(label: 'Gone', fields: const ['pwd888.food.food_plots.gone']),
      ],
    );
    final lines = setupLinesOf(item('food.food_plots'), [set]);
    expect(lines.single.words, 'Both');
    expect(lines.single.fields.single.fullKey, 'pwd888.food.food_plots.size');
  });

  test('S11-1: the row says the year and the count, and no count while it '
      "isn't known", () {
    expect(
      setupRowText('your food plots', 2026, (answered: 1, total: 3)),
      'About your food plots in 2026 · 1 of 3 answered',
    );
    expect(
      setupRowText('your food plots', 2026, null),
      'About your food plots in 2026',
    );
  });
}
