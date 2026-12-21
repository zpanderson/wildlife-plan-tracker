// S03-11: drawing lines and areas by tapping, with "Add point" at the
// crosshair and "Add my position", Undo, Finish and Cancel, the rectangle
// and circle tools, and moving a saved shape's points; with the fake
// surface and a fake location service.
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/data/location_service_provider.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/discard_helpers.dart' show discardShapeChanges;
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import 'add_point_test.dart' show addFab, choose, menuLabels, typeField;

/// S03-6 AC5's rectangle, as taps.
final rectangleTaps = [
  gp(30.00, -98.00),
  gp(30.00, -97.99),
  gp(30.01, -97.99),
  gp(30.01, -98.00),
];

/// S03-6 AC4's bow-tie, as taps.
final bowTieTaps = [
  gp(30.00, -98.00),
  gp(30.01, -97.99),
  gp(30.01, -98.00),
  gp(30.00, -97.99),
];

/// Opens "Add to the map" and chooses [label] ("Line", "Area", "Property
/// boundary").
Future<void> startDrawing(WidgetTester tester, String label) async {
  await tester.tap(addFab);
  await tester.pumpAndSettle();
  final row = find.descendant(
    of: find.byType(AddToMapSheet),
    matching: find.text(label),
  );
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

/// Taps the map at each of [points], as the fake surface reports them.
Future<void> tapMap(
  WidgetTester tester,
  FeatureTestApp map,
  List<GeoPoint> points,
) async {
  for (final point in points) {
    map.surface.tap(point);
    await tester.pump();
  }
}

Finder get drawingBar => find.byKey(const ValueKey('drawing-bar'));
Finder get editBar => find.byKey(const ValueKey('shape-edit-bar'));

/// The bar's button labeled [label].
Finder barButton(String label) => find.ancestor(
  of: find.descendant(
    of: find.byWidgetPredicate(
      (w) =>
          w.key == const ValueKey('drawing-bar') ||
          w.key == const ValueKey('shape-edit-bar'),
    ),
    matching: find.text(label),
  ),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

bool enabled(WidgetTester tester, Finder button) =>
    tester.widget<ButtonStyleButton>(button).onPressed != null;

Future<void> tapBar(WidgetTester tester, String label) async {
  await tester.ensureVisible(barButton(label));
  await tester.pumpAndSettle();
  await tester.tap(barButton(label));
  await tester.pumpAndSettle();
}

String? barText(WidgetTester tester, String key) {
  final finder = find.byKey(ValueKey(key));
  if (finder.evaluate().isEmpty) return null;
  final widget = tester.widget(finder);
  if (widget is Text) return widget.data;
  return tester
      .widget<Text>(find.descendant(of: finder, matching: find.byType(Text)))
      .data;
}

/// Opens feature [id]'s sheet, as a tap on it does, and taps [button].
Future<void> sheetButton(
  WidgetTester tester,
  FeatureTestApp map,
  String id,
  String button,
) async {
  map.surface.tapFeature(id);
  await tester.pumpAndSettle();
  final target = find.descendant(
    of: find.byType(FeatureSheet),
    matching: find.text(button),
  );
  await tester.scrollUntilVisible(
    target,
    100,
    scrollable: find
        .descendant(
          of: find.byType(FeatureSheet),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<List<MapFeature>> storedFeatures(FeatureTestApp map) =>
    (map.db.select(map.db.mapFeatures)..orderBy([
          (f) => OrderingTerm.asc(f.createdAt),
          (f) => OrderingTerm.asc(f.id),
        ]))
        .get();

/// The one stored feature that isn't the seeded "Feeder 1".
Future<MapFeature> drawnFeature(FeatureTestApp map) async =>
    (await storedFeatures(map)).singleWhere((f) => f.name != 'Feeder 1');

/// A location service that records each call's timeout.
class RecordingLocationService extends FakeLocationService {
  RecordingLocationService(super.result);

  final timeouts = <Duration>[];

  @override
  Future<LocationResult> currentPosition({Duration timeout = locationTimeout}) {
    timeouts.add(timeout);
    return super.currentPosition(timeout: timeout);
  }
}

/// [map]'s app, with [location] in place of its plain fake.
Future<void> pumpWithLocation(
  WidgetTester tester,
  FeatureTestApp map,
  LocationService location,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...map.app.overrides,
        ...mapOverrides(tiles: map.tiles, surface: map.surface, location: null),
        locationServiceProvider.overrideWithValue(location),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<FeatureTestApp> mapWithProperty(
  WidgetTester tester, {
  Future<void> Function(FeatureTestApp map, Property property)? seed,
}) async {
  final map = FeatureTestApp();
  final property = await map.property('Rocking R');
  // A feature, so the camera has a target and the empty card stays away.
  await map.feeder(property.id, 'Feeder 1', at: gp(30.005, -97.995));
  await seed?.call(map, property);
  await map.pump(tester);
  await openMapTab(tester);
  return map;
}

void main() {
  group('S03-11 AC1: drawing starts, and points are added', () {
    for (final (label, closed) in [('Line', false), ('Area', true)]) {
      testWidgets('S03-11 AC1: "$label" in the add sheet starts drawing: the '
          'bar says "Tap the map to add points", with Undo (disabled), '
          'Cancel and Finish', (tester) async {
        final map = await mapWithProperty(tester);
        await startDrawing(tester, label);

        expect(drawingBar, findsOneWidget);
        expect(barText(tester, 'drawing-prompt'), 'Tap the map to add points');
        expect(enabled(tester, barButton('Undo')), isFalse);
        expect(find.byTooltip('Undo last point'), findsOneWidget);
        expect(barButton('Cancel'), findsOneWidget);
        expect(enabled(tester, barButton('Finish')), isFalse);
        expect(addFab, findsNothing);
        expect(find.byKey(const ValueKey('map-crosshair')), findsOneWidget);
        expect(map.surface.scene.handles, isEmpty);

        await tapMap(tester, map, rectangleTaps.take(3).toList());
        expect(enabled(tester, barButton('Undo')), isTrue);
        final scene = map.surface.scene;
        expect(
          scene.handles.map((h) => h.point),
          rectangleTaps.take(3),
          reason: 'each tap is a handle',
        );
        expect(scene.handles.map((h) => h.featureId), everyElement(sketchId));
        expect(scene.sketch!.points, rectangleTaps.take(3));
        expect(scene.sketch!.closed, closed, reason: 'open for a line');
      });
    }

    testWidgets("S03-11 AC1: an area's bar shows its acreage as it grows", (
      tester,
    ) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tapMap(tester, map, rectangleTaps.take(2).toList());
      expect(barText(tester, 'drawing-measure'), isNull);
      await tapMap(tester, map, [rectangleTaps[2]]);
      expect(barText(tester, 'drawing-measure'), '132.1 acres');
      await tapMap(tester, map, [rectangleTaps[3]]);
      expect(barText(tester, 'drawing-measure'), '264.3 acres');
    });

    testWidgets("S03-11 AC1: a line's bar shows its length as it grows", (
      tester,
    ) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Line');
      await tapMap(tester, map, [gp(30.00, -98.00)]);
      expect(barText(tester, 'drawing-measure'), isNull);
      await tapMap(tester, map, [gp(30.02, -98.00), gp(30.02, -97.97)]);
      expect(barText(tester, 'drawing-measure'), '3.18 miles');
    });

    testWidgets('S03-11 AC1: "Add point" (56 dp) adds a point at the '
        "crosshair, the camera's center", (tester) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      expect(tester.getSize(barButton('Add point')).height, 56);
      map.surface.camera!.center = gp(30.012345, -97.987654);
      await tapBar(tester, 'Add point');
      expect(map.surface.scene.handles.single.point, gp(30.012345, -97.987654));
    });

    testWidgets('S03-11 AC1: "Add my position" adds one point from one fix '
        '(30-second timeout), with its accuracy line', (tester) async {
      final map = FeatureTestApp();
      final location = RecordingLocationService(
        const LocationFound(
          latitude: 30.751024,
          longitude: -98.675413,
          accuracyMeters: 8,
        ),
      );
      final property = await map.property('Rocking R');
      await map.feeder(property.id, 'Feeder 1');
      await pumpWithLocation(tester, map, location);
      await openMapTab(tester);
      await startDrawing(tester, 'Line');

      await tapBar(tester, 'Add my position');
      expect(location.calls, 1, reason: 'one fix per press (NFR-8)');
      expect(location.timeouts, [const Duration(seconds: 30)]);
      expect(map.surface.scene.handles.single.point, gp(30.751024, -98.675413));
      expect(barText(tester, 'drawing-accuracy'), 'Accurate to about 26 ft');
      expect(find.textContaining('only accurate to about'), findsNothing);
    });

    // S04-30 AC4 (2026-12-04) gives drawing its own warning in place of
    // S03-9 AC2's, which spoke of saving.
    testWidgets('S03-11 AC1: a fix less accurate than 100 ft adds the point '
        "with the drawing's warning (S04-30 AC4), which never blocks", (
      tester,
    ) async {
      final map = FeatureTestApp();
      final location = RecordingLocationService(
        const LocationFound(
          latitude: 30.751024,
          longitude: -98.675413,
          accuracyMeters: 48.77,
        ),
      );
      final property = await map.property('Rocking R');
      await map.feeder(property.id, 'Feeder 1');
      await pumpWithLocation(tester, map, location);
      await openMapTab(tester);
      await startDrawing(tester, 'Line');
      await tapBar(tester, 'Add my position');
      expect(barText(tester, 'drawing-accuracy'), 'Accurate to about 160 ft');
      expect(
        find.text(
          'Your position is only accurate to about 160 ft. Tap the map or use '
          '"Add point" to place this point exactly, or keep it.',
        ),
        findsOneWidget,
      );
      await tapMap(tester, map, [gp(30.76, -98.67)]);
      expect(enabled(tester, barButton('Finish')), isTrue);
    });

    for (final (result, message) in [
      (
        const LocationPermissionDenied(),
        'Location is off for Wildlife Plan Tracker. Allow it in Android '
            'Settings, or long-press the map to place the point.',
      ),
      (
        const LocationOff(),
        "Turn on location in Android's quick settings, or long-press the map "
            'to place the point.',
      ),
      (
        const LocationTimedOut(),
        "Couldn't find your position. Try again in the open, or long-press "
            'the map.',
      ),
    ]) {
      testWidgets('S03-11 AC1: "Add my position" with no fix shows S03-9 '
          "AC3's message (${result.runtimeType}) and adds nothing", (
        tester,
      ) async {
        final map = await mapWithProperty(tester);
        map.location.result = result;
        await startDrawing(tester, 'Area');
        await tapBar(tester, 'Add my position');
        expect(find.text(message), findsOneWidget);
        expect(map.surface.scene.handles, isEmpty);
        expect(drawingBar, findsOneWidget);
      });
    }

    testWidgets('S03-11 AC1: a long-press while drawing adds a point, as a '
        'tap does, and opens no form', (tester) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Line');
      map.surface.longPress(gp(30.0, -98.0));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(map.surface.scene.handles.single.point, gp(30.0, -98.0));
    });

    testWidgets('S03-11 AC1: double-tap zoom is off while drawing, and on '
        'again after', (tester) async {
      final map = await mapWithProperty(tester);
      expect(map.surface.surface.doubleTapZoom, isTrue);
      await startDrawing(tester, 'Area');
      expect(map.surface.surface.doubleTapZoom, isFalse);
      await tapBar(tester, 'Cancel');
      expect(drawingBar, findsNothing);
      expect(map.surface.surface.doubleTapZoom, isTrue);
    });

    testWidgets('S03-11 AC1: while drawing, a tap on a feature is a tap on '
        'the map: features and the boundary open nothing', (tester) async {
      final map = await mapWithProperty(tester);
      expect(map.surface.surface.onFeatureTap, isNotNull);
      await startDrawing(tester, 'Area');
      expect(map.surface.surface.onFeatureTap, isNull);
      expect(map.surface.surface.onBoundaryTap, isNull);
      expect(map.surface.surface.onTap, isNotNull);
    });
  });

  group('S03-11 AC2: Finish', () {
    testWidgets('S03-11 AC2: Finish is enabled from 2 points for a line', (
      tester,
    ) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Line');
      await tapMap(tester, map, [rectangleTaps[0]]);
      expect(enabled(tester, barButton('Finish')), isFalse);
      await tapMap(tester, map, [rectangleTaps[1]]);
      expect(enabled(tester, barButton('Finish')), isTrue);
    });

    testWidgets('S03-11 AC2: Finish is enabled from 3 points for an area', (
      tester,
    ) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tapMap(tester, map, rectangleTaps.take(2).toList());
      expect(enabled(tester, barButton('Finish')), isFalse);
      await tapMap(tester, map, [rectangleTaps[2]]);
      expect(enabled(tester, barButton('Finish')), isTrue);
    });

    testWidgets("S03-11 AC2 (O12): edges that cross show S03-6 AC4's message "
        'in the bar, and drawing goes on', (tester) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tapMap(tester, map, bowTieTaps);
      await tapBar(tester, 'Finish');
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(
        barText(tester, 'drawing-error'),
        "The area's edges cross. Move a point so they don't.",
      );
      expect(map.surface.scene.handles, hasLength(4));
      expect(drawingBar, findsOneWidget);
      // Undo back to the first and tap the rest in order: Finish works.
      await tapBar(tester, 'Undo');
      expect(barText(tester, 'drawing-error'), isNull);
      await tapBar(tester, 'Undo');
      await tapBar(tester, 'Undo');
      await tapMap(tester, map, rectangleTaps.skip(1).toList());
      await tapBar(tester, 'Finish');
      expect(find.byType(FeatureFormScreen), findsOneWidget);
    });

    testWidgets('S03-11 AC2 (M4): more than 2,000 points blocks Finish with '
        'the count', (tester) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Line');
      for (var i = 0; i <= maxShapePoints; i++) {
        map.surface.tap(gp(30 + i * 0.00001, -98 + (i % 2) * 0.00001));
      }
      await tester.pumpAndSettle();
      await tapBar(tester, 'Finish');
      expect(
        barText(tester, 'drawing-error'),
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
      expect(find.byType(FeatureFormScreen), findsNothing);
    });

    testWidgets('S03-11 AC2: a line opens the feature form with the 4 line '
        'types, "Other line" included', (tester) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Line');
      await tapMap(tester, map, [gp(30.00, -98.00), gp(30.01, -98.00)]);
      await tapBar(tester, 'Finish');
      expect(find.text('New line'), findsOneWidget);
      expect(await menuLabels(tester, typeField), [
        'Spotlight route',
        'Fence',
        'Road',
        'Other line',
      ]);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('feature-measure'))).data,
        '0.69 miles',
      );
    });

    testWidgets('S03-11 AC2: an area opens the feature form with the 5 area '
        'types and its acreage; Save stores it and drawing ends', (
      tester,
    ) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tapMap(tester, map, rectangleTaps);
      await tapBar(tester, 'Finish');
      expect(find.text('New area'), findsOneWidget);
      expect(await menuLabels(tester, typeField), [
        'Food plot',
        'Brush treatment',
        'Burn unit',
        'Pasture',
        'Other area',
      ]);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('feature-measure'))).data,
        '264.3 acres',
      );

      await choose(tester, typeField, 'Food plot');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(find.text('Food plot 1 added'), findsOneWidget);
      expect(drawingBar, findsNothing);
      expect(addFab, findsOneWidget);
      final stored = await drawnFeature(map);
      expect(stored.type, 'foodPlot');
      expect(stored.activity, Activity.supplementalFood);
      expect(stored.geometry, toGeoJson(AreaGeometry.ring(rectangleTaps)));
    });

    testWidgets('S03-11 AC2: leaving the form unsaved goes back to the '
        'drawing, with its points', (tester) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tapMap(tester, map, rectangleTaps);
      await tapBar(tester, 'Finish');
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(drawingBar, findsOneWidget);
      expect(map.surface.scene.handles, hasLength(4));
      expect(await storedFeatures(map), hasLength(1));
    });
  });

  group('S03-11 AC3: Undo', () {
    testWidgets('S03-11 AC3: Undo removes the last point, and repeated Undo '
        'removes them all', (tester) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tapMap(tester, map, rectangleTaps);
      await tapBar(tester, 'Undo');
      expect(
        map.surface.scene.handles.map((h) => h.point),
        rectangleTaps.take(3),
      );
      for (var i = 0; i < 3; i++) {
        await tapBar(tester, 'Undo');
      }
      expect(map.surface.scene.handles, isEmpty);
      expect(enabled(tester, barButton('Undo')), isFalse);
    });

    testWidgets('S03-11 AC3: tapping the same spot twice adds one point', (
      tester,
    ) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Line');
      await tapMap(tester, map, [rectangleTaps[0], rectangleTaps[0]]);
      expect(map.surface.scene.handles, hasLength(1));
    });
  });

  group('S03-11 AC4: Cancel and back', () {
    testWidgets('S03-11 AC4: Cancel with points asks "Discard this '
        'drawing?"; "Keep drawing" keeps it and "Discard" ends it', (
      tester,
    ) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tapMap(tester, map, rectangleTaps.take(2).toList());
      await tapBar(tester, 'Cancel');
      expect(find.text('Discard this drawing?'), findsOneWidget);
      await tester.tap(find.text('Keep drawing'));
      await tester.pumpAndSettle();
      expect(drawingBar, findsOneWidget);
      expect(map.surface.scene.handles, hasLength(2));

      await tapBar(tester, 'Cancel');
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(drawingBar, findsNothing);
      expect(map.surface.scene.handles, isEmpty);
      expect(map.surface.scene.sketch, isNull);
      expect(addFab, findsOneWidget);
      expect(await storedFeatures(map), hasLength(1));
    });

    testWidgets('S03-11 AC4: with no points, Cancel ends drawing at once', (
      tester,
    ) async {
      await mapWithProperty(tester);
      await startDrawing(tester, 'Line');
      await tapBar(tester, 'Cancel');
      expect(find.text('Discard this drawing?'), findsNothing);
      expect(drawingBar, findsNothing);
    });

    testWidgets('S03-11 AC4: system back does the same as Cancel: asks with '
        'points, ends at once without', (tester) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tapMap(tester, map, [rectangleTaps[0]]);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard this drawing?'), findsOneWidget);
      await tester.tap(find.text('Keep drawing'));
      await tester.pumpAndSettle();
      expect(drawingBar, findsOneWidget);
      expect(find.byType(MapScreen), findsOneWidget);

      await tapBar(tester, 'Undo');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard this drawing?'), findsNothing);
      expect(drawingBar, findsNothing);
      expect(find.byType(MapScreen), findsOneWidget);
    });
  });

  group('S03-11 AC5: the rectangle and circle tools', () {
    Finder segment(String label) => find.descendant(
      of: find.byKey(const ValueKey('drawing-tool')),
      matching: find.text(label),
    );

    testWidgets('S03-11 AC5: an area\'s bar has "Points", "Rectangle" and '
        '"Circle"; a line\'s has none', (tester) async {
      await mapWithProperty(tester);
      await startDrawing(tester, 'Line');
      expect(find.byKey(const ValueKey('drawing-tool')), findsNothing);
      await tapBar(tester, 'Cancel');
      await startDrawing(tester, 'Area');
      final tools = tester.widget<SegmentedButton<DrawingTool>>(
        find.byKey(const ValueKey('drawing-tool')),
      );
      expect(tools.segments.map((s) => (s.label! as Text).data), [
        'Points',
        'Rectangle',
        'Circle',
      ]);
      expect(tools.selected, {DrawingTool.points});
    });

    testWidgets('S03-11 AC5: Rectangle: the prompt, then two corners make '
        "S03-6 AC6's rectangle, and Finish opens the form; it is saved as an "
        'ordinary area', (tester) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tester.tap(segment('Rectangle'));
      await tester.pumpAndSettle();
      expect(
        barText(tester, 'drawing-prompt'),
        'Tap one corner, then the opposite corner.',
      );
      await tapMap(tester, map, [gp(30.00, -98.00)]);
      expect(enabled(tester, barButton('Finish')), isFalse);
      await tapMap(tester, map, [gp(30.01, -97.99)]);
      expect(map.surface.scene.sketch!.points, rectangleTaps);
      expect(map.surface.scene.handles, hasLength(2));
      expect(barText(tester, 'drawing-measure'), '264.3 acres');
      await tapBar(tester, 'Finish');
      await choose(tester, typeField, 'Pasture');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      final stored = await drawnFeature(map);
      expect(stored.type, 'pasture');
      expect(stored.geometry, toGeoJson(AreaGeometry.ring(rectangleTaps)));
    });

    testWidgets("S03-11 AC5: the rectangle's error shows in the bar", (
      tester,
    ) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tester.tap(segment('Rectangle'));
      await tester.pumpAndSettle();
      await tapMap(tester, map, [gp(30.00, -98.00), gp(30.00, -97.99)]);
      expect(
        barText(tester, 'drawing-error'),
        'Tap two opposite corners of the rectangle.',
      );
      expect(map.surface.scene.handles, hasLength(1));
    });

    testWidgets('S03-11 AC5: Circle: the prompt, then the center and an edge '
        "point make S03-6 AC7's 64-point polygon, saved as an ordinary area", (
      tester,
    ) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tester.tap(segment('Circle'));
      await tester.pumpAndSettle();
      expect(
        barText(tester, 'drawing-prompt'),
        'Tap the center, then a point on its edge.',
      );
      await tapMap(tester, map, [gp(30.0, -98.0), gp(30.000902, -98.0)]);
      expect(map.surface.scene.sketch!.points, hasLength(64));
      expect(barText(tester, 'drawing-measure'), '7.7 acres');
      await tapBar(tester, 'Finish');
      await choose(tester, typeField, 'Food plot');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      final stored = await drawnFeature(map);
      final shape = readGeometry(stored.geometry).geometry! as AreaGeometry;
      expect(shape.parts.single.outer, hasLength(64));
    });

    testWidgets("S03-11 AC5: the circle's error shows in the bar", (
      tester,
    ) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tester.tap(segment('Circle'));
      await tester.pumpAndSettle();
      await tapMap(tester, map, [gp(30.0, -98.0), gp(30.000005, -98.0)]);
      expect(
        barText(tester, 'drawing-error'),
        "Tap a point on the circle's edge, away from its center.",
      );
    });

    testWidgets("S03-11 AC5: switching tool with points drawn asks AC4's "
        'question first', (tester) async {
      final map = await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tapMap(tester, map, rectangleTaps.take(2).toList());
      await tester.tap(segment('Circle'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this drawing?'), findsOneWidget);
      await tester.tap(find.text('Keep drawing'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SegmentedButton<DrawingTool>>(
              find.byKey(const ValueKey('drawing-tool')),
            )
            .selected,
        {DrawingTool.points},
      );
      expect(map.surface.scene.handles, hasLength(2));

      await tester.tap(segment('Circle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(
        barText(tester, 'drawing-prompt'),
        'Tap the center, then a point on its edge.',
      );
      expect(map.surface.scene.handles, isEmpty);
    });

    testWidgets('S03-11 AC5: switching tool with no points asks nothing', (
      tester,
    ) async {
      await mapWithProperty(tester);
      await startDrawing(tester, 'Area');
      await tester.tap(segment('Rectangle'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this drawing?'), findsNothing);
      expect(
        barText(tester, 'drawing-prompt'),
        'Tap one corner, then the opposite corner.',
      );
    });
  });

  group('S03-11 AC6: Edit shape', () {
    testWidgets('S03-11 AC6: the sheet offers "Edit shape" for a line and an '
        'area of one part; not for a point, an area of two parts or with a '
        "hole, or a shape this version can't read (Q103)", (tester) async {
      late final Map<String, String> ids;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          final twoParts = AreaGeometry([
            AreaPart(rectangleTaps),
            AreaPart([
              gp(30.00, -97.98),
              gp(30.00, -97.97),
              gp(30.01, -97.97),
              gp(30.01, -97.98),
            ]),
          ]);
          final holed = AreaGeometry([
            AreaPart(
              rectangleTaps,
              holes: [
                [
                  gp(30.004, -97.996),
                  gp(30.006, -97.996),
                  gp(30.006, -97.994),
                  gp(30.004, -97.994),
                ],
              ],
            ),
          ]);
          ids = {
            'line': (await map.add(property.id, 'Route', route)).id,
            'area': (await map.add(property.id, 'Plot', rectangle)).id,
            'point': (await map.feeder(property.id, 'Feeder 2')).id,
            'two parts': (await map.add(property.id, 'Pair', twoParts)).id,
            'hole': (await map.add(property.id, 'Ring', holed)).id,
          };
          await map.raw(
            'unreadable',
            property.id,
            type: 'windmill',
            geometry: collectionGeoJson,
            name: 'Windmill',
          );
        },
      );
      for (final MapEntry(key: kind, value: id) in {
        ...ids,
        'unreadable': 'unreadable',
      }.entries) {
        map.surface.tapFeature(id);
        await tester.pumpAndSettle();
        final offered = find
            .descendant(
              of: find.byType(FeatureSheet),
              matching: find.text('Edit shape', skipOffstage: false),
            )
            .evaluate()
            .isNotEmpty;
        expect(offered, kind == 'line' || kind == 'area', reason: kind);
        Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('S03-11 AC6: "Edit shape" shows a handle on each point; the '
        'shape and its acreage follow a dragged handle; Save stores it once, '
        'as one change', (tester) async {
      late String id;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          id = (await map.add(
            property.id,
            'Plot',
            rectangle,
            activity: Activity.supplementalFood,
          )).id;
        },
      );
      await sheetButton(tester, map, id, 'Edit shape');
      expect(find.byType(FeatureSheet), findsNothing);
      expect(editBar, findsOneWidget);
      expect(barText(tester, 'drawing-prompt'), 'Drag a point to move it.');
      expect(barText(tester, 'drawing-measure'), '264.3 acres');
      var scene = map.surface.scene;
      expect(scene.handles.map((h) => h.point), rectangleTaps);
      expect(scene.handles.map((h) => h.featureId), everyElement(id));
      // The feature is drawn as the shape being edited, not twice.
      expect(scene.areas.map((a) => a.featureId), isNot(contains(id)));
      expect(
        scene.sketch!.strokeColor,
        activityColor(Activity.supplementalFood),
      );
      expect(map.surface.surface.doubleTapZoom, isFalse);
      expect(map.surface.surface.onVertexDrag, isNotNull);

      map.surface.dragVertex(id, 2, [gp(30.01, -97.985), gp(30.01, -97.98)]);
      await tester.pump();
      scene = map.surface.scene;
      expect(scene.sketch!.points[2], gp(30.01, -97.98));
      expect(scene.handles[2].point, gp(30.01, -97.98));
      expect(barText(tester, 'drawing-measure'), '396.4 acres');

      final recorder = ChangeRecorder(map.db);
      // S05-1 AC9 (2026-12-05): from schema 5 a shape's history is kept on
      // the feature's placement (M10), not on map_features.geometry, which
      // is derived (D36).
      final before = await recorder.changesFor(
        'map_feature_placements',
        firstPlacementId(id),
      );
      await tapBar(tester, 'Save');
      expect(editBar, findsNothing);
      final stored = await map.row(id);
      expect(
        stored.geometry,
        toGeoJson(
          AreaGeometry.ring([
            gp(30.00, -98.00),
            gp(30.00, -97.99),
            gp(30.01, -97.98),
            gp(30.01, -98.00),
          ]),
        ),
      );
      final after = await recorder.changesFor(
        'map_feature_placements',
        firstPlacementId(id),
      );
      expect(after.length - before.length, 1, reason: 'one save, one change');
      expect(map.surface.scene.areas.map((a) => a.featureId), contains(id));
    });

    testWidgets("S03-11 AC6: a line's length follows its points", (
      tester,
    ) async {
      late String id;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          id = (await map.add(property.id, 'Route', route)).id;
        },
      );
      await sheetButton(tester, map, id, 'Edit shape');
      expect(barText(tester, 'drawing-measure'), '3.18 miles');
      expect(map.surface.scene.sketch!.closed, isFalse);
      map.surface.dragVertex(id, 2, [gp(30.02, -97.99)]);
      await tester.pump();
      expect(barText(tester, 'drawing-measure'), '1.98 miles');
    });

    testWidgets('S03-11 AC6: a crossing made while a handle moves shows in '
        'the bar without ending the drag; moving on clears it', (tester) async {
      late String id;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          id = (await map.add(property.id, 'Plot', rectangle)).id;
        },
      );
      await sheetButton(tester, map, id, 'Edit shape');
      map.surface.surface.onVertexDrag!(id, 1, gp(30.015, -97.995));
      await tester.pump();
      expect(
        barText(tester, 'drawing-error'),
        "The area's edges cross. Move a point so they don't.",
      );
      expect(barText(tester, 'drawing-measure'), "Can't be measured");
      // Still dragging: the next position comes in.
      map.surface.surface.onVertexDrag!(id, 1, gp(29.99, -97.99));
      await tester.pump();
      expect(barText(tester, 'drawing-error'), isNull);
      map.surface.surface.onVertexDragEnd!(id, 1);
      await tester.pump();
      expect(map.surface.scene.handles[1].point, gp(29.99, -97.99));
    });

    testWidgets('S03-11 AC6: "Undo" undoes the last move', (tester) async {
      late String id;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          id = (await map.add(property.id, 'Plot', rectangle)).id;
        },
      );
      await sheetButton(tester, map, id, 'Edit shape');
      expect(enabled(tester, barButton('Undo')), isFalse);
      expect(find.byTooltip('Undo last move'), findsOneWidget);
      map.surface.dragVertex(id, 0, [gp(29.995, -98.0), gp(29.99, -98.0)]);
      map.surface.dragVertex(id, 2, [gp(30.02, -97.99)]);
      await tester.pump();
      await tapBar(tester, 'Undo');
      expect(map.surface.scene.handles[2].point, rectangleTaps[2]);
      expect(map.surface.scene.handles[0].point, gp(29.99, -98.0));
      await tapBar(tester, 'Undo');
      expect(map.surface.scene.handles.map((h) => h.point), rectangleTaps);
      expect(enabled(tester, barButton('Undo')), isFalse);
    });

    testWidgets('S03-11 AC6: "Cancel" puts the shape back, and writes '
        'nothing', (tester) async {
      late String id;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          id = (await map.add(property.id, 'Plot', rectangle)).id;
        },
      );
      final before = await map.row(id);
      await sheetButton(tester, map, id, 'Edit shape');
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      await tapBar(tester, 'Cancel');
      // Changed on 2026-12-05 (S04-33 AC3): with a point moved, Cancel asks
      // "Discard changes to this shape?" first; "Discard" puts it back.
      await discardShapeChanges(tester);
      expect(editBar, findsNothing);
      expect(map.surface.scene.handles, isEmpty);
      expect(map.surface.scene.sketch, isNull);
      final area = map.surface.scene.areas.singleWhere(
        (a) => a.featureId == id,
      );
      expect(area.parts.single.outer, rectangleTaps);
      final after = await map.row(id);
      expect(after.geometry, before.geometry);
      expect(after.updatedAt, before.updatedAt);
    });

    testWidgets('S03-11 AC6: system back while editing does what "Cancel" '
        'does', (tester) async {
      late String id;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          id = (await map.add(property.id, 'Plot', rectangle)).id;
        },
      );
      await sheetButton(tester, map, id, 'Edit shape');
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      // Changed on 2026-12-05 (S04-33 AC3): Back asks first, as Cancel does.
      await discardShapeChanges(tester);
      expect(editBar, findsNothing);
      expect(find.byType(MapScreen), findsOneWidget);
      expect((await map.row(id)).geometry, toGeoJson(rectangle));
    });

    testWidgets('S03-11 AC6: Save runs the full S03-6 AC4: a crossing the '
        'moved edges don\'t make blocks Save, in the bar', (tester) async {
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          // A stored area whose crossing doesn't involve point 4 (O12).
          await map.raw(
            'crossing',
            property.id,
            type: 'foodPlot',
            geometry:
                '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30.01],'
                '[-98,30.01],[-97.99,30],[-97.995,29.995],[-98,30]]]}',
            name: 'Odd plot',
            activity: 'supplementalFood',
          );
        },
      );
      await sheetButton(tester, map, 'crossing', 'Edit shape');
      expect(
        barText(tester, 'drawing-error'),
        "The area's edges cross. Move a point so they don't.",
        reason: 'the stored shape is checked when editing starts',
      );
      map.surface.dragVertex('crossing', 4, [gp(29.994, -97.995)]);
      await tester.pump();
      // Changed on 2026-12-05 (S04-33 AC1): the moved edges are clear, but
      // the full check when the drag ends keeps the crossing's message (it
      // was null here before).
      expect(
        barText(tester, 'drawing-error'),
        "The area's edges cross. Move a point so they don't.",
      );
      expect(barText(tester, 'drawing-measure'), "Can't be measured");
      final before = await map.row('crossing');
      await tapBar(tester, 'Save');
      expect(editBar, findsOneWidget);
      expect(
        barText(tester, 'drawing-error'),
        "The area's edges cross. Move a point so they don't.",
      );
      expect((await map.row('crossing')).geometry, before.geometry);
    });

    testWidgets('S03-11 AC6 (O12): a stored area that crosses can be fixed '
        'here, and saves once it passes', (tester) async {
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          await map.raw(
            'bow-tie',
            property.id,
            type: 'foodPlot',
            geometry: bowTieGeoJson,
            name: 'Odd plot',
            activity: 'supplementalFood',
          );
        },
      );
      await sheetButton(tester, map, 'bow-tie', 'Edit shape');
      expect(barText(tester, 'drawing-measure'), "Can't be measured");
      map.surface.dragVertex('bow-tie', 1, [gp(30.00, -97.99)]);
      map.surface.dragVertex('bow-tie', 2, [gp(30.01, -97.99)]);
      map.surface.dragVertex('bow-tie', 3, [gp(30.01, -98.00)]);
      await tester.pump();
      expect(barText(tester, 'drawing-error'), isNull);
      expect(barText(tester, 'drawing-measure'), '264.3 acres');
      await tapBar(tester, 'Save');
      // S05-4 AC3 (2026-12-06): the raw row was added in March, so Save asks
      // "It changed" or "Fix the outline"; the fix is the write this test
      // pins.
      await tester.ensureVisible(find.text('Fix the outline'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fix the outline'));
      await tester.pumpAndSettle();
      expect(editBar, findsNothing);
      expect(
        (await map.row('bow-tie')).geometry,
        toGeoJson(AreaGeometry.ring(rectangleTaps)),
      );
    });

    testWidgets('S03-11 AC6: a circle area edits like any other area, with a '
        'handle on each of its 64 points', (tester) async {
      late String id;
      final circle = circleToPolygon(
        gp(30.0, -98.0),
        gp(30.000902, -98.0),
      ).points!;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          id = (await map.add(
            property.id,
            'Round plot',
            AreaGeometry.ring(circle),
          )).id;
        },
      );
      await sheetButton(tester, map, id, 'Edit shape');
      final handles = map.surface.scene.handles;
      expect(handles, hasLength(64));
      // Its east point (stored counter-clockwise, D15), pulled further east.
      final east = handles.indexWhere((h) => h.point == gp(30.0, -97.998964));
      expect(east, isNot(-1));
      map.surface.dragVertex(id, east, [gp(30.0, -97.997)]);
      await tester.pump();
      await tapBar(tester, 'Save');
      expect(editBar, findsNothing);
      final shape =
          readGeometry((await map.row(id)).geometry).geometry! as AreaGeometry;
      expect(shape.parts.single.outer, hasLength(64));
      expect(shape.parts.single.outer, contains(gp(30.0, -97.997)));
    });

    testWidgets('S03-11 AC6: "Save" with nothing moved writes nothing', (
      tester,
    ) async {
      late String id;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          id = (await map.add(property.id, 'Plot', rectangle)).id;
        },
      );
      final before = await map.row(id);
      await sheetButton(tester, map, id, 'Edit shape');
      await tapBar(tester, 'Save');
      expect(editBar, findsNothing);
      expect((await map.row(id)).updatedAt, before.updatedAt);
    });
  });

  group('S03-11 AC7: saved lines and areas', () {
    testWidgets("S03-11 AC7: saved lines and areas show in their activity's "
        'color (gray with none), and tapping one opens its sheet', (
      tester,
    ) async {
      late String area;
      late String line;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          area = (await map.add(
            property.id,
            'Burn unit 1',
            rectangle,
            type: MapFeatureType.burnUnit,
            activity: Activity.habitatControl,
          )).id;
          line = (await map.add(
            property.id,
            'Fence 1',
            route,
            type: MapFeatureType.fence,
          )).id;
        },
      );
      final scene = map.surface.scene;
      final drawnArea = scene.areas.singleWhere((a) => a.featureId == area);
      expect(drawnArea.strokeColor, activityColor(Activity.habitatControl));
      final drawnLine = scene.lines.singleWhere((l) => l.featureId == line);
      expect(drawnLine.color, activityColor(null));

      for (final (id, name) in [(area, 'Burn unit 1'), (line, 'Fence 1')]) {
        map.surface.tapFeature(id);
        await tester.pumpAndSettle();
        expect(find.byType(FeatureSheet), findsOneWidget);
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('feature-sheet-name')))
              .data,
          name,
        );
        Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
        await tester.pumpAndSettle();
      }
    });
  });

  group('S03-11 AC8: accessibility', () {
    for (final brightness in Brightness.values) {
      testWidgets('S03-11 AC8: the drawing bar with sample data (an area, its '
          'tools, a GPS point with its warning, and an error) passes the '
          'guidelines (${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final map = await mapWithProperty(tester);
        map.location.result = const LocationFound(
          latitude: 30.0,
          longitude: -98.0,
          accuracyMeters: 48.77,
        );
        await startDrawing(tester, 'Area');
        await tapBar(tester, 'Add my position');
        await tapMap(tester, map, bowTieTaps.skip(1).toList());
        await tapBar(tester, 'Finish');
        expect(find.byKey(const ValueKey('drawing-error')), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });

      testWidgets('S03-11 AC8: the shape-editing bar passes the guidelines '
          '(${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        late String id;
        final map = await mapWithProperty(
          tester,
          seed: (map, property) async {
            id = (await map.add(property.id, 'Plot', rectangle)).id;
          },
        );
        await sheetButton(tester, map, id, 'Edit shape');
        map.surface.surface.onVertexDrag!(id, 1, gp(30.015, -97.995));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('drawing-error')), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });

      testWidgets('S03-11 AC8: the form for a new area with sample data passes '
          'the guidelines (${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final map = await mapWithProperty(tester);
        await startDrawing(tester, 'Area');
        await tapMap(tester, map, rectangleTaps);
        await tapBar(tester, 'Finish');
        await choose(tester, typeField, 'Food plot');
        await tester.enterText(
          find.byKey(const ValueKey('feature-notes')),
          'North of the tank',
        );
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -600),
        );
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });

      testWidgets('S03-11 AC8: the add sheet with "Line", "Area" and '
          '"Property boundary" passes the guidelines (${brightness.name})', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await mapWithProperty(tester);
        await tester.tap(addFab);
        await tester.pumpAndSettle();
        final last = find.text(AddSheetTexts.boundary);
        await tester.ensureVisible(last);
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  });
}
