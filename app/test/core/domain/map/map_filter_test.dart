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
      expect(
        MapFilter(
          hiddenActivities: [Activity.census, Activity.habitatControl],
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.otherLine, MapFeatureType.gate],
          year: 2026,
        ).toJson(),
        '{"hiddenActivities":["habitatControl","census"],'
        '"hideNoActivity":true,"hiddenTypes":["gate","otherLine"],'
        '"year":2026}',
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
}
