// QA for a route's visible acres as the Map tab words them
// (core/domain/census/visible_acres.dart; S07-6 AC1, AC2, AC4), round 4: a
// stored date that isn't a real date in every text, the date a later
// year's map reads, the year boundary, and the order of the rows.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/census/visible_acres.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

DateTime _day(int year, int month, int day) => DateTime.utc(year, month, day);

VisibilityMeasurement _measured(
  String id, {
  String? from,
  double? acres = 420,
}) => VisibilityMeasurement(
  id: id,
  effectiveFrom: from,
  visibleAcres: acres,
  createdAt: _day(2026, 1, 1),
);

void main() {
  group('QA S07-6 AC1, AC2, AC4 (round 4, observation 7): a stored date '
      'that isn\'t a real date', () {
    final odd = _measured('odd', from: '2026-02-30', acres: 400);

    test('QA S07-6 AC1 (round 4): the sheet\'s line names it as stored', () {
      expect(
        sheetAcresLine(RunAcres(visibleAcres: 400, measurement: odd)),
        '400.00 visible acres, from 2026-02-30',
      );
    });

    test('QA S07-6 AC2 (round 4): its row, with acres and without', () {
      expect(
        measurementRowTitle(odd, 400),
        'From 2026-02-30 · 400.00 visible '
        'acres',
      );
      expect(measurementRowTitle(odd, null), 'From 2026-02-30');
      expect(measurementRowTitle(_measured('b'), null), 'From the beginning');
    });

    test('QA S07-6 AC4 (round 4): its delete question', () {
      expect(
        deleteMeasurementText(odd),
        'Counts from 2026-02-30 will use the measurement before it, if there '
        'is one.',
      );
    });

    test('QA S07-6 AC2 (round 4): newest first, it sits by its text '
        'between Feb 28 and Mar 1, the one from the beginning last', () {
      expect(
        [
          for (final m in newestFirst([
            _measured('mar', from: '2026-03-01'),
            _measured('beginning'),
            odd,
            _measured('feb', from: '2026-02-28'),
          ]))
            m.id,
        ],
        ['mar', 'odd', 'feb', 'beginning'],
      );
    });
  });

  group('QA S07-6 AC1 (round 4): the date a sheet reads', () {
    final today = _day(2026, 11, 28);
    final history = PlaceHistory([
      Placement(
        id: 'p1',
        geometry: LineGeometry([GeoPoint(30, -98.5), GeoPoint(30.1, -98.5)]),
      ),
    ]);

    test('QA S07-6 AC1 (round 4): a later year\'s map reads today; a map on '
        'a date reads that date, Dec 31 included', () {
      expect(
        routeDateShown(
          MapShown.year(2027),
          place: history.inYear(2027),
          today: today,
        ),
        today,
      );
      expect(
        routeDateShown(
          MapShown.on(_day(2025, 12, 31)),
          place: history.inYear(2025),
          today: today,
        ),
        _day(2025, 12, 31),
      );
    });

    test('QA S07-6 AC1 (round 4): today with a time of day reads the day', () {
      expect(
        routeDateShown(
          MapShown.year(2026),
          place: history.inYear(2026),
          today: DateTime.utc(2026, 11, 28, 23, 59),
        ),
        _day(2026, 11, 28),
      );
    });

    test('QA S07-6 AC1 (round 4): Dec 31 reads the measurement before one '
        'from Jan 1; Jan 1 reads the new one', () {
      final measurements = [
        _measured('beginning'),
        _measured('jan', from: '2026-01-01', acres: 380),
      ];
      expect(
        measurementInEffect(measurements, _day(2025, 12, 31))?.id,
        'beginning',
      );
      expect(measurementInEffect(measurements, _day(2026, 1, 1))?.id, 'jan');
    });
  });
}
