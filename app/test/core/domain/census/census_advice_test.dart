// S07-6 AC6: a route's measurement against its map line, and a route
// that changed after its visible acres were measured (design 6.6;
// Recommendation, O18; based on Appendix L). S07-8 AC2, AC6: a count's
// counting rules and advice, each at its edges. S07-11 AC9: the data TPWD
// asks of each deer harvested. S07-12 AC2: the season's advice, each at
// its edges (3 counts, 15.00 miles, 100 identified), and TPWD's note on small
// acreages. S07-13 AC9: the report's count of the deer harvested without
// their data.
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

  // Unified at the merge of S07-12 (2026-12-16): S07-12's season advice
  // and its tests are kept (each rule at its edges above and below); of
  // S07-13 AC9's, the report's own count of deer without their data.
  group('S07-13 AC9: the deer harvested without their data, counted', () {
    test('S07-13 AC9: "3 deer harvested without age, weight or antler '
        'data." and "1 deer …", sourced to Appendix A; nothing for none', () {
      expect(
        harvestDataCountAdvice(3)?.text,
        '3 deer harvested without age, weight or antler data.',
      );
      expect(
        harvestDataCountAdvice(1)?.text,
        '1 deer harvested without age, weight or antler data.',
      );
      expect(harvestDataCountAdvice(1)?.kind, AdviceKind.sourced);
      expect(
        harvestDataCountAdvice(1)?.referenceId,
        ReferenceIds.tpwdGuidelinesEpxtAppendixACensus,
      );
      expect(harvestDataCountAdvice(0), isNull);
    });
  });

  group("S07-12 AC2: the season's counts (Appendix A)", () {
    const one =
        '1 of 3 counts. TPWD: a minimum of three counts, or 15 surveyed '
        'miles, each year.';

    test('S07-12 AC2: 1 and 2 counts under 15.00 miles advise, sourced from '
        'Appendix A; 3 counts, or none, say nothing', () {
      final advice = seasonCountsAdvice(runs: 1, miles: 7.7);
      expect(advice?.text, one);
      expect(advice?.kind, AdviceKind.sourced);
      expect(
        advice?.referenceId,
        ReferenceIds.tpwdGuidelinesEpxtAppendixACensus,
      );
      expect(
        seasonCountsAdvice(runs: 2, miles: 7.7)?.text,
        startsWith('2 of 3 counts. TPWD:'),
      );
      expect(seasonCountsAdvice(runs: 3, miles: 7.7), isNull);
      expect(seasonCountsAdvice(runs: 4, miles: null), isNull);
      // No count: no advice here (the backlog's gap 16).
      expect(seasonCountsAdvice(runs: 0, miles: null), isNull);
    });

    test('S07-12 AC2: 14.99 miles advise; 15.00 miles say nothing, compared '
        'as shown (14.995 reads "15.00"); no miles at all advise', () {
      expect(seasonCountsAdvice(runs: 2, miles: 14.99), isNotNull);
      expect(seasonCountsAdvice(runs: 2, miles: 14.994), isNotNull);
      expect(seasonCountsAdvice(runs: 2, miles: 14.995), isNull);
      expect(seasonCountsAdvice(runs: 2, miles: 15.0), isNull);
      expect(seasonCountsAdvice(runs: 1, miles: 15.01), isNull);
      expect(seasonCountsAdvice(runs: 1, miles: null)?.text, one);
    });
  });

  group('S07-12 AC2: 100 deer identified (Appendix M)', () {
    final catalog = parseSpeciesCatalog(
      File('assets/catalog/species.json').readAsStringSync(),
    );
    final deer = resolveSpecies('white_tailed_deer', catalog);
    final axis = resolveSpecies('axis_deer', catalog);

    test("S07-12 AC2: 99 identified advise in the species' own word, "
        'sourced from Appendix M; 100 say nothing', () {
      final advice = identifiedDeerAdvice(deer, 99);
      expect(
        advice?.text,
        '99 white-tailed deer identified. TPWD recommends at least 100 for '
        'the ratios.',
      );
      expect(advice?.kind, AdviceKind.sourced);
      expect(advice?.referenceId, ReferenceIds.tpwdGuidelinesEpxtAppendixM);
      expect(identifiedDeerAdvice(deer, 100), isNull);
      expect(identifiedDeerAdvice(deer, 101), isNull);
    });

    test('S07-12 AC2: 72, 1 and 0 identified (Q252: "1 axis deer")', () {
      expect(
        identifiedDeerAdvice(deer, 72)?.text,
        startsWith('72 white-tailed deer identified.'),
      );
      expect(
        identifiedDeerAdvice(axis, 1)?.text,
        startsWith('1 axis deer identified.'),
      );
      expect(
        identifiedDeerAdvice(deer, 0)?.text,
        startsWith('0 white-tailed deer identified.'),
      );
    });
  });

  group('S07-12 AC2: the methods for deer (Appendix A)', () {
    test('S07-12 AC2: one or two of the three methods advise, sourced from '
        'Appendix A; none or all three say nothing', () {
      const text =
          'For deer, TPWD asks for spotlight counts, daylight or incidental '
          'observations, and harvest data together.';
      for (final spotlight in [false, true]) {
        for (final observations in [false, true]) {
          for (final harvest in [false, true]) {
            final count = [
              spotlight,
              observations,
              harvest,
            ].where((m) => m).length;
            final advice = deerMethodsAdvice(
              spotlight: spotlight,
              observations: observations,
              harvest: harvest,
            );
            final reason = '$spotlight $observations $harvest';
            if (count == 0 || count == 3) {
              expect(advice, isNull, reason: reason);
            } else {
              expect(advice?.text, text, reason: reason);
              expect(advice?.kind, AdviceKind.sourced);
              expect(
                advice?.referenceId,
                ReferenceIds.tpwdGuidelinesEpxtAppendixACensus,
              );
            }
          }
        }
      }
    });
  });

  group("S07-12 AC2: the season's two counts of one route on one date", () {
    RunOnRoute run(String id, DateTime date, RunRoute route) =>
        (entryId: id, date: date, route: route);

    test('S07-12 AC2: one for each route and date two counts share, by '
        'date then name, with the counts it names; "3 counts of" for '
        'three', () {
      final advice = seasonSameRouteAdvice(
        [
          run('a', _day(2026, 8, 26), const OneRoute('cr')),
          run('b', _day(2026, 8, 26), const OneRoute('cr')),
          run('c', _day(2026, 8, 12), const OneRoute('nl')),
          run('d', _day(2026, 8, 12), const OneRoute('nl')),
          run('e', _day(2026, 8, 12), const OneRoute('nl')),
          run('f', _day(2026, 8, 12), const OneRoute('cr')),
        ],
        routeNames: const {'nl': 'North Loop', 'cr': 'Creek Road'},
      );
      expect(
        [for (final a in advice) a.advice.text],
        [
          '3 counts of North Loop on Aug 12. If they are one count, delete '
              'one: each adds its acres.',
          'Two counts of Creek Road on Aug 26. If they are one count, delete '
              'one: each adds its acres.',
        ],
      );
      expect(advice.first.advice.kind, AdviceKind.recommendation);
      expect(
        [for (final a in advice) a.entryIds],
        [
          {'c', 'd', 'e'},
          {'a', 'b'},
        ],
      );
    });

    test('S07-12 AC2: the next day, another route, several routes or none '
        'match nothing', () {
      expect(
        seasonSameRouteAdvice([
          run('a', _day(2026, 8, 12), const OneRoute('nl')),
          run('b', _day(2026, 8, 13), const OneRoute('nl')),
          run('c', _day(2026, 8, 12), const OneRoute('cr')),
          run('d', _day(2026, 8, 12), SeveralRoutes(const ['nl', 'cr'])),
          run('e', _day(2026, 8, 12), const NoRoute()),
          run('f', _day(2026, 8, 12), const NoRoute()),
        ]),
        isEmpty,
      );
    });
  });

  test("S07-12 AC1, AC2: TPWD's note on small acreages is sourced from the "
      "guidelines' \"Census\"", () {
    expect(
      smallAcreagesNote.text,
      "TPWD: spotlight counts aren't a reliable way to estimate deer density "
      'on small acreages.',
    );
    expect(smallAcreagesNote.kind, AdviceKind.sourced);
    expect(
      smallAcreagesNote.referenceId,
      ReferenceIds.tpwdGuidelinesEpxtCensus,
    );
  });

  group('S07-24 AC3: "Add visible acres" beside the acres advice', () {
    const noAcres = RunAcres(miles: 7.7);
    const someAcres = RunAcres(miles: 7.7, visibleAcres: 420);

    test('S07-24 AC3: offered for one live route without visible acres on '
        "the count's date", () {
      expect(
        offersAddVisibleAcres(
          const OneRoute('nl'),
          routeDeleted: false,
          acres: noAcres,
        ),
        isTrue,
      );
    });

    test('S07-24 AC3: not for a deleted route, several routes, no route, a '
        'route with acres, or while its measurements load', () {
      expect(
        offersAddVisibleAcres(
          const OneRoute('nl'),
          routeDeleted: true,
          acres: noAcres,
        ),
        isFalse,
      );
      expect(
        offersAddVisibleAcres(
          SeveralRoutes(const ['nl', 'cr']),
          routeDeleted: false,
          acres: noAcres,
        ),
        isFalse,
      );
      expect(
        offersAddVisibleAcres(
          const NoRoute(),
          routeDeleted: false,
          acres: noAcres,
        ),
        isFalse,
      );
      expect(
        offersAddVisibleAcres(
          const OneRoute('nl'),
          routeDeleted: false,
          acres: someAcres,
        ),
        isFalse,
      );
      expect(
        offersAddVisibleAcres(
          const OneRoute('nl'),
          routeDeleted: false,
          acres: null,
        ),
        isFalse,
      );
    });
  });
}
