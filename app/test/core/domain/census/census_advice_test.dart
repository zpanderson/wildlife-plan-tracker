// S07-6 AC6: a route's measurement against its map line, and a route
// that changed after its visible acres were measured (design 6.6;
// Recommendation, O18; based on Appendix L).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_advice.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

DateTime _day(int year, int month, int day) => DateTime.utc(year, month, day);

/// [miles] in meters.
double _meters(double miles) => miles * metersPerMile;

LineGeometry _line(double longitude) =>
    LineGeometry([GeoPoint(30.0, longitude), GeoPoint(30.1, longitude)]);

VisibilityMeasurement _measured(
  String id, {
  String? from,
  double acres = 420,
  bool deleted = false,
}) => VisibilityMeasurement(
  id: id,
  effectiveFrom: from,
  visibleAcres: acres,
  createdAt: _day(2026, 1, 1),
  deleted: deleted,
);

void main() {
  group('S07-6 AC6: the map\'s line and the measurement\'s miles', () {
    test('S07-6 AC6: 7.42 and 8.40 miles advise, as a Recommendation with '
        'no source', () {
      final advice = routeMilesAdvice(
        mappedMeters: _meters(7.42),
        measuredMiles: 8.40,
      );
      expect(
        advice?.text,
        "The map's line is 7.42 miles; this measurement says 8.40.",
      );
      expect(advice?.kind, AdviceKind.recommendation);
      expect(advice?.referenceId, isNull);
    });

    test('S07-6 AC6: 0.10 mile apart says nothing; 0.11 mile apart '
        'advises, either way', () {
      for (final (miles, advises) in [
        (7.40, false),
        (7.20, false),
        (7.30, false),
        (7.41, true),
        (7.19, true),
      ]) {
        expect(
          routeMilesAdvice(mappedMeters: _meters(7.30), measuredMiles: miles),
          advises ? isNotNull : isNull,
          reason: '7.30 mapped, $miles measured',
        );
      }
    });

    test('S07-6 AC6: the two are compared as shown, to hundredths', () {
      // 7.304 shows as 7.30; 7.405 as 7.41: 0.11 apart as shown.
      expect(
        routeMilesAdvice(mappedMeters: _meters(7.304), measuredMiles: 7.40),
        isNull,
      );
      expect(
        routeMilesAdvice(
          mappedMeters: _meters(7.304),
          measuredMiles: 7.405,
        )?.text,
        "The map's line is 7.30 miles; this measurement says 7.41.",
      );
    });

    test('S07-6 AC6: no miles recorded advises nothing', () {
      expect(
        routeMilesAdvice(mappedMeters: _meters(7.42), measuredMiles: null),
        isNull,
      );
    });
  });

  group('S07-6 AC6: when the route\'s shape last changed', () {
    test('S07-6 AC6: a line redrawn on Jun 1, 2027 changed then', () {
      final history = PlaceHistory([
        Placement(id: 'p1', geometry: _line(-98.5)),
        Placement(
          id: 'p2',
          effectiveFrom: _day(2027, 6, 1),
          geometry: _line(-98.6),
        ),
      ]);
      expect(routeShapeChangedOn(history), _day(2027, 6, 1));
    });

    test('S07-6 AC6: a line put in on a date, or never redrawn, has no '
        'change', () {
      expect(
        routeShapeChangedOn(
          PlaceHistory([
            Placement(
              id: 'p1',
              effectiveFrom: _day(2026, 6, 1),
              geometry: _line(-98.5),
            ),
          ]),
        ),
        isNull,
      );
      expect(
        routeShapeChangedOn(
          PlaceHistory([Placement(id: 'p1', geometry: _line(-98.5))]),
        ),
        isNull,
      );
    });

    test('S07-6 AC6: put back as it was ("It\'s back") is no change; put '
        'back as another line is', () {
      final same = PlaceHistory([
        Placement(id: 'p1', geometry: _line(-98.5)),
        Placement(id: 'p2', effectiveFrom: _day(2026, 3, 1)),
        Placement(
          id: 'p3',
          effectiveFrom: _day(2026, 5, 1),
          geometry: _line(-98.5),
        ),
      ]);
      expect(routeShapeChangedOn(same), isNull);
      final moved = PlaceHistory([
        Placement(id: 'p1', geometry: _line(-98.5)),
        Placement(id: 'p2', effectiveFrom: _day(2026, 3, 1)),
        Placement(
          id: 'p3',
          effectiveFrom: _day(2026, 5, 1),
          geometry: _line(-98.7),
        ),
      ]);
      expect(routeShapeChangedOn(moved), _day(2026, 5, 1));
    });

    test('S07-6 AC6: of two changes, the latest', () {
      final history = PlaceHistory([
        Placement(id: 'p1', geometry: _line(-98.5)),
        Placement(
          id: 'p2',
          effectiveFrom: _day(2026, 2, 1),
          geometry: _line(-98.6),
        ),
        Placement(
          id: 'p3',
          effectiveFrom: _day(2027, 6, 1),
          geometry: _line(-98.7),
        ),
      ]);
      expect(routeShapeChangedOn(history), _day(2027, 6, 1));
    });
  });

  group('S07-6 AC6: the route changed after its visible acres were '
      'measured', () {
    const text =
        'The route changed on Jun 1, 2027, after its visible acres were '
        'measured. Measure again.';

    test('S07-6 AC6: changed Jun 1, 2027 after a measurement from Sep 1, '
        '2026 advises, based on Appendix L', () {
      final advice = routeChangedAdvice(
        shapeChangedOn: _day(2027, 6, 1),
        measurements: [
          _measured('a'),
          _measured('b', from: '2026-09-01', acres: 380),
        ],
      );
      expect(advice?.text, text);
      expect(advice?.kind, AdviceKind.recommendation);
      expect(advice?.referenceId, ReferenceIds.tpwdGuidelinesEpxtAppendixL);
    });

    test('S07-6 AC6: measured the same day as the change says nothing; the '
        'day before advises', () {
      expect(
        routeChangedAdvice(
          shapeChangedOn: _day(2027, 6, 1),
          measurements: [_measured('a', from: '2027-06-01')],
        ),
        isNull,
      );
      expect(
        routeChangedAdvice(
          shapeChangedOn: _day(2027, 6, 1),
          measurements: [_measured('a', from: '2027-05-31')],
        )?.text,
        text,
      );
      expect(
        routeChangedAdvice(
          shapeChangedOn: _day(2027, 6, 1),
          measurements: [_measured('a', from: '2027-06-02')],
        ),
        isNull,
      );
    });

    test('S07-6 AC6: a measurement from the beginning is before any '
        'change', () {
      expect(
        routeChangedAdvice(
          shapeChangedOn: _day(2027, 6, 1),
          measurements: [_measured('a')],
        )?.text,
        text,
      );
    });

    test('S07-6 AC6: the latest live measurement counts; a deleted one '
        'doesn\'t', () {
      expect(
        routeChangedAdvice(
          shapeChangedOn: _day(2027, 6, 1),
          measurements: [
            _measured('a', from: '2026-09-01'),
            _measured('b', from: '2027-07-01', deleted: true),
          ],
        )?.text,
        text,
      );
    });

    test('S07-6 AC6: no change, or no measurement, advises nothing', () {
      expect(
        routeChangedAdvice(
          shapeChangedOn: null,
          measurements: [_measured('a')],
        ),
        isNull,
      );
      expect(
        routeChangedAdvice(
          shapeChangedOn: _day(2027, 6, 1),
          measurements: const [],
        ),
        isNull,
      );
    });
  });
}
