// QA round 12a, S03-12: one tract (O11); the offer between 0.05 and 0.1
// acre apart (Q117) and under 0.05 acre; a mismatch with total acres as
// advice, never a block (O18, NFR-15); "Use" through `update` with a stored
// name the form would refuse (S03-31 AC8) and one `changes` row; the map
// point never touched (S03-29 batch 2); boundaries this version can't read
// (D16); and the sheets and dialogs at 1.3x and 2.0x text on a 320 dp phone
// in both themes.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';

import '../../core/data/data_test_helpers.dart';
import '../../support/boundary_box_helpers.dart'
    show removeFromEveryYear, tapBox;
import '../../support/feature_helpers.dart';
import 'add_point_test.dart' show addFab;
import 'boundary_test.dart'
    show
        boundaryArea,
        dialogButton,
        drawBoundary,
        hilltop,
        openBoundary,
        setStoredBoundary,
        sheetButton,
        stored,
        tapSheet,
        textOf;
import 'draw_shapes_test.dart'
    show barText, editBar, startDrawing, tapBar, tapMap;
import 'map_overlays_layout_test.dart' show useLargeText;

/// A box [size]° on a side at (30, -98).
List<GeoPoint> boxOf(double size) => [
  gp(30.0, -98.0),
  gp(30.0, -98.0 + size),
  gp(30.0 + size, -98.0 + size),
  gp(30.0 + size, -98.0),
];

Future<void> drawAndSave(
  WidgetTester tester,
  FeatureTestApp map,
  List<GeoPoint> ring,
) async {
  await startDrawing(tester, AddSheetTexts.boundary);
  await tapMap(tester, map, ring);
  await tapBar(tester, 'Finish');
  await tapSheet(tester, 'Save');
}

Future<void> chooseInAddSheet(WidgetTester tester, String label) async {
  await tester.tap(addFab);
  await tester.pumpAndSettle();
  final row = find.text(label);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

Future<String?> mapPointOf(FeatureTestApp map, String id) async =>
    (await stored(map, id)).mapPoint;

void main() {
  testWidgets('QA S03-12 AC1 AC2 (O11): the drawn boundary is one tract, '
      'stored as one Polygon; nothing offers another tract', (tester) async {
    final (map, property) = await hilltop(tester, totalAcres: 264.3);
    await drawBoundary(tester, map);
    await tapSheet(tester, 'Save');
    final text = (await stored(map, property.id)).boundary!;
    expect(text, startsWith('{"type":"Polygon",'));
    expect(text, toGeoJson(boundaryArea));
    await tester.tap(addFab);
    await tester.pumpAndSettle();
    expect(find.textContaining('tract'), findsNothing);
    expect(find.text(AddSheetTexts.editBoundary), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await openBoundary(tester, map);
    expect(find.textContaining('tract'), findsNothing);
  });

  testWidgets('QA S03-12 AC3 (Q117): total acres 0.06 from the rounded '
      'acreage (264.36 against 264.3) get the offer, with both numbers as '
      'stored; "Keep 264.36" keeps them. 0.05 apart (264.35) gets none, and '
      'the sheet then has no "Use as total acres"', (tester) async {
    final (map, property) = await hilltop(tester, totalAcres: 264.36);
    await drawBoundary(tester, map);
    await tapSheet(tester, 'Save');
    expect(
      find.text(
        "Hilltop Ranch's total acres is 264.36. The boundary measures 264.3 "
        'acres.',
      ),
      findsOneWidget,
    );
    await tester.tap(dialogButton('Keep 264.36'));
    await tester.pumpAndSettle();
    expect((await stored(map, property.id)).totalAcres, 264.36);
    await openBoundary(tester, map);
    expect(sheetButton('Use as total acres'), findsOneWidget);

    final (map2, property2) = await hilltop(tester, totalAcres: 264.35);
    await drawBoundary(tester, map2);
    await tapSheet(tester, 'Save');
    expect(find.byType(AlertDialog), findsNothing);
    expect((await stored(map2, property2.id)).totalAcres, 264.35);
    await openBoundary(tester, map2);
    expect(sheetButton('Use as total acres'), findsNothing);
    expect(textOf(tester, 'boundary-sheet-total'), 'Total acres: 264.35');
  });

  testWidgets('QA S03-12 AC3 (assumption 5): a boundary under 0.05 acre '
      '(about 0.03) reads "<0.1 acres", is saved, and offers nothing; one of '
      'about 0.1 acre offers "Use 0.1", which is stored', (tester) async {
    final (map, property) = await hilltop(tester);
    await startDrawing(tester, AddSheetTexts.boundary);
    await tapMap(tester, map, boxOf(0.0001));
    await tapBar(tester, 'Finish');
    expect(textOf(tester, 'boundary-finish-measure'), 'Measures <0.1 acres');
    await tapSheet(tester, 'Save');
    expect(find.byType(AlertDialog), findsNothing);
    expect((await stored(map, property.id)).boundary, isNotNull);
    await openBoundary(tester, map);
    expect(textOf(tester, 'boundary-sheet-measure'), 'Measures <0.1 acres');
    expect(sheetButton('Use as total acres'), findsNothing);
    await tapSheet(tester, 'Delete boundary');
    // Changed on 2026-12-06 by S05-8 AC2: "Delete the property boundary?"
    // asks "No boundary from" or "Remove it from every year"; the old
    // "Delete" is "Remove it from every year", which removes every row.
    await tapBox(tester, removeFromEveryYear);

    await drawAndSave(tester, map, boxOf(0.0002));
    expect(find.text("Set Hilltop Ranch's total acres to 0.1?"), findsOne);
    await tester.tap(dialogButton('Use 0.1'));
    await tester.pumpAndSettle();
    expect((await stored(map, property.id)).totalAcres, 0.1);
  });

  testWidgets('QA S03-12 (O18, NFR-15): wildlife and total acres of 1,300 '
      'and a 264.3-acre boundary: the boundary saves, the offer only says '
      'so, and the sheet shows both numbers; nothing is blocked or changed', (
    tester,
  ) async {
    final (map, property) = await hilltop(
      tester,
      totalAcres: 1300,
      wildlifeAcres: 1300,
    );
    await drawBoundary(tester, map);
    await tapSheet(tester, 'Save');
    expect(
      find.text(
        "Wildlife acres (1,300) would be more than the boundary's 264.3 "
        'acres. Check both in Edit property.',
      ),
      findsOneWidget,
    );
    await tester.tap(dialogButton('OK'));
    await tester.pumpAndSettle();
    var row = await stored(map, property.id);
    expect(row.boundary, toGeoJson(boundaryArea));
    expect(row.totalAcres, 1300);
    expect(row.wildlifeAcres, 1300);
    await openBoundary(tester, map);
    expect(textOf(tester, 'boundary-sheet-measure'), 'Measures 264.3 acres');
    expect(textOf(tester, 'boundary-sheet-total'), 'Total acres: 1,300');
    await tapSheet(tester, 'Use as total acres');
    expect(find.textContaining('Wildlife acres (1,300)'), findsOneWidget);
    await tester.tap(dialogButton('OK'));
    await tester.pumpAndSettle();
    row = await stored(map, property.id);
    expect(row.totalAcres, 1300);
  });

  test('QA S03-12 (O18, NFR-15): with a 264.3-acre boundary stored, the '
      'property saves any total acres (10, or 50,000): the write path has no '
      'rule tying total acres to the boundary', () async {
    final data = TestData();
    addTearDown(data.close);
    final property = await data.properties.create(
      const PropertyFields(name: 'Hilltop Ranch', totalAcres: 264.3),
    );
    await data.properties.setBoundary(property.id, boundaryArea);
    for (final total in [10.0, 50000.0]) {
      final saved = await data.properties.update(
        property.id,
        PropertyFields.of((await data.properties.getById(property.id))!)
            .copyWith(totalAcres: total),
      );
      expect(saved.totalAcres, total);
      expect(saved.boundary, toGeoJson(boundaryArea));
    }
  });

  test('QA S03-12 AC5 (S02-8, D11): "Use" with under 0.05 acre rounds to 0, '
      'which the write path refuses, writing nothing', () async {
    final data = TestData();
    addTearDown(data.close);
    final property = await data.properties.create(
      const PropertyFields(name: 'Hilltop Ranch', totalAcres: 10),
    );
    await expectLater(
      data.properties.setTotalAcres(property.id, 0.04),
      throwsA(isA<ArgumentError>()),
    );
    expect((await data.properties.getById(property.id))!.totalAcres, 10);
  });

  testWidgets('QA S03-12 AC5 AC6 (S03-31 AC8): "Use as total acres" on a '
      'property whose stored name is longer than the form allows: total '
      'acres change, and the name and every other column are kept', (
    tester,
  ) async {
    final map = FeatureTestApp();
    final longName = 'Hilltop Ranch ' * 12;
    final property = await map.app.seedProperty(
      PropertyFields(name: longName, totalAcres: 250),
    );
    await map.app.setLastProperty(property.id);
    await map.feeder(property.id, 'Feeder 1', at: gp(30.005, -97.995));
    await setStoredBoundary(map, property.id, toGeoJson(boundaryArea));
    await map.pump(tester);
    await openMapTab(tester);
    final before = (await stored(map, property.id)).toJson();
    await openBoundary(tester, map);
    await tapSheet(tester, 'Use as total acres');
    expect(find.text("Total acres couldn't be changed."), findsNothing);
    final row = await stored(map, property.id);
    expect(row.totalAcres, 264.3);
    expect(row.name, longName);
    // Every other column as it was (only boundary keeps history in
    // `changes`, so "Use" adds no `changes` row).
    final after = row.toJson();
    for (final column in before.keys) {
      if (column == 'totalAcres' ||
          column == 'updatedAt' ||
          column == 'updatedBy') {
        continue;
      }
      expect(after[column], before[column], reason: column);
    }
    expect(
      await ChangeRecorder(map.db).changesFor('properties', property.id),
      isEmpty,
    );
    // The sheet follows: no more offer.
    expect(textOf(tester, 'boundary-sheet-total'), 'Total acres: 264.3');
    expect(sheetButton('Use as total acres'), findsNothing);
  });

  testWidgets('QA S03-12 (S03-29 batch 2): the map point is never touched by '
      'drawing, "Use", "Edit shape" or "Delete boundary" through the screen', (
    tester,
  ) async {
    final (map, property) = await hilltop(tester, totalAcres: 250);
    final point = toGeoJson(PointGeometry(gp(30.75, -98.68)));
    await map.db.customStatement(
      'UPDATE properties SET map_point = ? WHERE id = ?',
      [point, property.id],
    );
    await drawBoundary(tester, map);
    await tapSheet(tester, 'Save');
    expect(await mapPointOf(map, property.id), point);
    await tester.tap(dialogButton('Use 264.3'));
    await tester.pumpAndSettle();
    expect((await stored(map, property.id)).totalAcres, 264.3);
    expect(await mapPointOf(map, property.id), point);
    await openBoundary(tester, map);
    await tapSheet(tester, 'Edit shape');
    map.surface.dragVertex(boundaryId, 2, [gp(30.02, -97.99)]);
    await tester.pump();
    await tapBar(tester, 'Save');
    expect(editBar, findsNothing);
    // The acreage changed: the offer comes; keep the total.
    await tester.tap(dialogButton('Keep 264.3'));
    await tester.pumpAndSettle();
    expect(await mapPointOf(map, property.id), point);
    await openBoundary(tester, map);
    await tapSheet(tester, 'Delete boundary');
    // Changed on 2026-12-06 by S05-8 AC2: "Delete the property boundary?"
    // asks "No boundary from" or "Remove it from every year"; the old
    // "Delete" is "Remove it from every year", which removes every row.
    await tapBox(tester, removeFromEveryYear);
    final row = await stored(map, property.id);
    expect(row.boundary, isNull);
    expect(row.mapPoint, point);
    expect(row.totalAcres, 264.3);
  });

  for (final (label, text) in [
    ('a GeometryCollection', '{"type":"GeometryCollection","geometries":[]}'),
    ('a LineString', toGeoJson(LineGeometry([gp(30, -98), gp(30.01, -98)]))),
    ('a Point', toGeoJson(PointGeometry(gp(30, -98)))),
    (
      'a Polygon with text for coordinates',
      '{"type":"Polygon","coordinates":"x"}',
    ),
    ('a type from a newer version', '{"type":"Curve","coordinates":[]}'),
  ]) {
    testWidgets('QA S03-12 AC6 AC7 (D16): a stored boundary this version '
        "can't read ($label) isn't drawn, nothing throws, \"Edit property "
        'boundary" opens its sheet with only "Delete boundary", the text is '
        'never rewritten, and Delete clears it', (tester) async {
      final (map, property) = await hilltop(
        tester,
        totalAcres: 250,
        boundaryText: text,
      );
      expect(tester.takeException(), isNull);
      expect(map.surface.scene.boundary, isEmpty);
      await chooseInAddSheet(tester, AddSheetTexts.editBoundary);
      expect(find.byType(BoundarySheet), findsOneWidget);
      expect(
        textOf(tester, 'boundary-sheet-measure'),
        "Shape can't be shown in this version",
      );
      expect(textOf(tester, 'boundary-sheet-total'), 'Total acres: 250');
      expect(sheetButton('Edit shape'), findsNothing);
      expect(sheetButton('Use as total acres'), findsNothing);
      expect(sheetButton('Delete boundary'), findsOneWidget);
      Navigator.of(tester.element(find.byType(BoundarySheet))).pop();
      await tester.pumpAndSettle();
      expect((await stored(map, property.id)).boundary, text);
      await chooseInAddSheet(tester, AddSheetTexts.editBoundary);
      await tapSheet(tester, 'Delete boundary');
      // Changed on 2026-12-06 by S05-8 AC2: "Delete the property boundary?"
      // asks "No boundary from" or "Remove it from every year"; the old
      // "Delete" is "Remove it from every year", which removes every row.
      await tapBox(tester, removeFromEveryYear);
      expect((await stored(map, property.id)).boundary, isNull);
      await tester.tap(addFab);
      await tester.pumpAndSettle();
      expect(find.text(AddSheetTexts.boundary), findsOneWidget);
    });
  }

  testWidgets('QA S03-12 AC6 (O12): a stored crossing boundary fixed through '
      '"Edit shape" offers its acreage after Save (it had none before)', (
    tester,
  ) async {
    final (map, property) = await hilltop(
      tester,
      totalAcres: 250,
      boundaryText: bowTieGeoJson,
    );
    await openBoundary(tester, map);
    expect(
      textOf(tester, 'boundary-sheet-measure'),
      "Measures: Can't be measured",
    );
    expect(sheetButton('Use as total acres'), findsNothing);
    await tapSheet(tester, 'Edit shape');
    expect(
      barText(tester, 'drawing-error'),
      "The area's edges cross. Move a point so they don't.",
    );
    // Untwist it into S03-6 AC5's rectangle (the stored ring's order).
    map.surface.dragVertex(boundaryId, 1, [gp(30.00, -97.99)]);
    map.surface.dragVertex(boundaryId, 2, [gp(30.01, -97.99)]);
    map.surface.dragVertex(boundaryId, 3, [gp(30.01, -98.00)]);
    await tester.pump();
    expect(barText(tester, 'drawing-error'), isNull);
    await tapBar(tester, 'Save');
    expect(editBar, findsNothing);
    expect(
      find.text(
        "Hilltop Ranch's total acres is 250. The boundary measures 264.3 "
        'acres.',
      ),
      findsOneWidget,
    );
    await tester.tap(dialogButton('Use 264.3'));
    await tester.pumpAndSettle();
    expect((await stored(map, property.id)).totalAcres, 264.3);
  });

  for (final brightness in Brightness.values) {
    for (final scale in [1.3, 2.0]) {
      testWidgets('QA S03-12: at ${scale}x text on a 320 x 568 dp phone '
          '(${brightness.name}), the finish sheet, the offer, the boundary '
          'sheet (every button, and with advice), the wildlife dialog and '
          'the delete dialog fit with nothing cut off, buttons at least 48 dp, '
          'and pass both guidelines', (tester) async {
        final semantics = tester.ensureSemantics();
        await useLargeText(
          tester,
          phone: const Size(320, 568),
          scale: scale,
          brightness: brightness,
        );
        Future<void> check(String where) async {
          expect(tester.takeException(), isNull, reason: where);
          for (final button in tester.widgetList<ButtonStyleButton>(
            find.byWidgetPredicate((w) => w is ButtonStyleButton),
          )) {
            if (button.onPressed == null) continue;
            final finder = find.byWidget(button);
            final rect = tester.getRect(finder);
            if (rect.bottom <= 0 || rect.top >= 568) continue;
            expect(rect.height, greaterThanOrEqualTo(48), reason: where);
            expect(rect.width, greaterThanOrEqualTo(48), reason: where);
          }
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }

        final (map, _) = await hilltop(tester, totalAcres: 1250);
        await startDrawing(tester, AddSheetTexts.boundary);
        await tapMap(tester, map, boxOf(0.01));
        await tapBar(tester, 'Finish');
        expect(find.byType(BoundaryFinishSheet), findsOneWidget);
        await check('the finish sheet');
        await tapSheet(tester, 'Save');
        expect(find.byType(AlertDialog), findsOneWidget);
        await check('the offer');
        await tester.tap(dialogButton('Keep 1,250'));
        await tester.pumpAndSettle();
        await openBoundary(tester, map);
        for (final label in [
          'Edit shape',
          'Use as total acres',
          'Delete boundary',
        ]) {
          await tester.ensureVisible(sheetButton(label));
          await tester.pumpAndSettle();
          expect(sheetButton(label).hitTestable(), findsOneWidget);
        }
        await check('the boundary sheet');
        await tapSheet(tester, 'Delete boundary');
        await check('the delete dialog');
        await tester.tap(dialogButton('Cancel'));
        await tester.pumpAndSettle();
        Navigator.of(tester.element(find.byType(BoundarySheet))).pop();
        await tester.pumpAndSettle();

        final (map2, _) = await hilltop(
          tester,
          totalAcres: 1300,
          wildlifeAcres: 1300,
          boundary: boundaryArea,
        );
        await openBoundary(tester, map2);
        await tapSheet(tester, 'Use as total acres');
        await check('the wildlife dialog');
        await tester.tap(dialogButton('OK'));
        await tester.pumpAndSettle();
        Navigator.of(tester.element(find.byType(BoundarySheet))).pop();
        await tester.pumpAndSettle();

        final (map3, _) = await hilltop(
          tester,
          totalAcres: 1250,
          boundaryText: bowTieGeoJson,
        );
        await openBoundary(tester, map3);
        await tester.ensureVisible(
          find.byKey(const ValueKey('boundary-sheet-advice')),
        );
        await tester.pumpAndSettle();
        await check('the boundary sheet with advice');
        semantics.dispose();
      });
    }
  }
}
