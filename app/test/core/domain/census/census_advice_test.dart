// S07-6 AC6: a route's measurement against its map line, and a route
// that changed after its visible acres were measured (design 6.6;
// Recommendation, O18; based on Appendix L). S07-8 AC2, AC6: a count's
// counting rules and advice, each at its edges. S07-11 AC9: the data TPWD
// asks of each deer harvested.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_advice.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_runs.dart';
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

  group("S07-8 AC2: TPWD's two counting rules", () {
    test('S07-8 AC2: both are sourced advice citing Appendix L', () {
      expect(
        [for (final a in countingRulesAdvice) a.text],
        [
          'TPWD: count a group as Unidentified unless every deer in it can be '
              'identified.',
          "TPWD: don't count deer more than 250 yards from the vehicle.",
        ],
      );
      for (final advice in countingRulesAdvice) {
        expect(advice.kind, AdviceKind.sourced);
        expect(advice.referenceId, ReferenceIds.tpwdGuidelinesEpxtAppendixL);
      }
    });
  });

  group("S07-8 AC6: a count's visible acres", () {
    const needs = "Acres per deer needs the route's visible acres.";

    test('S07-8 AC6: no route advises, sourced from Appendix L', () {
      final advice = countAcresAdvice(const NoRoute(), visibleAcres: null)!;
      expect(advice.text, needs);
      expect(advice.kind, AdviceKind.sourced);
      expect(advice.referenceId, ReferenceIds.tpwdGuidelinesEpxtAppendixL);
    });

    test('S07-8 AC6: one route without acres on its date advises; with any '
        'acres, none', () {
      expect(
        countAcresAdvice(const OneRoute('north'), visibleAcres: null)?.text,
        needs,
      );
      expect(
        countAcresAdvice(const OneRoute('north'), visibleAcres: 0.01),
        isNull,
      );
      expect(
        countAcresAdvice(const OneRoute('north'), visibleAcres: 420),
        isNull,
      );
    });

    test('S07-8 AC6: several routes have their own advice instead', () {
      expect(
        countAcresAdvice(SeveralRoutes(['a', 'b']), visibleAcres: null),
        isNull,
      );
    });
  });

  group('S07-8 AC6: several routes', () {
    test('S07-8 AC6: two lines, "This count names two routes. Remove one." '
        '(Recommendation)', () {
      final advice = severalRoutesAdvice(SeveralRoutes(['a', 'b']))!;
      expect(advice.text, 'This count names two routes. Remove one.');
      expect(advice.kind, AdviceKind.recommendation);
    });

    test('S07-8 AC6: three, "This count names 3 routes. Remove all but '
        'one."; one or none, nothing', () {
      expect(
        severalRoutesAdvice(SeveralRoutes(['a', 'b', 'c']))?.text,
        'This count names 3 routes. Remove all but one.',
      );
      expect(severalRoutesAdvice(const OneRoute('a')), isNull);
      expect(severalRoutesAdvice(const NoRoute()), isNull);
    });
  });

  group('S07-8 AC6: two counts of one route on one date', () {
    RunOnRoute run(String id, DateTime date, RunRoute route) =>
        (entryId: id, date: date, route: route);
    final aug12 = _day(2026, 8, 12);

    test('S07-8 AC6: another count of the route that day advises "Two counts '
        'of North Loop on Aug 12. If they are one count, delete one: each '
        'adds its acres." (Recommendation)', () {
      final advice = sameRouteSameDateAdvice(
        entryId: 'this',
        routeId: 'north',
        routeName: 'North Loop',
        date: aug12,
        others: [
          run('this', aug12, const OneRoute('north')),
          run('other', aug12, const OneRoute('north')),
        ],
      )!;
      expect(
        advice.text,
        'Two counts of North Loop on Aug 12. If they are one count, delete '
        'one: each adds its acres.',
      );
      expect(advice.kind, AdviceKind.recommendation);
    });

    test('S07-8 AC6: the count itself, another day, another route and a '
        "count of several routes don't count", () {
      expect(
        sameRouteSameDateAdvice(
          entryId: 'this',
          routeId: 'north',
          routeName: 'North Loop',
          date: aug12,
          others: [
            run('this', aug12, const OneRoute('north')),
            run('a', _day(2026, 8, 13), const OneRoute('north')),
            run('b', _day(2026, 8, 11), const OneRoute('north')),
            run('c', aug12, const OneRoute('creek')),
            run('d', aug12, SeveralRoutes(['north', 'creek'])),
            run('e', aug12, const NoRoute()),
          ],
        ),
        isNull,
      );
    });

    test('S07-8 AC6: a count not saved yet (no entry) counts against every '
        'saved one; three make "3 counts of …"', () {
      expect(
        sameRouteSameDateAdvice(
          entryId: null,
          routeId: 'north',
          routeName: 'North Loop',
          date: aug12,
          others: [
            run('a', aug12, const OneRoute('north')),
            run('b', aug12, const OneRoute('north')),
          ],
        )?.text,
        '3 counts of North Loop on Aug 12. If they are one count, delete '
        'one: each adds its acres.',
      );
    });
  });

  group('S07-8 AC6: the route changed, on a count', () {
    test('S07-8 AC6: a count on or after the change advises; one before it '
        "doesn't", () {
      final measurements = [_measured('m')];
      final changed = _day(2026, 9, 1);
      for (final (date, advises) in [
        (_day(2026, 8, 31), false),
        (_day(2026, 9, 1), true),
        (_day(2026, 9, 2), true),
      ]) {
        expect(
          countRouteChangedAdvice(
            shapeChangedOn: changed,
            measurements: measurements,
            runDate: date,
          )?.text,
          advises
              ? 'The route changed on Sep 1, 2026, after its visible acres '
                    'were measured. Measure again.'
              : isNull,
          reason: '$date',
        );
      }
    });

    test('S07-8 AC6: measured on or after the change, or never changed, '
        'nothing', () {
      expect(
        countRouteChangedAdvice(
          shapeChangedOn: _day(2026, 9, 1),
          measurements: [_measured('m', from: '2026-09-01')],
          runDate: _day(2026, 10, 1),
        ),
        isNull,
      );
      expect(
        countRouteChangedAdvice(
          shapeChangedOn: null,
          measurements: [_measured('m')],
          runDate: _day(2026, 10, 1),
        ),
        isNull,
      );
    });
  });

  group("S07-8 AC6: a count's weather and length", () {
    test('S07-8 AC6: wind over 20 mph advises, sourced from "Deer Census '
        'Techniques"; 20 or none, nothing', () {
      expect(countWindAdvice(20), isNull);
      expect(countWindAdvice(null), isNull);
      final advice = countWindAdvice(21)!;
      expect(advice.text, 'Wind 21 mph. TPWD: winds under 20 mph.');
      expect(advice.kind, AdviceKind.sourced);
      expect(advice.referenceId, ReferenceIds.tpwdDeerCensusTechniques);
      expect(
        countWindAdvice(25)?.text,
        'Wind 25 mph. TPWD: winds under 20 mph.',
      );
    });

    test('S07-8 AC6: cloud cover over 50% advises; 50 or none, nothing', () {
      expect(countCloudAdvice(50), isNull);
      expect(countCloudAdvice(null), isNull);
      final advice = countCloudAdvice(51)!;
      expect(advice.text, 'Cloud cover 51%. TPWD: under 50%.');
      expect(advice.referenceId, ReferenceIds.tpwdDeerCensusTechniques);
      expect(countCloudAdvice(80)?.text, 'Cloud cover 80%. TPWD: under 50%.');
    });

    test('S07-8 AC6: over 6 hours, "This count ran 9 h 40 min. Check the '
        'times." (Recommendation); 6 hours or a time missing, nothing', () {
      expect(countLengthAdvice(20 * 60, 2 * 60), isNull);
      expect(
        countLengthAdvice(20 * 60, 2 * 60 + 1)?.text,
        'This count ran 6 h 1 min. Check the times.',
      );
      final advice = countLengthAdvice(20 * 60, 5 * 60 + 40)!;
      expect(advice.text, 'This count ran 9 h 40 min. Check the times.');
      expect(advice.kind, AdviceKind.recommendation);
      expect(countLengthAdvice(20 * 60, null), isNull);
      expect(countLengthAdvice(null, 5 * 60), isNull);
      // An end after midnight is the next morning (O78), not 18 hours back.
      expect(countLengthAdvice(22 * 60 + 40, 50), isNull);
    });
  });

  group('S07-11 AC9: a deer harvested without its age, weight or antler '
      'data', () {
    final catalog = parseSpeciesCatalog(
      File('assets/catalog/species.json').readAsStringSync(),
    );
    final deer = catalog.groupByKey(SpeciesGroups.deer)!;
    const antlers = {HarvestMeasureKeys.pointsLeft: 4};
    const text =
        'TPWD asks for the age, weight and antler data of every deer '
        'harvested.';

    Advice? advice({
      SpeciesGroup? group,
      String? sex = HarvestSexes.male,
      double? ageYears = 3.5,
      double? weightLb = 142,
      Map<String, num> measures = antlers,
    }) => harvestDataAdvice(
      group: group ?? deer,
      sex: sex,
      ageYears: ageYears,
      weightLb: weightLb,
      measures: measures,
    );

    test('S07-11 AC9: a buck with its age, weight and antler data gets none; '
        'without any one of them, sourced advice from Appendix A', () {
      expect(advice(), isNull);
      for (final missing in [
        advice(ageYears: null),
        advice(weightLb: null),
        advice(measures: const {}),
      ]) {
        expect(missing?.text, text);
        expect(missing?.kind, AdviceKind.sourced);
        expect(
          missing?.referenceId,
          ReferenceIds.tpwdGuidelinesEpxtAppendixACensus,
        );
      }
      // Any antler measure is antler data.
      expect(
        advice(measures: const {HarvestMeasureKeys.grossScoreIn: 142.625}),
        isNull,
      );
      // A key this build doesn't know isn't.
      expect(advice(measures: const {'beard_length_in': 10.5})?.text, text);
    });

    test('S07-11 AC9: a doe, or a deer whose sex isn\'t recorded, needs only '
        'its age and weight', () {
      for (final sex in [HarvestSexes.female, null]) {
        expect(advice(sex: sex, measures: const {}), isNull);
        expect(advice(sex: sex, ageYears: null)?.text, text);
        expect(advice(sex: sex, weightLb: null)?.text, text);
      }
    });

    test('S07-11 AC9: a species of another group, or an unknown one, gets '
        'none', () {
      for (final group in catalog.groups) {
        if (group.herdFigures) continue;
        expect(
          harvestDataAdvice(
            group: group,
            sex: HarvestSexes.male,
            ageYears: null,
            weightLb: null,
            measures: const {},
          ),
          isNull,
          reason: group.key,
        );
      }
      expect(
        harvestDataAdvice(
          group: null,
          sex: HarvestSexes.male,
          ageYears: null,
          weightLb: null,
          measures: const {},
        ),
        isNull,
      );
    });
  });
}
