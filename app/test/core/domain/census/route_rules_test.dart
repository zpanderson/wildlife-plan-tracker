// S07-3 AC1 to AC4: a run's route and its visible acres (design 6.3,
// rules 1 to 5; D37, D61).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

DateTime _day(int year, int month, int day) => DateTime.utc(year, month, day);

/// A north-south line of about [miles] miles.
LineGeometry _line(double miles, {double longitude = -98.5}) => LineGeometry([
  GeoPoint(30.0, longitude),
  GeoPoint(30.0 + miles * metersPerMile / 110852.0, longitude),
]);

void main() {
  group('S07-3 AC1: the run\'s route is its entry\'s one linked line', () {
    test('S07-3 AC1: none linked gives no route', () {
      expect(runRouteOf(const []), const NoRoute());
    });

    test('S07-3 AC1: one line gives that route; points and areas are '
        'ignored', () {
      expect(
        runRouteOf(const [
          (id: 'stand', kind: GeometryKind.point),
          (id: 'north-loop', kind: GeometryKind.line),
          (id: 'pasture', kind: GeometryKind.area),
        ]),
        const OneRoute('north-loop'),
      );
      expect(
        runRouteOf(const [
          (id: 'stand', kind: GeometryKind.point),
          (id: 'pasture', kind: GeometryKind.area),
        ]),
        const NoRoute(),
      );
    });

    test('S07-3 AC1: several lines give no single route and say several', () {
      final route = runRouteOf(const [
        (id: 'north-loop', kind: GeometryKind.line),
        (id: 'feeder', kind: GeometryKind.point),
        (id: 'creek-road', kind: GeometryKind.line),
      ]);
      expect(route, isA<SeveralRoutes>());
      expect((route as SeveralRoutes).featureIds, ['north-loop', 'creek-road']);
    });
  });

  group('S07-3 AC2: the route\'s shape and mapped length on the run\'s '
      'date', () {
    final first = _line(7.7);
    final moved = _line(8.4, longitude: -98.6);
    final history = PlaceHistory([
      Placement(id: 'p1', effectiveFrom: _day(2026, 6, 1), geometry: first),
      Placement(id: 'p2', effectiveFrom: _day(2027, 6, 1), geometry: moved),
      Placement(id: 'p3', effectiveFrom: _day(2028, 1, 1)),
    ]);

    test('S07-3 AC2: the shape is its place on that date', () {
      expect(routeShapeOn(history, _day(2026, 8, 12)), first);
      expect(routeShapeOn(history, _day(2027, 8, 12)), moved);
    });

    test('S07-3 AC2: the mapped length is lengthMeters of that shape', () {
      expect(
        mappedLengthMetersOn(history, _day(2026, 8, 12)),
        lengthMeters(first),
      );
      expect(
        mappedLengthMetersOn(history, _day(2027, 8, 12)),
        lengthMeters(moved),
      );
      expect(
        mappedLengthMetersOn(history, _day(2026, 8, 12))! / metersPerMile,
        closeTo(7.7, 0.01),
      );
    });

    test('S07-3 AC2: a route not on the map on that date has no shape and '
        'no mapped length', () {
      // Before it was drawn, and after it was taken down.
      for (final date in [_day(2026, 5, 31), _day(2028, 8, 12)]) {
        expect(routeShapeOn(history, date), isNull, reason: '$date');
        expect(mappedLengthMetersOn(history, date), isNull, reason: '$date');
      }
    });
  });

  group('S07-3 AC3: the measurement in effect', () {
    VisibilityMeasurement row(
      String id, {
      String? from,
      double? acres = 420,
      String? readings,
      DateTime? created,
      bool deleted = false,
    }) => VisibilityMeasurement(
      id: id,
      effectiveFrom: from,
      visibleAcres: acres,
      readingsText: readings,
      createdAt: created,
      deleted: deleted,
    );

    test('S07-3 AC3: the last live row in D35\'s order whose date is none or '
        'on or before the run\'s date', () {
      final rows = [
        row('sep', from: '2026-09-01', acres: 380),
        row('beginning', acres: 420),
        row('next-year', from: '2027-07-01', acres: 300),
      ];
      expect(measurementInEffect(rows, _day(2026, 8, 31))!.id, 'beginning');
      expect(measurementInEffect(rows, _day(2026, 9, 1))!.id, 'sep');
      expect(measurementInEffect(rows, _day(2026, 9, 12))!.id, 'sep');
      expect(measurementInEffect(rows, _day(2027, 8, 1))!.id, 'next-year');
    });

    test('S07-3 AC3: a row dated after the run doesn\'t apply', () {
      final rows = [row('sep', from: '2026-09-01')];
      expect(measurementInEffect(rows, _day(2026, 8, 31)), isNull);
    });

    test('S07-3 AC3: of rows with one date, created later wins, then the '
        'higher id; no date sorts first', () {
      final rows = [
        row('b', from: '2026-09-01', acres: 1, created: _day(2026, 9, 2)),
        row('a', from: '2026-09-01', acres: 2, created: _day(2026, 9, 3)),
        row('d', from: '2026-09-01', acres: 3, created: _day(2026, 9, 3)),
        row('c', from: '2026-09-01', acres: 4, created: _day(2026, 9, 3)),
        row('z', acres: 5, created: _day(2030, 1, 1)),
      ];
      expect(measurementInEffect(rows, _day(2026, 9, 12))!.id, 'd');
      expect(compareMeasurements(rows[4], rows[0]), lessThan(0));
    });

    test('S07-3 AC3: a deleted row, and a row with neither acres nor '
        'readable readings, are ignored', () {
      final rows = [
        row('beginning', acres: 420),
        row('deleted', from: '2026-08-01', acres: 999, deleted: true),
        row('empty', from: '2026-08-02', acres: null),
        row('unreadable', from: '2026-08-03', acres: null, readings: '"x"'),
        row('half-pair', from: '2026-08-04', acres: null, readings: '[[1]]'),
      ];
      expect(measurementInEffect(rows, _day(2026, 8, 12))!.id, 'beginning');
      expect(
        measurementInEffect([
          ...rows,
          row('readings', from: '2026-08-05', acres: null, readings: '[[1,2]]'),
        ], _day(2026, 8, 12))!.id,
        'readings',
      );
    });

    test('S07-3 AC3: readings are read tolerantly: anything but a list of '
        'pairs of numbers is no readings', () {
      expect(readVisibilityReadings('[[60, 40], [0, 250.5]]'), [
        (left: 60, right: 40),
        (left: 0, right: 250.5),
      ]);
      for (final text in [
        null,
        '',
        'not json',
        '{}',
        '[]',
        '[[1, 2, 3]]',
        '[[1, "2"]]',
        '[[-1, 2]]',
        '[1, 2]',
        '[[1, null]]',
      ]) {
        expect(readVisibilityReadings(text), isNull, reason: text);
      }
    });
  });

  group('S07-3 AC4: the run\'s miles and visible acres', () {
    // TPWD's Example A: 77 stops and the start, 4,744 yards in all.
    final exampleA = [for (var i = 0; i < 78; i++) i < 64 ? (61, 0) : (60, 0)];
    final exampleText = [
      for (final (left, right) in exampleA) '[$left, $right]',
    ].join(', ');

    test('S07-3 AC4: Example A: 7.7 miles, 78 readings totaling 4,744 yards '
        'gives 170.2974..., shown "170.30"', () {
      var total = 0;
      for (final (left, right) in exampleA) {
        total += left + right;
      }
      expect(total, 4744);
      final run = runAcres(
        VisibilityMeasurement(
          id: 'm',
          readingsText: '[$exampleText]',
          routeMiles: 7.7,
        ),
      );
      expect(run.miles, 7.7);
      expect(run.visibleAcres, closeTo(170.2974, 0.0001));
      expect(run.visibleAcres, 4744 / 78 * 7.7 * 1760 / 4840);
      expect(twoDecimalsText(run.visibleAcres!), '170.30');
    });

    test('S07-3 AC4: the miles are the measurement\'s route_miles, else the '
        'mapped length', () {
      final mapped = 7.42 * metersPerMile;
      expect(
        runAcres(
          const VisibilityMeasurement(
            id: 'm',
            visibleAcres: 420,
            routeMiles: 8.4,
          ),
          mappedLengthMeters: mapped,
        ).miles,
        8.4,
      );
      expect(
        runAcres(
          const VisibilityMeasurement(id: 'm', visibleAcres: 420),
          mappedLengthMeters: mapped,
        ).miles,
        closeTo(7.42, 1e-9),
      );
      expect(
        runAcres(null, mappedLengthMeters: mapped).miles,
        closeTo(7.42, 1e-9),
      );
      expect(runAcres(null).miles, isNull);
    });

    test('S07-3 AC4: readable readings use the miles (the mapped length when '
        'no route_miles); else the entered acres; else none', () {
      final mapped = 7.7 * metersPerMile;
      // Readings win over entered acres.
      expect(
        runAcres(
          VisibilityMeasurement(
            id: 'm',
            visibleAcres: 420,
            readingsText: '[$exampleText]',
          ),
          mappedLengthMeters: mapped,
        ).visibleAcres,
        closeTo(170.2974, 0.0001),
      );
      // Unreadable readings: the entered acres.
      expect(
        runAcres(
          const VisibilityMeasurement(
            id: 'm',
            visibleAcres: 420,
            readingsText: '[[1]]',
          ),
          mappedLengthMeters: mapped,
        ).visibleAcres,
        420,
      );
      // Readings with no miles at all: the entered acres, else none.
      expect(
        runAcres(
          const VisibilityMeasurement(
            id: 'm',
            visibleAcres: 420,
            readingsText: '[[100, 100]]',
          ),
        ).visibleAcres,
        420,
      );
      expect(
        runAcres(
          const VisibilityMeasurement(id: 'm', readingsText: '[[100, 100]]'),
        ).visibleAcres,
        isNull,
      );
      // No measurement: no acres.
      expect(runAcres(null, mappedLengthMeters: mapped).visibleAcres, isNull);
    });
  });
}
