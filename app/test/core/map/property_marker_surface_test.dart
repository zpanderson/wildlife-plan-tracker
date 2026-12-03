// S04-4 AC4 and AC8 on the real surface (flutter_map) with a fake tile
// source: the property marker is drawn above lines and below points and
// takes no taps; "Go to my location"'s dot takes no taps either
// (carried-over item 25).
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/property_marker.dart';

import 'flutter_map_surface_test.dart'
    show Harness, centre, expectNear, mapCentre;

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

/// The marker, at the map's center.
final marker = SceneProperty(
  propertyId: 'home',
  name: 'Home Ranch',
  point: centre,
  approximate: true,
);

/// A fence along the center's latitude, through the marker.
final fence = MapFeatureInfo(
  id: 'fence',
  type: MapFeatureType.fence,
  name: 'Fence',
  geometry: LineGeometry([p(30.0, -98.002), p(30.0, -97.998)]),
);

/// A feeder at the center, under the marker.
final feeder = MapFeatureInfo(
  id: 'feeder',
  type: MapFeatureType.feeder,
  name: 'Feeder 1',
  activity: Activity.supplementalFood,
  geometry: PointGeometry(centre),
);

MapScene sceneWith(List<MapFeatureInfo> features) => buildMapScene(
  features,
  null,
  MapFilter.none(),
  null,
  properties: [marker],
  choices: SymbolChoices.none,
);

/// A single tap, then the double-tap wait.
Future<void> tapAndWait(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

void main() {
  group('S04-4 AC4: the property marker on the real surface', () {
    testWidgets('S04-4 AC4: it is drawn at its point, above lines and below '
        'feature points', (tester) async {
      final harness = Harness(scene: sceneWith([fence, feeder]));
      await harness.pump(tester);
      final drawn = find.byType(PropertyMarker);
      expect(drawn, findsOneWidget);
      expect(
        (tester.getCenter(drawn) - mapCentre(tester)).distance,
        lessThan(1),
      );

      // The map's layers in paint order: the lines', the marker's, then
      // the points'.
      final layers = tester
          .widgetList(
            find.byWidgetPredicate(
              (w) => w is PolylineLayer || w is MarkerLayer,
            ),
          )
          .toList();
      int indexOf(bool Function(Widget) test) => layers.indexWhere(test);
      final lines = indexOf((w) => w is PolylineLayer);
      bool holds(Widget w, String key) =>
          w is MarkerLayer && w.markers.any((m) => m.key == ValueKey(key));
      final property = indexOf((w) => holds(w, 'property-home'));
      final points = indexOf((w) => holds(w, 'point-feeder'));
      expect(lines, isNonNegative);
      expect(property, greaterThan(lines));
      expect(points, greaterThan(property));
    });

    testWidgets('S04-4 AC4: it takes no taps: a tap and a long-press on it '
        'reach the map, at its point', (tester) async {
      final harness = Harness(scene: sceneWith(const []));
      await harness.pump(tester);
      final at = tester.getCenter(find.byType(PropertyMarker));

      await tapAndWait(tester, at);
      expect(harness.calls.taps, hasLength(1));
      expectNear(harness.calls.taps.single, centre);

      await tester.longPressAt(at);
      await tester.pumpAndSettle();
      expect(harness.calls.longPresses, hasLength(1));
      expectNear(harness.calls.longPresses.single, centre);
      expect(harness.calls.featureTaps, isEmpty);

      // Nothing under the marker listens: it is wrapped in IgnorePointer.
      expect(
        find.ancestor(
          of: find.byType(PropertyMarker),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );
    });

    testWidgets('S04-4 AC4: a tap on it over a line or a point reaches the '
        'line or the point', (tester) async {
      final harness = Harness(scene: sceneWith([fence]));
      await harness.pump(tester);
      final at = tester.getCenter(find.byType(PropertyMarker));
      await tapAndWait(tester, at);
      expect(harness.calls.featureTaps, ['fence']);

      harness.scene = sceneWith([fence, feeder]);
      await tester.pumpWidget(harness.build());
      await tester.pumpAndSettle();
      await tapAndWait(tester, at);
      expect(harness.calls.featureTaps, ['fence', 'feeder']);
      expect(harness.calls.taps, isEmpty);
    });

    testWidgets('S04-4 AC4: a screen reader hears "Property location" and '
        'the property\'s name', (tester) async {
      final semantics = tester.ensureSemantics();
      final harness = Harness(scene: sceneWith(const []));
      await harness.pump(tester);
      expect(
        find.bySemanticsLabel(RegExp('Property location, Home Ranch')),
        findsOneWidget,
      );
      semantics.dispose();
    });
  });

  group('S04-4 AC8 (carried-over item 25): the my-location dot', () {
    testWidgets('S04-4 AC8: a tap on the dot over a point reaches the point, '
        'as a tap beside the dot does; the dot takes no taps', (tester) async {
      final harness = Harness(
        scene: buildMapScene(
          [feeder],
          null,
          MapFilter.none(),
          null,
          choices: SymbolChoices.none,
        ).withMyLocation(centre),
      );
      await harness.pump(tester);
      final dot = find.byKey(const ValueKey('my-location'));
      expect(dot, findsOneWidget);
      final at = tester.getCenter(dot);
      expect((at - mapCentre(tester)).distance, lessThan(1));

      await tapAndWait(tester, at);
      expect(harness.calls.featureTaps, ['feeder']);
      // Beside the dot, still on the point's 48 dp target.
      await tapAndWait(tester, at + const Offset(14, 0));
      expect(harness.calls.featureTaps, ['feeder', 'feeder']);
      expect(harness.calls.taps, isEmpty);
    });

    testWidgets('S04-4 AC8: a tap on the dot with nothing under it reaches '
        'the map', (tester) async {
      final harness = Harness(scene: MapScene.empty.withMyLocation(centre));
      await harness.pump(tester);
      await tapAndWait(
        tester,
        tester.getCenter(find.byKey(const ValueKey('my-location'))),
      );
      expect(harness.calls.taps, hasLength(1));
      expectNear(harness.calls.taps.single, centre);
    });
  });
}
