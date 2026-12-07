// QA S05-8 (round 12): the boundary by date on the Map tab
// (`boundary_change_box.dart`, the boundary's sheet and the map's Save,
// delete and draw). Today is Nov 28, 2026 (the test clock).
//
// - reading 7: "Total acres stays as it is." under a past year's delete
//   box too;
// - reading 9: a refused "No boundary yet" says "The boundary couldn't be
//   deleted." over the sheet;
// - reading 10 (observation 57): "Draw boundary" on a past year with no
//   boundary, while an earlier year has one, is out of reach until S05-11.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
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

  group('QA S05-8 (round 12): "Draw boundary" on a past year', () {
    testWidgets('QA S05-8 AC5 (round 12, as built, observation 57): on 2023, '
        'with the boundary removed from Jun 1, 2022 (none on the 2023 map) '
        'and nothing else, neither the empty card\'s "Draw boundary" nor '
        '"Add" reaches "Add to the 2023 map?" until S05-11 turns "Add" on '
        '(reading 10)', (tester) async {
      final map = FeatureTestApp();
      final property = await map.app.addProperty('Hilltop Ranch');
      await map.app.setLastProperty(property.id);
      await boundaryDrawnOn(map, property.id);
      await map.rawBoundaryRow('b-none', property.id, from: '2022-06-01');
      await map.app.properties.deriveBoundary(property.id);
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2023, onlyWithWork: false));
      await _open(tester, map);
      expect(map.surface.scene.boundary, isEmpty, reason: 'none in 2023');
      // As built (observation 57): an earlier year has a boundary, so the
      // property isn't empty and the card doesn't show.
      expect(find.text(drawBoundaryLabel), findsNothing);
      final add = find.widgetWithText(FloatingActionButton, addLabel);
      if (add.evaluate().isNotEmpty) {
        await tester.tap(add);
        await tester.pumpAndSettle();
      }
      expect(find.text('Property boundary'), findsNothing);
      expect(boundaryYearAddBox, findsNothing);
    });
  });
}
