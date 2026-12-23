// S03-12: drawing the property boundary, its sheet, offering its acreage as
// total acres, editing and deleting it; with the fake surface.
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/boundary_box_helpers.dart'
    show removeFromEveryYear, tapBox;
import '../../support/discard_helpers.dart' show discardShapeChanges;
import '../../support/feature_helpers.dart';
import '../../support/test_app.dart';
import '../log/map_location_test.dart' show openPicker, pickerRow;
import 'add_point_test.dart' show addFab;
import 'draw_shapes_test.dart'
    show
        barButton,
        barText,
        bowTieTaps,
        drawingBar,
        editBar,
        enabled,
        rectangleTaps,
        startDrawing,
        tapBar,
        tapMap;

/// S03-6 AC5's rectangle, as the boundary: 264.3 acres.
final boundaryArea = AreaGeometry.ring(rectangleTaps);

/// "Hilltop Ranch", current, with [totalAcres] and [wildlifeAcres], a feeder
/// (so the map has something to fit), and [boundary] when given.
Future<(FeatureTestApp, Property)> hilltop(
  WidgetTester tester, {
  double? totalAcres,
  double? wildlifeAcres,
  AreaGeometry? boundary,
  String? boundaryText,
  bool withFeeder = true,
}) async {
  final map = FeatureTestApp();
  final property = await map.app.addProperty(
    'Hilltop Ranch',
    totalAcres: totalAcres,
    wildlifeAcres: wildlifeAcres,
  );
  await map.app.setLastProperty(property.id);
  if (withFeeder) {
    await map.feeder(property.id, 'Feeder 1', at: gp(30.005, -97.995));
  }
  final text = boundaryText ?? (boundary == null ? null : toGeoJson(boundary));
  if (text != null) await setStoredBoundary(map, property.id, text);
  await map.pump(tester);
  await openMapTab(tester);
  return (map, property);
}

/// The boundary as another phone or an import could leave it (D16, O12).
Future<void> setStoredBoundary(
  FeatureTestApp map,
  String propertyId,
  String text,
) => map.db.customStatement('UPDATE properties SET boundary = ? WHERE id = ?', [
  text,
  propertyId,
]);

Future<Property> stored(FeatureTestApp map, String id) => (map.db.select(
  map.db.properties,
)..where((p) => p.id.equals(id))).getSingle();

/// Draws S03-6 AC5's rectangle as the boundary and taps Finish.
Future<void> drawBoundary(WidgetTester tester, FeatureTestApp map) async {
  await startDrawing(tester, 'Property boundary');
  await tapMap(tester, map, rectangleTaps);
  await tapBar(tester, 'Finish');
}

Finder sheetButton(String label) => find.ancestor(
  of: find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is BoundarySheet || w is BoundaryFinishSheet,
    ),
    matching: find.text(label),
  ),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

Future<void> tapSheet(WidgetTester tester, String label) async {
  await tester.ensureVisible(sheetButton(label));
  await tester.pumpAndSettle();
  await tester.tap(sheetButton(label));
  await tester.pumpAndSettle();
}

String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

Future<void> openBoundary(WidgetTester tester, FeatureTestApp map) async {
  map.surface.tapBoundary();
  await tester.pumpAndSettle();
  expect(find.byType(BoundarySheet), findsOneWidget);
}

Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

void main() {
  group('S03-12 AC1: drawing starts', () {
    testWidgets('S03-12 AC1: "Property boundary" in the add sheet starts '
        'drawing as an area, with the tools, and the bar says "Tap the map to '
        'outline your property"', (tester) async {
      final (map, _) = await hilltop(tester, totalAcres: 264.3);
      await startDrawing(tester, 'Property boundary');
      expect(drawingBar, findsOneWidget);
      expect(
        barText(tester, 'drawing-prompt'),
        'Tap the map to outline your property',
      );
      expect(find.byKey(const ValueKey('drawing-tool')), findsOneWidget);
      expect(find.byKey(const ValueKey('map-crosshair')), findsOneWidget);
      await tapMap(tester, map, rectangleTaps);
      final sketch = map.surface.scene.sketch!;
      expect(sketch.closed, isTrue);
      expect(sketch.dashed, isTrue);
      expect(sketch.strokeColor, boundaryColor);
      expect(barText(tester, 'drawing-measure'), '264.3 acres');
    });

    testWidgets('S03-12 AC1: "Draw boundary" on S03-8 AC6\'s card starts '
        'drawing the boundary', (tester) async {
      await hilltop(tester, withFeeder: false);
      expect(find.text(emptyMapTitle), findsOneWidget);
      await tester.tap(find.text('Draw boundary'));
      await tester.pumpAndSettle();
      expect(
        barText(tester, 'drawing-prompt'),
        'Tap the map to outline your property',
      );
      expect(find.text(emptyMapTitle), findsNothing);
    });

    testWidgets('S03-12 AC1 (S03-9 AC1): with a boundary, the add sheet reads '
        '"Edit property boundary", which opens its sheet', (tester) async {
      final (_, _) = await hilltop(tester, boundary: boundaryArea);
      await tester.tap(addFab);
      await tester.pumpAndSettle();
      expect(find.text(AddSheetTexts.boundary), findsNothing);
      final row = find.text(AddSheetTexts.editBoundary);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(BoundarySheet), findsOneWidget);
      expect(drawingBar, findsNothing);
    });

    testWidgets('S03-12 AC1: the rectangle tool draws a boundary too', (
      tester,
    ) async {
      final (map, property) = await hilltop(tester, totalAcres: 264.3);
      await startDrawing(tester, 'Property boundary');
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('drawing-tool')),
          matching: find.text('Rectangle'),
        ),
      );
      await tester.pumpAndSettle();
      await tapMap(tester, map, [rectangleTaps[0], rectangleTaps[2]]);
      await tapBar(tester, 'Finish');
      await tapSheet(tester, 'Save');
      expect(
        (await stored(map, property.id)).boundary,
        toGeoJson(boundaryArea),
      );
    });
  });

  group('S03-12 AC2: Finish and Save', () {
    testWidgets('S03-12 AC2: Finish shows the sheet "Property boundary" with '
        '"Measures 264.3 acres", "Cancel" and "Save"; Save stores it, shows '
        'it white and dashed, and fits the camera to it', (tester) async {
      final (map, property) = await hilltop(tester, totalAcres: 264.3);
      // S03-29 AC18: the boundary never touches the map point.
      final point = toGeoJson(PointGeometry(gp(30.75, -98.68)));
      await map.db.customStatement(
        'UPDATE properties SET map_point = ? WHERE id = ?',
        [point, property.id],
      );
      await drawBoundary(tester, map);
      expect(find.byType(BoundaryFinishSheet), findsOneWidget);
      expect(find.text('Property boundary'), findsOneWidget);
      expect(textOf(tester, 'boundary-finish-measure'), 'Measures 264.3 acres');
      expect(sheetButton('Cancel'), findsOneWidget);
      expect(sheetButton('Save'), findsOneWidget);

      await tapSheet(tester, 'Save');
      expect(find.byType(BoundaryFinishSheet), findsNothing);
      expect(drawingBar, findsNothing);
      final row = await stored(map, property.id);
      expect(row.boundary, toGeoJson(boundaryArea));
      expect(row.mapPoint, point);
      final scene = map.surface.scene;
      expect(scene.boundary.single.dashed, isTrue);
      expect(scene.boundary.single.strokeColor, 0xFFFFFFFF);
      expect(scene.boundary.single.fillColor, 0);
      expect(scene.sketch, isNull);
      expect(
        map.surface.camera!.moves.last,
        FitToBounds(boundsOf(boundaryArea)),
      );
      expect(find.byType(AlertDialog), findsNothing, reason: 'AC3: same acres');
    });

    testWidgets('S03-12 AC2: "Cancel" on the sheet goes back to the drawing', (
      tester,
    ) async {
      final (map, property) = await hilltop(tester);
      await drawBoundary(tester, map);
      await tapSheet(tester, 'Cancel');
      expect(drawingBar, findsOneWidget);
      expect(map.surface.scene.handles, hasLength(4));
      expect((await stored(map, property.id)).boundary, isNull);
    });

    testWidgets('S03-12 AC2 (O12): edges that cross block Finish, as for an '
        'area', (tester) async {
      final (map, _) = await hilltop(tester);
      await startDrawing(tester, 'Property boundary');
      await tapMap(tester, map, bowTieTaps);
      await tapBar(tester, 'Finish');
      expect(find.byType(BoundaryFinishSheet), findsNothing);
      expect(
        barText(tester, 'drawing-error'),
        "The area's edges cross. Move a point so they don't.",
      );
    });
  });

  group("S03-12 AC3 to AC5: offering the boundary's acreage", () {
    testWidgets('S03-12 AC3: with no total acres, "Use the boundary\'s '
        'acreage?" says "Set Hilltop Ranch\'s total acres to 264.3?"; "Not '
        'now" changes nothing', (tester) async {
      final (map, property) = await hilltop(tester);
      await drawBoundary(tester, map);
      await tapSheet(tester, 'Save');
      expect(find.text("Use the boundary's acreage?"), findsOneWidget);
      expect(
        find.text("Set Hilltop Ranch's total acres to 264.3?"),
        findsOneWidget,
      );
      expect(dialogButton('Use 264.3'), findsOneWidget);
      await tester.tap(dialogButton('Not now'));
      await tester.pumpAndSettle();
      expect((await stored(map, property.id)).totalAcres, isNull);
    });

    testWidgets('S03-12 AC3: with total acres that differ, it says "Hilltop '
        'Ranch\'s total acres is 250. The boundary measures 264.3 acres." '
        'with "Keep 250" and "Use 264.3"', (tester) async {
      final (map, property) = await hilltop(tester, totalAcres: 250);
      await drawBoundary(tester, map);
      await tapSheet(tester, 'Save');
      expect(
        find.text(
          "Hilltop Ranch's total acres is 250. The boundary measures 264.3 "
          'acres.',
        ),
        findsOneWidget,
      );
      expect(dialogButton('Use 264.3'), findsOneWidget);
      await tester.tap(dialogButton('Keep 250'));
      await tester.pumpAndSettle();
      expect((await stored(map, property.id)).totalAcres, 250);
    });

    testWidgets('S03-12 AC3: with total acres within 0.05 acre, there is no '
        'dialog', (tester) async {
      final (map, _) = await hilltop(tester, totalAcres: 264.25);
      await drawBoundary(tester, map);
      await tapSheet(tester, 'Save');
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('S03-12 AC4: when "Use" would leave wildlife acres above '
        'total acres, the dialog says so with "OK", and nothing changes', (
      tester,
    ) async {
      final (map, property) = await hilltop(
        tester,
        totalAcres: 400,
        wildlifeAcres: 300,
      );
      await drawBoundary(tester, map);
      await tapSheet(tester, 'Save');
      expect(
        find.text(
          "Wildlife acres (300) would be more than the boundary's 264.3 "
          'acres. Check both in Edit property.',
        ),
        findsOneWidget,
      );
      expect(dialogButton('OK'), findsOneWidget);
      expect(find.textContaining('Use 264.3'), findsNothing);
      await tester.tap(dialogButton('OK'));
      await tester.pumpAndSettle();
      final row = await stored(map, property.id);
      expect(row.totalAcres, 400);
      expect(row.wildlifeAcres, 300);
    });

    testWidgets('S03-12 AC5: "Use" stores total acres rounded to one decimal '
        'place, stamps the property, and Edit property shows it, with the '
        'acreage rules worked out again', (tester) async {
      final (map, property) = await hilltop(
        tester,
        totalAcres: 250,
        wildlifeAcres: 260,
      );
      final before = await stored(map, property.id);
      map.app.now = map.app.now.add(const Duration(hours: 1));
      await drawBoundary(tester, map);
      await tapSheet(tester, 'Save');
      await tester.tap(dialogButton('Use 264.3'));
      await tester.pumpAndSettle();
      final after = await stored(map, property.id);
      expect(after.totalAcres, 264.3);
      expect(after.updatedAt, isNot(before.updatedAt));

      await pushTo(tester, AppRoutes.editProperty(property.id));
      final total = find.widgetWithText(TextFormField, 'Total acres');
      await tester.ensureVisible(total);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<EditableText>(
              find.descendant(of: total, matching: find.byType(EditableText)),
            )
            .controller
            .text,
        '264.3',
      );
      // Wildlife acres (260) fit the new total: no limit error (S02-8).
      expect(
        find.text("Wildlife acres can't be more than total acres"),
        findsNothing,
      );
    });

    testWidgets('S03-12 AC3: reshaping the boundary offers its acreage when it '
        'changed', (tester) async {
      final (map, property) = await hilltop(
        tester,
        totalAcres: 264.3,
        boundary: boundaryArea,
      );
      await openBoundary(tester, map);
      await tapSheet(tester, 'Edit shape');
      map.surface.dragVertex(boundaryId, 2, [gp(30.01, -97.98)]);
      await tester.pump();
      await tapBar(tester, 'Save');
      expect(find.text("Use the boundary's acreage?"), findsOneWidget);
      expect(
        find.text(
          "Hilltop Ranch's total acres is 264.3. The boundary measures 396.4 "
          'acres.',
        ),
        findsOneWidget,
      );
      await tester.tap(dialogButton('Use 396.4'));
      await tester.pumpAndSettle();
      expect((await stored(map, property.id)).totalAcres, 396.4);
    });

    testWidgets('S03-12 AC3: reshaping that leaves the rounded acreage as it '
        'was offers nothing', (tester) async {
      final (map, property) = await hilltop(
        tester,
        totalAcres: 250,
        boundary: boundaryArea,
      );
      await openBoundary(tester, map);
      await tapSheet(tester, 'Edit shape');
      // About 10 cm east: a few square meters.
      map.surface.dragVertex(boundaryId, 2, [gp(30.01, -97.989999)]);
      await tester.pump();
      await tapBar(tester, 'Save');
      expect(find.byType(AlertDialog), findsNothing);
      final row = await stored(map, property.id);
      expect(row.boundary, isNot(toGeoJson(boundaryArea)));
      expect(row.totalAcres, 250);
    });
  });

  group("S03-12 AC6: the boundary's sheet", () {
    testWidgets('S03-12 AC6: tapped, it shows "Measures 264.3 acres", "Total '
        'acres: 250", "Edit shape", "Use as total acres" and "Delete '
        'boundary"', (tester) async {
      final (map, _) = await hilltop(
        tester,
        totalAcres: 250,
        boundary: boundaryArea,
      );
      expect(map.surface.surface.onBoundaryTap, isNotNull);
      await openBoundary(tester, map);
      expect(find.text('Property boundary'), findsOneWidget);
      expect(textOf(tester, 'boundary-sheet-measure'), 'Measures 264.3 acres');
      expect(textOf(tester, 'boundary-sheet-total'), 'Total acres: 250');
      for (final label in [
        'Edit shape',
        'Use as total acres',
        'Delete boundary',
      ]) {
        expect(sheetButton(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('S03-12 AC6: with no total acres it reads "Total acres: Not '
        'set"; with total acres that agree there is no "Use as total acres"', (
      tester,
    ) async {
      final (map, property) = await hilltop(tester, boundary: boundaryArea);
      await openBoundary(tester, map);
      expect(textOf(tester, 'boundary-sheet-total'), 'Total acres: Not set');
      expect(sheetButton('Use as total acres'), findsOneWidget);
      Navigator.of(tester.element(find.byType(BoundarySheet))).pop();
      await tester.pumpAndSettle();

      await map.db.customUpdate(
        'UPDATE properties SET total_acres = 264.3 WHERE id = ?',
        variables: [Variable(property.id)],
        updates: {map.db.properties},
      );
      await tester.pumpAndSettle();
      await openBoundary(tester, map);
      expect(textOf(tester, 'boundary-sheet-total'), 'Total acres: 264.3');
      expect(sheetButton('Use as total acres'), findsNothing);
    });

    testWidgets('S03-12 AC6: "Use as total acres" stores it and the sheet '
        'follows', (tester) async {
      final (map, property) = await hilltop(
        tester,
        totalAcres: 1250,
        boundary: boundaryArea,
      );
      await openBoundary(tester, map);
      await tapSheet(tester, 'Use as total acres');
      expect((await stored(map, property.id)).totalAcres, 264.3);
      expect(textOf(tester, 'boundary-sheet-total'), 'Total acres: 264.3');
      expect(sheetButton('Use as total acres'), findsNothing);
    });

    testWidgets('S03-12 AC6 (AC4): "Use as total acres" with wildlife acres '
        "above the boundary's says so, and nothing changes", (tester) async {
      final (map, property) = await hilltop(
        tester,
        totalAcres: 1250,
        wildlifeAcres: 1000,
        boundary: boundaryArea,
      );
      await openBoundary(tester, map);
      await tapSheet(tester, 'Use as total acres');
      expect(
        find.text(
          "Wildlife acres (1,000) would be more than the boundary's 264.3 "
          'acres. Check both in Edit property.',
        ),
        findsOneWidget,
      );
      await tester.tap(dialogButton('OK'));
      await tester.pumpAndSettle();
      expect((await stored(map, property.id)).totalAcres, 1250);
    });

    testWidgets('S03-12 AC6 (O12): a stored boundary that fails S03-6 AC4 '
        'reads "Measures: Can\'t be measured" with the message as advice, '
        'offers no "Use as total acres", and "Edit shape" fixes it', (
      tester,
    ) async {
      final (map, property) = await hilltop(
        tester,
        boundaryText: bowTieGeoJson,
      );
      await openBoundary(tester, map);
      expect(
        textOf(tester, 'boundary-sheet-measure'),
        "Measures: Can't be measured",
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('boundary-sheet-advice')),
          matching: find.textContaining("The area's edges cross."),
        ),
        findsOneWidget,
      );
      expect(sheetButton('Use as total acres'), findsNothing);
      await tapSheet(tester, 'Edit shape');
      expect(editBar, findsOneWidget);
      expect(
        barText(tester, 'drawing-error'),
        "The area's edges cross. Move a point so they don't.",
      );
      expect(map.surface.scene.boundary, isEmpty, reason: 'drawn as edited');
      map.surface.dragVertex(boundaryId, 1, [gp(30.00, -97.99)]);
      map.surface.dragVertex(boundaryId, 2, [gp(30.01, -97.99)]);
      map.surface.dragVertex(boundaryId, 3, [gp(30.01, -98.00)]);
      await tester.pump();
      await tapBar(tester, 'Save');
      expect(editBar, findsNothing);
      expect(
        (await stored(map, property.id)).boundary,
        toGeoJson(boundaryArea),
      );
      // It can be measured now: the offer follows (no total acres).
      expect(
        find.text("Set Hilltop Ranch's total acres to 264.3?"),
        findsOneWidget,
      );
    });

    testWidgets('S03-12 AC6: a boundary of two parts measures their sum and '
        'has no "Edit shape" (Q103, O11)', (tester) async {
      final twoParts = AreaGeometry([
        AreaPart(rectangleTaps),
        AreaPart([
          gp(30.00, -97.98),
          gp(30.00, -97.97),
          gp(30.01, -97.97),
          gp(30.01, -97.98),
        ]),
      ]);
      final (map, _) = await hilltop(tester, boundary: twoParts);
      await openBoundary(tester, map);
      expect(textOf(tester, 'boundary-sheet-measure'), 'Measures 528.6 acres');
      expect(sheetButton('Edit shape'), findsNothing);
      expect(sheetButton('Delete boundary'), findsOneWidget);
    });

    testWidgets("S03-12 AC6: \"Edit shape\" moves the boundary's points: a "
        'handle on each, white and dashed; "Cancel" puts it back', (
      tester,
    ) async {
      final (map, property) = await hilltop(
        tester,
        totalAcres: 264.3,
        boundary: boundaryArea,
      );
      await openBoundary(tester, map);
      await tapSheet(tester, 'Edit shape');
      final scene = map.surface.scene;
      expect(scene.handles.map((h) => h.featureId), everyElement(boundaryId));
      expect(scene.handles.map((h) => h.point), rectangleTaps);
      expect(scene.sketch!.dashed, isTrue);
      expect(scene.boundary, isEmpty);
      expect(barText(tester, 'drawing-measure'), '264.3 acres');
      map.surface.dragVertex(boundaryId, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      await tapBar(tester, 'Cancel');
      // Changed on 2026-12-05 (S04-33 AC3): with a point moved, Cancel asks
      // "Discard changes to this shape?" first; "Discard" puts it back.
      await discardShapeChanges(tester);
      expect(editBar, findsNothing);
      expect(
        map.surface.scene.boundary.single.parts.single.outer,
        rectangleTaps,
      );
      expect(
        (await stored(map, property.id)).boundary,
        toGeoJson(boundaryArea),
      );
    });

    testWidgets('S03-12 AC6: no boundary sheet while a tool runs', (
      tester,
    ) async {
      final (map, _) = await hilltop(tester, boundary: boundaryArea);
      await startDrawing(tester, 'Line');
      expect(map.surface.surface.onBoundaryTap, isNull);
    });
  });

  group('S03-12 AC7: Delete boundary', () {
    testWidgets('S03-12 AC7: "Delete boundary" asks "Delete the property '
        'boundary?" with "Total acres stays as it is."; "Cancel" keeps it', (
      tester,
    ) async {
      final (map, property) = await hilltop(
        tester,
        totalAcres: 264.3,
        boundary: boundaryArea,
      );
      await openBoundary(tester, map);
      await tapSheet(tester, 'Delete boundary');
      expect(find.text('Delete the property boundary?'), findsOneWidget);
      expect(find.text('Total acres stays as it is.'), findsOneWidget);
      await tester.tap(dialogButton('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(BoundarySheet), findsOneWidget);
      expect((await stored(map, property.id)).boundary, isNotNull);
    });

    // Changed on 2026-12-06 by S05-8 AC2: "Delete the property boundary?"
    // asks "No boundary from" or "Remove it from every year"; the old
    // "Delete" is "Remove it from every year", which removes every row.
    testWidgets('S03-12 AC7: "Delete" ("Remove it from every year" since '
        'S05-8) clears the boundary, keeps total acres, and the camera fits '
        'the features instead', (tester) async {
      final (map, property) = await hilltop(
        tester,
        totalAcres: 264.3,
        boundary: boundaryArea,
      );
      await openBoundary(tester, map);
      await tapSheet(tester, 'Delete boundary');
      await tapBox(tester, removeFromEveryYear);
      expect(find.byType(BoundarySheet), findsNothing);
      final row = await stored(map, property.id);
      expect(row.boundary, isNull);
      expect(row.totalAcres, 264.3);
      expect(map.surface.scene.boundary, isEmpty);
      // One feeder: centered on it at zoom 17 (S03-8 AC6).
      expect(
        map.surface.camera!.moves.last,
        CenterOn(gp(30.005, -97.995), pointZoom),
      );
      // The add sheet offers drawing one again.
      await tester.tap(addFab);
      await tester.pumpAndSettle();
      expect(find.text(AddSheetTexts.boundary), findsOneWidget);
    });
  });

  group('S03-12 AC8: the boundary is not a feature', () {
    testWidgets('S03-12 AC8: filters never hide the boundary, and it is drawn '
        'white, not in "No activity"\'s gray', (tester) async {
      final (map, property) = await hilltop(tester, boundary: boundaryArea);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MapScreen)),
      );
      await container
          .read(mapFilterStoreProvider)
          .save(
            property.id,
            MapFilter(
              hiddenActivities: Activity.values,
              hideNoActivity: true,
              hiddenTypes: MapFeatureType.values,
              year: 2001,
            ),
          );
      await tester.pumpAndSettle();
      final scene = map.surface.scene;
      expect(scene.points, isEmpty, reason: 'the feeder is hidden');
      expect(scene.boundary, hasLength(1));
      expect(scene.boundary.single.strokeColor, boundaryColor);
      expect(scene.boundary.single.strokeColor, isNot(noActivityColor));
      expect(scene.boundary.single.featureId, isNull);
    });

    testWidgets('S03-12 AC8: the boundary isn\'t offered in "Choose locations '
        'on the map"', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      final (_, practices) = await map.app.addPlan(
        property.id,
        startYear: 2025,
        // S12-2: counted each time, so the form keeps "Location on map".
        practices: [
          practiceFields(
            'Fill feeders',
            Activity.supplementalFood,
            unit: PracticeUnit.each,
          ),
        ],
      );
      final feeder = await map.feeder(property.id, 'Feeder 1');
      await setStoredBoundary(map, property.id, toGeoJson(boundaryArea));
      await map.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(practices.first.practiceKey));
      await openPicker(tester);
      expect(pickerRow(feeder.id), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('picker-feature-'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('boundary', findRichText: true), findsNothing);
      expect(find.textContaining('Boundary', findRichText: true), findsNothing);
    });
  });

  group('S03-12: accessibility', () {
    for (final brightness in Brightness.values) {
      testWidgets("S03-12: the boundary's sheet, with advice, passes the "
          'guidelines (${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final (map, _) = await hilltop(
          tester,
          totalAcres: 1250,
          boundaryText: bowTieGeoJson,
        );
        await openBoundary(tester, map);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });

      testWidgets("S03-12: the boundary's sheet with every button, the finish "
          'sheet and the offer pass the guidelines (${brightness.name})', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final (map, _) = await hilltop(tester, totalAcres: 250);
        await drawBoundary(tester, map);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tapSheet(tester, 'Save');
        expect(find.byType(AlertDialog), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.tap(dialogButton('Keep 250'));
        await tester.pumpAndSettle();
        await openBoundary(tester, map);
        expect(sheetButton('Use as total acres'), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tapSheet(tester, 'Delete boundary');
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }

    testWidgets('S03-12: the drawing bar while drawing the boundary keeps '
        'Finish enabled from 3 points', (tester) async {
      final (map, _) = await hilltop(tester);
      await startDrawing(tester, 'Property boundary');
      await tapMap(tester, map, rectangleTaps.take(2).toList());
      expect(enabled(tester, barButton('Finish')), isFalse);
      await tapMap(tester, map, [rectangleTaps[2]]);
      expect(enabled(tester, barButton('Finish')), isTrue);
    });
  });

  test('S03-12 AC3: the texts, with AC3\'s own numbers', () {
    expect(BoundaryTexts.measures(1262.4), 'Measures 1,262.4 acres');
    expect(
      BoundaryTexts.setTotal('Hilltop Ranch', 1262.4),
      "Set Hilltop Ranch's total acres to 1,262.4?",
    );
    expect(
      BoundaryTexts.replaceTotal('Hilltop Ranch', 1250, 1262.4),
      "Hilltop Ranch's total acres is 1,250. The boundary measures 1,262.4 "
      'acres.',
    );
    expect(BoundaryTexts.keep(1250), 'Keep 1,250');
    expect(BoundaryTexts.use(1262.4), 'Use 1,262.4');
    expect(
      BoundaryTexts.wildlifeTooHigh(1300, 1262.4),
      "Wildlife acres (1,300) would be more than the boundary's 1,262.4 "
      'acres. Check both in Edit property.',
    );
    expect(BoundaryTexts.totalAcres(1250), 'Total acres: 1,250');
    expect(BoundaryTexts.totalAcres(null), 'Total acres: Not set');
  });

  test('S03-12 AC8: the scene keeps the boundary whatever the filter hides '
      '(S03-6 AC11)', () {
    final scene = buildMapScene(
      [
        MapFeatureInfo(
          id: 'f',
          type: MapFeatureType.feeder,
          name: 'Feeder',
          geometry: PointGeometry(gp(30.005, -97.995)),
        ),
      ],
      boundaryArea,
      MapFilter(
        hiddenActivities: Activity.values,
        hideNoActivity: true,
        hiddenTypes: MapFeatureType.values,
      ),
      null,
      choices: SymbolChoices.none,
    );
    expect(scene.points, isEmpty);
    expect(scene.boundary.single.parts.single.outer, rectangleTaps);
  });
}
