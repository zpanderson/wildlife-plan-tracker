// QA round 15 (v0.4.0): S04-13's markers on the real surface (flutter_map
// 8.3.2, blank tiles from FakeTileSource): the label's text-size cap and
// the screen reader's full name (AC3, AC8, NFR-10), taps with only
// onPropertyTap, a marker over an area, a marker whose point is just off
// screen, the unlabeled marker with and without the callback (S04-4 AC4),
// and a point's capped fit before the map is on screen (AC6).
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/map/property_marker.dart';

import '../../support/fake_map_surface.dart';

final center = GeoPoint(31.0, -99.0);

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

const longName = 'Rancho Las Golondrinas on the Upper Frio River';
const longWord = 'Supercalifragilisticexpialidocious';

SceneProperty single(String id, String name, GeoPoint point) => SceneProperty(
  propertyId: id,
  name: name,
  point: point,
  approximate: false,
  memberIds: [id],
  label: name,
);

SceneProperty several(List<String> ids, GeoPoint point) => SceneProperty(
  propertyId: ids.first,
  name: 'Anchor ${ids.first}',
  point: point,
  approximate: false,
  memberIds: ids,
  label: propertyCountLabel(ids.length),
);

class Harness {
  Harness({
    required this.scene,
    this.mapTap = true,
    this.longPress = true,
    this.featureTap = false,
    this.propertyTap = true,
  });

  final tiles = FakeTileSource();
  final controller = MapSurfaceController();
  final layer = diskBaseLayers().defaultLayer;
  final taps = <GeoPoint>[];
  final featureTaps = <String>[];
  final propertyTaps = <String>[];
  MapScene scene;
  final bool mapTap;
  final bool longPress;
  final bool featureTap;
  final bool propertyTap;

  Widget build() => ProviderScope(
    overrides: [tileSourceProvider.overrideWithValue(tiles)],
    child: MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 400,
            height: 600,
            child: MapSurface(
              layer: layer,
              scene: scene,
              controller: controller,
              onTap: mapTap ? taps.add : null,
              onLongPress: longPress ? (_) {} : null,
              onFeatureTap: featureTap ? featureTaps.add : null,
              onPropertyTap: propertyTap ? propertyTaps.add : null,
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

Offset screenOf(WidgetTester tester, GeoPoint point) {
  final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
  final local = map.mapController!.camera.latLngToScreenOffset(
    LatLng(point.latitude, point.longitude),
  );
  return tester.getTopLeft(find.byType(FlutterMap)) + local;
}

GeoPoint pointAt(WidgetTester tester, Offset global) {
  final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
  final latLng = map.mapController!.camera.screenOffsetToLatLng(
    global - tester.getTopLeft(find.byType(FlutterMap)),
  );
  return GeoPoint(latLng.latitude, latLng.longitude);
}

Finder markerBox(String id) => find.byKey(ValueKey('property-$id'));

Finder discOf(String id) =>
    find.descendant(of: markerBox(id), matching: find.byType(PropertyMarker));

Rect boxOf(WidgetTester tester, String id) => tester.getRect(
  find.descendant(
    of: markerBox(id),
    matching: find.byType(LabeledPropertyMarker),
  ),
);

Future<void> tapAndWait(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

void setTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void main() {
  group('QA S04-13 AC8: the label follows text size up to the cap', () {
    for (final scale in [0.85, 1.0, 1.3, 1.5, 2.0, 3.0]) {
      testWidgets('QA S04-13 AC8: at text scale $scale the label is '
          '${propertyLabelFontSize}sp times '
          'min($scale, $propertyLabelMaxTextScale), on its own line height, '
          'and everything drawn stays inside the 96 by 56 dp box', (
        tester,
      ) async {
        setTextScale(tester, scale);
        final at = {
          'one': p(31.06, -99.04),
          'word': p(31.06, -98.96),
          'long': p(30.94, -99.04),
          'g50': p(30.94, -98.96),
        };
        final harness = Harness(
          scene: MapScene(
            properties: [
              single('one', 'Hilltop', at['one']!),
              single('word', longWord, at['word']!),
              single('long', longName, at['long']!),
              several(['g50', for (var i = 1; i < 50; i++) 'm$i'], at['g50']!),
            ],
          ),
        );
        await harness.pump(tester);
        expect(tester.takeException(), isNull);
        final effective = scale < propertyLabelMaxTextScale
            ? scale
            : propertyLabelMaxTextScale;
        for (final (id, text) in [
          ('one', 'Hilltop'),
          ('word', longWord),
          ('long', longName),
          ('g50', '50 properties'),
        ]) {
          final label = find.descendant(
            of: markerBox(id),
            matching: find.text(text),
          );
          final paragraph = tester.renderObject<RenderParagraph>(label);
          expect(
            paragraph.textScaler.scale(propertyLabelFontSize),
            closeTo(propertyLabelFontSize * effective, 1e-6),
            reason: id,
          );
          expect(paragraph.text.style!.height, propertyLabelLineHeight);
          expect(paragraph.maxLines, 1);
          if (id == 'word' || id == 'long') {
            expect(paragraph.didExceedMaxLines, isTrue, reason: id);
          }
          // One line of the label's own height (the engine rounds a line
          // to whole dp): never taller at any size.
          final size = propertyLabelFontSize * effective;
          expect(paragraph.size.height, greaterThanOrEqualTo(size - 0.5));
          expect(
            paragraph.size.height,
            lessThanOrEqualTo((size * propertyLabelLineHeight).ceil()),
            reason: id,
          );
          final box = boxOf(tester, id).inflate(0.01);
          final pill = find
              .ancestor(of: label, matching: find.byType(Container))
              .first;
          final rects = [
            tester.getRect(discOf(id)),
            tester.getRect(label),
            tester.getRect(pill),
            if (id == 'g50')
              tester.getRect(
                find.descendant(of: discOf(id), matching: find.text('50')),
              ),
          ];
          for (final rect in rects) {
            expect(
              box.contains(rect.topLeft) && box.contains(rect.bottomRight),
              isTrue,
              reason: '$id: $rect outside $box',
            );
          }
          // The disc doesn't grow with text size.
          expect(tester.getSize(discOf(id)), const Size(32, 32));
        }
      });
    }
  });

  group('QA S04-13 AC3: the screen reader hears the full name '
      '(NFR-10)', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('QA S04-13 AC3: at text scale $scale a name ellipsized on '
          'screen is read in full, as a button whose action is the tap', (
        tester,
      ) async {
        setTextScale(tester, scale);
        final semantics = tester.ensureSemantics();
        final harness = Harness(
          scene: MapScene(properties: [single('a', longName, center)]),
        );
        await harness.pump(tester);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(longName),
        );
        expect(paragraph.didExceedMaxLines, isTrue);
        final node = tester.getSemantics(find.byType(LabeledPropertyMarker));
        expect(
          node,
          matchesSemantics(label: longName, isButton: true, hasTapAction: true),
        );
        // Only one node: the pill's text isn't read a second time.
        expect(find.bySemanticsLabel(longName), findsOneWidget);
        tester.semantics.tap(find.semantics.byLabel(longName));
        await tester.pumpAndSettle();
        expect(harness.propertyTaps, ['a']);
        semantics.dispose();
      });
    }
  });

  group('QA S04-13 AC2: taps', () {
    testWidgets('QA S04-13 AC2: with onPropertyTap the only callback, a tap '
        'on the marker reports its id and a tap elsewhere does nothing', (
      tester,
    ) async {
      final harness = Harness(
        scene: MapScene(properties: [single('a', 'Hilltop Ranch', center)]),
        mapTap: false,
        longPress: false,
      );
      await harness.pump(tester);
      await tapAndWait(tester, tester.getCenter(find.text('Hilltop Ranch')));
      expect(harness.propertyTaps, ['a']);
      await tapAndWait(tester, screenOf(tester, center) + const Offset(0, 120));
      expect(tester.takeException(), isNull);
      expect(harness.propertyTaps, ['a']);
    });

    testWidgets('QA S04-13 AC2: a marker over a tappable area takes the tap '
        'in its box; the area takes it outside the box', (tester) async {
      final harness = Harness(
        scene: MapScene(
          areas: [
            SceneArea(
              featureId: 'pasture',
              parts: [
                AreaPart([
                  p(30.95, -99.05),
                  p(30.95, -98.95),
                  p(31.05, -98.95),
                  p(31.05, -99.05),
                ]),
              ],
              strokeColor: 0xFF00FF00,
              strokeWidth: 3,
              fillColor: 0x5500FF00,
              dashed: false,
            ),
          ],
          properties: [single('a', 'Hilltop Ranch', center)],
        ),
        featureTap: true,
      );
      await harness.pump(tester);
      final box = boxOf(tester, 'a');
      await tapAndWait(tester, tester.getCenter(find.text('Hilltop Ranch')));
      await tapAndWait(tester, box.topLeft + const Offset(2, 2));
      expect(harness.propertyTaps, ['a', 'a']);
      expect(harness.featureTaps, isEmpty);
      await tapAndWait(tester, box.bottomCenter + const Offset(0, 30));
      expect(harness.featureTaps, ['pasture']);
      expect(harness.propertyTaps, ['a', 'a']);
      expect(harness.taps, isEmpty);
    });

    testWidgets('QA S04-13 AC1, AC2: a marker whose point is just above the '
        'map\'s top edge still draws its label, and the label takes the tap', (
      tester,
    ) async {
      final harness = Harness(scene: MapScene());
      await harness.pump(tester);
      final mapTop = tester.getTopLeft(find.byType(FlutterMap));
      final point = pointAt(tester, Offset(mapTop.dx + 200, mapTop.dy - 30));
      harness.scene = MapScene(
        properties: [single('a', 'Hilltop Ranch', point)],
      );
      await tester.pumpWidget(harness.build());
      await tester.pumpAndSettle();
      // The box centered on the point would be off screen; the drawn box,
      // 12 dp lower, isn't, so the marker must not be culled.
      expect(find.text('Hilltop Ranch'), findsOneWidget);
      final pill = tester.getRect(
        find
            .ancestor(
              of: find.text('Hilltop Ranch'),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(pill.bottom, greaterThan(mapTop.dy));
      await tapAndWait(tester, Offset(mapTop.dx + 200, mapTop.dy + 2));
      expect(harness.propertyTaps, ['a']);
      expect(harness.taps, isEmpty);
    });
  });

  group('QA S04-13 AC1, AC2: the unlabeled marker (a property\'s own '
      'map)', () {
    SceneProperty own() => SceneProperty(
      propertyId: 'home',
      name: 'Home Ranch',
      point: center,
      approximate: false,
    );

    testWidgets('QA S04-13 AC1: without onPropertyTap it is v0.3.1\'s: 32 dp, '
        'under IgnorePointer, read as "Property location, Home Ranch", not a '
        'button, and a tap on it reaches the map', (tester) async {
      final semantics = tester.ensureSemantics();
      final harness = Harness(
        scene: MapScene(properties: [own()]),
        propertyTap: false,
      );
      await harness.pump(tester);
      final marker = tester
          .widget<MarkerLayer>(
            find.ancestor(
              of: markerBox('home'),
              matching: find.byType(MarkerLayer),
            ),
          )
          .markers
          .single;
      expect(marker.width, pointDiscDiameter);
      expect(marker.height, pointDiscDiameter);
      expect(marker.alignment, isNull);
      expect(marker.child, isA<IgnorePointer>());
      expect(find.byType(MetaData), findsNothing);
      // As in v0.3.1, its label has no node of its own: it is read with
      // the map's (whose tap is the map's), and it is no button.
      final node = tester.getSemantics(
        find.bySemanticsLabel(RegExp('$propertyLocationLabel, Home Ranch')),
      );
      expect(node.label, startsWith('$propertyLocationLabel, Home Ranch\n'));
      expect(node.getSemanticsData().flagsCollection.isButton, isFalse);
      await tapAndWait(tester, screenOf(tester, center));
      expect(harness.taps, hasLength(1));
      expect(harness.propertyTaps, isEmpty);
      semantics.dispose();
    });

    testWidgets('QA S04-13 AC2, AC3: with onPropertyTap it is a 48 dp '
        'button whose action reports its id; the disc is unchanged', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final harness = Harness(scene: MapScene(properties: [own()]));
      await harness.pump(tester);
      expect(tester.getSize(markerBox('home')), const Size(48, 48));
      expect(tester.getSize(discOf('home')), const Size(32, 32));
      expect(
        (tester.getCenter(discOf('home')) - screenOf(tester, center)).distance,
        lessThan(0.5),
      );
      final label = '$propertyLocationLabel, Home Ranch';
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        matchesSemantics(label: label, isButton: true, hasTapAction: true),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      tester.semantics.tap(find.semantics.byLabel(label));
      await tester.pumpAndSettle();
      expect(harness.propertyTaps, ['home']);
      semantics.dispose();
    });
  });

  group('QA S04-13 AC6: a point\'s fit', () {
    testWidgets('QA S04-13 AC6: a point\'s fit asked for before the map is '
        'on screen keeps its deepest zoom', (tester) async {
      final point = GeoBounds(southWest: center, northEast: center);
      final capped = Harness(scene: MapScene());
      capped.controller.move(FitToBounds(point, maxZoom: 12));
      await tester.pumpWidget(capped.build());
      await tester.pumpAndSettle();
      expect(capped.controller.zoom, 12);
      expect(capped.controller.center!.latitude, closeTo(31.0, 1e-6));

      final open = Harness(scene: MapScene());
      open.controller.move(FitToBounds(point));
      await tester.pumpWidget(open.build());
      await tester.pumpAndSettle();
      expect(open.controller.zoom, pointZoom);
    });
  });
}
