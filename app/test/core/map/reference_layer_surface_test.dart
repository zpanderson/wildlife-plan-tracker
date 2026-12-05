// S04-17 AC4 and AC7 on the real surface (flutter_map 8.3.2) with a fake
// tile source (blank tiles, no network): each reference line drawn in its
// own color and width, and the reference layer kept while a new scene has
// the same line objects (finding C9).
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines.dart';

import 'overview_marker_surface_test.dart' show Harness, p;

Finder get referenceLayer => find.byKey(const ValueKey('reference-layer'));

/// The reference layer's widget on screen.
Widget layerOf(WidgetTester tester) => tester.widget(referenceLayer);

List<Polyline<String>> drawnLines(WidgetTester tester) => tester
    .widget<PolylineLayer<String>>(
      find.descendant(
        of: referenceLayer,
        matching: find.byType(PolylineLayer<String>),
      ),
    )
    .polylines;

/// Two placed properties near the map's center, about 1 km apart.
final placed = [
  PlacedProperty(
    id: 'a',
    name: 'Alpha Ranch',
    point: p(31.0, -99.0),
    source: MapPointSource.placed,
  ),
  PlacedProperty(
    id: 'b',
    name: 'Beta Ranch',
    point: p(31.0, -98.99),
    source: MapPointSource.placed,
  ),
];

Future<void> show(WidgetTester tester, Harness harness, MapScene scene) async {
  harness.scene = scene;
  await tester.pumpWidget(harness.build());
  await tester.pumpAndSettle();
}

void main() {
  final edge = SceneReferenceLine(
    id: 'texas',
    rings: [
      [p(30.99, -99.01), p(30.99, -98.99), p(31.01, -98.99)],
      [p(31.02, -99.01), p(31.02, -98.99)],
    ],
  );
  final county = SceneReferenceLine(
    id: 'counties',
    rings: [
      [p(30.995, -99.01), p(30.995, -98.99)],
    ],
    color: 0xFFBDBDBD,
    width: 1,
  );

  group('S04-17 AC4: each line in its own color and width', () {
    testWidgets('S04-17 AC4: each line\'s runs are drawn in its own color '
        'and width; the default is opaque white at 1.5 dp', (tester) async {
      final harness = Harness(scene: MapScene(reference: [county, edge]));
      await harness.pump(tester, zoom: 12);
      final lines = drawnLines(tester);
      expect([for (final l in lines) l.points.length], [2, 3, 2]);
      expect(lines[0].color, const Color(0xFFBDBDBD));
      expect(lines[0].strokeWidth, 1);
      for (final line in lines.skip(1)) {
        expect(line.color, const Color(0xFFFFFFFF));
        expect(line.color.a, 1.0);
        expect(line.strokeWidth, 1.5);
      }
      // Straight above the tiles.
      final children = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .children;
      expect(children.first, isA<TileLayer>());
      expect(children[1].key, const ValueKey('reference-layer'));
    });
  });

  group('S04-17 AC7: the reference layer outlives a regroup and a '
      'selection', () {
    testWidgets('S04-17 AC7: a new scene with the same line objects (in a new '
        'list) keeps the same layer widget after the markers regroup and '
        'after a marker is selected; new lines replace it once', (
      tester,
    ) async {
      final lines = OverviewReferenceLines(
        ReferenceLinesData(
          format: 1,
          version: 1,
          source: ReferenceSource(
            name: 'Fixture',
            url: 'https://lines.example/',
            retrieved: DateTime.utc(2026, 12, 5),
            license: 'Fixture',
          ),
          maxZoom: 10,
          counties: [
            ReferenceCounty(
              fips: '48001',
              name: 'Anderson',
              labelPoint: p(31.0, -99.0),
              labelRadiusM: 1000,
            ),
          ],
          lines: [
            ReferenceBorder(
              counties: ['48001'],
              points: [p(30.99, -99.01), p(30.99, -98.99)],
            ),
          ],
        ),
      );
      // Grouped apart at zoom 15, together at zoom 9: a regroup.
      final apart = buildOverviewScene(
        groupOverviewMarkers(placed, 15),
        reference: [...lines.at(9)],
      );
      final harness = Harness(scene: apart);
      await harness.pump(tester, zoom: 9);
      expect(referenceLayer, findsOneWidget);
      final first = layerOf(tester);

      final together = buildOverviewScene(
        groupOverviewMarkers(placed, 9),
        reference: [...lines.at(9)],
      );
      expect(together.properties, hasLength(1));
      expect(identical(together.reference, apart.reference), isFalse);
      await show(tester, harness, together);
      expect(identical(layerOf(tester), first), isTrue, reason: 'regroup');

      final selected = buildOverviewScene(
        groupOverviewMarkers(placed, 9),
        selection: 'a',
        reference: lines.at(9),
      );
      expect(selected.properties.single.selected, isTrue);
      await show(tester, harness, selected);
      expect(identical(layerOf(tester), first), isTrue, reason: 'selection');

      // Past maxZoom: no lines, no layer.
      await show(
        tester,
        harness,
        buildOverviewScene(
          groupOverviewMarkers(placed, 9),
          reference: lines.at(10.5),
        ),
      );
      expect(referenceLayer, findsNothing);

      // Back: a new layer, once; then kept again.
      await show(tester, harness, together);
      final second = layerOf(tester);
      expect(identical(second, first), isFalse);
      await show(tester, harness, apart);
      expect(identical(layerOf(tester), second), isTrue);

      // Other line objects, even equal ones, replace it.
      await show(
        tester,
        harness,
        MapScene(
          reference: [
            SceneReferenceLine(
              id: lines.texas.id,
              rings: lines.texas.rings,
              color: lines.texas.color,
              width: lines.texas.width,
            ),
          ],
          properties: apart.properties,
        ),
      );
      expect(identical(layerOf(tester), second), isFalse);
    });

    testWidgets('S04-17 AC7: lines in another order replace the layer', (
      tester,
    ) async {
      final harness = Harness(scene: MapScene(reference: [county, edge]));
      await harness.pump(tester, zoom: 12);
      final first = layerOf(tester);
      await show(tester, harness, MapScene(reference: [county, edge]));
      expect(identical(layerOf(tester), first), isTrue);
      await show(tester, harness, MapScene(reference: [edge, county]));
      expect(identical(layerOf(tester), first), isFalse);
    });
  });
}
