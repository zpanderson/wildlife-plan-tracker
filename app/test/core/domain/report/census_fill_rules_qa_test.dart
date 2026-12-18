// QA for the form's census items (core/domain/report/census_fill_rules.dart,
// through form_values.dart's rules and report_advice.dart's note), filed by
// unit (T1); helpers only from test/support/ (T2).
//
// QA Sprint 7 round 8 (2026-12-17), S07-14: "the item's records" at the
// year's edges and O64's (a count on Dec 31 that crossed midnight, a deleted
// survey under the practice, unplanned work beside planned plain entries, no
// plan); the routes' rules at their edges (a route measured again with other
// miles, a deleted route, a count with several routes or none); species this
// build doesn't know; and AC5's note for each census blank, `censusSummary`'s
// `workSummary` fallback included.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_advice.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/census_report_fixtures.dart';
import '../../../support/report_fixtures.dart';

DateTime _d(int year, int month, int day) => DateTime.utc(year, month, day);

final _spotlight = planPractice(
  'spot',
  Activity.census,
  catalogKey: 'spotlight_counts',
  description: 'Spotlight counts',
);
final _incidental = planPractice(
  'inc',
  Activity.census,
  catalogKey: 'incidental_observations',
  description: 'Incidental observations',
);
final _harvest = planPractice(
  'harv',
  Activity.census,
  catalogKey: 'harvest_records',
  description: 'Harvest records',
);
final _aerial = planPractice(
  'air',
  Activity.census,
  catalogKey: 'aerial_counts',
  description: 'Aerial counts',
);
final _practices = [_spotlight, _incidental, _harvest, _aerial];

/// Field [key] (without `pwd888.`) of [report]'s form, as it prints.
String _value(YearReport report, String key) =>
    report.filledForm['pwd888.$key']!.value;

/// A count [id] on [date] under [practice] (null: unplanned) on
/// [featureIds], with [counts], from [startMinute] to [endMinute].
(ReportEntry, ReportSurvey) _count(
  String id,
  DateTime date,
  Map<(String, String), int> counts, {
  PlannedPracticeInfo? practice,
  List<String> featureIds = const [],
  int? startMinute,
  int? endMinute,
}) => (
  censusEntry(id, date, practice: practice, featureIds: featureIds),
  surveyOf(
    id,
    date,
    counts: counts,
    featureIds: featureIds,
    startMinute: startMinute,
    endMinute: endMinute,
  ),
);

YearReport _report(
  List<(ReportEntry, ReportSurvey)> records, {
  List<ReportEntry> entries = const [],
  List<ReportFeature>? features,
  Map<String, List<VisibilityMeasurement>>? measurements,
  List<PlannedPracticeInfo>? practices,
  Map<String, String?> answers = const {},
  Map<String, int> copiedFrom = const {},
  int year = 2026,
}) => censusReportOf(
  practices: practices ?? _practices,
  entries: [for (final (e, _) in records) e, ...entries],
  surveys: [for (final (_, s) in records) s],
  features:
      features ??
      [
        routeFeature('nl'),
        routeFeature('cr', name: 'Creek Road', first: lineOf(5)),
      ],
  measurements:
      measurements ??
      {
        'nl': [measurementOf('m1', acres: 420, miles: 7.7)],
        'cr': [measurementOf('m2', acres: 180, miles: 4.1)],
      },
  answers: answers,
  copiedFrom: copiedFrom,
  year: year,
  today: _d(year, 12, 31),
);

void main() {
  group("QA S07-14 AC1 (round 8): the item's records at the year's edges "
      '(O64)', () {
    test('QA S07-14 AC1 (round 8): a count on Dec 31, 2026 from 11:40 PM to '
        "12:50 AM fills 2026's form and not 2027's; one on Jan 1, 2027 fills "
        "2027's only", () {
      final records = [
        _count(
          'dec31',
          _d(2026, 12, 31),
          deer(1, 2, 1),
          practice: _spotlight,
          featureIds: ['nl'],
          startMinute: 23 * 60 + 40,
          endMinute: 50,
        ),
        _count(
          'jan1',
          _d(2027, 1, 1),
          {(coyote, CensusClassKeys.unidentified): 2},
          practice: _spotlight,
          featureIds: ['cr'],
        ),
      ];
      final y2026 = _report(records);
      expect(_value(y2026, 'census.spotlight.species'), 'White-tailed deer');
      expect(_value(y2026, 'census.spotlight.route_length'), '7.70 miles');
      expect(
        _value(y2026, 'census.spotlight.additional'),
        '1 count, 7.70 miles, 420.00 visible acres, 4 white-tailed deer: '
        '105.00 acres per deer; bucks to does 1 : 2.00; 0.50 fawns per doe. '
        'See Census.',
      );
      final y2027 = _report(records, year: 2027);
      expect(_value(y2027, 'census.spotlight.species'), 'Coyote');
      expect(_value(y2027, 'census.spotlight.route_length'), '4.10 miles');
      expect(
        _value(y2027, 'census.spotlight.visibility'),
        '180.00 visible acres',
      );
      expect(
        _value(y2027, 'census.spotlight.additional'),
        '1 count, 4.10 miles, 180.00 visible acres. See Census.',
      );
    });

    test('QA S07-14 AC1, AC4 (round 8): a planned entry whose survey was '
        'deleted is a plain entry (`workSummary`); unplanned counts beside it '
        'add nothing; with no plan, no census field fills', () {
      final planned = censusEntry('p1', _d(2026, 8, 12), practice: _spotlight);
      // Its survey is deleted: the section doesn't hold it.
      final unplanned = _count(
        'u1',
        _d(2026, 8, 13),
        deer(5, 5, 5),
        featureIds: ['nl'],
      );
      final report = _report([unplanned], entries: [planned]);
      expect(report.census, isNotNull);
      expect(
        _value(report, 'census.spotlight.additional'),
        '1 entry, Aug 12, 2026. See Work by activity.',
      );
      expect(_value(report, 'census.spotlight.species'), '');
      expect(_value(report, 'census.spotlight.route_length'), '');
      expect(_value(report, 'census.spotlight.visibility'), '');

      final noPlan = _report([
        _count(
          'c1',
          _d(2026, 8, 12),
          deer(4, 10, 6),
          practice: _spotlight,
          featureIds: ['nl'],
        ),
      ], practices: const []);
      for (final key in [
        'census.spotlight.checked',
        'census.spotlight.species',
        'census.spotlight.route_length',
        'census.spotlight.visibility',
        'census.spotlight.additional',
        'census.incidental.species',
        'census.harvest_data.deer',
      ]) {
        expect(_value(noPlan, key), '', reason: key);
      }
    });
  });

  group("QA S07-14 AC1 (round 8): the routes' rules at their edges", () {
    test(
      'QA S07-14 AC1 (round 8, reading 3): a route measured again with '
      'other miles and acres names each value; a count with two routes or '
      "none adds nothing to the routes' blanks but counts in the summary",
      () {
        final report = _report(
          [
            _count(
              'c1',
              _d(2026, 8, 12),
              deer(1, 2, 1),
              practice: _spotlight,
              featureIds: ['nl'],
            ),
            _count(
              'c2',
              _d(2026, 9, 12),
              deer(1, 2, 1),
              practice: _spotlight,
              featureIds: ['nl'],
            ),
            _count(
              'c3',
              _d(2026, 9, 13),
              deer(1, 1, 0),
              practice: _spotlight,
              featureIds: ['nl', 'cr'],
            ),
            _count('c4', _d(2026, 9, 14), deer(0, 1, 0), practice: _spotlight),
          ],
          measurements: {
            'nl': [
              measurementOf('m1', acres: 420, miles: 7.7),
              measurementOf(
                'm2',
                from: '2026-09-01',
                acres: 380,
                miles: 8.1,
                order: 1,
              ),
            ],
            'cr': [measurementOf('m3', acres: 180, miles: 4.1)],
          },
        );
        expect(
          _value(report, 'census.spotlight.route_length'),
          'North Loop 7.70 miles; North Loop 8.10 miles',
        );
        expect(
          _value(report, 'census.spotlight.visibility'),
          'North Loop 420.00 visible acres; North Loop 380.00 visible acres',
        );
        expect(
          _value(report, 'census.spotlight.additional'),
          startsWith('4 counts, '),
        );
      },
    );

    test('QA S07-14 AC1 (round 8): a deleted route keeps its miles, named '
        '"(deleted)" beside another route, as the report names it', () {
      final report = _report(
        [
          _count(
            'c1',
            _d(2026, 8, 12),
            deer(1, 2, 1),
            practice: _spotlight,
            featureIds: ['nl'],
          ),
          _count(
            'c2',
            _d(2026, 8, 13),
            deer(1, 2, 1),
            practice: _spotlight,
            featureIds: ['cr'],
          ),
        ],
        features: [
          routeFeature('nl', deleted: true),
          routeFeature('cr', name: 'Creek Road', first: lineOf(5)),
        ],
        measurements: {
          'cr': [measurementOf('m3', acres: 180, miles: 4.1)],
        },
      );
      expect(
        _value(report, 'census.spotlight.route_length'),
        matches(
          RegExp(
            r'^North Loop \(deleted\) [0-9.]+ miles; Creek Road '
            r'4\.10 miles$',
          ),
        ),
      );
      expect(
        _value(report, 'census.spotlight.visibility'),
        '180.00 visible acres',
      );
    });
  });

  group('QA S07-14 AC1 (round 8, reading 2): species this build does not '
      'know', () {
    test("QA S07-14 AC1 (round 8, reading 2): two species this build doesn't "
        'know are "Unknown species" once, in their place by number; a species '
        'counted 0 is not named', () {
      final report = _report([
        _count('c1', _d(2026, 8, 12), {
          ...deer(1, 1, 0),
          ('future_species_a', CensusClassKeys.unidentified): 5,
          ('future_species_b', CensusClassKeys.unidentified): 4,
          (coyote, CensusClassKeys.unidentified): 3,
        }, practice: _spotlight),
      ]);
      expect(
        _value(report, 'census.spotlight.species'),
        'Unknown species, Coyote, White-tailed deer',
      );
    });
  });

  group('QA S07-14 AC5 (round 8): the copied-answer note', () {
    test('QA S07-14 AC5 (round 8): one note for each census blank whose '
        'copied answer differs, in the form\'s order, with the copied year; '
        "`censusSummary`'s `workSummary` sentence counts as the app's value; a "
        'copied box, a blank the app has nothing for, and (reading 7) another '
        "item's `workSummary` blank that differs get none", () {
      final report = _report(
        [
          _count(
            'c1',
            _d(2026, 8, 12),
            deer(4, 10, 6),
            practice: _spotlight,
            featureIds: ['nl'],
          ),
        ],
        entries: [
          censusEntry('h1', _d(2026, 1, 10), practice: _harvest),
          censusEntry('a1', _d(2026, 2, 10), practice: _aerial),
        ],
        answers: {
          'pwd888.census.spotlight.species': 'Deer',
          'pwd888.census.spotlight.route_length': '7.7 miles',
          'pwd888.census.spotlight.visibility': '420.00 visible acres',
          'pwd888.census.harvest_data.additional': 'Kept a log.',
          'pwd888.census.harvest_data.deer': 'yes',
          'pwd888.census.stand_counts.stands': '3',
          'pwd888.census.aerial.additional': 'Flown once.',
        },
        copiedFrom: {
          'pwd888.census.spotlight.species': 2024,
          'pwd888.census.spotlight.route_length': 2025,
          'pwd888.census.spotlight.visibility': 2025,
          'pwd888.census.harvest_data.additional': 2025,
          'pwd888.census.harvest_data.deer': 2025,
          'pwd888.census.stand_counts.stands': 2025,
          'pwd888.census.aerial.additional': 2025,
        },
      );
      final notes = [
        for (final a in reportAdvice(report, today: _d(2026, 12, 31)))
          if (a.text.startsWith('Copied from ')) a,
      ];
      expect(notes, [
        const Advice.note(
          'Copied from 2024: "Deer". This year\'s counts give "White-tailed '
          'deer".',
        ),
        const Advice.note(
          'Copied from 2025: "7.7 miles". This year\'s counts give "7.70 '
          'miles".',
        ),
        const Advice.note(
          'Copied from 2025: "Kept a log.". This year\'s counts give "1 '
          'entry, Jan 10, 2026. See Work by activity.".',
        ),
      ]);
    });
  });
}
