// S03-10: a feature's sheet on the map (AC1 to AC7), opening it from an
// entry (AC9), and the sheet's accessibility (AC10). With the fake surface
// and a fake location service.
// S08-8 L6 (2026-12-21): plain words in the finders: "Work that isn't in the
// plan" was "Unplanned work".
// 2026-12-21 (S09-2, M2): "Remove" is inside the feature sheet's "Edit";
// removeFromSheet taps "Edit", then the form's "Remove".
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/map/feature_badge.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart';
import 'package:wildlife_plan_tracker/core/widgets/entry_texts.dart';
import 'package:wildlife_plan_tracker/features/log/map_location_picker.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/feature_helpers.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';

Finder get sheet => find.byType(FeatureSheet);

Finder inSheet(Finder finder) => find.descendant(of: sheet, matching: finder);

Finder sheetButton(String label) => inSheet(
  find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  ),
);

/// Taps feature [id] on the map and lets its sheet open.
Future<void> openFeature(
  WidgetTester tester,
  FeatureTestApp map,
  String id,
) async {
  map.surface.tapFeature(id);
  await tester.pumpAndSettle();
}

/// Scrolls the sheet until [finder] shows.
Future<void> scrollSheetTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: inSheet(find.byType(Scrollable)).first,
  );
  await tester.pumpAndSettle();
}

/// Scrolls the sheet back to its top, where the details are. Its list is
/// lazy, so details scrolled far out of view aren't built (S03-17 added
/// the photo section below the buttons).
Future<void> scrollSheetToTop(WidgetTester tester) async {
  tester
      .state<ScrollableState>(inSheet(find.byType(Scrollable)).first)
      .position
      .jumpTo(0);
  await tester.pumpAndSettle();
}

/// Taps the sheet's button [label], scrolled into view.
Future<void> tapSheetButton(WidgetTester tester, String label) async {
  await scrollSheetTo(tester, sheetButton(label));
  await tester.tap(sheetButton(label));
  await tester.pumpAndSettle();
}

/// "Home Ranch", current, with a plan from 2025 of feeders (Supplemental
/// food) and prescribed burning (Habitat control).
Future<(FeatureTestApp, Property, List<PlannedPractice>)> ranch() async {
  final map = FeatureTestApp();
  final property = await map.property('Home Ranch');
  final (_, practices) = await map.app.addPlan(
    property.id,
    startYear: 2025,
    practices: [
      // S12-2: counted each time, so no places give its amount and the form
      // keeps "Location on map".
      practiceFields(
        'Fill feeders',
        Activity.supplementalFood,
        unit: PracticeUnit.each,
      ),
      practiceFields('Prescribed burning', Activity.habitatControl),
    ],
  );
  return (map, property, practices);
}

/// Saves v2 of [property]'s plan from Jan 1, 2026, without prescribed
/// burning: an entry is logged under v1 first, so the edit is a new
/// version.
Future<void> dropBurning(
  FeatureTestApp map,
  Property property,
  List<PlannedPractice> practices,
) async {
  await map.app.logWork(
    propertyId: property.id,
    practice: practices.first,
    date: DateTime.utc(2025, 6, 1),
  );
  final draft = await map.app.plans.startEdit(property.id);
  for (final practice in await map.app.plans.getPractices(draft.id)) {
    if (practice.practiceKey == practices[1].practiceKey) {
      await map.app.plans.deletePractice(practice.id);
    }
  }
  await map.app.plans.saveEdit(
    draft.id,
    effectiveFrom: DateTime.utc(2026),
    changeNote: 'Dropped burning',
  );
}

void main() {
  group('S03-10 AC1: the sheet', () {
    testWidgets('S03-10 AC1: a point shows its name, "<type> · <activity>" '
        "with the activity's color, its practice, notes and coordinates, and "
        'the four buttons', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 4',
        at: gp(30.751024, -98.675413),
        practiceKey: practices.first.practiceKey,
        notes: 'By the windmill',
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      expect(sheet, findsOneWidget);
      expect(inSheet(find.text('Feeder 4')), findsOneWidget);
      expect(inSheet(find.text('Feeder · Supplemental food')), findsOneWidget);
      final badge = tester.widget<FeatureBadge>(
        inSheet(find.byType(FeatureBadge)),
      );
      expect(badge.activity, Activity.supplementalFood);
      // S04-6 AC6: the badge draws the picture of the feature's symbol.
      expect(badge.picture, defaultPictureOf(MapSymbol.feeder));
      expect(inSheet(find.text('Fill feeders')), findsOneWidget);
      expect(inSheet(find.text('Not in the current plan')), findsNothing);
      expect(inSheet(find.text('By the windmill')), findsOneWidget);
      // S05-5 AC1 (2026-12-06): "Delete" is now "Remove"; 2026-12-21
      // (S09-2, M2): "Remove" is inside "Edit", and "Where it's been" reads
      // "History".
      for (final label in ['Log work here', 'Edit', 'Move', 'History']) {
        expect(sheetButton(label), findsOneWidget, reason: label);
      }
      expect(sheetButton('Remove'), findsNothing);
      // 2026-12-21 (S09-2, M3): the coordinates are at the sheet's foot.
      final coordinates = inSheet(
        find.byKey(const ValueKey('feature-sheet-coordinates')),
      );
      await tester.scrollUntilVisible(
        coordinates,
        100,
        scrollable: inSheet(find.byType(Scrollable)).first,
      );
      expect(inSheet(find.text('30.75102, -98.67541')), findsOneWidget);
      await tester.scrollUntilVisible(
        inSheet(find.text('Feeder 4')),
        -100,
        scrollable: inSheet(find.byType(Scrollable)).first,
      );
      // The map draws it selected while the sheet is open.
      expect(map.surface.scene.points.last.featureId, feeder.id);
      expect(map.surface.scene.points.last.selected, isTrue);

      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
      expect(map.surface.scene.points.single.selected, isFalse);
    });

    testWidgets('S03-10 AC1: no activity is "· No activity" in gray, and no '
        'practice is "No practice" (O10)', (tester) async {
      final (map, property, _) = await ranch();
      final gate = await map.add(
        property.id,
        'North gate',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.gate,
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, gate.id);
      expect(inSheet(find.text('Gate · No activity')), findsOneWidget);
      // 2026-12-21 (S09-2, M3): no "No practice" line.
      expect(inSheet(find.text('No practice')), findsNothing);
      final badge = tester.widget<FeatureBadge>(
        inSheet(find.byType(FeatureBadge)),
      );
      expect(badge.activity, isNull);
      expect(activityColor(badge.activity), noActivityColor);
    });

    testWidgets('S03-10 AC1: an area shows its acreage and has no "Move"', (
      tester,
    ) async {
      final (map, property, _) = await ranch();
      final plot = await map.add(
        property.id,
        'Big plot',
        rectangle,
        activity: Activity.supplementalFood,
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, plot.id);
      expect(
        inSheet(find.text('Food plot · Supplemental food')),
        findsOneWidget,
      );
      expect(inSheet(find.text('264.3 acres')), findsOneWidget);
      expect(sheetButton('Move'), findsNothing);
      expect(sheetButton('Edit'), findsOneWidget);
    });

    testWidgets('S03-10 AC1: a stored area whose edges cross says "Can\'t be '
        'measured" with the message below it as advice (O12, M11)', (
      tester,
    ) async {
      final (map, property, _) = await ranch();
      await map.raw(
        'f-bow',
        property.id,
        type: 'burnUnit',
        geometry: bowTieGeoJson,
        name: 'Imported unit',
        activity: 'habitatControl',
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, 'f-bow');
      expect(inSheet(find.text("Can't be measured")), findsOneWidget);
      final advice = inSheet(
        find.byKey(const ValueKey('feature-sheet-area-advice')),
      );
      expect(advice, findsOneWidget);
      expect(
        find.descendant(
          of: advice,
          matching: find.text(
            "The area's edges cross. Move a point so they don't.",
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: advice, matching: find.text(recommendationLabel)),
        findsOneWidget,
      );
    });

    testWidgets('S03-10 AC1: a line shows its length', (tester) async {
      final (map, property, _) = await ranch();
      final spotlight = await map.add(
        property.id,
        'Spotlight route',
        route,
        activity: Activity.census,
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, spotlight.id);
      expect(inSheet(find.text('3.18 miles')), findsOneWidget);
      expect(sheetButton('Move'), findsNothing);
    });

    testWidgets('S03-10 AC1/AC9: a shape this version can\'t read, opened '
        'from an entry, opens over the map without moving the camera, says '
        'so, and has no "Move"', (tester) async {
      final (map, property, _) = await ranch();
      await map.raw(
        'f-new',
        property.id,
        type: 'windmill',
        geometry: collectionGeoJson,
        name: 'Windmill',
      );
      final entry = await map.app.logWork(
        propertyId: property.id,
        activity: Activity.supplementalWater,
        description: 'Fixed the windmill',
        date: DateTime.utc(2026, 7, 1),
      );
      await map.links.setFeatures(entry.id, ['f-new']);
      await map.pump(tester);
      await openMapTab(tester);
      final moves = [...map.surface.camera!.moves];

      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(find.text('Location on map: Windmill'), findsOneWidget);
      await tester.tap(find.text('Location on map: Windmill'));
      await tester.pumpAndSettle();

      expect(sheet, findsOneWidget);
      expect(inSheet(find.text('Windmill')), findsOneWidget);
      expect(
        inSheet(find.text("Shape can't be shown in this version")),
        findsOneWidget,
      );
      expect(sheetButton('Move'), findsNothing);
      expect(sheetButton('Edit'), findsOneWidget);
      expect(map.surface.camera!.moves, moves);
    });
  });

  group('S03-10 AC2: "Log entries"', () {
    testWidgets('S03-10 AC2: the linked entries that aren\'t deleted, latest '
        'start date first, as Entries rows; tapping one opens the Entry '
        'screen', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      final march = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 3, 2),
        amount: 50,
      );
      final july = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 9),
        amount: 40,
      );
      final gone = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 8, 1),
      );
      for (final entry in [march, july, gone]) {
        await map.links.setFeatures(entry.id, [feeder.id]);
      }
      await map.app.entries.softDelete(gone.id);
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      await scrollSheetTo(tester, find.byKey(ValueKey('entry-${march.id}')));
      final julyRow = find.byKey(ValueKey('entry-${july.id}'));
      final marchRow = find.byKey(ValueKey('entry-${march.id}'));
      expect(julyRow, findsOneWidget);
      expect(marchRow, findsOneWidget);
      expect(find.byKey(ValueKey('entry-${gone.id}')), findsNothing);
      expect(
        tester.getTopLeft(julyRow).dy,
        lessThan(tester.getTopLeft(marchRow).dy),
      );
      expect(
        find.descendant(of: julyRow, matching: find.text('Fill feeders')),
        findsOneWidget,
      );

      await tester.tap(marchRow);
      await tester.pumpAndSettle();
      expect(appBarText(EntryTexts.screenTitle), findsOneWidget);
      expect(find.text('Mar 2, 2026'), findsOneWidget);
    });

    testWidgets('S03-10 AC2: with none, "No log entries yet."', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      await scrollSheetTo(tester, find.text('No log entries yet.'));
      expect(inSheet(find.text('Log entries')), findsOneWidget);
      expect(inSheet(find.text('No log entries yet.')), findsOneWidget);
    });
  });

  group('S03-10 AC3: a practice the current plan doesn\'t have', () {
    testWidgets("S03-10 AC3: v2 dropped K: the sheet shows K's description "
        'from the latest version that has it, then "Not in the current '
        'plan"', (tester) async {
      final (map, property, practices) = await ranch();
      final burnUnit = await map.add(
        property.id,
        'East burn unit',
        rectangle,
        type: MapFeatureType.burnUnit,
        activity: Activity.habitatControl,
        practiceKey: practices[1].practiceKey,
      );
      await dropBurning(map, property, practices);
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, burnUnit.id);
      final practice = inSheet(
        find.byKey(const ValueKey('feature-sheet-practice')),
      );
      expect(
        find.descendant(
          of: practice,
          matching: find.text('Prescribed burning'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: practice,
          matching: find.text('Not in the current plan'),
        ),
        findsOneWidget,
      );
    });
  });

  group('S03-10 AC4: "Edit"', () {
    testWidgets('S03-10 AC4: the form opens with the saved values, offers '
        'only types of the same kind, and Save updates the feature and the '
        'map', (tester) async {
      // A phone's height (411 x 914 dp): with S04-8's 10 point types, the
      // test's default 600 dp screen scrolls the open Type menu, so the
      // last types aren't built.
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 4',
        practiceKey: practices.first.practiceKey,
        notes: 'By the windmill',
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      await tapSheetButton(tester, 'Edit');
      expect(appBarText(FeatureFormTexts.editTitle), findsOneWidget);
      expect(find.text('Feeder 4'), findsOneWidget);
      expect(find.text('By the windmill'), findsOneWidget);
      expect(find.text('Fill feeders'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('feature-type')));
      await tester.pumpAndSettle();
      for (final type in MapFeatureType.values) {
        final listed = find.text(type.label).evaluate().isNotEmpty;
        expect(
          listed,
          type.kind == GeometryKind.point,
          reason: '${type.label} listed: $listed',
        );
      }
      await tester.tap(find.text('Water source').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Feeder 4'),
        'Trough 1',
      );
      await tester.tap(
        find.widgetWithText(FilledButton, FeatureFormTexts.save),
      );
      await tester.pumpAndSettle();

      // Back on the sheet, which follows the saved feature.
      await scrollSheetToTop(tester);
      expect(inSheet(find.text('Trough 1')), findsOneWidget);
      expect(
        inSheet(find.text('Water source · Supplemental food')),
        findsOneWidget,
      );
      final row = await map.row(feeder.id);
      expect(row.name, 'Trough 1');
      expect(row.type, 'waterSource');
      expect(row.practiceKey, practices.first.practiceKey);
      expect(map.surface.scene.points.single.type, MapFeatureType.waterSource);
    });

    testWidgets("S03-10 AC4: AC3's feature shows K selected with S03-6 "
        "AC10's advice; renaming and saving keeps K (O18)", (tester) async {
      final (map, property, practices) = await ranch();
      final burnUnit = await map.add(
        property.id,
        'East burn unit',
        rectangle,
        type: MapFeatureType.burnUnit,
        activity: Activity.habitatControl,
        practiceKey: practices[1].practiceKey,
      );
      await dropBurning(map, property, practices);
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, burnUnit.id);
      await tapSheetButton(tester, 'Edit');
      expect(find.text('Prescribed burning'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('feature-practice-advice')),
        findsOneWidget,
      );
      expect(
        find.text(
          "Prescribed burning isn't in this year's plan under Habitat "
          'control. The feature keeps it until you choose another practice, '
          'or none.',
        ),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'East burn unit'),
        'East unit',
      );
      await tester.tap(
        find.widgetWithText(FilledButton, FeatureFormTexts.save),
      );
      await tester.pumpAndSettle();
      final row = await map.row(burnUnit.id);
      expect(row.name, 'East unit');
      expect(row.practiceKey, practices[1].practiceKey);
      expect(row.activity, Activity.habitatControl);
      await scrollSheetToTop(tester);
      expect(inSheet(find.text('East unit')), findsOneWidget);
    });

    testWidgets('S03-10 AC4: choosing "None" clears the advice', (
      tester,
    ) async {
      final (map, property, practices) = await ranch();
      final burnUnit = await map.add(
        property.id,
        'East burn unit',
        rectangle,
        type: MapFeatureType.burnUnit,
        activity: Activity.habitatControl,
        practiceKey: practices[1].practiceKey,
      );
      await dropBurning(map, property, practices);
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, burnUnit.id);
      await tapSheetButton(tester, 'Edit');
      await tester.tap(find.text('Prescribed burning'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(FeatureFormTexts.noPractice).last);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('feature-practice-advice')),
        findsNothing,
      );
      await tester.tap(
        find.widgetWithText(FilledButton, FeatureFormTexts.save),
      );
      await tester.pumpAndSettle();
      expect((await map.row(burnUnit.id)).practiceKey, isNull);
    });

    testWidgets('S03-10 AC4: renaming a feature whose type this version '
        "doesn't know, or whose shape it can't read, never rewrites them "
        '(D16, QA observation 143)', (tester) async {
      final (map, property, _) = await ranch();
      // A known point type on a polygon reads as "Other area".
      await map.raw(
        'f-odd',
        property.id,
        type: 'feeder',
        geometry: rectangleGeoJson,
        name: 'Odd plot',
      );
      await map.raw(
        'f-new',
        property.id,
        type: 'windmill',
        geometry: collectionGeoJson,
        name: 'Windmill',
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, 'f-odd');
      expect(inSheet(find.text('Other area · No activity')), findsOneWidget);
      await tapSheetButton(tester, 'Edit');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Odd plot'),
        'Odd plot 2',
      );
      await tester.tap(
        find.widgetWithText(FilledButton, FeatureFormTexts.save),
      );
      await tester.pumpAndSettle();
      var row = await map.row('f-odd');
      expect(row.name, 'Odd plot 2');
      expect(row.type, 'feeder');
      expect(row.geometry, rectangleGeoJson);
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();

      // Not on the map (no shape), so opened from its route.
      final entry = await map.app.logWork(
        propertyId: property.id,
        activity: Activity.supplementalWater,
        description: 'Greased it',
        date: DateTime.utc(2026, 7, 1),
      );
      await map.links.setFeatures(entry.id, ['f-new']);
      await goTo(tester, AppRoutes.mapFeature(property.id, 'f-new'));
      await tapSheetButton(tester, 'Edit');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Windmill'),
        'Old windmill',
      );
      await tester.tap(
        find.widgetWithText(FilledButton, FeatureFormTexts.save),
      );
      await tester.pumpAndSettle();
      row = await map.row('f-new');
      expect(row.name, 'Old windmill');
      expect(row.type, 'windmill');
      expect(row.geometry, collectionGeoJson);
    });
  });

  group('S03-10 AC5: "Move"', () {
    testWidgets('S03-10 AC5: the marker can be dragged; on release, "Move '
        'Feeder 4 here?" with "Move" saves the new position', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 4',
        at: gp(30.75, -98.67),
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      await tapSheetButton(tester, 'Move');
      expect(sheet, findsNothing);
      expect(
        find.text('Drag Feeder 4 to its new place, or use your location.'),
        findsOneWidget,
      );
      expect(map.surface.scene.points.single.draggable, isTrue);

      map.surface.dragMarker(feeder.id, gp(30.7512, -98.6721));
      await tester.pump();
      expect(map.surface.scene.points.single.point, gp(30.7512, -98.6721));
      map.surface.endMarkerDrag(feeder.id);
      await tester.pumpAndSettle();
      expect(find.text('Move Feeder 4 here?'), findsOneWidget);
      expect(find.text('30.7512, -98.6721'), findsNothing);
      expect(find.text('30.75120, -98.67210'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Cancel'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Move'));
      await tester.pumpAndSettle();

      expect(
        (await map.row(feeder.id)).geometry,
        '{"type":"Point","coordinates":[-98.6721,30.7512]}',
      );
      expect(find.byKey(const ValueKey('crosshair-bar')), findsNothing);
      expect(map.surface.scene.points.single.draggable, isFalse);
      expect(map.surface.scene.points.single.point, gp(30.7512, -98.6721));
    });

    testWidgets('S03-10 AC5: "Cancel" in the dialog puts the point back and '
        'saves nothing; the bar\'s "Cancel" ends moving', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 4',
        at: gp(30.75, -98.67),
      );
      final stored = (await map.row(feeder.id)).geometry;
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      await tapSheetButton(tester, 'Move');
      map.surface.dragMarker(feeder.id, gp(30.76, -98.66));
      map.surface.endMarkerDrag(feeder.id);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, MoveTexts.cancel));
      await tester.pumpAndSettle();
      expect((await map.row(feeder.id)).geometry, stored);
      expect(map.surface.scene.points.single.point, gp(30.75, -98.67));
      expect(map.surface.scene.points.single.draggable, isTrue);

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('crosshair-bar')),
          matching: find.text(CrosshairTexts.cancel),
        ),
      );
      await tester.pumpAndSettle();
      expect(map.surface.scene.points.single.draggable, isFalse);
      expect(find.widgetWithText(FloatingActionButton, 'Add'), findsOneWidget);
    });

    testWidgets('S03-10 AC5: "Use my location" moves it to a GPS fix, with '
        "S03-9 AC2's accuracy line", (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 4',
        at: gp(30.75, -98.67),
      );
      map.location.result = const LocationFound(
        latitude: 30.751024,
        longitude: -98.675413,
        accuracyMeters: 8,
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      await tapSheetButton(tester, 'Move');
      await tester.tap(find.text(MoveTexts.useMyLocation));
      await tester.pumpAndSettle();
      expect(map.location.calls, 1);
      expect(find.text('Move Feeder 4 here?'), findsOneWidget);
      expect(find.text('30.75102, -98.67541'), findsOneWidget);
      expect(find.text('Accurate to about 26 ft'), findsOneWidget);
      expect(find.byKey(const ValueKey('move-warning')), findsNothing);
      await tester.tap(find.widgetWithText(TextButton, MoveTexts.move));
      await tester.pumpAndSettle();
      expect(
        (await map.row(feeder.id)).geometry,
        '{"type":"Point","coordinates":[-98.675413,30.751024]}',
      );
    });

    testWidgets('S03-10 AC5: a rough fix shows S03-9 AC2\'s warning; no fix '
        "shows S03-9 AC3's message and saves nothing", (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 4',
        at: gp(30.75, -98.67),
      );
      final stored = (await map.row(feeder.id)).geometry;
      map.location.result = const LocationFound(
        latitude: 30.751024,
        longitude: -98.675413,
        accuracyMeters: 48.77,
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      await tapSheetButton(tester, 'Move');
      await tester.tap(find.text(MoveTexts.useMyLocation));
      await tester.pumpAndSettle();
      expect(find.text('Accurate to about 160 ft'), findsOneWidget);
      expect(find.byKey(const ValueKey('move-warning')), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, MoveTexts.cancel));
      await tester.pumpAndSettle();

      map.location.result = const LocationTimedOut();
      await tester.tap(find.text(MoveTexts.useMyLocation));
      await tester.pumpAndSettle();
      expect(
        find.text(
          "Couldn't find your position. Try again in the open, or "
          'long-press the map.',
        ),
        findsOneWidget,
      );
      expect((await map.row(feeder.id)).geometry, stored);
    });
  });

  group('S03-10 AC6: "Delete"', () {
    testWidgets('S03-10 AC6: "Delete Feeder 4?" says it will be removed and '
        'its 3 log entries are kept; Delete soft-deletes it and keeps the '
        'links', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      final entries = [
        for (final day in [1, 2, 3])
          await map.app.logWork(
            propertyId: property.id,
            practice: practices.first,
            date: DateTime.utc(2026, 5, day),
          ),
      ];
      for (final entry in entries) {
        await map.links.setFeatures(entry.id, [feeder.id]);
      }
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box,
      // opens today's dialog, unchanged.
      await removeFromSheet(tester);
      await chooseDeleteInRemoveBox(tester);
      expect(find.text('Delete Feeder 4?'), findsOneWidget);
      expect(
        find.text(
          'It will be removed from the map. Its 3 log entries are kept.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect((await map.row(feeder.id)).deletedAt, isNull);
      expect(sheet, findsOneWidget);

      // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box,
      // opens today's dialog, unchanged.
      await removeFromSheet(tester);
      await chooseDeleteInRemoveBox(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Delete').last);
      await tester.pumpAndSettle();
      expect((await map.row(feeder.id)).deletedAt, isNotNull);
      expect(sheet, findsNothing);
      expect(map.surface.scene.points, isEmpty);
      for (final entry in entries) {
        expect(await map.linked(entry.id), {feeder.id});
      }
    });

    testWidgets('S03-10 AC6: with no entries, only "It will be removed from '
        'the map."', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box,
      // opens today's dialog, unchanged.
      await removeFromSheet(tester);
      await chooseDeleteInRemoveBox(tester);
      expect(find.text('It will be removed from the map.'), findsOneWidget);
    });
  });

  group('S03-10 AC7: "Log work here"', () {
    // Changed on 2026-12-07 by S05-28 AC3: today, the form's date and the
    // entry's, is read from the clock in the zone the test runs in (D2),
    // where it was Nov 28, 2026, which is Nov 29 east of UTC+9. The clock
    // and the assertions are as they were.
    testWidgets('S03-10 AC7: a practice in the plan for today\'s year opens '
        'its form, dated today, with "Location on map" set to the feature; '
        'saving links the entry, which the sheet lists', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 4',
        practiceKey: practices.first.practiceKey,
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      await tapSheetButton(tester, 'Log work here');
      expect(appBarText('Log work'), findsOneWidget);
      expect(find.text('Fill feeders'), findsOneWidget);
      expect(find.text(localDateText(map.app.now)), findsOneWidget);
      final field = find.byKey(const ValueKey('location-on-map'));
      await tester.ensureVisible(field);
      expect(
        find.descendant(of: field, matching: find.text('Feeder 4')),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      final entry = (await map.db.select(map.db.logEntries).get()).single;
      expect(entry.practiceKey, practices.first.practiceKey);
      expect(entry.startDate, localDate(map.app.now));
      expect(await map.linked(entry.id), {feeder.id});
      expect(sheet, findsOneWidget);
      await scrollSheetTo(tester, find.byKey(ValueKey('entry-${entry.id}')));
      expect(find.byKey(ValueKey('entry-${entry.id}')), findsOneWidget);
    });

    testWidgets('S03-10 AC7: otherwise "Pick a practice" opens, and the form '
        'it leads to has "Location on map" set to the feature; more can be '
        'added (AC8)', (tester) async {
      final (map, property, practices) = await ranch();
      final gate = await map.add(
        property.id,
        'North gate',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.gate,
      );
      final feeder = await map.feeder(property.id, 'Feeder 1');
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, gate.id);
      await tapSheetButton(tester, 'Log work here');
      expect(appBarText('Pick a practice'), findsOneWidget);
      await tester.tap(find.text('Fill feeders'));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('location-on-map'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: field, matching: find.text('North gate')),
        findsOneWidget,
      );

      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('picker-feature-${feeder.id}')));
      await tester.tap(
        find.widgetWithText(TextButton, LocationOnMapTexts.done),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: field,
          matching: find.text('Feeder 1 and North gate'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      final entry = (await map.db.select(map.db.logEntries).get()).single;
      expect(entry.practiceKey, practices.first.practiceKey);
      expect(await map.linked(entry.id), {gate.id, feeder.id});
      expect(sheet, findsOneWidget);
      expect(find.text('Entry saved'), findsOneWidget);
    });

    testWidgets('S03-10 AC7: "Unplanned work" from "Pick a practice" also '
        'keeps the feature', (tester) async {
      final (map, property, _) = await ranch();
      final gate = await map.add(
        property.id,
        'North gate',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.gate,
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, gate.id);
      await tapSheetButton(tester, 'Log work here');
      await tester.scrollUntilVisible(
        find.text("Work that isn't in the plan"),
        100,
      );
      await tester.tap(find.text("Work that isn't in the plan"));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Erosion control'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'What was done'),
        'Fixed the gate',
      );
      final field = find.byKey(const ValueKey('location-on-map'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: field, matching: find.text('North gate')),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      final entry = (await map.db.select(map.db.logEntries).get()).single;
      expect(entry.practiceKey, isNull);
      expect(await map.linked(entry.id), {gate.id});
    });
  });

  group('S03-10 AC9: opening the map from an entry', () {
    testWidgets('S03-10 AC9: "Location on map: Feeder 4" opens the Map tab '
        'centered on the feature, with its sheet open', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 4',
        at: gp(30.76, -98.66),
      );
      await map.feeder(property.id, 'Feeder 5', at: gp(30.70, -98.60));
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await map.pump(tester);

      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.text('Location on map: Feeder 4'));
      await tester.pumpAndSettle();

      expect(sheet, findsOneWidget);
      expect(inSheet(find.text('Feeder 4')), findsOneWidget);
      expect(
        map.surface.camera!.moves.last,
        CenterOn(gp(30.76, -98.66), pointZoom),
      );
      expect(map.surface.camera!.center, gp(30.76, -98.66));

      // Closed, then asked for again from the entry: it opens again.
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.text('Location on map: Feeder 4'));
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
    });

    testWidgets('S03-10 AC9: an area is fitted', (tester) async {
      final (map, property, practices) = await ranch();
      final plot = await map.add(
        property.id,
        'Big plot',
        rectangle,
        activity: Activity.supplementalFood,
      );
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.links.setFeatures(entry.id, [plot.id]);
      await map.pump(tester);

      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.text('Location on map: Big plot'));
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(map.surface.camera!.moves.last, FitToBounds(boundsOf(rectangle)));
    });

    testWidgets('S03-10 AC9: a deleted feature shows "(deleted)" and doesn\'t '
        'open the map', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await map.features.softDelete(feeder.id);
      await map.pump(tester);

      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(find.text('Location on map: Feeder 4 (deleted)'), findsOneWidget);
      await tester.tap(find.text('Location on map: Feeder 4 (deleted)'));
      await tester.pumpAndSettle();
      expect(appBarText(EntryTexts.screenTitle), findsOneWidget);
      expect(sheet, findsNothing);
    });

    testWidgets('S03-10 AC9: several show "Feeder 1, Feeder 2 and 4 more"; '
        'tapping opens "Places on the map", where a deleted one isn\'t '
        'tappable and a live one opens the map', (tester) async {
      final (map, property, practices) = await ranch();
      final feeders = [
        for (var n = 1; n <= 6; n++)
          await map.feeder(
            property.id,
            'Feeder $n',
            at: gp(30.70 + n / 100, -98.60),
          ),
      ];
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.links.setFeatures(entry.id, [
        for (final f in feeders.reversed) f.id,
      ]);
      await map.features.softDelete(feeders[2].id);
      await map.pump(tester);

      await pushTo(tester, AppRoutes.entry(entry.id));
      final line = find.text('Location on map: Feeder 1, Feeder 2 and 4 more');
      expect(line, findsOneWidget);
      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(find.text(LocationOnMapTexts.placesTitle), findsOneWidget);
      final names = [
        for (final f in feeders)
          f.id == feeders[2].id ? 'Feeder 3 (deleted)' : f.info.name,
      ];
      for (final name in names) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      expect(
        tester.getTopLeft(find.text('Feeder 1')).dy,
        lessThan(tester.getTopLeft(find.text('Feeder 6')).dy),
      );
      final deleted = tester.widget<ListTile>(
        find.byKey(ValueKey('place-${feeders[2].id}')),
      );
      expect(deleted.onTap, isNull);

      await tester.tap(find.text('Feeder 5'));
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(inSheet(find.text('Feeder 5')), findsOneWidget);
      expect(
        map.surface.camera!.moves.last,
        CenterOn(gp(30.75, -98.60), pointZoom),
      );
    });

    testWidgets('S03-10 AC9: the route switches the current property first '
        '(F10)', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      final other = await map.app.addProperty('Other Ranch');
      await map.app.setLastProperty(other.id);
      await map.pump(tester);
      await openMapTab(tester);
      expect(appBarText('Other Ranch'), findsOneWidget);

      await goTo(tester, AppRoutes.mapFeature(property.id, feeder.id));
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(sheet, findsOneWidget);
      expect(inSheet(find.text('Feeder 4')), findsOneWidget);
    });
  });

  group('S03-10 AC10: accessibility', () {
    for (final brightness in Brightness.values) {
      testWidgets('S03-10 AC10: the sheet with sample data passes the '
          'guidelines (${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final (map, property, practices) = await ranch();
        final burnUnit = await map.add(
          property.id,
          'East burn unit',
          rectangle,
          type: MapFeatureType.burnUnit,
          activity: Activity.habitatControl,
          practiceKey: practices[1].practiceKey,
          notes: 'Burn in February',
        );
        final entry = await map.app.logWork(
          propertyId: property.id,
          practice: practices[1],
          date: DateTime.utc(2026, 2, 10),
          amount: 40,
        );
        await map.links.setFeatures(entry.id, [burnUnit.id]);
        await dropBurning(map, property, practices);
        await map.raw(
          'f-bow',
          property.id,
          type: 'burnUnit',
          geometry: bowTieGeoJson,
          name: 'Imported unit',
        );
        await map.pump(tester);
        await openMapTab(tester);

        await openFeature(tester, map, burnUnit.id);
        expect(inSheet(find.text('Not in the current plan')), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await scrollSheetTo(tester, find.byKey(ValueKey('entry-${entry.id}')));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        Navigator.of(tester.element(sheet)).pop();
        await tester.pumpAndSettle();

        await openFeature(tester, map, 'f-bow');
        expect(
          inSheet(find.byKey(const ValueKey('feature-sheet-area-advice'))),
          findsOneWidget,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  });
}

/// S03-6 AC5's rectangle as stored text.
const rectangleGeoJson =
    '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],[-97.99,30.01],'
    '[-98,30.01],[-98,30]]]}';
