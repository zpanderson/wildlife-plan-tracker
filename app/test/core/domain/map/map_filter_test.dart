import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

MapFeatureInfo feature(
  String id,
  MapFeatureType type, {
  Activity? activity,
  Geometry? geometry,
  bool unreadable = false,
}) => MapFeatureInfo(
  id: id,
  type: type,
  name: id,
  activity: activity,
  geometry: unreadable
      ? null
      : geometry ??
            switch (type.kind) {
              GeometryKind.point => PointGeometry(p(30.005, -97.995)),
              GeometryKind.line => LineGeometry([
                p(30.001, -97.999),
                p(30.009, -97.991),
              ]),
              GeometryKind.area => AreaGeometry.ring(
                box(30.002, 30.004, -97.998, -97.996),
              ),
            },
  unreadableReason: unreadable ? 'Unknown geometry type "Circle"' : null,
);

final feeder1 = feature(
  'feeder1',
  MapFeatureType.feeder,
  activity: Activity.supplementalFood,
);
final feeder2 = feature(
  'feeder2',
  MapFeatureType.feeder,
  activity: Activity.supplementalFood,
);
final foodPlot = feature(
  'foodPlot',
  MapFeatureType.foodPlot,
  activity: Activity.supplementalFood,
);
final burnUnit = feature(
  'burnUnit',
  MapFeatureType.burnUnit,
  activity: Activity.habitatControl,
);
final gate = feature('gate', MapFeatureType.gate);
final route = feature(
  'route',
  MapFeatureType.spotlightRoute,
  activity: Activity.census,
);
final unreadable = feature(
  'unreadable',
  MapFeatureType.pasture,
  activity: Activity.habitatControl,
  unreadable: true,
);

final all = [feeder1, feeder2, foodPlot, burnUnit, gate, route, unreadable];

List<String> ids(Iterable<MapFeatureInfo> features) => [
  for (final f in features) f.id,
];

void main() {
  group('S03-6 AC11: visibleFeatures', () {
    test('S03-6 AC11: with nothing hidden and no year, every feature that can be drawn is visible', () {
      expect(ids(visibleFeatures(all, MapFilter.none(), const {})), [
        'feeder1',
        'feeder2',
        'foodPlot',
        'burnUnit',
        'gate',
        'route',
      ]);
    });

    test(
      'S03-6 AC11: a feature whose activity the filter hides isn\'t visible',
      () {
        final filter = MapFilter(hiddenActivities: [Activity.supplementalFood]);
        expect(ids(visibleFeatures(all, filter, const {})), [
          'burnUnit',
          'gate',
          'route',
        ]);
      },
    );

    test(
      'S03-6 AC11: a feature whose type the filter hides isn\'t visible',
      () {
        final filter = MapFilter(
          hiddenTypes: [MapFeatureType.feeder, MapFeatureType.spotlightRoute],
        );
        expect(ids(visibleFeatures(all, filter, const {})), [
          'foodPlot',
          'burnUnit',
          'gate',
        ]);
      },
    );

    test('S03-6 AC11: a feature with no activity is hidden only when "No activity" is (O10)', () {
      expect(
        ids(visibleFeatures(all, MapFilter(hideNoActivity: true), const {})),
        isNot(contains('gate')),
      );
      expect(
        ids(
          visibleFeatures(
            all,
            MapFilter(hiddenActivities: Activity.values),
            const {},
          ),
        ),
        ['gate'],
      );
    });

    test('S03-6 AC11: with a year, only features linked to an entry in that year are visible', () {
      final years = {
        'feeder1': {2025, 2026},
        'feeder2': {2025},
        'burnUnit': {2026},
        'gate': {2026},
      };
      expect(ids(visibleFeatures(all, MapFilter(year: 2026), years)), [
        'feeder1',
        'burnUnit',
        'gate',
      ]);
      expect(ids(visibleFeatures(all, MapFilter(year: 2025), years)), [
        'feeder1',
        'feeder2',
      ]);
      expect(visibleFeatures(all, MapFilter(year: 2024), years), isEmpty);
    });

    test('S03-6 AC11: an entry linked to several features gives its year to each (O9)', () {
      // One 2026 entry linked to Feeder 1 and Feeder 2: the repository
      // gives the year to both (S03-7 AC8).
      final years = {
        'feeder1': {2026},
        'feeder2': {2026},
      };
      expect(ids(visibleFeatures(all, MapFilter(year: 2026), years)), [
        'feeder1',
        'feeder2',
      ]);
      // After Feeder 2 is unlinked, its year is gone.
      expect(
        ids(
          visibleFeatures(all, MapFilter(year: 2026), {
            'feeder1': {2026},
          }),
        ),
        ['feeder1'],
      );
    });

    test('S03-6 AC11: a gate with no activity shows for its year unless "No activity" is hidden', () {
      final years = {
        'gate': {2026},
      };
      expect(ids(visibleFeatures(all, MapFilter(year: 2026), years)), ['gate']);
      expect(
        visibleFeatures(
          all,
          MapFilter(year: 2026, hideNoActivity: true),
          years,
        ),
        isEmpty,
      );
    });

    test('S03-6 AC11: a feature whose shape can\'t be read isn\'t visible, under any filter (D16)', () {
      final readGate = readGeometry(
        '{"type":"GeometryCollection","geometries":[]}',
      );
      final listed = MapFeatureInfo(
        id: 'gc',
        type: MapFeatureType.gate,
        name: 'Gate 9',
        geometry: readGate.geometry,
        unreadableReason: readGate.reason,
      );
      expect(
        visibleFeatures(
          [unreadable, listed],
          MapFilter.none(),
          {
            'unreadable': {2026},
            'gc': {2026},
          },
        ),
        isEmpty,
      );
      expect(
        visibleFeatures(
          [unreadable],
          MapFilter(year: 2026),
          {
            'unreadable': {2026},
          },
        ),
        isEmpty,
      );
    });

    test('S03-6 AC11: filters combine', () {
      final filter = MapFilter(
        hiddenActivities: [Activity.habitatControl],
        hiddenTypes: [MapFeatureType.foodPlot],
        hideNoActivity: true,
        year: 2026,
      );
      final years = {
        'feeder1': {2026},
        'foodPlot': {2026},
        'burnUnit': {2026},
        'gate': {2026},
        'route': {2025},
      };
      expect(ids(visibleFeatures(all, filter, years)), ['feeder1']);
    });
  });

  group('S03-6 AC12: MapFilter JSON', () {
    test(
      'S03-6 AC12: a filter round-trips, including a hidden "No activity"',
      () {
        final filter = MapFilter(
          hiddenActivities: [Activity.census, Activity.habitatControl],
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.gate, MapFeatureType.otherLine],
          year: 2026,
        );
        expect(MapFilter.fromJson(filter.toJson()), filter);
        expect(MapFilter.fromJson(filter.toJson()).hideNoActivity, isTrue);
        expect(MapFilter.fromJson(MapFilter.none().toJson()), MapFilter.none());
        expect(
          MapFilter.fromJson(MapFilter(hideNoActivity: true).toJson()),
          MapFilter(hideNoActivity: true),
        );
      },
    );

    test('S03-6 AC12: the JSON lists names in their enum order', () {
      // S05-2 AC9 (2026-12-05): the text gains `onlyWithWork` after the
      // four keys, which keep their names and values (D6).
      expect(
        MapFilter(
          hiddenActivities: [Activity.census, Activity.habitatControl],
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.otherLine, MapFeatureType.gate],
          year: 2026,
        ).toJson(),
        '{"hiddenActivities":["habitatControl","census"],'
        '"hideNoActivity":true,"hiddenTypes":["gate","otherLine"],'
        '"year":2026,"onlyWithWork":true}',
      );
    });

    test('S03-6 AC12: unknown activity or type names are ignored', () {
      final filter = MapFilter.fromJson(
        '{"hiddenActivities":["census","grazing",7,null],'
        '"hideNoActivity":false,"hiddenTypes":["gate","pond"],"year":2026}',
      );
      expect(filter.hiddenActivities, {Activity.census});
      expect(filter.hiddenTypes, {MapFeatureType.gate});
      expect(filter.year, 2026);
    });

    test('S03-6 AC12: a year that isn\'t 4 digits gives any year', () {
      for (final year in [
        '999',
        '10000',
        '-2026',
        '"2026"',
        '2026.5',
        'null',
        'true',
      ]) {
        expect(MapFilter.fromJson('{"year":$year}').year, isNull, reason: year);
      }
      expect(MapFilter.fromJson('{"year":1000}').year, 1000);
      expect(MapFilter.fromJson('{"year":9999}').year, 9999);
    });

    test(
      'S03-6 AC12: invalid JSON gives the default filter and never throws',
      () {
        for (final text in [
          null,
          '',
          'not json',
          '{"hiddenActivities":',
          '[]',
          '42',
          'null',
          '{"hiddenActivities":"census","hiddenTypes":{"gate":true},'
              '"hideNoActivity":"yes"}',
        ]) {
          final filter = MapFilter.fromJson(text);
          expect(filter, MapFilter.none(), reason: text);
          expect(filter.isDefault, isTrue, reason: text);
        }
      },
    );

    test('S03-6 AC12: the default hides nothing and shows any year', () {
      final filter = MapFilter.none();
      expect(filter.hiddenActivities, isEmpty);
      expect(filter.hideNoActivity, isFalse);
      expect(filter.hiddenTypes, isEmpty);
      expect(filter.year, isNull);
      expect(filter.isDefault, isTrue);
      expect(MapFilter(year: 2026).isDefault, isFalse);
      expect(MapFilter(hideNoActivity: true).isDefault, isFalse);
    });
  });

  group('S03-6 AC13: cameraTarget', () {
    final boundary = AreaGeometry([
      AreaPart(box(30, 30.01, -98, -97.99)),
      AreaPart(box(30, 30.01, -97.98, -97.97)),
    ]);

    test('S03-6 AC13: with a boundary, its bounds over all its parts', () {
      final target = cameraTarget(boundary, [
        feature(
          'far',
          MapFeatureType.feeder,
          geometry: PointGeometry(p(31, -99)),
        ),
      ])!;
      expect(target.southWest, p(30, -98));
      expect(target.northEast, p(30.01, -97.97));
    });

    test(
      'S03-6 AC13: with no boundary, the bounds of the visible features',
      () {
        final target = cameraTarget(null, [
          feature(
            'a',
            MapFeatureType.feeder,
            geometry: PointGeometry(p(30.001, -97.999)),
          ),
          feature(
            'b',
            MapFeatureType.foodPlot,
            geometry: AreaGeometry.ring(box(30.002, 30.004, -97.998, -97.990)),
          ),
          unreadable,
        ])!;
        expect(target.southWest, p(30.001, -97.999));
        expect(target.northEast, p(30.004, -97.990));
      },
    );

    test('S03-6 AC13: with no boundary and nothing visible, null', () {
      expect(cameraTarget(null, const []), isNull);
      expect(cameraTarget(null, [unreadable]), isNull);
    });

    test('S03-6 AC13: one point gives bounds of zero size', () {
      final target = cameraTarget(null, [
        feature(
          'a',
          MapFeatureType.feeder,
          geometry: PointGeometry(p(30.751024, -98.675413)),
        ),
      ])!;
      expect(target.southWest, p(30.751024, -98.675413));
      expect(target.northEast, target.southWest);
      expect(target.isPoint, isTrue);
    });
  });

  group('S05-2 AC9: "Only features with work logged" (onlyWithWork)', () {
    test('S05-2 AC9: on by default, in the default filter and in a new '
        'one', () {
      expect(MapFilter.none().onlyWithWork, isTrue);
      expect(MapFilter(year: 2026).onlyWithWork, isTrue);
      expect(MapFilter.none().isDefault, isTrue);
      expect(MapFilter(onlyWithWork: false).isDefault, isFalse);
      expect(MapFilter(onlyWithWork: false), isNot(MapFilter.none()));
    });

    test('S05-2 AC9: written as onlyWithWork, a JSON boolean, every time, '
        'after the four existing keys', () {
      expect(
        MapFilter.none().toJson(),
        '{"hiddenActivities":[],"hideNoActivity":false,"hiddenTypes":[],'
        '"year":null,"onlyWithWork":true}',
      );
      expect(
        MapFilter(year: 2023, onlyWithWork: false).toJson(),
        '{"hiddenActivities":[],"hideNoActivity":false,"hiddenTypes":[],'
        '"year":2023,"onlyWithWork":false}',
      );
      final keys = (jsonDecode(MapFilter.none().toJson()) as Map).keys;
      expect(keys, [
        'hiddenActivities',
        'hideNoActivity',
        'hiddenTypes',
        'year',
        'onlyWithWork',
      ]);
    });

    test('S05-2 AC9: only false reads as off; a missing key or any other '
        'value reads as on, and reading never throws', () {
      expect(
        MapFilter.fromJson('{"year":2023,"onlyWithWork":false}').onlyWithWork,
        isFalse,
      );
      for (final value in [
        'true',
        'null',
        '0',
        '"false"',
        '"no"',
        '[]',
        '{}',
        '[false]',
      ]) {
        expect(
          MapFilter.fromJson('{"onlyWithWork":$value}').onlyWithWork,
          isTrue,
          reason: value,
        );
      }
      expect(MapFilter.fromJson('{"year":2023}').onlyWithWork, isTrue);
      expect(MapFilter.fromJson('{').onlyWithWork, isTrue);
      expect(MapFilter.fromJson(null).onlyWithWork, isTrue);
    });

    test('S05-2 AC9 (D6): v0.4.0\'s text reads as the same filter with the '
        'switch on, and the new text without onlyWithWork has the same '
        'four keys and values', () {
      const v040 =
          '{"hiddenActivities":["census"],"hideNoActivity":true,'
          '"hiddenTypes":["gate"],"year":2026}';
      final filter = MapFilter.fromJson(v040);
      expect(
        filter,
        MapFilter(
          hiddenActivities: [Activity.census],
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.gate],
          year: 2026,
          onlyWithWork: true,
        ),
      );
      final written = jsonDecode(filter.toJson()) as Map<String, Object?>;
      expect(written.remove('onlyWithWork'), true);
      expect(written, jsonDecode(v040));
      expect(jsonEncode(written), v040);
    });

    test('S05-2 AC9: equality and the hash take it into account; the text '
        'reads back as the same filter', () {
      final on = MapFilter(year: 2023);
      final off = MapFilter(year: 2023, onlyWithWork: false);
      expect(on, isNot(off));
      expect(off, MapFilter(year: 2023, onlyWithWork: false));
      expect(off.hashCode, MapFilter(year: 2023, onlyWithWork: false).hashCode);
      expect(MapFilter.fromJson(off.toJson()), off);
      expect(MapFilter.fromJson(on.toJson()), on);
    });

    test('S05-2 AC9: hidesByYear is false when the switch is off, and the '
        'map then shows a feature with no work that year', () {
      final feeder = feature('feeder', MapFeatureType.feeder);
      const years = {
        'feeder': {2025},
      };
      final on = MapFilter(year: 2026);
      final off = MapFilter(year: 2026, onlyWithWork: false);
      expect(on.hidesByYear(feeder, years), isTrue);
      expect(off.hidesByYear(feeder, years), isFalse);
      expect(visibleFeatures([feeder], on, years), isEmpty);
      expect(visibleFeatures([feeder], off, years), [feeder]);
    });

    test('S05-2 AC9: every "with" keeps the switch, and withOnlyWithWork '
        'changes only it', () {
      final off = MapFilter(year: 2026, onlyWithWork: false);
      expect(
        off.withActivity(Activity.census, shown: false).onlyWithWork,
        isFalse,
      );
      expect(off.withActivity(null, shown: false).onlyWithWork, isFalse);
      expect(
        off.withType(MapFeatureType.gate, shown: false).onlyWithWork,
        isFalse,
      );
      expect(off.withYear(2020).onlyWithWork, isFalse);
      expect(off.withOnlyWithWork(true), MapFilter(year: 2026));
      expect(MapFilter(year: 2026).withOnlyWithWork(false), off);
    });
  });

  group('S05-2 AC8: "Show" by design 6.3\'s table', () {
    final feeder = feature(
      'feeder',
      MapFeatureType.feeder,
      activity: Activity.supplementalFood,
    );
    final hiding = MapFilter(
      hiddenActivities: [Activity.supplementalFood, Activity.census],
      hiddenTypes: [MapFeatureType.feeder, MapFeatureType.gate],
    );
    final rest = MapFilter(
      hiddenActivities: [Activity.census],
      hiddenTypes: [MapFeatureType.gate],
    );

    test('S05-2 AC8: any year, on today\'s map: the activity and type are '
        'shown again and nothing more', () {
      expect(
        hiding.showingOverTime(
          feeder,
          thereInYear: false,
          onTodaysMap: true,
          lastYearThere: 2026,
          workYears: const {},
        ),
        rest,
      );
    });

    test('S05-2 AC8: any year, not on today\'s map (taken down): the year '
        'becomes the last year it was there, the switch staying on with '
        'work logged in it', () {
      expect(
        hiding.showingOverTime(
          feeder,
          thereInYear: false,
          onTodaysMap: false,
          lastYearThere: 2024,
          workYears: const {2023, 2024},
        ),
        rest.withYear(2024),
      );
    });

    test('S05-2 AC8: any year, not on today\'s map, no work logged in its '
        'last year: the year becomes that year and the switch goes off', () {
      expect(
        hiding.showingOverTime(
          feeder,
          thereInYear: false,
          onTodaysMap: false,
          lastYearThere: 2024,
          workYears: const {2023},
        ),
        rest.withYear(2024).withOnlyWithWork(false),
      );
    });

    test('S05-2 AC8: a year it was there, with work logged in it: the year '
        'stays (S04-38, O38)', () {
      expect(
        hiding
            .withYear(2023)
            .showingOverTime(
              feeder,
              thereInYear: true,
              onTodaysMap: true,
              lastYearThere: 2026,
              workYears: const {2023},
            ),
        rest.withYear(2023),
      );
    });

    test('S05-2 AC8: a year it was there, no work logged in it: the switch '
        'goes off and the year stays', () {
      expect(
        hiding
            .withYear(2023)
            .showingOverTime(
              feeder,
              thereInYear: true,
              onTodaysMap: true,
              lastYearThere: 2026,
              workYears: const {2022},
            ),
        rest.withYear(2023).withOnlyWithWork(false),
      );
    });

    test('S05-2 AC8: a year it was there, no work logged, the switch already '
        'off: the year stays and the switch stays off', () {
      expect(
        hiding
            .withYear(2023)
            .withOnlyWithWork(false)
            .showingOverTime(
              feeder,
              thereInYear: true,
              onTodaysMap: false,
              lastYearThere: 2024,
              workYears: const {},
            ),
        rest.withYear(2023).withOnlyWithWork(false),
      );
    });

    test('S05-2 AC8: a year it wasn\'t there, on today\'s map: the year '
        'becomes "Any year"', () {
      expect(
        hiding
            .withYear(2020)
            .showingOverTime(
              feeder,
              thereInYear: false,
              onTodaysMap: true,
              lastYearThere: 2026,
              workYears: const {2026},
            ),
        rest,
      );
    });

    test('S05-2 AC8: a year it wasn\'t there, not on today\'s map: the year '
        'becomes the last year it was there, and the switch goes off only '
        'with no work logged in that year', () {
      final under2020 = hiding.withYear(2020);
      expect(
        under2020.showingOverTime(
          feeder,
          thereInYear: false,
          onTodaysMap: false,
          lastYearThere: 2024,
          workYears: const {2024},
        ),
        rest.withYear(2024),
      );
      expect(
        under2020.showingOverTime(
          feeder,
          thereInYear: false,
          onTodaysMap: false,
          lastYearThere: 2024,
          workYears: const {2020},
        ),
        rest.withYear(2024).withOnlyWithWork(false),
      );
    });

    test('S05-2 AC8: the other hidden activities and types stay hidden, and '
        '"No activity" is shown again for a feature with none', () {
      final gate = feature('gate', MapFeatureType.gate);
      final filter = MapFilter(
        hiddenActivities: [Activity.census],
        hideNoActivity: true,
        hiddenTypes: [MapFeatureType.gate, MapFeatureType.feeder],
        year: 2023,
      );
      expect(
        filter.showingOverTime(
          gate,
          thereInYear: true,
          onTodaysMap: true,
          lastYearThere: 2026,
          workYears: const {2023},
        ),
        MapFilter(
          hiddenActivities: [Activity.census],
          hiddenTypes: [MapFeatureType.feeder],
          year: 2023,
        ),
      );
    });

    test('S05-2 AC8: a feature on no map at all (no last year) gets "Any '
        'year"', () {
      expect(
        hiding
            .withYear(2020)
            .showingOverTime(
              feeder,
              thereInYear: false,
              onTodaysMap: false,
              lastYearThere: null,
              workYears: const {},
            ),
        rest,
      );
    });

    test('S05-2 AC8: each result shows the feature: the year\'s part of the '
        'filter no longer hides it', () {
      const work = {
        'feeder': {2023},
      };
      for (final (filter, there, today, last) in [
        (hiding.withYear(2023), true, true, 2026),
        (hiding.withYear(2024), true, false, 2024),
        (hiding.withYear(2020), false, true, 2026),
        (hiding.withYear(2020), false, false, 2025),
        (hiding, false, false, 2022),
      ]) {
        final shown = filter.showingOverTime(
          feeder,
          thereInYear: there,
          onTodaysMap: today,
          lastYearThere: last,
          workYears: work['feeder']!,
        );
        expect(shown.shows(feeder), isTrue);
        expect(shown.hidesByYear(feeder, work), isFalse, reason: '$filter');
      }
    });
  });

  group('QA S05-2 (round 4): onlyWithWork and "Show" over time', () {
    final feeder = feature(
      'feeder',
      MapFeatureType.feeder,
      activity: Activity.supplementalFood,
    );

    test('QA S05-2 AC8: for every input, "Show" shows the feature: the year '
        'stays when it was there that year, becomes "Any year" when it is on '
        'today\'s map, else the last year it was there; the switch goes off '
        'only when the year shown has no work on it; the other filters '
        'stay', () {
      final base = MapFilter(
        hiddenActivities: [Activity.supplementalFood, Activity.census],
        hiddenTypes: [MapFeatureType.feeder, MapFeatureType.gate],
      );
      var cases = 0;
      for (final year in [null, 2020, 2023]) {
        for (final on in [true, false]) {
          for (final there in [true, false]) {
            for (final today in [true, false]) {
              for (final last in [null, 2022, 2023]) {
                for (final work in [
                  <int>{},
                  {2023},
                  {2020, 2022},
                ]) {
                  final filter = base.withYear(year).withOnlyWithWork(on);
                  final shown = filter.showingOverTime(
                    feeder,
                    thereInYear: there,
                    onTodaysMap: today,
                    lastYearThere: last,
                    workYears: work,
                  );
                  final reason = '$year $on $there $today $last $work';
                  expect(shown.shows(feeder), isTrue, reason: reason);
                  expect(shown.hiddenActivities, {
                    Activity.census,
                  }, reason: reason);
                  expect(shown.hiddenTypes, {
                    MapFeatureType.gate,
                  }, reason: reason);
                  final int? expectedYear;
                  if (year != null && there) {
                    expectedYear = year;
                  } else if (today || last == null) {
                    expectedYear = null;
                  } else {
                    expectedYear = last;
                  }
                  expect(shown.year, expectedYear, reason: reason);
                  final needsOff =
                      expectedYear != null &&
                      on &&
                      !work.contains(expectedYear);
                  expect(shown.onlyWithWork, on && !needsOff, reason: reason);
                  expect(
                    shown.hidesByYear(feeder, {'feeder': work}),
                    isFalse,
                    reason: reason,
                  );
                  cases++;
                }
              }
            }
          }
        }
      }
      expect(cases, 216);
    });

    test('QA S05-2 AC9 (D6): v0.4.0\'s default text reads as the default '
        'filter with the switch on, and today\'s default text less the '
        'switch is v0.4.0\'s', () {
      const v040Default =
          '{"hiddenActivities":[],"hideNoActivity":false,"hiddenTypes":[],'
          '"year":null}';
      final filter = MapFilter.fromJson(v040Default);
      expect(filter, MapFilter.none());
      expect(filter.isDefault, isTrue);
      final written = jsonDecode(filter.toJson()) as Map<String, Object?>;
      expect(written.remove('onlyWithWork'), isTrue);
      expect(jsonEncode(written), v040Default);
    });

    test('QA S05-2 AC9: the switch reads back whatever the other keys hold, '
        'including keys a later version adds and keys in another order', () {
      expect(
        MapFilter.fromJson(
          '{"onlyWithWork":false,"year":2023,"zoom":15,'
          '"hiddenTypes":["gate"]}',
        ),
        MapFilter(
          hiddenTypes: [MapFeatureType.gate],
          year: 2023,
          onlyWithWork: false,
        ),
      );
      expect(
        MapFilter.fromJson('{"onlyWithWork":false}').toJson(),
        '{"hiddenActivities":[],"hideNoActivity":false,"hiddenTypes":[],'
        '"year":null,"onlyWithWork":false}',
      );
    });

    test('QA S05-2 AC9 (observation 28): "Any year" with the switch off '
        'hides nothing more than the default, yet isn\'t the default', () {
      final off = MapFilter(onlyWithWork: false);
      expect(off.isDefault, isFalse);
      expect(off.hidesByYear(feeder, const {}), isFalse);
      expect(MapFilter.none().hidesByYear(feeder, const {}), isFalse);
      expect(
        visibleFeatures([feeder], off, const {}),
        visibleFeatures([feeder], MapFilter.none(), const {}),
      );
    });
  });
}
