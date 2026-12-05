// S04-13 on the real surface (flutter_map 8.3.2) with a fake tile source
// (blank tiles, no network): the overview's labeled property markers, taps
// on them, the selected marker, reference lines and a fit's deepest zoom.
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart' show darkTheme, lightTheme;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/map/map_symbol_icon.dart';
import 'package:wildlife_plan_tracker/core/map/property_marker.dart';

import '../../support/fake_map_surface.dart';

final center = GeoPoint(31.0, -99.0);

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

/// A labeled marker for one property, as `buildOverviewScene` makes it.
SceneProperty single(
  String id,
  String name,
  GeoPoint point, {
  bool selected = false,
}) => SceneProperty(
  propertyId: id,
  name: name,
  point: point,
  approximate: false,
  memberIds: [id],
  label: name,
  selected: selected,
);

/// A labeled marker for several properties, [ids] the anchor first.
SceneProperty several(List<String> ids, GeoPoint point) => SceneProperty(
  propertyId: ids.first,
  name: 'Anchor ${ids.first}',
  point: point,
  approximate: false,
  memberIds: ids,
  label: propertyCountLabel(ids.length),
);

/// Records the surface's callbacks.
class Calls {
  final taps = <GeoPoint>[];
  final longPresses = <GeoPoint>[];
  final featureTaps = <String>[];
  final propertyTaps = <String>[];
}

class Harness {
  Harness({
    required this.scene,
    this.propertyTap = true,
    this.featureTap = false,
    this.theme,
  });

  final tiles = FakeTileSource();
  final controller = MapSurfaceController();
  final calls = Calls();
  final layer = diskBaseLayers().defaultLayer;
  MapScene scene;
  bool propertyTap;
  bool featureTap;
  ThemeData? theme;

  Widget build() => ProviderScope(
    overrides: [tileSourceProvider.overrideWithValue(tiles)],
    child: MaterialApp(
      theme: theme,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 400,
            height: 600,
            child: MapSurface(
              layer: layer,
              scene: scene,
              controller: controller,
              onTap: calls.taps.add,
              onLongPress: calls.longPresses.add,
              onFeatureTap: featureTap ? calls.featureTaps.add : null,
              onPropertyTap: propertyTap ? calls.propertyTaps.add : null,
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> pump(WidgetTester tester, {double zoom = 12}) async {
    controller.move(CenterOn(center, zoom));
    await tester.pumpWidget(build());
    await tester.pumpAndSettle();
  }
}

/// The global position of [point] on the map on screen.
Offset screenOf(WidgetTester tester, GeoPoint point) {
  final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
  final local = map.mapController!.camera.latLngToScreenOffset(
    LatLng(point.latitude, point.longitude),
  );
  return tester.getTopLeft(find.byType(FlutterMap)) + local;
}

Finder markerBox(String id) => find.byKey(ValueKey('property-$id'));

Finder discOf(String id) =>
    find.descendant(of: markerBox(id), matching: find.byType(PropertyMarker));

/// The rectangle of [id]'s marker box: the labeled marker's.
Rect boxOf(WidgetTester tester, String id) => tester.getRect(
  find.descendant(
    of: markerBox(id),
    matching: find.byType(LabeledPropertyMarker),
  ),
);

/// A single tap, then the double-tap wait.
Future<void> tapAndWait(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

Future<void> doubleTapAt(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 80));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

/// The border width of the disc in [id]'s marker.
double outlineOf(WidgetTester tester, String id) {
  final container = tester.widget<Container>(
    find.descendant(of: discOf(id), matching: find.byType(Container)).first,
  );
  final decoration = container.decoration! as BoxDecoration;
  return (decoration.border! as Border).top.width;
}

void main() {
  group('S04-13 AC1: a labeled marker', () {
    testWidgets('S04-13 AC1: it draws the house on its white disc, 32 dp, '
        'with the label under it: one line, white on a dark pill', (
      tester,
    ) async {
      final harness = Harness(
        scene: MapScene(properties: [single('a', 'Hilltop Ranch', center)]),
      );
      await harness.pump(tester);

      final disc = discOf('a');
      expect(disc, findsOneWidget);
      expect(tester.getSize(disc), const Size(32, 32));
      final decoration =
          tester
                  .widget<Container>(
                    find
                        .descendant(of: disc, matching: find.byType(Container))
                        .first,
                  )
                  .decoration!
              as BoxDecoration;
      expect(decoration.color, const Color(0xFFFFFFFF));
      expect(decoration.shape, BoxShape.circle);
      final icon = tester.widget<MapSymbolIcon>(
        find.descendant(of: disc, matching: find.byType(MapSymbolIcon)),
      );
      expect(icon.picture, propertyMarkerPicture);

      // The label, under the disc and inside the 96 by 56 box.
      final label = find.descendant(
        of: markerBox('a'),
        matching: find.text('Hilltop Ranch'),
      );
      expect(label, findsOneWidget);
      final text = tester.widget<Text>(label);
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(text.style!.color, const Color(0xFFFFFFFF));
      final box = boxOf(tester, 'a');
      expect(box.size, const Size(overviewMarkerWidth, overviewMarkerHeight));
      expect(
        tester.getRect(label).top,
        greaterThanOrEqualTo(tester.getRect(disc).bottom),
      );
      expect(box.contains(tester.getRect(label).center), isTrue);
      expect(tester.getRect(label).bottom, lessThanOrEqualTo(box.bottom));

      // The pill behind it: a dark color, so white reads on it.
      final pill = tester.widget<Container>(
        find.ancestor(of: label, matching: find.byType(Container)).first,
      );
      final pillColor = (pill.decoration! as BoxDecoration).color!;
      expect(pillColor, const Color(propertyLabelBackground));
      expect(pillColor.computeLuminance(), lessThan(0.05));
      expect(pillColor.a, greaterThan(0.7));
    });

    testWidgets('S04-13 AC1: a long name is ellipsized on one line inside '
        'the box', (tester) async {
      const name =
          'The Very Long Name of a Ranch on the Edwards Plateau Near Junction';
      final harness = Harness(
        scene: MapScene(properties: [single('a', name, center)]),
      );
      await harness.pump(tester);
      final label = find.text(name);
      final paragraph = tester.renderObject<RenderParagraph>(label);
      expect(paragraph.didExceedMaxLines, isTrue);
      final box = boxOf(tester, 'a');
      final rect = tester.getRect(label);
      expect(rect.left, greaterThanOrEqualTo(box.left));
      expect(rect.right, lessThanOrEqualTo(box.right));
      expect(rect.bottom, lessThanOrEqualTo(box.bottom));
    });

    testWidgets('S04-13 AC1: at the largest text size the label stays one '
        'line inside the box', (tester) async {
      final harness = Harness(
        scene: MapScene(
          properties: [
            several(['a', 'b', 'c'], center),
          ],
        ),
      );
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await harness.pump(tester);
      final label = find.text('3 properties');
      final box = boxOf(tester, 'a');
      expect(tester.getRect(label).bottom, lessThanOrEqualTo(box.bottom));
      expect(tester.getRect(label).top, greaterThanOrEqualTo(box.top + 32));
      expect(tester.takeException(), isNull);
    });

    testWidgets('S04-13 AC1: for several members the disc shows the count '
        'instead of the house, and the label says how many', (tester) async {
      final harness = Harness(
        scene: MapScene(
          properties: [
            several(['a', 'b', 'c'], center),
            several([for (var i = 0; i < 50; i++) 'p$i'], p(31.2, -98.8)),
          ],
        ),
      );
      await harness.pump(tester, zoom: 8);
      for (final (id, count) in [('a', 3), ('p0', 50)]) {
        final disc = discOf(id);
        expect(
          find.descendant(of: disc, matching: find.byType(MapSymbolIcon)),
          findsNothing,
        );
        expect(
          find.descendant(of: disc, matching: find.text('$count')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: markerBox(id),
            matching: find.text('$count properties'),
          ),
          findsOneWidget,
        );
        // The count stays inside the disc.
        final countRect = tester.getRect(
          find.descendant(of: disc, matching: find.text('$count')),
        );
        final discRect = tester.getRect(disc);
        expect(discRect.contains(countRect.topLeft), isTrue);
        expect(discRect.contains(countRect.bottomRight), isTrue);
      }
    });

    for (final zoom in [8.0, 12.0]) {
      testWidgets('S04-13 AC1: the disc\'s center is on the point at zoom '
          '${zoom.toInt()}, with the label below it', (tester) async {
        // Off the camera's center, so the projection is checked too.
        final at = p(31.02, -98.97);
        final harness = Harness(
          scene: MapScene(properties: [single('a', 'Hilltop Ranch', at)]),
        );
        await harness.pump(tester, zoom: zoom);
        final point = screenOf(tester, at);
        expect((tester.getCenter(discOf('a')) - point).distance, lessThan(0.5));
        // The box is not centered on the point: the label hangs below.
        final box = boxOf(tester, 'a');
        expect(box.top, closeTo(point.dy - 16, 0.5));
        expect(box.center.dx, closeTo(point.dx, 0.5));
      });
    }

    testWidgets('S04-13 AC1: with no label, as on the property\'s own map, '
        'the marker is drawn as in v0.3.1: the 32 dp disc with the house '
        'centered on the point, no label, and no taps', (tester) async {
      final harness = Harness(
        scene: MapScene(
          properties: [
            SceneProperty(
              propertyId: 'home',
              name: 'Home Ranch',
              point: center,
              approximate: true,
            ),
          ],
        ),
        propertyTap: false,
      );
      await harness.pump(tester);
      final layer = tester.widget<MarkerLayer>(
        find.ancestor(
          of: markerBox('home'),
          matching: find.byType(MarkerLayer),
        ),
      );
      final marker = layer.markers.single;
      expect(marker.width, pointDiscDiameter);
      expect(marker.height, pointDiscDiameter);
      expect(marker.alignment, isNull);
      expect(find.byType(LabeledPropertyMarker), findsNothing);
      expect(find.byType(Text), findsOneWidget); // The map's credit only.
      expect(
        (tester.getCenter(discOf('home')) - screenOf(tester, center)).distance,
        lessThan(0.5),
      );
      expect(
        tester
            .widget<MapSymbolIcon>(
              find.descendant(
                of: discOf('home'),
                matching: find.byType(MapSymbolIcon),
              ),
            )
            .picture,
        propertyMarkerPicture,
      );
      expect(outlineOf(tester, 'home'), pointOutlineWidth);
    });
  });

  group('S04-13 AC2: a tap on a marker', () {
    testWidgets('S04-13 AC2: a tap anywhere in the marker\'s box reports '
        'the anchor\'s id, and nothing else', (tester) async {
      final harness = Harness(
        scene: MapScene(
          properties: [
            several(['a', 'b', 'c'], center),
          ],
        ),
      );
      await harness.pump(tester);
      final box = boxOf(tester, 'a');
      final spots = [
        tester.getCenter(discOf('a')),
        tester.getCenter(find.text('3 properties')),
        box.topLeft + const Offset(1, 1),
        box.topRight + const Offset(-1, 1),
        box.bottomLeft + const Offset(1, -1),
        box.bottomRight + const Offset(-1, -1),
      ];
      for (final spot in spots) {
        await tapAndWait(tester, spot);
      }
      expect(harness.calls.propertyTaps, List.filled(spots.length, 'a'));
      expect(harness.calls.taps, isEmpty);
      expect(harness.calls.longPresses, isEmpty);
    });

    testWidgets('S04-13 AC2: a tap just outside the box reaches the map', (
      tester,
    ) async {
      final harness = Harness(
        scene: MapScene(properties: [single('a', 'Hilltop Ranch', center)]),
      );
      await harness.pump(tester);
      final box = boxOf(tester, 'a');
      await tapAndWait(tester, box.centerLeft - const Offset(2, 0));
      await tapAndWait(tester, box.bottomCenter + const Offset(0, 2));
      expect(harness.calls.propertyTaps, isEmpty);
      expect(harness.calls.taps, hasLength(2));
    });

    testWidgets('S04-13 AC2: the tap waits to see whether a second tap '
        'follows', (tester) async {
      final harness = Harness(
        scene: MapScene(properties: [single('a', 'Hilltop Ranch', center)]),
      );
      await harness.pump(tester);
      await tester.tapAt(tester.getCenter(discOf('a')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(harness.calls.propertyTaps, isEmpty);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(harness.calls.propertyTaps, ['a']);
    });

    testWidgets('S04-13 AC2: a double tap on it zooms one level and reports '
        'nothing', (tester) async {
      final harness = Harness(
        scene: MapScene(
          properties: [
            several(['a', 'b'], center),
          ],
        ),
      );
      await harness.pump(tester);
      await doubleTapAt(tester, tester.getCenter(find.text('2 properties')));
      expect(harness.controller.zoom, 13);
      expect(harness.calls.propertyTaps, isEmpty);
      expect(harness.calls.taps, isEmpty);
    });

    testWidgets('S04-13 AC2: a long-press on it reaches the map, at its '
        'position', (tester) async {
      final harness = Harness(
        scene: MapScene(properties: [single('a', 'Hilltop Ranch', center)]),
      );
      await harness.pump(tester);
      await tester.longPressAt(tester.getCenter(discOf('a')));
      await tester.pumpAndSettle();
      expect(harness.calls.longPresses, hasLength(1));
      expect(harness.calls.longPresses.single.latitude, closeTo(31.0, 1e-4));
      expect(harness.calls.longPresses.single.longitude, closeTo(-99.0, 1e-4));
      expect(harness.calls.propertyTaps, isEmpty);
    });

    testWidgets('S04-13 AC2: without onPropertyTap a tap on a labeled '
        'marker reaches the map, and the marker ignores the pointer', (
      tester,
    ) async {
      final harness = Harness(
        scene: MapScene(properties: [single('a', 'Hilltop Ranch', center)]),
        propertyTap: false,
      );
      await harness.pump(tester);
      await tapAndWait(tester, tester.getCenter(discOf('a')));
      expect(harness.calls.taps, hasLength(1));
      expect(harness.calls.taps.single.latitude, closeTo(31.0, 1e-4));
      expect(
        find.ancestor(
          of: find.byType(LabeledPropertyMarker),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );
    });

    testWidgets('S04-13 AC2: with onPropertyTap, an unlabeled marker (a '
        'property\'s own map) reports its id from its 48 dp target', (
      tester,
    ) async {
      final harness = Harness(
        scene: MapScene(
          properties: [
            SceneProperty(
              propertyId: 'home',
              name: 'Home Ranch',
              point: center,
              approximate: false,
            ),
          ],
        ),
      );
      await harness.pump(tester);
      final at = tester.getCenter(discOf('home'));
      await tapAndWait(tester, at + const Offset(22, 22));
      expect(harness.calls.propertyTaps, ['home']);
      await tapAndWait(tester, at + const Offset(26, 0));
      expect(harness.calls.taps, hasLength(1));
    });

    testWidgets('S04-13 AC2: a feature point drawn above a marker still '
        'takes the tap on it', (tester) async {
      final feeder = buildMapScene(
        [
          MapFeatureInfo(
            id: 'feeder',
            type: MapFeatureType.feeder,
            name: 'Feeder 1',
            activity: Activity.supplementalFood,
            geometry: PointGeometry(center),
          ),
        ],
        null,
        MapFilter.none(),
        null,
        choices: SymbolChoices.none,
      );
      final harness = Harness(
        scene: MapScene(
          properties: [single('a', 'Hilltop Ranch', center)],
          points: feeder.points,
        ),
        featureTap: true,
      );
      await harness.pump(tester);
      await tapAndWait(tester, screenOf(tester, center));
      expect(harness.calls.featureTaps, ['feeder']);
      expect(harness.calls.propertyTaps, isEmpty);
      // The label, below the point's target, is still the marker's.
      await tapAndWait(tester, tester.getCenter(find.text('Hilltop Ranch')));
      expect(harness.calls.propertyTaps, ['a']);
    });
  });

  group('S04-13 AC3: touch target and screen reader', () {
    testWidgets('S04-13 AC3: the touch target is at least 48 dp each way', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final harness = Harness(
        scene: MapScene(properties: [single('a', 'Hilltop Ranch', center)]),
      );
      await harness.pump(tester);
      final box = boxOf(tester, 'a');
      expect(box.width, greaterThanOrEqualTo(48));
      expect(box.height, greaterThanOrEqualTo(48));
      final node = tester.getSemantics(find.byType(LabeledPropertyMarker));
      expect(node.rect.width, greaterThanOrEqualTo(48));
      expect(node.rect.height, greaterThanOrEqualTo(48));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });

    for (final (name, scene, anchor) in [
      (
        'Hilltop Ranch',
        MapScene(properties: [single('a', 'Hilltop Ranch', center)]),
        'a',
      ),
      (
        '3 properties',
        MapScene(
          properties: [
            several(['b', 'c', 'd'], center),
          ],
        ),
        'b',
      ),
    ]) {
      testWidgets('S04-13 AC3: a screen reader hears a button named '
          '"$name" whose action is the tap', (tester) async {
        final semantics = tester.ensureSemantics();
        final harness = Harness(scene: scene);
        await harness.pump(tester);
        final finder = find.byType(LabeledPropertyMarker);
        expect(
          tester.getSemantics(finder),
          matchesSemantics(label: name, isButton: true, hasTapAction: true),
        );
        tester.semantics.tap(find.semantics.byLabel(name));
        await tester.pumpAndSettle();
        expect(harness.calls.propertyTaps, [anchor]);
        expect(harness.calls.taps, isEmpty);
        semantics.dispose();
      });
    }

    testWidgets('S04-13 AC3: without onPropertyTap the marker is not a '
        'button', (tester) async {
      final semantics = tester.ensureSemantics();
      final harness = Harness(
        scene: MapScene(properties: [single('a', 'Hilltop Ranch', center)]),
        propertyTap: false,
      );
      await harness.pump(tester);
      expect(
        tester.getSemantics(find.byType(LabeledPropertyMarker)),
        matchesSemantics(label: 'Hilltop Ranch'),
      );
      semantics.dispose();
    });
  });

  group('S04-13 AC4: the selected marker', () {
    testWidgets('S04-13 AC4: it has the selected feature points\' wider '
        'outline; the others the usual one', (tester) async {
      final markers = groupOverviewMarkers([
        PlacedProperty(
          id: 'a',
          name: 'Alpha Ranch',
          point: center,
          source: MapPointSource.placed,
        ),
        PlacedProperty(
          id: 'b',
          name: 'Bravo Ranch',
          point: p(31.0, -98.95),
          source: MapPointSource.placed,
        ),
      ], 12);
      final harness = Harness(
        scene: buildOverviewScene(markers, selection: 'a'),
      );
      await harness.pump(tester);
      expect(outlineOf(tester, 'a'), selectedPointOutlineWidth);
      expect(outlineOf(tester, 'b'), pointOutlineWidth);
      expect(selectedPointOutlineWidth, greaterThan(pointOutlineWidth));
      // Drawn last, in the scene's order: on top.
      final layer = tester.widget<MarkerLayer>(
        find.ancestor(of: markerBox('a'), matching: find.byType(MarkerLayer)),
      );
      expect(layer.markers.map((m) => m.key), [
        const ValueKey('property-b'),
        const ValueKey('property-a'),
      ]);
    });

    testWidgets('S04-13 AC4: where it overlaps another marker it is on '
        'top: painted after it and taking the tap', (tester) async {
      // Two markers the grouping would join, drawn as the scene says.
      final harness = Harness(
        scene: MapScene(
          properties: [
            single('other', 'Other Ranch', p(31.0, -99.0)),
            single('chosen', 'Chosen Ranch', p(31.0, -98.9995), selected: true),
          ],
        ),
      );
      await harness.pump(tester, zoom: 15);
      final other = boxOf(tester, 'other');
      final chosen = boxOf(tester, 'chosen');
      final overlap = other.intersect(chosen);
      expect(overlap.width, greaterThan(0));
      await tapAndWait(tester, overlap.center);
      expect(harness.calls.propertyTaps, ['chosen']);

      // Paint order: the chosen marker's render box comes after.
      final order = <String>[];
      void visit(Element element) {
        final key = element.widget.key;
        if (key case ValueKey<String>(:final value)
            when value.startsWith('property-')) {
          order.add(value);
        }
        element.visitChildElements(visit);
      }

      tester.element(find.byType(FlutterMap)).visitChildElements(visit);
      expect(order, ['property-other', 'property-chosen']);
    });
  });

  group('S04-13 AC5: reference lines', () {
    final outline = SceneReferenceLine(
      id: 'texas',
      rings: [
        [
          p(30.99, -99.01),
          p(30.99, -98.99),
          p(31.01, -98.99),
          p(30.99, -99.01),
        ],
      ],
    );

    // Changed on 2026-12-05 (S04-17 AC4, D32): reference lines are opaque,
    // white by default; S04-13 AC5's "white at about 60%" no longer holds.
    testWidgets('S04-13 AC5: they are drawn straight above the tiles and '
        'under every other layer, 1.5 dp wide, opaque white (S04-17 AC4)', (
      tester,
    ) async {
      const ring = [
        (29.995, -98.005),
        (29.995, -97.995),
        (30.005, -97.995),
        (30.005, -98.005),
      ];
      final own = buildMapScene(
        [
          MapFeatureInfo(
            id: 'plot',
            type: MapFeatureType.otherArea,
            name: 'Plot',
            activity: Activity.habitatControl,
            geometry: AreaGeometry.ring([
              for (final (lat, lng) in ring) p(lat + 1, lng - 1),
            ]),
          ),
          MapFeatureInfo(
            id: 'fence',
            type: MapFeatureType.fence,
            name: 'Fence',
            geometry: LineGeometry([p(31.0, -99.002), p(31.0, -98.998)]),
          ),
          MapFeatureInfo(
            id: 'feeder',
            type: MapFeatureType.feeder,
            name: 'Feeder',
            activity: Activity.supplementalFood,
            geometry: PointGeometry(p(31.001, -99.0)),
          ),
        ],
        AreaGeometry.ring([for (final (lat, lng) in ring) p(lat + 1, lng - 1)]),
        MapFilter.none(),
        null,
        choices: SymbolChoices.none,
      );
      final harness = Harness(
        scene: MapScene(
          reference: [outline],
          boundary: own.boundary,
          areas: own.areas,
          lines: own.lines,
          properties: [single('a', 'Hilltop Ranch', center)],
          points: own.points,
          handles: [SceneHandle(featureId: 'x', index: 0, point: center)],
          sketch: SceneSketch(
            points: [center, p(31.001, -99.001)],
            closed: false,
            strokeColor: 0xFF000000,
            strokeWidth: 2,
          ),
          myLocation: center,
        ),
      );
      await harness.pump(tester);
      final children = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .children;
      expect(children.first, isA<TileLayer>());
      final reference = children[1];
      expect(reference.key, const ValueKey('reference-layer'));
      // Every other drawn layer comes after it (the credit last).
      expect(children.length, greaterThan(7));
      expect(
        children.where((c) => c.key == const ValueKey('reference-layer')),
        hasLength(1),
      );

      final lines = tester
          .widget<PolylineLayer<String>>(
            find.descendant(
              of: find.byKey(const ValueKey('reference-layer')),
              matching: find.byType(PolylineLayer<String>),
            ),
          )
          .polylines;
      expect(lines, hasLength(1));
      expect(lines.single.points, hasLength(4));
      expect(lines.single.strokeWidth, 1.5);
      expect(lines.single.strokeWidth, referenceLineWidth);
      expect(lines.single.color, const Color(referenceLineColor));
      // Changed on 2026-12-05 (S04-17 AC4, D32): opaque, not 60%.
      expect(lines.single.color.a, 1.0);
      expect(lines.single.color.r, 1.0);
      expect(lines.single.color.g, 1.0);
      expect(lines.single.color.b, 1.0);
    });

    testWidgets('S04-13 AC5: a ring is drawn as one line through its points; '
        'each line and ring is its own line', (tester) async {
      final harness = Harness(
        scene: MapScene(
          reference: [
            outline,
            SceneReferenceLine(
              id: 'two',
              rings: [
                [p(31.1, -99.1), p(31.1, -99.0)],
                [p(31.2, -99.1), p(31.2, -99.0), p(31.3, -99.0)],
              ],
            ),
          ],
        ),
      );
      await harness.pump(tester, zoom: 9);
      final lines = tester
          .widget<PolylineLayer<String>>(find.byType(PolylineLayer<String>))
          .polylines;
      expect([for (final l in lines) l.points.length], [4, 2, 3]);
    });

    testWidgets('S04-13 AC5: they take no taps: a tap on one reaches the '
        'map, even with feature taps on', (tester) async {
      final harness = Harness(
        scene: MapScene(reference: [outline]),
        featureTap: true,
      );
      await harness.pump(tester, zoom: 15);
      // On the line along 30.99°N, below the center.
      final on = screenOf(tester, p(30.99, -99.0));
      await tapAndWait(tester, on);
      expect(harness.calls.taps, hasLength(1));
      expect(harness.calls.taps.single.latitude, closeTo(30.99, 1e-4));
      expect(harness.calls.featureTaps, isEmpty);
      expect(
        find.ancestor(
          of: find.byType(PolylineLayer<String>),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );
      await tester.longPressAt(on);
      await tester.pumpAndSettle();
      expect(harness.calls.longPresses, hasLength(1));
    });

    testWidgets('S04-13 AC5: with no reference lines no layer is added', (
      tester,
    ) async {
      final harness = Harness(
        scene: MapScene(properties: [single('a', 'Hilltop Ranch', center)]),
      );
      await harness.pump(tester);
      expect(find.byKey(const ValueKey('reference-layer')), findsNothing);
    });
  });

  group('S04-13 AC6: a fit\'s deepest zoom', () {
    // About 110 m across: an unlimited fit goes to the layer's deepest.
    final small = GeoBounds(
      southWest: p(31.0, -99.0),
      northEast: p(31.001, -98.999),
    );
    // About 110 km across: a fit stops near zoom 8.
    final large = GeoBounds(
      southWest: p(30.5, -99.5),
      northEast: p(31.5, -98.5),
    );
    final point = GeoBounds(southWest: center, northEast: center);

    Future<double> fitZoom(
      WidgetTester tester,
      CameraMove move, {
      bool beforeOnScreen = false,
    }) async {
      final harness = Harness(scene: MapScene());
      if (beforeOnScreen) {
        harness.controller.move(move);
        await tester.pumpWidget(harness.build());
        await tester.pumpAndSettle();
      } else {
        await harness.pump(tester, zoom: 5);
        harness.controller.move(move);
        await tester.pumpAndSettle();
      }
      return harness.controller.zoom!;
    }

    testWidgets('S04-13 AC6: a fit of a small area with a deepest zoom stops '
        'there; without one it goes deeper, as today', (tester) async {
      expect(await fitZoom(tester, FitToBounds(small, maxZoom: 12)), 12);
      final unlimited = await fitZoom(tester, FitToBounds(small));
      expect(unlimited, greaterThan(12));
      expect(
        await fitZoom(tester, FitToBounds(small, maxZoom: propertyZoom)),
        propertyZoom,
      );
    });

    testWidgets('S04-13 AC6: a deepest zoom deeper than the fit changes '
        'nothing', (tester) async {
      final unlimited = await fitZoom(tester, FitToBounds(large));
      expect(unlimited, lessThan(12));
      expect(
        await fitZoom(tester, FitToBounds(large, maxZoom: 15)),
        closeTo(unlimited, 1e-9),
      );
    });

    testWidgets('S04-13 AC6: a fit asked for before the map is on screen '
        'keeps its deepest zoom', (tester) async {
      expect(
        await fitZoom(
          tester,
          FitToBounds(small, maxZoom: 12),
          beforeOnScreen: true,
        ),
        12,
      );
      expect(
        await fitZoom(tester, FitToBounds(small), beforeOnScreen: true),
        greaterThan(12),
      );
    });

    testWidgets('S04-13 AC6: a fit of one point goes to the point zoom, or '
        'to the deepest zoom when that is less', (tester) async {
      expect(await fitZoom(tester, FitToBounds(point)), pointZoom);
      expect(await fitZoom(tester, FitToBounds(point, maxZoom: 12)), 12);
      expect(await fitZoom(tester, FitToBounds(point, maxZoom: 18)), pointZoom);
    });

    test('S04-13 AC6: FitToBounds carries its deepest zoom in ==, hashCode '
        'and toString; without one it equals a fit as before', () {
      expect(FitToBounds(small).maxZoom, isNull);
      expect(FitToBounds(small), FitToBounds(small, padding: fitPadding));
      expect(FitToBounds(small, maxZoom: 15), FitToBounds(small, maxZoom: 15));
      expect(FitToBounds(small, maxZoom: 15), isNot(FitToBounds(small)));
      expect(
        FitToBounds(small, maxZoom: 15),
        isNot(FitToBounds(small, maxZoom: 14)),
      );
      expect(
        FitToBounds(small, maxZoom: 15).hashCode,
        FitToBounds(small, maxZoom: 15).hashCode,
      );
      expect(FitToBounds(small, maxZoom: 15).toString(), contains('15'));
      expect(FitToBounds(small).toString(), isNot(contains('maxZoom')));
    });
  });

  group('S04-13 AC7: contrast and the fake surface', () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('S04-13 AC7: the label\'s pill passes textContrastGuideline '
          'in the $name theme', (tester) async {
        final semantics = tester.ensureSemantics();
        final harness = Harness(
          scene: MapScene(
            properties: [
              single('a', 'Hilltop Ranch', center),
              several(['b', 'c', 'd'], p(31.0, -98.95)),
            ],
          ),
          theme: theme,
        );
        await harness.pump(tester);
        // The guideline checks each label its text is found for.
        expect(find.text('Hilltop Ranch').hitTestable(), findsOneWidget);
        expect(find.text('3 properties').hitTestable(), findsOneWidget);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }

    testWidgets('S04-13 AC7: FakeMapSurface.tapProperty calls onPropertyTap '
        'with the anchor\'s id, as the real surface does', (tester) async {
      final fake = FakeMapSurface();
      final taps = <String>[];
      Widget app(ValueChanged<String>? onPropertyTap) => ProviderScope(
        overrides: [fake.override],
        child: MaterialApp(
          home: MapSurface(
            layer: diskBaseLayers().defaultLayer,
            scene: MapScene(
              properties: [
                several(['a', 'b'], center),
              ],
            ),
            controller: MapSurfaceController(),
            onPropertyTap: onPropertyTap,
          ),
        ),
      );
      await tester.pumpWidget(app(taps.add));
      fake.tapProperty('a');
      expect(taps, ['a']);
      // Only a drawn marker's anchor can be tapped, as on the real surface.
      expect(() => fake.tapProperty('b'), throwsStateError);
      expect(() => fake.tapProperty('zzz'), throwsStateError);
      expect(taps, ['a']);

      await tester.pumpWidget(app(null));
      expect(() => fake.tapProperty('a'), throwsStateError);
    });

    test('S04-13 AC7: the fake camera keeps a fit\'s deepest zoom', () {
      final camera = FakeCameraView(minZoom: 0, maxZoom: 19);
      final bounds = GeoBounds(southWest: center, northEast: p(31.1, -98.9));
      camera.apply(FitToBounds(bounds));
      expect(camera.zoom, 15);
      camera.apply(FitToBounds(bounds, maxZoom: 9));
      expect(camera.zoom, 9);
      camera.apply(FitToBounds(bounds, maxZoom: 17));
      expect(camera.zoom, 15);
    });
  });

  // S04-13 AC8 (v0.4.0 observation 49): the box S04-12 groups by is the
  // marker as drawn, moved down the same way for every marker.
  group('S04-13 AC8: everything drawn lies inside the grouping\'s box', () {
    const oneWord = 'Hilltop';
    const long = 'Rancho Las Golondrinas on the Upper Frio River';

    test('S04-13 AC8: the box offset is the disc\'s place: the disc\'s '
        'center is the offset above the box\'s center', () {
      expect(overviewMarkerBoxOffset, 12);
      expect(
        LabeledPropertyMarker.discCenter,
        const Offset(overviewMarkerWidth / 2, pointDiscDiameter / 2),
      );
      expect(
        overviewMarkerHeight / 2 - overviewMarkerBoxOffset,
        pointDiscDiameter / 2,
      );
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      for (final bold in [false, true]) {
        for (final selected in [false, true]) {
          testWidgets('S04-13 AC8: at text scale $scale'
              '${bold ? ', bold text on' : ''}'
              '${selected ? ', selected' : ''}: a one-word name, a long '
              'name, "3 properties" and "50 properties" each lie inside '
              'the 96 by 56 dp box, horizontally centered on the point, '
              'with the disc\'s center on the point', (tester) async {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            if (bold) {
              tester.platformDispatcher.accessibilityFeaturesTestValue =
                  const FakeAccessibilityFeatures(boldText: true);
              addTearDown(
                tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
              );
            }
            final at = {
              'one': p(31.06, -99.04),
              'long': p(31.06, -98.96),
              'g3': p(30.94, -99.04),
              'g50': p(30.94, -98.96),
            };
            SceneProperty pick(SceneProperty m) => SceneProperty(
              propertyId: m.propertyId,
              name: m.name,
              point: m.point,
              approximate: m.approximate,
              memberIds: m.memberIds,
              label: m.label,
              selected: selected,
            );
            final harness = Harness(
              scene: MapScene(
                properties: [
                  pick(single('one', oneWord, at['one']!)),
                  pick(single('long', long, at['long']!)),
                  pick(several(['g3', 'b', 'c'], at['g3']!)),
                  pick(
                    several([
                      'g50',
                      for (var i = 1; i < 50; i++) 'm$i',
                    ], at['g50']!),
                  ),
                ],
              ),
            );
            await harness.pump(tester);
            expect(tester.takeException(), isNull);

            for (final (id, text, count) in [
              ('one', oneWord, null),
              ('long', long, null),
              ('g3', '3 properties', '3'),
              ('g50', '50 properties', '50'),
            ]) {
              final point = screenOf(tester, at[id]!);
              final box = boxOf(tester, id);
              final centered = Rect.fromCenter(
                center: point,
                width: overviewMarkerWidth,
                height: overviewMarkerHeight,
              );
              final expected = centered.shift(
                const Offset(0, overviewMarkerBoxOffset),
              );
              for (final (actual, want) in [
                (box.left, expected.left),
                (box.top, expected.top),
                (box.right, expected.right),
                (box.bottom, expected.bottom),
              ]) {
                expect(actual, closeTo(want, 0.5), reason: id);
              }
              expect(box.center.dx, closeTo(point.dx, 0.5), reason: id);
              expect(
                (tester.getCenter(discOf(id)) - point).distance,
                lessThan(0.5),
                reason: id,
              );

              final label = find.descendant(
                of: markerBox(id),
                matching: find.text(text),
              );
              final paragraph = tester.renderObject<RenderParagraph>(label);
              expect(
                paragraph.text.style!.fontWeight,
                bold ? FontWeight.bold : isNot(FontWeight.bold),
                reason: id,
              );
              if (id == 'long') {
                expect(paragraph.didExceedMaxLines, isTrue);
              }
              // The text's own height fits the space it was given, so no
              // glyph is painted past its laid-out rectangle.
              expect(
                paragraph.getMaxIntrinsicHeight(paragraph.size.width),
                lessThanOrEqualTo(paragraph.size.height + 0.01),
                reason: id,
              );
              final pill = find
                  .ancestor(of: label, matching: find.byType(Container))
                  .first;
              final picture = count == null
                  ? find.descendant(
                      of: discOf(id),
                      matching: find.byType(MapSymbolIcon),
                    )
                  : find.descendant(of: discOf(id), matching: find.text(count));
              expect(picture, findsOneWidget, reason: id);

              // The disc's outline, selected or not, is drawn inside it.
              final disc = tester.widget<Container>(
                find
                    .descendant(
                      of: discOf(id),
                      matching: find.byType(Container),
                    )
                    .first,
              );
              final outline =
                  ((disc.decoration! as BoxDecoration).border! as Border).top;
              expect(outline.strokeAlign, BorderSide.strokeAlignInside);
              expect(
                outline.width,
                selected ? selectedPointOutlineWidth : pointOutlineWidth,
              );

              final inside = box.inflate(0.01);
              for (final (part, rect) in [
                ('disc', tester.getRect(discOf(id))),
                ('picture', tester.getRect(picture)),
                ('label', tester.getRect(label)),
                ('pill', tester.getRect(pill)),
              ]) {
                expect(
                  inside.contains(rect.topLeft) &&
                      inside.contains(rect.bottomRight),
                  isTrue,
                  reason: '$id $part $rect outside $box',
                );
              }
              expect(tester.getRect(pill).width, lessThanOrEqualTo(96));
            }

            // The boxes the grouping kept apart are apart as drawn.
            final boxes = [for (final id in at.keys) boxOf(tester, id)];
            for (var i = 0; i < boxes.length; i++) {
              for (var j = i + 1; j < boxes.length; j++) {
                expect(boxes[i].overlaps(boxes[j]), isFalse);
              }
            }
          });
        }
      }
    }
  });
}
