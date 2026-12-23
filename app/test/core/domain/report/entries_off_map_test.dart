// S13-5 (B5; D92, Q295): the year's entries that aren't tied to a place on
// the map, though the map measures their work; the review's line about them.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entries_off_map.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_advice.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';

import '../../../support/report_fixtures.dart';

final _catalog = parseCatalog(
  File('assets/catalog/practices.json').readAsStringSync(),
);

PlannedPracticeInfo _practice(
  String key, {
  String? catalogKey,
  Activity activity = Activity.supplementalFood,
  PracticeUnit unit = PracticeUnit.acres,
}) => planPractice(
  key,
  activity,
  catalogKey: catalogKey,
  unit: unit,
  description: key,
);

final _plots = _practice('Plots', catalogKey: 'food_plots_warm_season');
final _boxes = _practice(
  'Nest boxes',
  catalogKey: 'nest_boxes',
  activity: Activity.supplementalShelter,
  unit: PracticeUnit.each,
);

List<EntryOffMap> _offMap(List<ReportEntry> entries, {int year = 2026}) =>
    entriesOffMap(
      reportOf(
        practices: {
          for (final entry in entries) ?_byKey[entry.info.practiceKey],
        }.toList(),
        entries: entries,
        year: year,
      ),
      (practice) => placesFor(switch (practice.catalogKey) {
        final key? => _catalog.byKey(key),
        null => null,
      }, practice.unit),
    );

/// The practices of the entries under test, by key.
final _byKey = <String?, PlannedPracticeInfo>{};

ReportEntry _entry(
  String id,
  PlannedPracticeInfo practice, {
  int month = 3,
  int year = 2026,
  Iterable<String> places = const [],
}) {
  _byKey[practice.practiceKey] = practice;
  return workEntry(
    id,
    DateTime.utc(year, month, 5),
    practice: practice,
    amount: 2,
    featureIds: places,
  );
}

List<String> _ids(List<EntryOffMap> entries) => [
  for (final item in entries) item.entry.id,
];

void main() {
  test('S13-5: entries of the year with no place count, by date; one with '
      'any place linked does not', () {
    final found = _offMap([
      _entry('late', _plots, month: 10),
      _entry('early', _boxes),
      _entry('tied', _plots, places: ['f1']),
      _entry('last year', _plots, year: 2025),
    ]);
    expect(_ids(found), ['early', 'late']);
    expect(found.first.text, startsWith('Mar 5 · Nest boxes · 2 '));
    expect(found.first.toChoose, startsWith('Choose '));
    expect(found.last.toChoose, 'Choose food plots');
  });

  test("S13-5: work the map doesn't measure does not count: visits and "
      'animals, another unit than the map gives, census work, work outside '
      'the plan', () {
    expect(
      _offMap([
        _entry(
          'trapping',
          _practice(
            'Hogs',
            catalogKey: 'feral_hog_control',
            activity: Activity.predatorControl,
            unit: PracticeUnit.head,
          ),
        ),
        _entry(
          'plots counted',
          _practice(
            'Counted plots',
            catalogKey: 'food_plots_cool_season',
            unit: PracticeUnit.each,
          ),
        ),
        _entry(
          'spotlight',
          _practice(
            'Spotlight',
            catalogKey: 'spotlight_counts',
            activity: Activity.census,
            unit: PracticeUnit.miles,
          ),
        ),
        workEntry(
          'unplanned',
          DateTime.utc(2026, 3, 1),
          activity: Activity.supplementalFood,
        ),
      ]),
      isEmpty,
    );
  });

  test("S13-5: a practice in the plan's own words counts when it is in "
      'acres or miles', () {
    expect(
      _ids(
        _offMap([
          _entry('acres', _practice('Mowing')),
          _entry('each', _practice('Rock piles', unit: PracticeUnit.each)),
        ]),
      ),
      ['acres'],
    );
  });

  test('S13-5: of the practices the map measures, only those counted with '
      'no map type of their own are left out: brush piles and snags today', () {
    expect(
      {
        for (final practice in _catalog.practices)
          if (practice.places case final places?
              when places.measure != null && !places.isWorthAsking)
            practice.key,
      },
      {'brush_piles_slash', 'snags'},
    );
    expect(
      _offMap([
        _entry(
          'piles',
          _practice(
            'Brush piles',
            catalogKey: 'brush_piles_slash',
            activity: Activity.supplementalShelter,
            unit: PracticeUnit.each,
          ),
        ),
      ]),
      isEmpty,
    );
  });

  test('S13-5: the line says how many, once, as a note that asks for '
      'nothing; there is none with no such entry', () {
    expect(entriesOffMapAdvice(0), isNull);
    expect(
      entriesOffMapAdvice(1),
      const Advice.note("1 entry isn't tied to a place on the map."),
    );
    final four = entriesOffMapAdvice(4);
    expect(
      four,
      const Advice.note("4 entries aren't tied to places on the map."),
    );
    final report = reportOf();
    expect(
      reportAdvice(report, today: reportToday, entriesOffMap: 4),
      contains(four),
    );
    expect([
      for (final a in reportAdvice(report, today: reportToday)) a.text,
    ], isNot(contains(contains('tied to'))));
  });
}
