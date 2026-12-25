// S13-4 (B4): the words of the report map's key: a place's size and its
// work in the year.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/map_key.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/report_fixtures.dart';
import '../../../support/report_map_fixtures.dart';

void main() {
  final plots = planPractice(
    'plots',
    Activity.supplementalFood,
    catalogKey: 'food_plots_warm_season',
    description: 'Warm season food plots',
  );
  final boxes = planPractice(
    'boxes',
    Activity.supplementalShelter,
    description: 'Nest boxes',
  );

  KeyWork? workOf(
    List<ReportEntry> entries, {
    Map<String, Map<String, String>> details = const {},
  }) {
    final report = reportOf(
      practices: [plots, boxes],
      entries: entries,
      details: details,
    );
    return keyWork(
      report.workEntries,
      details: report.workDetails,
      answers: report.entryDetails,
    );
  }

  ReportEntry on(
    String id,
    int month,
    int day, [
    PlannedPracticeInfo? practice,
  ]) => workEntry(
    id,
    DateTime.utc(2026, month, day),
    practice: practice ?? boxes,
  );

  test('S13-4: the practice and its dates, in order; the words come from the '
      'plan or the entry, with no verb of our own', () {
    expect(workOf([on('b', 8, 9), on('a', 1, 14)]), (
      text: 'Nest boxes: Jan 14, Aug 9',
      isCut: false,
    ));
    expect(
      workOf([
        workEntry('x', DateTime.utc(2026, 3, 1), activity: Activity.census),
      ])!.text,
      'Work x: Mar 1',
    );
    expect(workOf([]), isNull);
  });

  test('S13-4: work over several days has both dates; a day is said once', () {
    expect(
      workOf([
        workEntry(
          'a',
          DateTime.utc(2026, 2, 3),
          end: DateTime.utc(2026, 2, 6),
          practice: boxes,
        ),
        on('b', 5, 1),
        on('c', 5, 1),
      ]),
      (text: 'Nest boxes: Feb 3 – Feb 6, May 1', isCut: false),
    );
  });

  test("S13-4: Log work's first answer in words follows the practice; work "
      'with another answer is said apart; a long one is left out', () {
    expect(
      workOf(
        [on('a', 4, 12, plots), on('b', 10, 3, plots), on('c', 11, 5, plots)],
        details: {
          'a': {'food_plot.crops': 'Milo, cowpeas'},
          'b': {'food_plot.crops': 'Milo, cowpeas'},
          'c': {'food_plot.crops': 'Oats'},
        },
      )!.text,
      'Warm season food plots (Milo, cowpeas): Apr 12, Oct 3; '
      'Warm season food plots (Oats): Nov 5',
    );
    expect(
      workOf(
        [on('a', 4, 12, plots)],
        details: {
          'a': {'food_plot.crops': 'Milo and ' * 7},
        },
      )!.text,
      'Warm season food plots: Apr 12',
    );
  });

  test('S13-4: a place worked many times says four dates and how many more; '
      'past three kinds of work, how many more entries', () {
    final weekly = [
      for (var i = 0; i < 52; i++)
        workEntry(
          'w${'$i'.padLeft(2, '0')}',
          DateTime.utc(2026, 1, 3 + 7 * i),
          practice: boxes,
        ),
    ];
    expect(workOf(weekly), (
      text: 'Nest boxes: Jan 3, Jan 10, Jan 17, Jan 24 and 48 more',
      isCut: true,
    ));
    ReportEntry other(String id, int day) =>
        workEntry(id, DateTime.utc(2026, 1, day), activity: Activity.census);
    expect(
      workOf([for (var i = 1; i <= 4; i++) other('$i', i)])!.text,
      'Work 1: Jan 1; Work 2: Jan 2; Work 3: Jan 3; 1 more entry',
    );
    expect(workOf([for (var i = 1; i <= 9; i++) other('$i', i)]), (
      text: 'Work 1: Jan 1; Work 2: Jan 2; Work 3: Jan 3; 6 more entries',
      isCut: true,
    ));
  });

  test('S13-4: a size for an area and a line; none for a point, or a shape '
      "that can't be read", () {
    String? sizeOf(String id) => keySizeText(
      ranchPlaces.singleWhere((place) => place.info.id == id).info,
    );
    expect(sizeOf('plot'), matches(RegExp(r'^\d+\.\d acres$')));
    expect(sizeOf('route'), matches(RegExp(r'^\d\.\d+ miles$')));
    expect(sizeOf('box'), isNull);
    expect(
      keySizeText(
        const MapFeatureInfo(
          id: 'u',
          type: MapFeatureType.foodPlot,
          name: 'Old plot',
          geometry: null,
          unreadableReason: 'Circle',
        ),
      ),
      isNull,
    );
  });

  group('S15-11: what a place is used for', () {
    ReportPlaceUse use(String name) => (practiceKey: name, name: name);

    test('S15-11: every practice by name, unless all of them have dated work '
        'in the row', () {
      final uses = [use('warm-season food plots'), use('cool-season plots')];
      expect(keyUsesText(const []), isNull);
      expect(
        keyUsesText(uses),
        'For warm-season food plots and cool-season plots',
      );
      expect(
        keyUsesText(uses, worked: {uses.first.practiceKey}),
        'For warm-season food plots and cool-season plots',
      );
      expect(
        keyUsesText(uses, worked: {for (final use in uses) use.practiceKey}),
        isNull,
      );
    });

    test('S15-11: a long list says how many more, so with "no work logged" '
        'it fits its cell', () {
      final many = keyUsesText([
        for (var i = 1; i <= 9; i++) use('managing tame pasture $i'),
      ])!;
      expect(
        many,
        'For managing tame pasture 1, managing tame pasture 2 and 7 more',
      );
      expect(
        '15.9 acres · $many · no work logged in 2026'.length,
        lessThanOrEqualTo(keyCellMaxLength),
      );
      expect(
        keyUsesText([use('a'), use('b'), use('c'), use('d')]),
        'For a, b, c and 1 more',
      );
    });
  });
}
