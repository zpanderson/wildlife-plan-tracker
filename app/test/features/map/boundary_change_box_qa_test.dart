// QA S05-8 (round 12): the boundary by date on the Map tab
// (`boundary_change_box.dart`, the boundary's sheet and the map's Save,
// delete and draw). Today is Nov 28, 2026 (the test clock).
//
// - reading 7: "Total acres stays as it is." under a past year's delete
//   box too;
// - reading 9: a refused "No boundary yet" says "The boundary couldn't be
//   deleted." over the sheet;
//
// 2026-12-07 (main session, merging S05-11): the "(as built, observation
// 57)" test is deleted (T3). S05-11 turned "Add" on for a past year, so
// "Property boundary" from "Add" now reaches "Add to the 2023 map?"; S05-11's
// QA round adds the test of that path in its place (S05-11's note on
// observation 57).
//
// QA S05-11 (round 14, observation 57): "Property boundary" from "Add" on a
// past year with no boundary, while another year has one, reaches "Add to
// the 2023 map?" with each of its dated lines ("up to Dec 31, 2023" and
// "from Jan 1, 2023 until today"), in place of the deleted test (T3).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart'
    show addLabel, drawBoundaryLabel;

import '../../support/boundary_box_helpers.dart';
import '../../support/feature_helpers.dart';

/// "Hilltop Ranch", current, with total acres 264.3, a feeder, and its
/// boundary first drawn on Mar 14, 2026 ([ranchOutline]); with [year], the
/// map shows that year.
Future<(FeatureTestApp, String)> _ranch({int? year}) async {
  final map = FeatureTestApp();
  final property = await map.app.addProperty(
    'Hilltop Ranch',
    totalAcres: 264.3,
  );
  await map.app.setLastProperty(property.id);
  await map.feeder(property.id, 'Feeder 1', at: gp(30.005, -97.995));
  await boundaryDrawnOn(map, property.id);
  if (year != null) {
    await MapFilterStore(map.app.settings)
        .save(property.id, MapFilter(year: year, onlyWithWork: false));
  }
  return (map, property.id);
}

Future<GatedBoundaryProperties> _open(
  WidgetTester tester,
  FeatureTestApp map,
) async {
  final properties = GatedBoundaryProperties(map.db, clock: map.app.clock);
  await pumpWithProperties(tester, map, properties);
  return properties;
}

void main() {
  group('QA S05-8 (round 12): the delete box on a past year', () {
    testWidgets('QA S05-8 AC5 (round 12, reading 7): "Change the 2023 '
        'map?" for "Delete boundary" shows "Total acres stays as it is." '
        'under its answers, and "Remove it from every year" from it keeps '
        'total acres', (tester) async {
      final (map, propertyId) = await _ranch(year: 2023);
      await _open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      expect(boundaryDeleteBox, findsOneWidget);
      expect(
        boxText(tester, 'boundary-total-acres-stays'),
        'Total acres stays as it is.',
      );
      expect(
        tester.getTopLeft(boxKey('boundary-total-acres-stays')).dy,
        greaterThan(tester.getBottomLeft(removeFromEveryYear).dy),
        reason: 'under the answers',
      );
      await tapBox(tester, removeFromEveryYear);
      expect((await boundaryRowsOf(map, propertyId)).rows, isEmpty);
      final stored = await storedPropertyOf(map, propertyId);
      expect(stored.boundary, isNull);
      expect(stored.totalAcres, 264.3);
    });

    testWidgets('QA S05-8 AC5 (round 12, reading 9): a refused "No boundary '
        'yet" says "The boundary couldn\'t be deleted." over the sheet, '
        'which stays open, and nothing is written', (tester) async {
      final (map, propertyId) = await _ranch(year: 2023);
      final properties = await _open(tester, map);
      properties.boundaryPlaces.error = const WriteRefused(
        WriteRefusalReason.changed,
      );
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      await tapBox(tester, boxKey('boundary-no-boundary-yet'));
      expect(tester.takeException(), isNull);
      expect(boundarySheetFinder, findsOneWidget);
      expect(
        find.descendant(
          of: boundarySheetFinder,
          matching: find.text(BoundaryTexts.deleteFailed),
        ),
        findsOneWidget,
      );
      expect(properties.boundaryPlaces.writes, 1);
      final rows = await boundaryRowsOf(map, propertyId);
      expect(rows.rows.single.effectiveFrom, isNull);
      expect(rows.inYear(2023)!.shape, ranchOutline);
    });
  });

  group('QA S05-8 (round 12): another property made current under a box', () {
    /// Every boundary row and each property's boundary and total acres.
    Future<List<Object>> boundaries(FeatureTestApp map) async => [
      ...await map.db.select(map.db.propertyBoundaries).get(),
      for (final p in await map.db.select(map.db.properties).get())
        (p.id, p.boundary, p.totalAcres),
    ];

    testWidgets('QA S05-8 AC7 (round 12): the delete box and the Save box '
        'stay open when Creek Place becomes current, so their answers are '
        'tapped; each answer then writes nothing to either property and '
        'nothing is offered', (tester) async {
      for (final save in [false, true]) {
        final (map, _) = await _ranch();
        final creek = await map.app.addProperty('Creek Place', totalAcres: 50);
        await boundaryDrawnOn(map, creek.id, outline: soldOutline);
        final properties = await _open(tester, map);
        final Finder box;
        final Finder answer;
        if (save) {
          await editBoundaryAndSave(tester, map, to: gp(29.95, -98.05));
          box = boundarySaveBox;
          answer = boxKey('boundary-changed');
        } else {
          await openBoundarySheet(tester, map);
          await tapBoundarySheet(tester, BoundaryTexts.delete);
          box = boundaryDeleteBox;
          answer = boxKey('boundary-no-boundary-from');
        }
        expect(box, findsOneWidget);
        final before = await boundaries(map);
        await map.app.setLastProperty(creek.id);
        await tester.pumpAndSettle();
        expect(box, findsOneWidget, reason: 'the box is still open');
        await tester.tap(answer);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(box, findsNothing);
        expect(
          properties.boundaryPlaces.writes + properties.clears,
          0,
          reason: save ? 'Save' : 'delete',
        );
        expect(await boundaries(map), before);
        expect(find.text(BoundaryTexts.offerTitle), findsNothing);
        await tester.pumpWidget(const SizedBox());
        await map.db.close();
      }
    });
  });

  group('QA S05-11 (round 14): "Property boundary" from "Add" on a past '
      'year (observation 57)', () {
    /// Hilltop Ranch on the 2023 map, its boundary rows written by [rows]:
    /// the 2023 map has no boundary while another year has one, so the
    /// empty card's "Draw boundary" doesn't show.
    Future<(FeatureTestApp, String)> ranchOn2023(
      Future<void> Function(FeatureTestApp map, String propertyId) rows,
    ) async {
      final map = FeatureTestApp();
      final property = await map.app.addProperty(
        'Hilltop Ranch',
        totalAcres: 264.3,
      );
      await map.app.setLastProperty(property.id);
      await rows(map, property.id);
      await map.app.properties.deriveBoundary(property.id);
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2023, onlyWithWork: false));
      return (map, property.id);
    }

    /// "Add", "Property boundary", [outline]'s corners tapped, "Finish" and
    /// the finish sheet's "Save": "Add to the 2023 map?" shows.
    Future<void> drawFromAdd(
      WidgetTester tester,
      FeatureTestApp map,
      AreaGeometry outline,
    ) async {
      expect(map.surface.scene.boundary, isEmpty, reason: 'none in 2023');
      expect(find.text(drawBoundaryLabel), findsNothing);
      await tester.tap(find.widgetWithText(FloatingActionButton, addLabel));
      await tester.pumpAndSettle();
      // The view has no boundary: drawing one, not its sheet.
      expect(find.text(AddSheetTexts.editBoundary), findsNothing);
      await tester.ensureVisible(find.text(AddSheetTexts.boundary));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.boundary));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('drawing-bar')), findsOneWidget);
      for (final point in outline.parts.single.outer) {
        map.surface.tap(point);
        await tester.pump();
      }
      final finish = find.ancestor(
        of: find.descendant(
          of: find.byKey(const ValueKey('drawing-bar')),
          matching: find.text('Finish'),
        ),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      );
      await tester.ensureVisible(finish);
      await tester.pumpAndSettle();
      await tester.tap(finish);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(boundaryYearAddBox, findsOneWidget);
      expect(
        find.descendant(
          of: boundaryYearAddBox,
          matching: find.text('Add to the 2023 map?'),
        ),
        findsOneWidget,
      );
    }

    testWidgets('QA S05-11, S05-8 AC5 (round 14, observation 57): with a '
        'boundary from Jan 1, 2024, "Property boundary" from "Add" on 2023 '
        'asks "Add to the 2023 map?" with "… up to Dec 31, 2023: the maps of '
        '2023 and earlier."; "Add" writes a row from the beginning and '
        'leaves today\'s outline and total acres, with no acreage offer', (
      tester,
    ) async {
      final (map, propertyId) = await ranchOn2023((map, id) async {
        await map.rawBoundaryRow(
          firstBoundaryId(id),
          id,
          from: '2024-01-01',
          outline: toGeoJson(ranchOutline),
        );
      });
      await _open(tester, map);
      await drawFromAdd(tester, map, soldOutline);
      expect(
        boxText(tester, 'boundary-year-add-line'),
        'The boundary will be on the map up to Dec 31, 2023: the maps of 2023 '
        'and earlier.',
      );
      await tapBox(tester, boxKey('boundary-year-add'));
      expect(tester.takeException(), isNull);
      final rows = await boundaryRowsOf(map, propertyId);
      expect(rows.rows, hasLength(2));
      expect(rows.rows.first.effectiveFrom, isNull);
      expect(rows.rows.first.id, isNot(firstBoundaryId(propertyId)));
      expect(rows.rows.last.id, firstBoundaryId(propertyId));
      expect(rows.rows.last.effectiveFrom, DateTime.utc(2024));
      expect(rows.inYear(2009)!.shape, soldOutline);
      expect(rows.inYear(2023)!.shape, soldOutline);
      expect(rows.inYear(2024)!.shape, ranchOutline);
      expect(rows.today!.shape, ranchOutline);
      final stored = await storedPropertyOf(map, propertyId);
      expect(stored.boundary, toGeoJson(ranchOutline));
      expect(stored.totalAcres, 264.3);
      // Today's map doesn't get this outline (S05-8 AC4).
      expect(find.text(BoundaryTexts.offerTitle), findsNothing);
      expect(map.surface.scene.boundary, isNotEmpty, reason: '2023 has it');
    });

    testWidgets('QA S05-11, S05-8 AC5 (round 14, observation 57): with the '
        'boundary off the map from Jun 1, 2022, "Property boundary" from '
        '"Add" on 2023 asks "Add to the 2023 map?" with "… from Jan 1, 2023 '
        'until today: the maps of 2023 to 2026, and today\'s."; "Add" writes '
        'a row from Jan 1, 2023, today\'s map gets it and the acreage is '
        'offered', (tester) async {
      final (map, propertyId) = await ranchOn2023((map, id) async {
        await boundaryDrawnOn(map, id);
        await map.rawBoundaryRow('b-none', id, from: '2022-06-01');
      });
      await _open(tester, map);
      await drawFromAdd(tester, map, soldOutline);
      expect(
        boxText(tester, 'boundary-year-add-line'),
        'The boundary will be on the map from Jan 1, 2023 until today: the '
        "maps of 2023 to 2026, and today's.",
      );
      await tapBox(tester, boxKey('boundary-year-add'));
      expect(tester.takeException(), isNull);
      final rows = await boundaryRowsOf(map, propertyId);
      expect(
        [for (final row in rows.rows) row.effectiveFrom],
        [null, DateTime.utc(2022, 6), DateTime.utc(2023)],
      );
      expect(rows.rows.first.id, firstBoundaryId(propertyId));
      expect(rows.inYear(2021)!.shape, ranchOutline);
      expect(rows.inYear(2023)!.shape, soldOutline);
      expect(rows.today!.shape, soldOutline);
      expect(await storedBoundaryOf(map, propertyId), toGeoJson(soldOutline));
      expect(find.text(BoundaryTexts.offerTitle), findsOneWidget);
    });
  });
}
