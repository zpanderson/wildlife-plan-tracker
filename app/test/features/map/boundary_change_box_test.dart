// S05-8: the boundary by date, on the Map tab (`boundary_change_box.dart`,
// the boundary's sheet and the map's Save, delete and draw). Today is Nov
// 28, 2026 (the test clock). A boundary first drawn on Mar 14, 2026 asks
// on today's map; one drawn today doesn't (AC1, AC9). Its boxes on today's
// map (AC1, AC2) and on a past year (AC5), the acreage of the outline in
// view (AC4), another property made current while a box is open (AC7),
// and the boxes' 48 dp buttons (AC8). With no live row, the boundary drawn
// is the first row, from the beginning (AC10), and a box says why an
// answer isn't offered (AC11); both added on 2026-12-07.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/place_writes.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart'
    show addLabel, drawBoundaryLabel;

import '../../support/boundary_box_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/test_app.dart' show appBarText;
import '../../support/test_dates.dart';
import '../../support/year_map_helpers.dart' show yearCard, yearCardShowToday;

final _today = DateTime.utc(2026, 11, 28);

/// "Hilltop Ranch", current, with [totalAcres], a feeder, and its boundary
/// first drawn on Mar 14, 2026 ([ranchOutline], from the beginning), or
/// on [drawnOn]; with [year], the map shows that year. Today is Nov 28,
/// 2026: the clock is 3 pm local time that day, so it is Nov 28 in every
/// zone (changed on 2026-12-07 by S05-28 AC3; it was `TestApp`'s 3 pm UTC,
/// Nov 29 east of UTC+9).
Future<(FeatureTestApp, Property)> ranch({
  double? totalAcres = 264.3,
  String drawnOn = '2026-03-14T15:00:00.000Z',
  int? year,
  bool boundary = true,
}) async {
  final map = FeatureTestApp(now: localMoment(2026, 11, 28));
  final property = await map.app.addProperty(
    'Hilltop Ranch',
    totalAcres: totalAcres,
  );
  await map.app.setLastProperty(property.id);
  await map.feeder(property.id, 'Feeder 1', at: gp(30.005, -97.995));
  if (boundary) await boundaryDrawnOn(map, property.id, createdAt: drawnOn);
  if (year != null) {
    await MapFilterStore(map.app.settings)
        .save(property.id, MapFilter(year: year, onlyWithWork: false));
  }
  return (map, property);
}

/// Pumps [map] with a [GatedBoundaryProperties] and opens the Map tab.
Future<GatedBoundaryProperties> open(
  WidgetTester tester,
  FeatureTestApp map,
) async {
  final properties = GatedBoundaryProperties(map.db, clock: map.app.clock);
  await pumpWithProperties(tester, map, properties);
  return properties;
}

/// Every button in the box showing is at least 48 dp high (S05-8 AC8).
void expectTallButtons(WidgetTester tester, Finder box) {
  final buttons = find.descendant(
    of: box,
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  );
  expect(buttons, findsWidgets);
  for (final element in buttons.evaluate()) {
    final size = tester.getSize(find.byWidget(element.widget));
    expect(
      size.height,
      greaterThanOrEqualTo(48),
      reason: '${element.widget} is $size',
    );
  }
}

/// The title of the dialog showing.
String dialogTitle(WidgetTester tester) {
  final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog).last);
  return (dialog.title! as Text).data!;
}

/// Picks day [dayOfMonth] of the month the date picker shows, and "OK".
Future<void> pickDay(WidgetTester tester, int dayOfMonth) async {
  Finder inPicker(Finder finder) =>
      find.descendant(of: find.byType(DatePickerDialog), matching: finder);
  await tester.tap(inPicker(find.text('$dayOfMonth')));
  await tester.pumpAndSettle();
  await tester.tap(inPicker(find.text('OK')));
  await tester.pumpAndSettle();
}

void main() {
  group("S05-8 AC1: Save of an edited boundary on today's map", () {
    testWidgets('S05-8 AC1: a boundary drawn on an earlier day asks "Save '
        'the new property boundary?" with "The property changed" (its line '
        'and "Change date") and "Fix the outline" (its line), each at least '
        '48 dp', (tester) async {
      final (map, _) = await ranch();
      await open(tester, map);
      await editBoundaryAndSave(tester, map);
      expect(boundarySaveBox, findsOneWidget);
      expect(dialogTitle(tester), 'Save the new property boundary?');
      expect(
        find.descendant(
          of: boxKey('boundary-changed'),
          matching: find.text('The property changed'),
        ),
        findsOneWidget,
      );
      expect(
        boxText(tester, 'boundary-changed-line'),
        'From today. Earlier dates keep the old boundary.',
      );
      expect(boxKey('boundary-date-moved'), findsOneWidget);
      expect(
        find.descendant(
          of: boxKey('boundary-fix'),
          matching: find.text('Fix the outline'),
        ),
        findsOneWidget,
      );
      expect(boxText(tester, 'boundary-fix-line'), 'It was always this shape.');
      expectTallButtons(tester, boundarySaveBox);
    });

    // Changed on 2026-12-07 by S05-28 AC3: `ranch`'s clock is 3 pm local
    // time on Nov 28, 2026, so today is Nov 28 in every zone; at 3 pm UTC it
    // was Nov 29 east of UTC+9. The assertions are as they were.
    testWidgets('S05-8 AC1: "The property changed" adds an outline from '
        "today; earlier dates keep the old one, and today's boundary is "
        'the new one', (tester) async {
      final (map, property) = await ranch();
      await open(tester, map);
      await editBoundaryAndSave(tester, map);
      await tapBox(tester, boxKey('boundary-changed'));
      expect(tester.takeException(), isNull);
      expect(boundarySaveBox, findsNothing);
      final rows = await boundaryRowsOf(map, property.id);
      expect(rows.rows, hasLength(2));
      expect(rows.onDate(DateTime.utc(2026, 11, 27))!.shape, ranchOutline);
      expect(rows.today!.firstDay, _today);
      expect(rows.today!.shape, isNot(ranchOutline));
      expect(
        await storedBoundaryOf(map, property.id),
        toGeoJson(rows.today!.shape!),
      );
    });

    testWidgets('S05-8 AC1: "Change date" offers days up to today; the line '
        'then reads the date chosen and the outline is from that date', (
      tester,
    ) async {
      final (map, property) = await ranch();
      await open(tester, map);
      await editBoundaryAndSave(tester, map);
      await tapBox(tester, boxKey('boundary-date-moved'));
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(
        find.text('Not sure of the day? Use Jan 1 of that year.'),
        findsOneWidget,
      );
      await pickDay(tester, 20);
      expect(
        boxText(tester, 'boundary-changed-line'),
        'From Nov 20, 2026. Earlier dates keep the old boundary.',
      );
      await tapBox(tester, boxKey('boundary-changed'));
      final rows = await boundaryRowsOf(map, property.id);
      expect(rows.today!.firstDay, DateTime.utc(2026, 11, 20));
      expect(rows.onDate(DateTime.utc(2026, 11, 19))!.shape, ranchOutline);
    });

    testWidgets('S05-8 AC1: "Fix the outline" changes the outline shown, '
        'every day of it; no row is added', (tester) async {
      final (map, property) = await ranch();
      await open(tester, map);
      await editBoundaryAndSave(tester, map);
      await tapBox(tester, boxKey('boundary-fix'));
      final rows = await boundaryRowsOf(map, property.id);
      expect(rows.rows, hasLength(1));
      expect(rows.rows.single.id, firstBoundaryId(property.id));
      expect(rows.onDate(DateTime.utc(2020))!.shape, isNot(ranchOutline));
    });

    testWidgets('S05-8 AC1: "Cancel" goes back to the edit with its moves, '
        'and nothing is written', (tester) async {
      final (map, property) = await ranch();
      final properties = await open(tester, map);
      await editBoundaryAndSave(tester, map);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel').last);
      await tester.pumpAndSettle();
      expect(boundarySaveBox, findsNothing);
      expect(find.byKey(const ValueKey('shape-edit-bar')), findsOneWidget);
      expect(properties.boundaryPlaces.writes, 0);
      expect(await storedBoundaryOf(map, property.id), toGeoJson(ranchOutline));
    });

    // Changed on 2026-12-07 by S05-28 AC3: the first row is made at the
    // clock's moment, 3 pm local time on Nov 28, 2026 (`ranch`), today in
    // every zone; it was 3 pm UTC, the clock's moment before. In UTC it is
    // the same text. The assertions are as they were.
    testWidgets('S05-8 AC1, AC9: on the day the boundary was first drawn '
        '(its first row made today), Save asks nothing and fixes the '
        'outline: the plain case the write keeps too', (tester) async {
      final (map, property) = await ranch(
        drawnOn: localMoment(2026, 11, 28).toIso8601String(),
      );
      final properties = await open(tester, map);
      await editBoundaryAndSave(tester, map);
      expect(boundarySaveBox, findsNothing, reason: 'the plain case');
      expect(find.byKey(const ValueKey('shape-edit-bar')), findsNothing);
      expect(properties.boundaryPlaces.writes, 1);
      final rows = await boundaryRowsOf(map, property.id);
      expect(rows.rows, hasLength(1));
      expect(rows.today!.shape, isNot(ranchOutline));
    });

    testWidgets('S05-8 AC1: a boundary drawn on the map today asks nothing '
        'when it is edited the same day', (tester) async {
      final (map, property) = await ranch(boundary: false);
      await open(tester, map);
      await tester.tap(find.widgetWithText(FloatingActionButton, addLabel));
      await tester.pumpAndSettle();
      await tapBox(tester, find.text('Property boundary'));
      for (final point in rectangle.parts.single.outer) {
        map.surface.tap(point);
        await tester.pump();
      }
      await tapEditBarOrDrawing(tester, 'Finish');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      // Total acres already 264.3: no offer.
      expect(await storedBoundaryOf(map, property.id), toGeoJson(rectangle));
      await editBoundaryAndSave(tester, map);
      expect(boundarySaveBox, findsNothing);
      expect(
        (await boundaryRowsOf(map, property.id)).rows,
        hasLength(1),
        reason: 'a fix',
      );
    });

    // Changed on 2026-12-07 by S05-28 AC3: `ranch`'s clock is 3 pm local
    // time on Nov 28, 2026, so today is Nov 28 in every zone; at 3 pm UTC it
    // was Nov 29 east of UTC+9. The assertions are as they were.
    testWidgets('S05-8 AC1: on the day the outline shown began, Save asks '
        'nothing', (tester) async {
      final (map, property) = await ranch();
      await map.rawBoundaryRow(
        'b-today',
        property.id,
        from: '2026-11-28',
        outline: toGeoJson(soldOutline),
      );
      await map.app.properties.deriveBoundary(property.id);
      await open(tester, map);
      await editBoundaryAndSave(tester, map, to: gp(29.999, -97.996));
      expect(boundarySaveBox, findsNothing);
      final rows = await boundaryRowsOf(map, property.id);
      expect(rows.rows, hasLength(2));
      expect(rows.today!.id, 'b-today');
      expect(rows.today!.shape, isNot(soldOutline));
    });

    testWidgets('S05-8 AC1: a refused write says "The boundary couldn\'t be '
        'saved." and the edit goes on', (tester) async {
      final (map, property) = await ranch();
      final properties = await open(tester, map);
      properties.boundaryPlaces.error = const WriteRefused(
        WriteRefusalReason.changed,
      );
      await editBoundaryAndSave(tester, map);
      await tapBox(tester, boxKey('boundary-changed'));
      expect(find.text(BoundaryTexts.saveFailed), findsOneWidget);
      expect(find.byKey(const ValueKey('shape-edit-bar')), findsOneWidget);
      expect(await storedBoundaryOf(map, property.id), toGeoJson(ranchOutline));
    });
  });

  group('S05-8 AC2: "Delete boundary" on today\'s map', () {
    testWidgets('S05-8 AC2: "Delete the property boundary?" asks "No '
        'boundary from" (its line, "Change date") or "Remove it from every '
        'year" (its line), with "Total acres stays as it is." under them; '
        'buttons at least 48 dp', (tester) async {
      final (map, _) = await ranch();
      await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      expect(boundaryDeleteBox, findsOneWidget);
      expect(dialogTitle(tester), 'Delete the property boundary?');
      expect(
        find.descendant(
          of: boxKey('boundary-no-boundary-from'),
          matching: find.text('No boundary from'),
        ),
        findsOneWidget,
      );
      expect(
        boxText(tester, 'boundary-no-boundary-from-line'),
        'From today. Earlier dates keep the boundary.',
      );
      expect(boxKey('boundary-date-noLongerThere'), findsOneWidget);
      expect(
        find.descendant(
          of: removeFromEveryYear,
          matching: find.text('Remove it from every year'),
        ),
        findsOneWidget,
      );
      expect(
        boxText(tester, 'boundary-remove-every-year-line'),
        'It was a mistake. It goes from every year.',
      );
      expect(
        boxText(tester, 'boundary-total-acres-stays'),
        'Total acres stays as it is.',
      );
      final total = tester.getTopLeft(boxKey('boundary-total-acres-stays'));
      expect(
        total.dy,
        greaterThan(tester.getBottomLeft(removeFromEveryYear).dy),
        reason: 'under the answers',
      );
      expectTallButtons(tester, boundaryDeleteBox);
    });

    // Changed on 2026-12-07 by S05-28 AC3: `ranch`'s clock is 3 pm local
    // time on Nov 28, 2026, so today is Nov 28 in every zone; at 3 pm UTC it
    // was Nov 29 east of UTC+9. The assertions are as they were.
    testWidgets('S05-8 AC2: "No boundary from" ends the boundary today: off '
        "today's map, kept on earlier dates, total acres as it was; the "
        'sheet closes', (tester) async {
      final (map, property) = await ranch();
      await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      await tapBox(tester, boxKey('boundary-no-boundary-from'));
      expect(tester.takeException(), isNull);
      expect(boundarySheetFinder, findsNothing);
      expect(map.surface.scene.boundary, isEmpty);
      final rows = await boundaryRowsOf(map, property.id);
      expect(rows.today, isNull);
      expect(rows.rows.last.effectiveFrom, _today);
      expect(rows.onDate(DateTime.utc(2026, 11, 27))!.shape, ranchOutline);
      final stored = await storedPropertyOf(map, property.id);
      expect(stored.boundary, isNull);
      expect(stored.totalAcres, 264.3);
    });

    testWidgets('S05-8 AC2: "No boundary from" with "Change date": the line '
        'reads the date chosen and the boundary ends then', (tester) async {
      final (map, property) = await ranch();
      await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      await tapBox(tester, boxKey('boundary-date-noLongerThere'));
      await pickDay(tester, 2);
      expect(
        boxText(tester, 'boundary-no-boundary-from-line'),
        'From Nov 2, 2026. Earlier dates keep the boundary.',
      );
      await tapBox(tester, boxKey('boundary-no-boundary-from'));
      final rows = await boundaryRowsOf(map, property.id);
      expect(rows.rows.last.effectiveFrom, DateTime.utc(2026, 11, 2));
      expect(rows.onDate(DateTime.utc(2026, 11, 1))!.shape, ranchOutline);
    });

    testWidgets('S05-8 AC2: "Remove it from every year" removes every row, '
        'and total acres stays', (tester) async {
      final (map, property) = await ranch();
      await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      await tapBox(tester, removeFromEveryYear);
      expect(boundarySheetFinder, findsNothing);
      expect((await boundaryRowsOf(map, property.id)).rows, isEmpty);
      final stored = await storedPropertyOf(map, property.id);
      expect(stored.boundary, isNull);
      expect(stored.totalAcres, 264.3);
    });

    testWidgets('S05-8 AC2: "Cancel" keeps the boundary and the sheet', (
      tester,
    ) async {
      final (map, property) = await ranch();
      final properties = await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel').last);
      await tester.pumpAndSettle();
      expect(boundaryDeleteBox, findsNothing);
      expect(boundarySheetFinder, findsOneWidget);
      expect(properties.boundaryPlaces.writes + properties.clears, 0);
      expect(await storedBoundaryOf(map, property.id), toGeoJson(ranchOutline));
    });

    testWidgets('S05-8 AC2: a refused "No boundary from" or "Remove it from '
        'every year" says "The boundary couldn\'t be deleted." over the '
        'sheet, which stays open', (tester) async {
      final (map, property) = await ranch();
      final properties = await open(tester, map);
      properties.boundaryPlaces.error = const WriteRefused(
        WriteRefusalReason.invalid,
      );
      properties.clearError = const WriteRefused(WriteRefusalReason.gone);
      await openBoundarySheet(tester, map);
      for (final answer in [
        boxKey('boundary-no-boundary-from'),
        removeFromEveryYear,
      ]) {
        await tapBoundarySheet(tester, BoundaryTexts.delete);
        await tapBox(tester, answer);
        expect(boundarySheetFinder, findsOneWidget);
        expect(
          find.descendant(
            of: boundarySheetFinder,
            matching: find.text(BoundaryTexts.deleteFailed),
          ),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }
      expect(await storedBoundaryOf(map, property.id), toGeoJson(ranchOutline));
    });
  });

  group('S05-8 AC4: the acreage of the boundary in view', () {
    /// Hilltop Ranch with total acres 100: its whole outline until Mar 1,
    /// 2025, then the east half ([soldOutline]).
    Future<(FeatureTestApp, Property)> sold({int? year}) async {
      final (map, property) = await ranch(totalAcres: 100, year: year);
      await map.rawBoundaryRow(
        'b-sold',
        property.id,
        from: '2025-03-01',
        outline: toGeoJson(soldOutline),
      );
      await map.app.properties.deriveBoundary(property.id);
      return (map, property);
    }

    String measure(WidgetTester tester) => tester
        .widget<Text>(find.byKey(const ValueKey('boundary-sheet-measure')))
        .data!;

    testWidgets("S05-8 AC4: on a past year, the sheet shows that year's "
        'acreage and no "Use as total acres"; on today\'s map, today\'s and '
        'the offer', (tester) async {
      final (map, _) = await sold(year: 2023);
      await open(tester, map);
      await openBoundarySheet(tester, map);
      expect(measure(tester), 'Measures 264.3 acres');
      expect(boundarySheetButton(BoundaryTexts.useAsTotalAcres), findsNothing);
      expect(
        boundarySheetButton(BoundaryTexts.editShape),
        findsOneWidget,
        reason: 'the tools are on on a past year',
      );
    });

    testWidgets("S05-8 AC4: on today's map, the sheet shows today's acreage "
        'and offers "Use as total acres"', (tester) async {
      final (map, _) = await sold();
      await open(tester, map);
      await openBoundarySheet(tester, map);
      expect(measure(tester), isNot('Measures 264.3 acres'));
      expect(
        boundarySheetButton(BoundaryTexts.useAsTotalAcres),
        findsOneWidget,
      );
    });

    testWidgets('S05-8 AC4: on a past year whose outline is today\'s, "Use '
        'as total acres" is offered', (tester) async {
      final (map, _) = await ranch(totalAcres: 100, year: 2023);
      await open(tester, map);
      await openBoundarySheet(tester, map);
      expect(measure(tester), 'Measures 264.3 acres');
      expect(
        boundarySheetButton(BoundaryTexts.useAsTotalAcres),
        findsOneWidget,
      );
    });

    testWidgets('S05-8 AC4: "It changed later" on a past year leaves '
        "today's boundary, so \"Use the boundary's acreage?\" isn't offered", (
      tester,
    ) async {
      final (map, property) = await ranch(totalAcres: 264.3, year: 2023);
      await open(tester, map);
      await editBoundaryAndSave(tester, map, to: gp(29.95, -98.05));
      await tapBox(tester, boxKey('boundary-changed-later'));
      expect(find.text(BoundaryTexts.offerTitle), findsNothing);
      expect((await storedPropertyOf(map, property.id)).totalAcres, 264.3);
    });

    testWidgets('S05-8 AC4: "The property changed" on today\'s map changes '
        "today's boundary, so its acreage is offered", (tester) async {
      final (map, _) = await ranch(totalAcres: 264.3);
      await open(tester, map);
      await editBoundaryAndSave(tester, map, to: gp(29.95, -98.05));
      await tapBox(tester, boxKey('boundary-changed'));
      expect(find.text(BoundaryTexts.offerTitle), findsOneWidget);
    });

    testWidgets('S05-8 AC4: "Fix the outline" on a past year whose outline '
        "holds until today changes today's boundary, so its acreage is "
        'offered', (tester) async {
      final (map, _) = await ranch(totalAcres: 264.3, year: 2023);
      await open(tester, map);
      await editBoundaryAndSave(tester, map, to: gp(29.95, -98.05));
      await tapBox(tester, boxKey('boundary-fix'));
      expect(find.text(BoundaryTexts.offerTitle), findsOneWidget);
    });
  });

  group('S05-8 AC5: a past year\'s boxes', () {
    testWidgets('S05-8 AC5: "Edit shape" asks "Change the 2023 map?" with '
        '"It changed later" (its lines, the maps, "Change date") and "Fix '
        'the outline" (its dates and maps)', (tester) async {
      final (map, _) = await ranch(year: 2023);
      await open(tester, map);
      await editBoundaryAndSave(tester, map);
      expect(boundarySaveBox, findsOneWidget);
      expect(dialogTitle(tester), 'Change the 2023 map?');
      expect(
        find.descendant(
          of: boxKey('boundary-changed-later'),
          matching: find.text('It changed later'),
        ),
        findsOneWidget,
      );
      expect(
        boxText(tester, 'boundary-changed-later-line'),
        'The property had this boundary until it changed on Jan 1, 2024.',
      );
      expect(
        boxText(tester, 'boundary-changed-later-sentence'),
        'This changes the property boundary up to Dec 31, 2023. From Jan 1, '
        '2024 nothing changes.',
      );
      expect(
        boxText(tester, 'boundary-changed-later-maps'),
        'Maps that change: 2023 and earlier.',
      );
      expect(boxKey('boundary-date-movedLater'), findsOneWidget);
      expect(
        boxText(tester, 'boundary-fix-sentence'),
        "This changes the property boundary in every year, today's map "
        'included.',
      );
      expect(
        boxText(tester, 'boundary-fix-maps'),
        "Maps that change: every year, and today's.",
      );
      expectTallButtons(tester, boundarySaveBox);
    });

    testWidgets('S05-8 AC5: "It changed later" gives the 2023 map the new '
        "outline up to Dec 31, 2023; today's is unchanged and the map stays "
        'on 2023', (tester) async {
      final (map, property) = await ranch(year: 2023);
      await open(tester, map);
      await editBoundaryAndSave(tester, map);
      await tapBox(tester, boxKey('boundary-changed-later'));
      final rows = await boundaryRowsOf(map, property.id);
      expect(rows.inYear(2023)!.shape, isNot(ranchOutline));
      expect(rows.inYear(2023)!.lastDay, DateTime.utc(2023, 12, 31));
      expect(rows.today!.shape, ranchOutline);
      expect(rows.today!.firstDay, DateTime.utc(2024));
      expect(await storedBoundaryOf(map, property.id), toGeoJson(ranchOutline));
      expect(find.text('Showing the 2023 map'), findsOneWidget);
    });

    testWidgets('S05-8 AC5: "Delete boundary" offers "No boundary yet", "No '
        'boundary from" and "Remove it from every year" under "Change the '
        '2023 map?", each with its dates and the maps', (tester) async {
      final (map, _) = await ranch(year: 2023);
      await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      expect(boundaryDeleteBox, findsOneWidget);
      expect(dialogTitle(tester), 'Change the 2023 map?');
      expect(
        boxText(tester, 'boundary-no-boundary-yet-line'),
        'The property had no boundary until Jan 1, 2024.',
      );
      expect(
        boxText(tester, 'boundary-no-boundary-yet-sentence'),
        'It comes off the 2023 map and earlier ones. From Jan 1, 2024 '
        'nothing changes.',
      );
      expect(
        boxText(tester, 'boundary-no-boundary-yet-maps'),
        'Maps that change: 2023 and earlier.',
      );
      expect(
        boxText(tester, 'boundary-no-boundary-from-line'),
        'The property had no boundary from Jan 1, 2023.',
      );
      expect(
        boxText(tester, 'boundary-no-boundary-from-sentence'),
        "It comes off the 2023 map and every later one, today's included. "
        'Earlier maps keep it.',
      );
      expect(
        boxText(tester, 'boundary-no-boundary-from-maps'),
        "Maps that change: 2023 to 2026, and today's.",
      );
      expect(
        boxText(tester, 'boundary-remove-every-year-line'),
        'It was a mistake. It goes from every year.',
      );
      final yet = tester.getTopLeft(boxKey('boundary-no-boundary-yet')).dy;
      final from = tester.getTopLeft(boxKey('boundary-no-boundary-from')).dy;
      final every = tester.getTopLeft(removeFromEveryYear).dy;
      expect(yet < from && from < every, isTrue, reason: 'in that order');
      expectTallButtons(tester, boundaryDeleteBox);
    });

    testWidgets('S05-8 AC5: "No boundary from" Jun 2, 2023 keeps the '
        'boundary on the 2023 map, and its second line names 2024', (
      tester,
    ) async {
      final (map, property) = await ranch(year: 2023);
      await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      await tapBox(tester, boxKey('boundary-date-noLongerThere'));
      // The picker opens on Jan 1, 2023: move to June and pick the 2nd.
      Finder inPicker(Finder finder) =>
          find.descendant(of: find.byType(DatePickerDialog), matching: finder);
      for (var i = 0; i < 5; i++) {
        await tester.tap(inPicker(find.byTooltip('Next month')));
        await tester.pumpAndSettle();
      }
      await pickDay(tester, 2);
      expect(
        boxText(tester, 'boundary-no-boundary-from-line'),
        'The property had no boundary from Jun 2, 2023.',
      );
      expect(
        boxText(tester, 'boundary-no-boundary-from-sentence'),
        "It comes off the 2024 map and every later one, today's included. "
        'Earlier maps keep it.',
      );
      await tapBox(tester, boxKey('boundary-no-boundary-from'));
      final rows = await boundaryRowsOf(map, property.id);
      expect(rows.inYear(2023)!.shape, ranchOutline);
      expect(rows.inYear(2024), isNull);
      expect(rows.today, isNull);
      expect(await storedBoundaryOf(map, property.id), isNull);
    });

    testWidgets('S05-8 AC5: "No boundary yet" takes the outline off 2023 '
        'and earlier; the sheet closes, today\'s boundary is unchanged', (
      tester,
    ) async {
      final (map, property) = await ranch(year: 2023);
      await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      await tapBox(tester, boxKey('boundary-no-boundary-yet'));
      expect(tester.takeException(), isNull);
      expect(boundarySheetFinder, findsNothing);
      final rows = await boundaryRowsOf(map, property.id);
      expect(rows.inYear(2023), isNull);
      expect(rows.today!.firstDay, DateTime.utc(2024));
      expect(await storedBoundaryOf(map, property.id), toGeoJson(ranchOutline));
      expect(map.surface.scene.boundary, isEmpty, reason: 'the 2023 map');
    });

    testWidgets('S05-8 AC5: "Draw boundary" on a year with none asks "Add to '
        'the 2023 map?" with its dates and maps; "Add" writes it for every '
        'year and offers the acreage', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2023, onlyWithWork: false));
      await open(tester, map);
      await tester.tap(find.text(drawBoundaryLabel));
      await tester.pumpAndSettle();
      for (final point in rectangle.parts.single.outer) {
        map.surface.tap(point);
        await tester.pump();
      }
      await tapEditBarOrDrawing(tester, 'Finish');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(boundaryYearAddBox, findsOneWidget);
      expect(dialogTitle(tester), 'Add to the 2023 map?');
      expect(
        boxText(tester, 'boundary-year-add-line'),
        "The boundary will be on the map in every year, today's included.",
      );
      expectTallButtons(tester, boundaryYearAddBox);
      await tapBox(tester, boxKey('boundary-year-add'));
      final rows = await boundaryRowsOf(map, property.id);
      expect(rows.rows.single.effectiveFrom, isNull);
      expect(rows.inYear(2023)!.shape, rectangle);
      expect(await storedBoundaryOf(map, property.id), toGeoJson(rectangle));
      expect(find.text(BoundaryTexts.offerTitle), findsOneWidget);
    });

    testWidgets('S05-8 AC5: "Cancel" in "Add to the 2023 map?" writes '
        'nothing and the drawing goes on', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2023, onlyWithWork: false));
      await open(tester, map);
      await tester.tap(find.text(drawBoundaryLabel));
      await tester.pumpAndSettle();
      for (final point in rectangle.parts.single.outer) {
        map.surface.tap(point);
        await tester.pump();
      }
      await tapEditBarOrDrawing(tester, 'Finish');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: boundaryYearAddBox,
          matching: find.widgetWithText(TextButton, 'Cancel'),
        ),
      );
      await tester.pumpAndSettle();
      expect(boundaryYearAddBox, findsNothing);
      expect(find.byKey(const ValueKey('drawing-bar')), findsOneWidget);
      expect((await boundaryRowsOf(map, property.id)).rows, isEmpty);
    });
  });

  group("S05-8 AC11 (QA observations 56 and 59): why a boundary answer isn't "
      'offered', () {
    const beganToday =
        'The property has had this boundary since today, so "No boundary '
        'from" can be chosen from tomorrow.';

    /// [ranch] whose outline [soldOutline] began on [from], after the first.
    Future<(FeatureTestApp, Property)> soldOn(String from, {int? year}) async {
      final (map, property) = await ranch(year: year);
      await map.rawBoundaryRow(
        'b-sold',
        property.id,
        from: from,
        outline: toGeoJson(soldOutline),
      );
      await map.app.properties.deriveBoundary(property.id);
      return (map, property);
    }

    /// The why lines the box shows, in order.
    List<String> whyLines(WidgetTester tester) => [
      for (var i = 0; boxKey('boundary-why-not-$i').evaluate().isNotEmpty; i++)
        boxText(tester, 'boundary-why-not-$i'),
    ];

    // Changed on 2026-12-07 by S05-28 AC3: `ranch`'s clock is 3 pm local
    // time on Nov 28, 2026, so today is Nov 28 in every zone; at 3 pm UTC it
    // was Nov 29 east of UTC+9. The assertions are as they were.
    testWidgets('S05-8 AC11: on the day the outline shown began, "Delete the '
        'property boundary?" shows "$beganToday" in place of "No boundary '
        'from", above "Remove it from every year", with no "Where it\'s '
        'been" line', (tester) async {
      final (map, _) = await soldOn('2026-11-28');
      await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      expect(dialogTitle(tester), 'Delete the property boundary?');
      expect(boxKey('boundary-no-boundary-from'), findsNothing);
      expect(whyLines(tester), [beganToday]);
      expect(
        tester.getBottomLeft(boxKey('boundary-why-not-0')).dy,
        lessThan(tester.getTopLeft(removeFromEveryYear).dy),
        reason: 'above "Remove it from every year"',
      );
      expect(find.textContaining("Where it's been"), findsNothing);
      expectTallButtons(tester, boundaryDeleteBox);
    });

    testWidgets('S05-8 AC11: the day after, "No boundary from" is offered '
        'and no line shows', (tester) async {
      final (map, _) = await soldOn('2026-11-27');
      await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      expect(boxKey('boundary-no-boundary-from'), findsOneWidget);
      expect(whyLines(tester), isEmpty);
    });

    testWidgets('S05-8 AC11: on a past year whose outline was followed by '
        '"no boundary" in the year, "Edit shape"\'s box says why "It changed '
        'later" isn\'t offered, after "Fix the outline"', (tester) async {
      final (map, property) = await ranch(year: 2023);
      await map.rawBoundaryRow('b-none', property.id, from: '2023-06-02');
      await map.app.properties.deriveBoundary(property.id);
      await open(tester, map);
      await editBoundaryAndSave(tester, map);
      expect(dialogTitle(tester), 'Change the 2023 map?');
      expect(boxKey('boundary-changed-later'), findsNothing);
      expect(whyLines(tester), [
        'The property had no boundary from Jun 2, 2023, so this boundary '
            "didn't change after that.",
      ]);
      expect(
        tester.getTopLeft(boxKey('boundary-why-not-0')).dy,
        greaterThan(tester.getBottomLeft(boxKey('boundary-fix')).dy),
      );
      expect(find.textContaining("Where it's been"), findsNothing);
    });

    testWidgets('S05-8 AC11: the same year\'s "Delete boundary" gives a line '
        'for "No boundary yet" and one for "No boundary from", above '
        '"Remove it from every year"', (tester) async {
      final (map, property) = await ranch(year: 2023);
      await map.rawBoundaryRow('b-none', property.id, from: '2023-06-02');
      await map.app.properties.deriveBoundary(property.id);
      await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      expect(dialogTitle(tester), 'Change the 2023 map?');
      expect(boxKey('boundary-no-boundary-yet'), findsNothing);
      expect(boxKey('boundary-no-boundary-from'), findsNothing);
      expect(whyLines(tester), [
        'The property had no boundary from Jun 2, 2023, so it had this '
            'boundary before that.',
        'The property already has no boundary from Jun 2, 2023.',
      ]);
      expect(
        tester.getBottomLeft(boxKey('boundary-why-not-1')).dy,
        lessThan(tester.getTopLeft(removeFromEveryYear).dy),
      );
    });

    testWidgets('S05-8 AC11: on a past year, an outline that was not the '
        'first and changed later: "No boundary yet" and "No boundary from" '
        'each have their line', (tester) async {
      final (map, property) = await soldOn('2022-06-14', year: 2023);
      await map.rawBoundaryRow(
        'b-later',
        property.id,
        from: '2024-03-03',
        outline: toGeoJson(ranchOutline),
      );
      await map.app.properties.deriveBoundary(property.id);
      await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      expect(dialogTitle(tester), 'Change the 2023 map?');
      expect(boxKey('boundary-no-boundary-yet'), findsNothing);
      expect(boxKey('boundary-no-boundary-from'), findsNothing);
      expect(whyLines(tester), [
        "This boundary began on Jun 14, 2022, so it wasn't the property's "
            'first.',
        'The boundary changed on Mar 3, 2024, so the property still had one '
            'after 2023.',
      ]);
    });

    testWidgets('S05-8 AC11: an outline that ended on Dec 31 with a change '
        'on Jan 1 after it gives its line once in each box', (tester) async {
      final (map, _) = await soldOn('2024-01-01', year: 2023);
      await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      const line =
          'The boundary changed on Jan 1, 2024, so 2023 was its last year '
          'with this outline.';
      expect(whyLines(tester), [line]);
      expect(boxKey('boundary-no-boundary-yet'), findsNothing);
      expect(boxKey('boundary-no-boundary-from'), findsNothing);
      await tapBox(
        tester,
        find.descendant(
          of: boundaryDeleteBox,
          matching: find.widgetWithText(TextButton, 'Cancel'),
        ),
      );
      expect(boundaryDeleteBox, findsNothing);
      Navigator.of(tester.element(boundarySheetFinder)).pop();
      await tester.pumpAndSettle();
      await editBoundaryAndSave(tester, map);
      expect(boxKey('boundary-changed-later'), findsNothing);
      expect(whyLines(tester), [line]);
    });

    testWidgets('S05-8 AC11: an answer not offered with no reason shows no '
        "line: today's Save box, whose answers have no reason", (tester) async {
      final (map, _) = await ranch();
      await open(tester, map);
      await editBoundaryAndSave(tester, map);
      expect(boundarySaveBox, findsOneWidget);
      expect(whyLines(tester), isEmpty);
    });
  });

  group('S05-8 AC10 (D05-7, D05-8, QA observation 55): with no live row, the '
      'boundary drawn is the first row, from the beginning', () {
    testWidgets('S05-8 AC10 (D05-7): a boundary first drawn through "Add to '
        'the 2023 map?" is the plain case on today\'s map that day: Save '
        'asks nothing and fixes the outline', (tester) async {
      final map = FeatureTestApp();
      // Added on Jan 1, 2009, so only the boundary's own first row can make
      // today plain.
      map.app.now = DateTime.utc(2009, 1, 1, 12);
      final property = await map.property('Hilltop Ranch');
      map.app.now = DateTime.utc(2026, 11, 28, 15);
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2023, onlyWithWork: false));
      final properties = await open(tester, map);
      await tester.tap(find.text(drawBoundaryLabel));
      await tester.pumpAndSettle();
      for (final point in rectangle.parts.single.outer) {
        map.surface.tap(point);
        await tester.pump();
      }
      await tapEditBarOrDrawing(tester, 'Finish');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      await tapBox(tester, boxKey('boundary-year-add'));
      await tapBox(tester, find.text(BoundaryTexts.notNow));
      final added = await boundaryRowsOf(map, property.id);
      expect(added.rows.single.id, firstBoundaryId(property.id));
      expect(added.rows.single.effectiveFrom, isNull);

      await tapBox(tester, yearCardShowToday);
      expect(yearCard, findsNothing);
      final writes = properties.boundaryPlaces.writes;
      await editBoundaryAndSave(tester, map);
      expect(boundarySaveBox, findsNothing, reason: 'the plain case');
      expect(find.byKey(const ValueKey('shape-edit-bar')), findsNothing);
      expect(properties.boundaryPlaces.writes, writes + 1);
      final rows = await boundaryRowsOf(map, property.id);
      expect(
        rows.rows.single.id,
        firstBoundaryId(property.id),
        reason: 'a fix',
      );
      expect(rows.today!.shape, isNot(rectangle));
      expect(rows.inYear(2023)!.shape, rows.today!.shape);
    });

    testWidgets('S05-8 AC10 (D05-8, observation 55): after "No boundary yet" '
        'and "Remove it from every year", a boundary drawn again on '
        "today's map is on every year's map; an edit the same day asks "
        '"Save the new property boundary?"', (tester) async {
      // Total acres is the new outline's, so no acreage is offered.
      final (map, property) = await ranch(totalAcres: 132.1);
      final places = map.app.properties.boundaryPlaces;
      // "No boundary yet" on the 2023 map from Jan 1, 2024 (AC5), then
      // "Remove it from every year" (AC2).
      final history = await boundaryRowsOf(map, property.id);
      await places.setDate(
        property.id,
        ShownDates.of(history.inYear(2023)!),
        DateTime.utc(2024),
        view: const MapShown.year(2023),
      );
      expect((await boundaryRowsOf(map, property.id)).inYear(2023), isNull);
      await map.app.properties.clearBoundary(property.id);
      await open(tester, map);
      await tester.tap(find.widgetWithText(FloatingActionButton, addLabel));
      await tester.pumpAndSettle();
      await tapBox(tester, find.text('Property boundary'));
      for (final point in soldOutline.parts.single.outer) {
        map.surface.tap(point);
        await tester.pump();
      }
      await tapEditBarOrDrawing(tester, 'Finish');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text(BoundaryTexts.offerTitle), findsNothing);
      final rows = await boundaryRowsOf(map, property.id);
      expect(rows.rows.single.id, firstBoundaryId(property.id));
      expect(rows.rows.single.effectiveFrom, isNull);
      expect(rows.inYear(2023)!.shape, soldOutline);
      expect(rows.inYear(2010)!.shape, soldOutline);
      expect(rows.today!.shape, soldOutline);

      // Observation 55: the added date is still Mar 14, 2026.
      await editBoundaryAndSave(tester, map, to: gp(29.999, -97.996));
      expect(boundarySaveBox, findsOneWidget);
      expect(dialogTitle(tester), 'Save the new property boundary?');
      expect(boxKey('boundary-changed'), findsOneWidget);
    });
  });

  group('S05-8 AC7: another property made current while a box or the sheet '
      'is open', () {
    /// [ranch] with "Creek Place" beside it.
    Future<(FeatureTestApp, Property, Property)> ranches({int? year}) async {
      final (map, hilltop) = await ranch(year: year);
      final creek = await map.app.addProperty('Creek Place', totalAcres: 50);
      await boundaryDrawnOn(map, creek.id, outline: soldOutline);
      return (map, hilltop, creek);
    }

    Future<List<Object>> boundaries(FeatureTestApp map) async => [
      ...await map.db.select(map.db.propertyBoundaries).get(),
      for (final p in await map.db.select(map.db.properties).get())
        (p.id, p.boundary, p.totalAcres),
    ];

    testWidgets('S05-8 AC7: Save\'s box answered after Creek Place became '
        'current: nothing is written to either, and no offer shows', (
      tester,
    ) async {
      final (map, _, creek) = await ranches();
      final properties = await open(tester, map);
      await editBoundaryAndSave(tester, map, to: gp(29.95, -98.05));
      expect(boundarySaveBox, findsOneWidget);
      final before = await boundaries(map);
      await map.app.setLastProperty(creek.id);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      if (boundarySaveBox.evaluate().isNotEmpty) {
        await tester.tap(boxKey('boundary-changed'));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      expect(properties.boundaryPlaces.writes, 0);
      expect(await boundaries(map), before);
      expect(find.text(BoundaryTexts.offerTitle), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    testWidgets('S05-8 AC7: the delete box answered after Creek Place became '
        'current: nothing is written to either', (tester) async {
      final (map, _, creek) = await ranches();
      final properties = await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      final before = await boundaries(map);
      await map.app.setLastProperty(creek.id);
      await tester.pumpAndSettle();
      expect(boundarySheetFinder, findsNothing);
      for (final answer in [
        boxKey('boundary-no-boundary-from'),
        removeFromEveryYear,
      ]) {
        if (answer.evaluate().isEmpty) continue;
        await tester.tap(answer);
        await tester.pumpAndSettle();
        break;
      }
      expect(tester.takeException(), isNull);
      expect(properties.boundaryPlaces.writes + properties.clears, 0);
      expect(await boundaries(map), before);
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    testWidgets('S05-8 AC7: a past year\'s "Add to the 2023 map?" answered '
        'after Creek Place became current: nothing is written, no offer', (
      tester,
    ) async {
      final map = FeatureTestApp();
      final hilltop = await map.property('Hilltop Ranch');
      final creek = await map.app.addProperty('Creek Place');
      await MapFilterStore(map.app.settings)
          .save(hilltop.id, MapFilter(year: 2023, onlyWithWork: false));
      final properties = await open(tester, map);
      await tester.tap(find.text(drawBoundaryLabel));
      await tester.pumpAndSettle();
      for (final point in rectangle.parts.single.outer) {
        map.surface.tap(point);
        await tester.pump();
      }
      await tapEditBarOrDrawing(tester, 'Finish');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(boundaryYearAddBox, findsOneWidget);
      final before = await boundaries(map);
      await map.app.setLastProperty(creek.id);
      await tester.pumpAndSettle();
      if (boundaryYearAddBox.evaluate().isNotEmpty) {
        await tester.tap(boxKey('boundary-year-add'));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      expect(properties.boundaryPlaces.writes, 0);
      expect(await boundaries(map), before);
      expect(find.text(BoundaryTexts.offerTitle), findsNothing);
    });

    testWidgets('S05-8 AC7: on a past year, the sheet\'s delete box answered '
        'after Creek Place became current writes nothing', (tester) async {
      final (map, _, creek) = await ranches(year: 2023);
      final properties = await open(tester, map);
      await openBoundarySheet(tester, map);
      await tapBoundarySheet(tester, BoundaryTexts.delete);
      final before = await boundaries(map);
      await map.app.setLastProperty(creek.id);
      await tester.pumpAndSettle();
      if (boxKey('boundary-no-boundary-yet').evaluate().isNotEmpty) {
        await tester.tap(boxKey('boundary-no-boundary-yet'));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      expect(properties.boundaryPlaces.writes + properties.clears, 0);
      expect(await boundaries(map), before);
    });
  });
}

/// Taps the drawing bar's or the edit bar's [label].
Future<void> tapEditBarOrDrawing(WidgetTester tester, String label) async {
  final button = find.ancestor(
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
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}
