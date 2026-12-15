// QA for the census advice (core/domain/census/census_advice.dart; S07-6
// AC6), round 4: miles that can't be compared, a latest measurement that
// says nothing, the year boundary, a stored date that isn't a real date,
// and shapes this build can't read.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_advice.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

DateTime _day(int year, int month, int day) => DateTime.utc(year, month, day);

LineGeometry _line(double longitude) =>
    LineGeometry([GeoPoint(30, longitude), GeoPoint(30.1, longitude)]);

VisibilityMeasurement _measured(
  String id, {
  String? from,
  double? acres = 420,
  bool deleted = false,
}) => VisibilityMeasurement(
  id: id,
  effectiveFrom: from,
  visibleAcres: acres,
  createdAt: _day(2026, 1, 1),
  deleted: deleted,
);

void main() {
  group('QA S07-6 AC6 (round 4): the miles', () {
    test('QA S07-6 AC6 (round 4): miles below 0, NaN or infinite, and a '
        'line of no finite length, advise nothing and never throw', () {
      for (final miles in [-1.0, double.nan, double.infinity]) {
        expect(
          routeMilesAdvice(
            mappedMeters: 7.42 * metersPerMile,
            measuredMiles: miles,
          ),
          isNull,
          reason: '$miles',
        );
      }
      expect(
        routeMilesAdvice(mappedMeters: double.nan, measuredMiles: 7.42),
        isNull,
      );
      expect(
        routeMilesAdvice(mappedMeters: double.infinity, measuredMiles: 7.42),
        isNull,
      );
    });

    test('QA S07-6 AC6 (round 4): the map\'s line is rounded half up as '
        'shown: 7.414 shows 7.41 (advises against 7.30), 7.404 shows 7.40 '
        '(says nothing)', () {
      expect(
        routeMilesAdvice(
          mappedMeters: 7.414 * metersPerMile,
          measuredMiles: 7.30,
        )?.text,
        "The map's line is 7.41 miles; this measurement says 7.30.",
      );
      expect(
        routeMilesAdvice(
          mappedMeters: 7.404 * metersPerMile,
          measuredMiles: 7.30,
        ),
        isNull,
      );
    });
  });

  group('QA S07-6 AC6 (round 4): the route changed after it was '
      'measured', () {
    final history = PlaceHistory([
      Placement(id: 'p1', geometry: _line(-98.5)),
      Placement(
        id: 'p2',
        effectiveFrom: _day(2027, 1, 1),
        geometry: _line(-98.6),
      ),
    ]);

    test('QA S07-6 AC6 (round 4): changed Jan 1, 2027 after a measurement '
        'from Dec 31, 2026 advises; one from Jan 1, 2027 doesn\'t', () {
      final changed = routeShapeChangedOn(history);
      expect(changed, _day(2027, 1, 1));
      expect(
        routeChangedAdvice(
          shapeChangedOn: changed,
          measurements: [_measured('a', from: '2026-12-31')],
        )?.text,
        'The route changed on Jan 1, 2027, after its visible acres were '
        'measured. Measure again.',
      );
      expect(
        routeChangedAdvice(
          shapeChangedOn: changed,
          measurements: [_measured('a', from: '2027-01-01')],
        ),
        isNull,
      );
    });

    test('QA S07-6 AC6 (round 4): a later measurement that says nothing (no '
        'acres, no readings) isn\'t the latest; the one before it is', () {
      final measurements = [
        _measured('beginning'),
        _measured('empty', from: '2027-02-01', acres: null),
      ];
      expect(latestMeasurement(measurements)?.id, 'beginning');
      expect(
        routeChangedAdvice(
          shapeChangedOn: _day(2027, 1, 1),
          measurements: measurements,
        ),
        isNotNull,
      );
    });

    test('QA S07-6 AC6 (round 4, observation 7): a latest measurement whose '
        'stored date isn\'t a real date is compared by its text, never as '
        'from the beginning', () {
      final odd = [_measured('odd', from: '2026-02-30')];
      expect(
        routeChangedAdvice(shapeChangedOn: _day(2026, 3, 1), measurements: odd),
        isNotNull,
      );
      expect(
        routeChangedAdvice(
          shapeChangedOn: _day(2026, 2, 28),
          measurements: odd,
        ),
        isNull,
      );
    });

    test('QA S07-6 AC6 (round 4): shapes this build can\'t read are compared '
        'by their stored text: the same text is no change, another is', () {
      const junk = '{"type":"Spline","coordinates":[1]}';
      const other = '{"type":"Spline","coordinates":[2]}';
      expect(
        routeShapeChangedOn(
          PlaceHistory([
            const Placement(id: 'p1', shapeText: junk),
            Placement(
              id: 'p2',
              effectiveFrom: _day(2026, 6, 1),
              shapeText: junk,
            ),
          ]),
        ),
        isNull,
      );
      expect(
        routeShapeChangedOn(
          PlaceHistory([
            const Placement(id: 'p1', shapeText: junk),
            Placement(
              id: 'p2',
              effectiveFrom: _day(2026, 6, 1),
              shapeText: other,
            ),
          ]),
        ),
        _day(2026, 6, 1),
      );
    });
  });
}
