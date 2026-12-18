// S07-6 AC1, AC2, AC4, AC8: a route's visible acres as the Map tab words
// them, the date a sheet reads them for, and a redrawn route (D37, D40,
// D61; design 6.1, 6.5).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/census/visible_acres.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

DateTime _day(int year, int month, int day) => DateTime.utc(year, month, day);

/// A north-south line of about [miles] miles.
LineGeometry _line(double miles, {double longitude = -98.5}) => LineGeometry([
  GeoPoint(30.0, longitude),
  GeoPoint(30.0 + miles * metersPerMile / 110852.0, longitude),
]);

VisibilityMeasurement _measured(
  String id, {
  String? from,
  double? acres = 420,
  String? readings,
  double? miles,
}) => VisibilityMeasurement(
  id: id,
  effectiveFrom: from,
  visibleAcres: acres,
  readingsText: readings,
  routeMiles: miles,
  createdAt: _day(2026, 1, 1),
);

void main() {
  group('S07-6 AC1: the sheet\'s line', () {
    test('S07-6 AC1: from the beginning, from a date, or not measured '
        'yet', () {
      expect(
        sheetAcresLine(
          RunAcres(visibleAcres: 420, measurement: _measured('a')),
        ),
        '420.00 visible acres, from the beginning',
      );
      expect(
        sheetAcresLine(
          RunAcres(
            visibleAcres: 380,
            measurement: _measured('b', from: '2026-09-01', acres: 380),
          ),
        ),
        '380.00 visible acres, from Sep 1, 2026',
      );
      expect(
        sheetAcresLine(const RunAcres()),
        'Visible acres not measured yet',
      );
    });

    test('S07-6 AC1: acres are shown with two decimals, half up, and '
        'thousands', () {
      expect(
        sheetAcresLine(
          RunAcres(visibleAcres: 1260.005, measurement: _measured('a')),
        ),
        '1,260.01 visible acres, from the beginning',
      );
    });
  });

  group('S07-6 AC2: the screen\'s lines', () {
    test('S07-6 AC2: a row, its miles and its readings', () {
      expect(
        measurementRowTitle(_measured('b', from: '2026-09-01'), 380),
        'From Sep 1, 2026 · 380.00 visible acres',
      );
      expect(
        measurementRowTitle(_measured('a'), 420),
        'From the beginning · 420.00 visible acres',
      );
      expect(milesDrivenText(8.4), '8.40 miles driven');
      expect(fromReadingsText(78), 'From 78 visibility readings');
      expect(fromReadingsText(1), 'From 1 visibility reading');
    });

    test('S07-6 AC2: a stored date that isn\'t a real date shows as '
        'stored (D16)', () {
      expect(
        measurementRowTitle(_measured('c', from: '2026-02-30'), 400),
        'From 2026-02-30 · 400.00 visible acres',
      );
    });

    test('S07-6 AC2: the map\'s line', () {
      expect(
        mappedLineText(7.42 * metersPerMile),
        "The map's line is 7.42 miles.",
      );
    });

    test('S07-6 AC2: newest first is D35\'s order reversed, from the '
        'beginning last', () {
      final rows = newestFirst([
        _measured('a'),
        _measured('c', from: '2027-01-01'),
        _measured('b', from: '2026-09-01'),
      ]);
      expect([for (final row in rows) row.id], ['c', 'b', 'a']);
    });
  });

  group('S07-6 AC4: "Delete this measurement?"', () {
    test('S07-6 AC4: a dated measurement, and the one from the '
        'beginning', () {
      expect(
        deleteMeasurementText(_measured('b', from: '2026-09-01')),
        'Counts from Sep 1, 2026 will use the measurement before it, if '
        'there is one.',
      );
      expect(
        deleteMeasurementText(_measured('a')),
        'Counts before the next measurement will have no visible acres.',
      );
    });
  });

  group('S07-6 AC1: the date the sheet reads', () {
    final today = _day(2026, 11, 28);
    final history = PlaceHistory([
      Placement(id: 'p1', geometry: _line(7.7)),
      Placement(id: 'p2', effectiveFrom: _day(2025, 4, 1)),
    ]);

    test('S07-6 AC1: today on today\'s map; the date on a date\'s', () {
      expect(routeDateShown(MapShown.today, place: null, today: today), today);
      expect(
        routeDateShown(
          MapShown.on(_day(2024, 8, 10)),
          place: null,
          today: today,
        ),
        _day(2024, 8, 10),
      );
    });

    test('S07-6 AC1: a past year\'s map reads its Dec 31; the current '
        'year\'s, today', () {
      final place = PlaceHistory([Placement(id: 'p1', geometry: _line(7.7))])
          .inYear(2024);
      expect(
        routeDateShown(MapShown.year(2024), place: place, today: today),
        _day(2024, 12, 31),
      );
      expect(
        routeDateShown(MapShown.year(2026), place: place, today: today),
        today,
      );
    });

    test('S07-6 AC1: a route taken down during the year reads its last '
        'day there', () {
      expect(
        routeDateShown(
          MapShown.year(2025),
          place: history.inYear(2025),
          today: today,
        ),
        _day(2025, 3, 31),
      );
      final thisYear = PlaceHistory([
        Placement(id: 'p1', geometry: _line(7.7)),
        Placement(id: 'p2', effectiveFrom: _day(2026, 4, 1)),
      ]);
      expect(
        routeDateShown(
          MapShown.year(2026),
          place: thisYear.inYear(2026),
          today: today,
        ),
        _day(2026, 3, 31),
      );
    });
  });

  group('S07-6 AC8: a route redrawn ("It changed", D40)', () {
    final first = _line(7.7);
    final redrawn = _line(8.4, longitude: -98.6);
    final history = PlaceHistory([
      Placement(id: 'p1', geometry: first),
      Placement(id: 'p2', effectiveFrom: _day(2027, 6, 1), geometry: redrawn),
    ]);
    final measurements = [
      _measured('beginning'),
      _measured('sep', from: '2026-09-01', acres: 380),
    ];

    test('S07-6 AC8: each date reads its own shape and the measurement in '
        'effect then', () {
      for (final (date, shape, id, acres) in [
        (_day(2026, 8, 10), first, 'beginning', 420.0),
        (_day(2026, 9, 12), first, 'sep', 380.0),
        (_day(2027, 5, 31), first, 'sep', 380.0),
        (_day(2027, 6, 1), redrawn, 'sep', 380.0),
      ]) {
        expect(routeShapeOn(history, date), shape, reason: '$date');
        final measurement = measurementInEffect(measurements, date);
        expect(measurement?.id, id, reason: '$date');
        final run = runAcres(
          measurement,
          mappedLengthMeters: mappedLengthMetersOn(history, date),
        );
        expect(run.visibleAcres, acres, reason: '$date');
        expect(run.miles, lengthMeters(shape) / metersPerMile);
      }
    });

    test('S07-6 AC8: the screen\'s mapped length is today\'s shape', () {
      expect(routeLineToday(history), redrawn);
      expect(
        lengthMeters(routeLineToday(history)!),
        isNot(lengthMeters(first)),
      );
    });

    test('S07-6 AC8: a route no longer on the map is measured as it last '
        'was', () {
      final gone = PlaceHistory([
        Placement(id: 'p1', geometry: first),
        Placement(id: 'p2', effectiveFrom: _day(2027, 6, 1), geometry: redrawn),
        Placement(id: 'p3', effectiveFrom: _day(2028, 1, 1)),
      ]);
      expect(routeLineToday(gone), redrawn);
    });
  });
}
