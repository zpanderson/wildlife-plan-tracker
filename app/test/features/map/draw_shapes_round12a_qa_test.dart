// QA round 12a, S03-11 through the Map tab with the fake surface: a
// 2,000-point area saved in D15's form, the circle at 180° and a pole
// (D03-110), "Edit shape" on an unknown type and on shapes it can't edit
// (D16, Q103), a crossing between edges the drag doesn't touch caught on
// Save (O12), and system Back over the "Discard this drawing?" dialog.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/feature_helpers.dart';
import 'add_point_test.dart' show addFab, choose, typeField;
import 'draw_shapes_test.dart'
    show
        barButton,
        barText,
        drawingBar,
        drawnFeature,
        editBar,
        enabled,
        mapWithProperty,
        sheetButton,
        startDrawing,
        tapBar,
        tapMap;

/// [count] points round a circle of 2 km at (30.5, -98.5): a valid ring.
List<GeoPoint> ringOf(int count) => [
  for (var i = 0; i < count; i++)
    gp(
      30.5 + 2000 * math.cos(2 * math.pi * i / count) / 110850,
      -98.5 + 2000 * math.sin(2 * math.pi * i / count) / 96490,
    ),
];

Finder segment(String label) => find.descendant(
  of: find.byKey(const ValueKey('drawing-tool')),
  matching: find.text(label),
);

/// A notch down from the top edge at (30.005, -97.995), with a bulge on
/// each side, so the east bulge's edges stay clear of the notch's.
final notched = [
  gp(30.000, -98.000),
  gp(30.000, -97.990),
  gp(30.005, -97.985),
  gp(30.010, -97.990),
  gp(30.005, -97.995),
  gp(30.010, -98.000),
  gp(30.005, -98.005),
];

final notch = gp(30.005, -97.995);
final eastBulge = gp(30.005, -97.985);

/// The index of the handle at [point] (the stored ring may be rewound, D15).
int handleAt(FeatureTestApp map, GeoPoint point) {
  final index = map.surface.scene.handles.indexWhere((h) => h.point == point);
  expect(index, isNot(-1), reason: '$point');
  return index;
}

void main() {
  testWidgets('QA S03-11 AC2 (M4, D15): an area of exactly 2,000 tapped '
      'points opens the form and is stored in D15\'s form, closed, with '
      'every number at 6 decimals or fewer; one more point is refused', (
    tester,
  ) async {
    final map = await mapWithProperty(tester);
    await startDrawing(tester, 'Area');
    final points = ringOf(2001);
    for (final point in points) {
      map.surface.tap(point);
    }
    await tester.pumpAndSettle();
    await tapBar(tester, 'Finish');
    expect(
      barText(tester, 'drawing-error'),
      'A shape can have up to 2,000 points. This one has 2,001.',
    );
    expect(find.byType(FeatureFormScreen), findsNothing);
    await tapBar(tester, 'Undo');
    expect(barText(tester, 'drawing-error'), isNull);
    await tapBar(tester, 'Finish');
    expect(find.byType(FeatureFormScreen), findsOneWidget);
    await choose(tester, typeField, 'Pasture');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    final stored = await drawnFeature(map);
    final expected = toGeoJson(AreaGeometry.ring(points.take(2000).toList()));
    expect(stored.geometry, expected);
    expect(
      RegExp(r'\d\.\d{7,}').hasMatch(stored.geometry),
      isFalse,
      reason: 'no number has more than 6 decimals',
    );
    final shape = readGeometry(stored.geometry).geometry! as AreaGeometry;
    expect(shape.parts.single.outer, hasLength(2000));
    expect(drawingBar, findsNothing);
  });

  testWidgets('QA S03-11 AC5 (D03-110): a circle reaching past 180° or past '
      'a pole shows its message in the bar, keeps its center, leaves Finish '
      'off, and nothing throws', (tester) async {
    final map = await mapWithProperty(tester);
    await startDrawing(tester, 'Area');
    await tester.tap(segment('Circle'));
    await tester.pumpAndSettle();
    for (final (center, edge) in [
      (gp(30.0, 179.995), gp(30.0, 179.98)),
      (gp(89.999, -98.0), gp(89.995, -98.0)),
    ]) {
      await tapMap(tester, map, [center, edge]);
      expect(tester.takeException(), isNull);
      expect(
        barText(tester, 'drawing-error'),
        "The circle can't reach past 180° longitude or a pole. Draw a "
        'smaller circle.',
      );
      expect(map.surface.scene.handles.map((h) => h.point), [center]);
      expect(enabled(tester, barButton('Finish')), isFalse);
      await tapBar(tester, 'Undo');
      expect(map.surface.scene.handles, isEmpty);
    }
    // A smaller circle at the same spot is made.
    await tapMap(tester, map, [gp(30.0, 179.9), gp(30.0, 179.89)]);
    expect(barText(tester, 'drawing-error'), isNull);
    expect(map.surface.scene.sketch!.points, hasLength(64));
    expect(enabled(tester, barButton('Finish')), isTrue);
  });

  testWidgets('QA S03-11 AC6 (D16): "Edit shape" on a type this version '
      "doesn't know (a windmill area with an over-long name from another "
      'phone) moves its point and keeps every other column; one change, for '
      'the geometry only', (tester) async {
    final longName = 'Windmill ' * 40;
    final map = await mapWithProperty(
      tester,
      seed: (map, property) => map.raw(
        'windmill',
        property.id,
        type: 'windmill',
        geometry: toGeoJson(AreaGeometry.ring(notched)),
        name: longName,
        activity: 'supplementalWater',
      ),
    );
    final before = await map.row('windmill');
    final recorder = ChangeRecorder(map.db);
    // S05-1 AC9 (2026-12-05): from schema 5 a shape's history is kept on
    // the feature's placement (M10), not on map_features.geometry, which is
    // derived (D36).
    final placementId = firstPlacementId('windmill');
    final changesBefore = await recorder.changesFor(
      'map_feature_placements',
      placementId,
    );
    await sheetButton(tester, map, 'windmill', 'Edit shape');
    expect(editBar, findsOneWidget);
    expect(barText(tester, 'drawing-error'), isNull);
    map.surface.dragVertex('windmill', handleAt(map, notch), [
      gp(30.004, -97.995),
    ]);
    await tester.pump();
    await tapBar(tester, 'Save');
    // S05-4 AC3 (2026-12-06): the raw row was added in March, so Save asks
    // "It changed" or "Fix the outline"; the fix is the write this test
    // pins.
    await tester.ensureVisible(find.text('Fix the outline'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fix the outline'));
    await tester.pumpAndSettle();
    expect(editBar, findsNothing);
    expect(find.textContaining("couldn't be saved"), findsNothing);
    final after = await map.row('windmill');
    expect(
      after.geometry,
      toGeoJson(AreaGeometry.ring([...notched]..[4] = gp(30.004, -97.995))),
    );
    expect(after.type, 'windmill');
    expect(after.name, longName);
    expect(after.activity, Activity.supplementalWater);
    expect(after.createdBy, before.createdBy);
    expect(after.createdAt, before.createdAt);
    // S05-1 AC9 (2026-12-05): the placement is stamped; the feature's row
    // isn't, since its geometry is derived (D7, D36).
    expect(after.updatedAt, before.updatedAt);
    final placement = await (map.db.select(
      map.db.mapFeaturePlacements,
    )..where((p) => p.id.equals(placementId))).getSingle();
    expect(placement.geometry, after.geometry);
    expect(placement.updatedAt, isNot(before.updatedAt));
    expect(await recorder.changesFor('map_features', 'windmill'), isEmpty);
    final added = (await recorder.changesFor(
      'map_feature_placements',
      placementId,
    )).skip(changesBefore.length).toList();
    expect(added.map((c) => c.field), ['geometry']);
    expect(added.single.oldValue, jsonEncode(before.geometry));
  });

  testWidgets('QA S03-11 AC6 (D16, Q103): "Edit shape" is offered for an '
      "unknown type's line, and never for a Point stored as an area type, a "
      "geometry this version can't read, or a polygon with bad coordinates; "
      'none of them throws', (tester) async {
    final map = await mapWithProperty(
      tester,
      seed: (map, property) async {
        await map.raw(
          'pipeline',
          property.id,
          type: 'pipeline',
          geometry: toGeoJson(
            LineGeometry([gp(30.0, -98.0), gp(30.01, -98.0)]),
          ),
          name: 'Pipeline',
        );
        await map.raw(
          'odd-point',
          property.id,
          type: 'foodPlot',
          geometry: toGeoJson(PointGeometry(gp(30.0, -98.0))),
          name: 'Point plot',
        );
        await map.raw(
          'bad-coordinates',
          property.id,
          type: 'foodPlot',
          geometry: '{"type":"Polygon","coordinates":[[[-98,30],[-97.99]]]}',
          name: 'Broken plot',
        );
        await map.raw(
          'polyhedral',
          property.id,
          type: 'foodPlot',
          geometry: '{"type":"PolyhedralSurface","coordinates":[]}',
          name: 'Future plot',
        );
      },
    );
    for (final (id, offered) in [
      ('pipeline', true),
      ('odd-point', false),
      ('bad-coordinates', false),
      ('polyhedral', false),
    ]) {
      map.surface.tapFeature(id);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: id);
      expect(find.byType(FeatureSheet), findsOneWidget, reason: id);
      expect(
        find
            .descendant(
              of: find.byType(FeatureSheet),
              matching: find.text('Edit shape', skipOffstage: false),
            )
            .evaluate()
            .isNotEmpty,
        offered,
        reason: id,
      );
      Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
      await tester.pumpAndSettle();
    }
    // The unknown line edits and keeps its type.
    await sheetButton(tester, map, 'pipeline', 'Edit shape');
    map.surface.dragVertex('pipeline', 1, [gp(30.02, -98.0)]);
    await tester.pump();
    expect(barText(tester, 'drawing-measure'), '1.38 miles');
    await tapBar(tester, 'Save');
    // S05-4 AC3 (2026-12-06): the raw row was added in March, so Save asks
    // "It changed" or "Fix the outline"; the fix is the write this test
    // pins.
    await tester.ensureVisible(find.text('Fix the outline'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fix the outline'));
    await tester.pumpAndSettle();
    final row = await map.row('pipeline');
    expect(row.type, 'pipeline');
    expect(
      row.geometry,
      toGeoJson(LineGeometry([gp(30.0, -98.0), gp(30.02, -98.0)])),
    );
  });

  // Changed on 2026-12-05 by S04-33 AC1 (observation 213): it pinned that
  // the message went and the crossing shape's net acreage showed once
  // another point moved. Now the full check runs when that drag ends, so
  // the message and "Can't be measured" stay; Save still writes nothing.
  testWidgets('QA S03-11 AC6 (O12), S04-33 AC1: a crossing the bar showed '
      'stays shown after another point moves (its edges are clear), with no '
      'acreage, and Save catches the crossing and writes nothing; Undo '
      'twice puts it back', (tester) async {
    late String id;
    final map = await mapWithProperty(
      tester,
      seed: (map, property) async {
        id = (await map.add(
          property.id,
          'Plot',
          AreaGeometry.ring(notched),
          activity: Activity.supplementalFood,
        )).id;
      },
    );
    final before = await map.row(id);
    await sheetButton(tester, map, id, 'Edit shape');
    // The notch pulled down through the bottom edge: its edges cross it.
    map.surface.dragVertex(id, handleAt(map, notch), [gp(29.995, -97.995)]);
    await tester.pump();
    expect(
      barText(tester, 'drawing-error'),
      "The area's edges cross. Move a point so they don't.",
    );
    expect(barText(tester, 'drawing-measure'), "Can't be measured");
    // The east bulge moved a little: its own edges cross nothing.
    map.surface.dragVertex(id, handleAt(map, eastBulge), [gp(30.005, -97.984)]);
    await tester.pump();
    expect(
      barText(tester, 'drawing-error'),
      "The area's edges cross. Move a point so they don't.",
      reason: 'the full check runs when the drag ends (S04-33 AC1)',
    );
    expect(barText(tester, 'drawing-measure'), "Can't be measured");
    await tapBar(tester, 'Save');
    expect(editBar, findsOneWidget);
    expect(
      barText(tester, 'drawing-error'),
      "The area's edges cross. Move a point so they don't.",
    );
    expect((await map.row(id)).geometry, before.geometry);
    await tapBar(tester, 'Undo');
    await tapBar(tester, 'Undo');
    expect(
      map.surface.scene.handles.map((h) => h.point).toSet(),
      notched.toSet(),
    );
    await tapBar(tester, 'Save');
    expect(editBar, findsNothing);
    final after = await map.row(id);
    expect(after.geometry, before.geometry);
    expect(after.updatedAt, before.updatedAt, reason: 'nothing moved');
  });

  testWidgets('QA S03-11 AC4: system Back over "Discard this drawing?" '
      'closes the question and keeps drawing; Back again and "Discard" end '
      'it, on the Map tab', (tester) async {
    final map = await mapWithProperty(tester);
    await startDrawing(tester, 'Line');
    await tapMap(tester, map, [gp(30.0, -98.0), gp(30.01, -98.0)]);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard this drawing?'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard this drawing?'), findsNothing);
    expect(drawingBar, findsOneWidget);
    expect(map.surface.scene.handles, hasLength(2));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(drawingBar, findsNothing);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(addFab, findsOneWidget);
    // Double-tap zoom is back on once drawing ends.
    expect(map.surface.surface.doubleTapZoom, isTrue);
  });

  testWidgets('QA S03-11 AC5 AC6: a rectangle saved as an area edits like '
      'any other: 4 handles, a corner moved, the acreage follows', (
    tester,
  ) async {
    final map = await mapWithProperty(tester);
    await startDrawing(tester, 'Area');
    await tester.tap(segment('Rectangle'));
    await tester.pumpAndSettle();
    await tapMap(tester, map, [gp(30.00, -98.00), gp(30.01, -97.99)]);
    await tapBar(tester, 'Finish');
    await choose(tester, typeField, 'Food plot');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    final stored = await drawnFeature(map);
    // "Food plot 1 added" lies over the bar's buttons for its 4 seconds
    // (observation 182): let it go.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await sheetButton(tester, map, stored.id, 'Edit shape');
    expect(map.surface.scene.handles, hasLength(4));
    expect(barText(tester, 'drawing-measure'), '264.3 acres');
    final corner = map.surface.scene.handles.indexWhere(
      (h) => h.point == gp(30.01, -97.99),
    );
    map.surface.dragVertex(stored.id, corner, [gp(30.02, -97.99)]);
    await tester.pump();
    expect(barText(tester, 'drawing-measure'), isNot('264.3 acres'));
    await tapBar(tester, 'Save');
    final shape =
        readGeometry((await map.row(stored.id)).geometry).geometry!
            as AreaGeometry;
    expect(shape.parts.single.outer, contains(gp(30.02, -97.99)));
  });
}
