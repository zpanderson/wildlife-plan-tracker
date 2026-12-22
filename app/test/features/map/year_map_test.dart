// S05-3: the year's map. A year chosen in "Filters" draws each feature
// where it last stood that year (AC1), with the count and the legend of the
// view (AC3), that year's boundary (AC4), the past year's card (AC5), the
// sheet as the view draws it (AC6), the tools off on a past year (AC7),
// "Show" by design 6.3's table (AC8) and a place this version can't read
// listed and not drawn (AC9). With the fake surface; today is Nov 28, 2026.
// S05-11 (2026-12-07): a past year's "Add" on the map: its message and
// "Show" (AC5, AC10), and none on a date (AC8); the form's own criteria are
// in `feature_form_past_year_test.dart`.
// 2026-12-21 (S09-2, M2): "Remove" is inside the feature sheet's "Edit";
// removeFromSheet taps "Edit", then the form's "Remove".
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/legend_card.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/discard_helpers.dart'
    show answerToolQuestion, toolDiscardTitled;
import '../../support/feature_helpers.dart';
import '../../support/past_year_add_helpers.dart';
import '../../support/test_app.dart';
import '../../support/year_map_helpers.dart';

/// [text] in a snack bar in the Map tab.
Finder mapSnack(String text) => find.descendant(
  of: find.byType(MapScreen),
  matching: find.descendant(
    of: find.byType(SnackBar),
    matching: find.text(text),
  ),
);

/// The sheet's measurement of a food plot of [shape].
String featureMeasureText(Geometry shape) => featureMeasure(
  MapFeatureInfo(
    id: 'x',
    type: MapFeatureType.foodPlot,
    name: 'x',
    geometry: shape,
  ),
).text;

void main() {
  group('S05-3 AC1: each feature where it last stood that year', () {
    testWidgets('S05-3 AC1: a past year draws each feature where it last '
        'stood that year, and features that weren\'t there aren\'t drawn', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      // 2023: Feeder 1 at its first place, Feeder 2 (taken down in 2024)
      // and Feeder 4; Feeder 3 wasn't there yet.
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
      expect(ranch.pointOf(ranch.f1), feeder1Before);

      await openFiltersSheet(tester);
      await tapInSheet(tester, yearChip(2025));
      await closeFiltersSheet(tester);
      // 2025: Feeder 1 where it moved to, Feeder 3 put in, Feeder 2 gone.
      expect(ranch.drawn, {ranch.f1, ranch.f3, ranch.f4});
      expect(ranch.pointOf(ranch.f1), feeder1After);

      await openFiltersSheet(tester);
      await tapInSheet(tester, yearChip(2024));
      await closeFiltersSheet(tester);
      // 2024: Feeder 2 taken down in March is on it; Feeder 1 where it
      // last stood that year.
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
      expect(ranch.pointOf(ranch.f1), feeder1After);
    });

    testWidgets('S05-3 AC1: "Any year" is today\'s map; the current year is '
        'today\'s map and what was taken down earlier this year', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      expect(ranch.drawn, {ranch.f1, ranch.f3});
      expect(ranch.pointOf(ranch.f1), feeder1After);

      await ranch.saveFilter(MapFilter(year: 2026, onlyWithWork: false));
      await tester.pumpAndSettle();
      expect(ranch.drawn, {ranch.f1, ranch.f3, ranch.f4});
      expect(ranch.pointOf(ranch.f1), feeder1After);
      // No card for the current year.
      expect(yearCard, findsNothing);
    });
  });

  group('S05-3 AC2: the switch on the map', () {
    testWidgets('S05-3 AC2: on (the default), a year shows only features '
        'with work logged in it, as MAP-9; off, every feature there that '
        'year', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await openFiltersSheet(tester);
      await tapInSheet(tester, yearChip(2023));
      expect(ranch.drawn, {ranch.f1});
      expect(switchShown(tester).value, isTrue);

      await tapInSheet(tester, onlyWithWorkSwitch);
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
      expect(
        await ranch.storedFilter(),
        MapFilter(year: 2023, onlyWithWork: false),
      );
      await tapInSheet(tester, onlyWithWorkSwitch);
      expect(ranch.drawn, {ranch.f1});
      expect(await ranch.storedFilter(), MapFilter(year: 2023));
    });
  });

  group('S05-3 AC3: the count, the legend, the camera and the empty card', () {
    testWidgets('S05-3 AC3: "Showing 1 of 3 features" counts the year\'s '
        'features, and the legend what the year shows', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023));
      await ranch.open(tester);
      expect(
        find.descendant(
          of: yearCard,
          matching: find.text('Showing 1 of 3 features'),
        ),
        findsOneWidget,
      );
      await openLegendFromLayers(tester);
      final legend = tester.widget<MapLegendCard>(find.byType(MapLegendCard));
      expect(legend.legend.activities, [Activity.supplementalFood]);
    });

    testWidgets('S05-3 AC3: a year that shows nothing starts the camera '
        'where today\'s map would, and "Put your property on the map" '
        'doesn\'t show for a property with something in another year', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      // 2023 for a ranch whose only feature was put in in 2025.
      for (final id in [ranch.f1, ranch.f2, ranch.f4]) {
        await ranch.map.features.softDelete(id);
      }
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      expect(ranch.drawn, isEmpty);
      expect(find.text(emptyMapTitle), findsNothing);
      // Where today's map starts: Feeder 3, at the zoom for one point.
      final camera = ranch.map.surface.camera!;
      expect(camera.center, gp(30.731, -98.655));

      final moves = [...camera.moves];
      await openFiltersSheet(tester);
      await tapInSheet(tester, yearChip(2025));
      await tapInSheet(tester, yearChip(null));
      await closeFiltersSheet(tester);
      // Changing the year doesn't move the camera.
      expect(camera.moves, moves);
    });

    testWidgets('S05-3 AC3: a property with nothing in any year shows "Put '
        'your property on the map" on a year\'s map too', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Bare Ranch');
      await map.app.addPlan(
        property.id,
        startYear: 2023,
        practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
      );
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2023));
      await map.pump(tester);
      await openMapTab(tester);
      expect(find.text(emptyMapTitle), findsOneWidget);
      expect(yearCard, findsOneWidget);
    });
  });

  group('S05-3 AC4: the year\'s boundary', () {
    testWidgets('S05-3 AC4: a year whose boundary differs from today\'s '
        '(rows written directly) draws that year\'s', (tester) async {
      final ranch = await YearRanch.make(boundary: true);
      await ranch.open(tester);
      expect(ranch.boundaryDrawn, boundaryNow.parts.first.outer);

      await ranch.saveFilter(MapFilter(year: 2023));
      await tester.pumpAndSettle();
      expect(ranch.boundaryDrawn, boundaryBefore.parts.first.outer);

      await ranch.saveFilter(MapFilter(year: 2024));
      await tester.pumpAndSettle();
      expect(ranch.boundaryDrawn, boundaryNow.parts.first.outer);
    });

    testWidgets('S05-3 AC4: the boundary\'s sheet on a past year measures '
        'that year\'s boundary', (tester) async {
      final ranch = await YearRanch.make(boundary: true);
      await ranch.saveFilter(MapFilter(year: 2023));
      await ranch.open(tester);
      ranch.map.surface.tapBoundary();
      await tester.pumpAndSettle();
      final acres = areaAcres(boundaryBefore)!;
      expect(
        inBoundarySheet(find.text(BoundaryTexts.measures(acres))),
        findsOneWidget,
      );
    });
  });

  group('S05-3 AC5: the past year\'s card', () {
    testWidgets('S05-3 AC5: one card reads "Showing the 2023 map" with "Show '
        'today", and holds the count and "Clear" when the filters hide '
        'something', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      expect(yearCard, findsOneWidget);
      expect(
        find.descendant(
          of: yearCard,
          matching: find.text('Showing the 2023 map'),
        ),
        findsOneWidget,
      );
      expect(yearCardShowToday, findsOneWidget);
      expect(yearCardClear, findsNothing);
      expect(filterBar, findsNothing);

      // The switch on hides Feeder 2 and Feeder 4: the count joins the
      // card, and there is still one card.
      await ranch.saveFilter(MapFilter(year: 2023));
      await tester.pumpAndSettle();
      expect(yearCard, findsOneWidget);
      expect(
        find.descendant(
          of: yearCard,
          matching: find.text('Showing 1 of 3 features'),
        ),
        findsOneWidget,
      );
      expect(yearCardClear, findsOneWidget);
      expect(filterBar, findsNothing);

      // "Clear" on the year's card shows everything there that year.
      await tester.tap(yearCardClear);
      await tester.pumpAndSettle();
      expect(
        await ranch.storedFilter(),
        MapFilter(year: 2023, onlyWithWork: false),
      );
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
    });

    testWidgets('S05-3 AC5: "Show today" saves "Any year" and keeps the '
        'other filters', (tester) async {
      final ranch = await YearRanch.make();
      final filter = MapFilter(
        hiddenActivities: [Activity.census],
        hiddenTypes: const [],
        year: 2023,
        onlyWithWork: false,
      );
      await ranch.saveFilter(filter);
      await ranch.open(tester);
      await tester.tap(yearCardShowToday);
      await tester.pumpAndSettle();
      expect(await ranch.storedFilter(), filter.withYear(null));
      expect(yearCard, findsNothing);
      expect(ranch.drawn, {ranch.f1, ranch.f3});
    });

    testWidgets('S05-3 AC5: a "Show today" that can\'t be saved says so and '
        'the map stays', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      final store = RefusingFilterStore(ranch.map.app.settings);
      await ranch.open(tester, store: store);
      store.refuse = true;
      await tester.tap(yearCardShowToday);
      await tester.pumpAndSettle();
      expect(mapSnack(photoChangeFailedMessage), findsOneWidget);
      expect(yearCard, findsOneWidget);
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
      expect(
        await ranch.storedFilter(),
        MapFilter(year: 2023, onlyWithWork: false),
      );
    });

    testWidgets('S05-3 AC5: no card for "Any year" or the current year', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      expect(yearCard, findsNothing);
      await ranch.saveFilter(MapFilter(year: 2026));
      await tester.pumpAndSettle();
      expect(yearCard, findsNothing);
      await ranch.saveFilter(MapFilter(year: 2025));
      await tester.pumpAndSettle();
      expect(yearCard, findsOneWidget);
    });

    // Changed on 2026-12-06 by S05-20 (AC9, D43): the drawing has a point,
    // so the year asks "Discard your drawing on Hilltop Ranch?" first;
    // "Discard" ends it and the year is chosen. Was: it ended with no
    // question.
    testWidgets('S05-3 AC5, S05-20 AC9: the card stays while a tool runs: a '
        'drawing begun on today\'s map ends when a past year is chosen, '
        'after S05-20\'s question, and the card shows', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.line));
      await tester.pumpAndSettle();
      ranch.map.surface.tap(gp(30.75, -98.66));
      await tester.pumpAndSettle();
      expect(find.byType(DrawingBar), findsOneWidget);

      // The year changes under the drawing (the filters stay reachable
      // while a tool runs): the drawing was on today's map, so it ends,
      // and the card is there.
      await openFiltersSheet(tester);
      await tapInSheet(tester, yearChip(2023));
      expect(
        toolDiscardTitled('Discard your drawing on Hilltop Ranch?'),
        findsOneWidget,
      );
      await answerToolQuestion(tester, discard: true);
      await closeFiltersSheet(tester);
      expect(find.byType(DrawingBar), findsNothing);
      expect(yearCard, findsOneWidget);
    });
  });

  group('S05-3 AC6: the sheet shows the feature as the view draws it', () {
    testWidgets('S05-3 AC6: on a year\'s map, the line for the place shown; '
        'on today\'s map only "Here since …"', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      ranch.map.surface.tapFeature(ranch.f1);
      await tester.pumpAndSettle();
      expect(
        inFeatureSheet(find.text('Here until Jun 13, 2024')),
        findsOneWidget,
      );
      await closeFeatureSheet(tester);
      ranch.map.surface.tapFeature(ranch.f2);
      await tester.pumpAndSettle();
      expect(inFeatureSheet(find.text('Removed Mar 1, 2024')), findsOneWidget);
      await closeFeatureSheet(tester);

      await ranch.saveFilter(MapFilter(year: 2025, onlyWithWork: false));
      await tester.pumpAndSettle();
      ranch.map.surface.tapFeature(ranch.f3);
      await tester.pumpAndSettle();
      expect(
        inFeatureSheet(find.text('Here since May 1, 2025')),
        findsOneWidget,
      );
      await closeFeatureSheet(tester);
      ranch.map.surface.tapFeature(ranch.f1);
      await tester.pumpAndSettle();
      expect(
        inFeatureSheet(find.text('Here since Jun 14, 2024')),
        findsOneWidget,
      );
      await closeFeatureSheet(tester);

      // Today's map: "Here since …" for a dated place, no line for a
      // feature with one place and no date (none here: add one).
      await ranch.saveFilter(MapFilter());
      await tester.pumpAndSettle();
      ranch.map.surface.tapFeature(ranch.f1);
      await tester.pumpAndSettle();
      expect(
        inFeatureSheet(find.text('Here since Jun 14, 2024')),
        findsOneWidget,
      );
      await closeFeatureSheet(tester);
      final plain = await ranch.map.feeder(ranch.property.id, 'Feeder 5');
      await tester.pumpAndSettle();
      ranch.map.surface.tapFeature(plain.info.id);
      await tester.pumpAndSettle();
      expect(inFeatureSheet(find.text('Feeder 5')), findsOneWidget);
      expect(placeLineFinder, findsNothing);
    });

    testWidgets('S05-3 AC6: the measurement is from the shape the view '
        'draws', (tester) async {
      final ranch = await YearRanch.make();
      final plot = await ranch.map.add(
        ranch.property.id,
        'Food plot 1',
        boundaryNow,
        activity: Activity.supplementalFood,
      );
      await ranch.map.rawPlacement(
        'plot-2025',
        ranch.property.id,
        plot.info.id,
        from: '2025-01-01',
        shape: toGeoJson(boundaryBefore),
      );
      await ranch.saveFilter(MapFilter(year: 2024, onlyWithWork: false));
      await ranch.open(tester);
      ranch.map.surface.tapFeature(plot.info.id);
      await tester.pumpAndSettle();
      expect(
        inFeatureSheet(find.text(featureMeasureText(boundaryNow))),
        findsOneWidget,
      );
      await closeFeatureSheet(tester);
      await ranch.saveFilter(MapFilter(year: 2025, onlyWithWork: false));
      await tester.pumpAndSettle();
      ranch.map.surface.tapFeature(plot.info.id);
      await tester.pumpAndSettle();
      expect(
        inFeatureSheet(find.text(featureMeasureText(boundaryBefore))),
        findsOneWidget,
      );
    });

    testWidgets('S05-3 AC6: on the current year, "Move" starts from the '
        'shape the view draws', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2026, onlyWithWork: false));
      await ranch.open(tester);
      ranch.map.surface.tapFeature(ranch.f1);
      await tester.pumpAndSettle();
      await tester.tap(featureSheetButton(FeatureSheetTexts.move));
      await tester.pumpAndSettle();
      final moving = ranch.map.surface.scene.points.where((p) => p.draggable);
      expect(moving.single.featureId, ranch.f1);
      expect(moving.single.point, feeder1After);
    });

    testWidgets('S05-3 AC6: a view changed while the sheet was open starts '
        'neither "Move" nor "Edit shape"', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2026, onlyWithWork: false));
      await ranch.open(tester);
      ranch.map.surface.tapFeature(ranch.f1);
      await tester.pumpAndSettle();
      // The view changes while the sheet is open (another way to the
      // filter, such as a second phone's sync, stands in here).
      await ranch.saveFilter(MapFilter());
      await tester.pumpAndSettle();
      expect(featureSheet, findsOneWidget);
      await tester.tap(featureSheetButton(FeatureSheetTexts.move));
      await tester.pumpAndSettle();
      expect(ranch.map.surface.scene.points.where((p) => p.draggable), isEmpty);
      expect(find.text(MoveTexts.useMyLocation), findsNothing);
    });
  });

  group('S05-3 AC7: the tools are off on a past year', () {
    // Changed on 2026-12-06 by S05-10: "Move" and "Edit shape" are on on a
    // past year, so "This map can't be changed yet." no longer shows beside
    // them; "Delete" stays off until S05-14. Was: the line above the
    // buttons, and "Move" off.
    // S05-5 (2026-12-06): the sheet's "Delete" is now "Remove", still off
    // here until S05-14.
    // Changed on 2026-12-07 by S05-14, which turns "Remove" on on a past
    // year (its box asks "Change the 2023 map?"). Was "S05-3 AC7, S05-10: on
    // a past year "Remove" is off and …", expecting "Remove" off.
    testWidgets('S05-3 AC7, S05-10, S05-14: on a past year "Remove", "Move", '
        '"Log work here" and "Edit" are on, and the sheet doesn\'t say "This '
        'map can\'t be changed yet."', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      ranch.map.surface.tapFeature(ranch.f1);
      await tester.pumpAndSettle();
      final line = inFeatureSheet(find.text("This map can't be changed yet."));
      expect(line, findsNothing);
      final logWork = featureSheetButton(FeatureSheetTexts.logWorkHere);
      expect(
        enabled(tester, featureSheetButton(FeatureSheetTexts.move)),
        isTrue,
      );
      expect(
        enabled(tester, featureSheetButton(FeatureSheetTexts.edit)),
        isTrue,
      );
      expect(enabled(tester, logWork), isTrue);
      expect(
        enabled(tester, featureSheetButton(FeatureSheetTexts.edit)),
        isTrue,
      );

      await tester.tap(logWork);
      await tester.pumpAndSettle();
      expect(featureSheet, findsNothing, reason: 'the log form is pushed');
    });

    // Changed on 2026-12-06 by S05-10, which turns "Edit shape" on on a
    // past year. Was "S05-3 AC7: "Edit shape" is off on a past year".
    testWidgets('S05-3 AC7, S05-10: "Edit shape" is on on a past year', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      final route = await ranch.map.add(
        ranch.property.id,
        'Route 1',
        LineGeometry([gp(30.70, -98.60), gp(30.72, -98.62)]),
      );
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      ranch.map.surface.tapFeature(route.info.id);
      await tester.pumpAndSettle();
      expect(
        enabled(tester, featureSheetButton(FeatureSheetTexts.editShape)),
        isTrue,
      );
    });

    // Changed on 2026-12-07 by S05-11, which turns "Add" on on a past year:
    // the form then asks when the feature was there ("When was it
    // there?"). Was "S05-3 AC7: "Add" is off: no button, and a long-press
    // opens nothing", with "Show today" bringing the button back.
    testWidgets('S05-3 AC7, S05-11: "Add" is on on a past year: the button '
        'shows, and a long-press opens the form for that year', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      expect(find.text(addLabel), findsOneWidget);
      ranch.map.surface.longPress(gp(30.75, -98.66));
      await tester.pumpAndSettle();
      expect(find.text('New point'), findsOneWidget);
      expect(whenThere, findsOneWidget);
      expect(formFieldText(tester, 'On the property since'), 'Jan 1, 2023');
    });

    // Changed on 2026-12-06 by S05-8 (AC5; design 6.5): the boundary's
    // tools are on on a past year, where they ask about the dates they
    // change; they stay off on a date only (S05-12 AC5,
    // `map_on_date_test.dart`). 2023's outline isn't today's, so "Use as
    // total acres" isn't offered (S05-8 AC4).
    testWidgets('S05-3 AC7 (S05-8): the boundary\'s sheet on a past year has '
        'its tools on, with no "The boundary can be changed on today\'s '
        'map."; "Use as total acres" isn\'t offered for 2023\'s outline', (
      tester,
    ) async {
      final ranch = await YearRanch.make(boundary: true);
      await ranch.saveFilter(MapFilter(year: 2023));
      await ranch.open(tester);
      ranch.map.surface.tapBoundary();
      await tester.pumpAndSettle();
      expect(
        inBoundarySheet(
          find.text("The boundary can be changed on today's map."),
        ),
        findsNothing,
      );
      Finder button(String label) => inBoundarySheet(
        find.ancestor(
          of: find.text(label),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(enabled(tester, button(BoundaryTexts.editShape)), isTrue);
      expect(enabled(tester, button(BoundaryTexts.delete)), isTrue);
      expect(button(BoundaryTexts.useAsTotalAcres), findsNothing);
    });

    testWidgets('S05-3 AC7: on the current year the tools stay on', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2026));
      await ranch.open(tester);
      expect(find.text(addLabel), findsOneWidget);
      ranch.map.surface.tapFeature(ranch.f1);
      await tester.pumpAndSettle();
      expect(
        inFeatureSheet(find.text("This map can't be changed yet.")),
        findsNothing,
      );
      expect(
        enabled(tester, featureSheetButton(FeatureSheetTexts.move)),
        isTrue,
      );
    });
  });

  group('S05-3 AC8: "Show" by design 6.3\'s table', () {
    testWidgets('S05-3 AC8: a feature there that year with no work in it, '
        'opened from an entry: the sheet\'s "Show" turns the switch off and '
        'keeps the year', (tester) async {
      final ranch = await YearRanch.make();
      final entry = await ranch.map.app.logWork(
        propertyId: ranch.property.id,
        activity: Activity.supplementalFood,
        description: 'Filled the feeder',
        date: DateTime.utc(2025, 7, 1),
      );
      await ranch.map.links.setFeatures(entry.id, [ranch.f2]);
      await ranch.saveFilter(MapFilter(year: 2023));
      await ranch.open(tester);
      expect(ranch.drawn, {ranch.f1});

      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.text('Location on map: Feeder 2'));
      await tester.pumpAndSettle();
      expect(
        inFeatureSheet(find.text(MapFilterTexts.hidesFeature)),
        findsOneWidget,
      );
      await tester.tap(inFeatureSheet(find.text(MapFilterTexts.show)));
      await tester.pumpAndSettle();
      expect(
        await ranch.storedFilter(),
        MapFilter(year: 2023, onlyWithWork: false),
      );
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
    });

    // Moved on 2026-12-07 by S05-11 AC10 (QA observation 42) onto the path
    // design 6.3 gives this row: a past year's "Add" whose dates keep the
    // new feature off the year shown. Was Feeder 3 (put in in 2025, with
    // work in 2025) opened by the Map route with no date, which S05-27
    // changes. The assertion on the saved filter is kept.
    testWidgets('S05-3 AC8, S05-11 AC10: a feature not there that year and '
        'on today\'s map: "Show" sets "Any year"', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);

      // Added on the 2023 map, on the property since Jan 1, 2025.
      final added = await addOnPastYear(
        tester,
        ranch,
        gp(30.75, -98.66),
        since: DateTime(2025, 1, 1),
      );
      expect(ranch.drawn.contains(added), isFalse);
      expect(mapSnack('Feeder 5 added. Your filters hide it.'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(SnackBarAction, MapFilterTexts.show),
      );
      await tester.pumpAndSettle();
      expect(await ranch.storedFilter(), MapFilter(onlyWithWork: false));
      expect(ranch.drawn, {ranch.f1, ranch.f3, added});
    });

    // Moved on 2026-12-07 by S05-11 AC10 (QA observation 42), as the test
    // above. Was Feeder 2 (taken down in 2024, with work in 2024) opened by
    // the Map route with no date; its assertion was `MapFilter(year:
    // 2024)`, the switch staying on for the work logged in 2024. A new
    // feature has no work, so the switch also goes off (design 6.3, under
    // the table).
    testWidgets('S05-3 AC8, S05-11 AC10: a feature not there that year nor '
        'on today\'s map: "Show" sets the last year it was there', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2025));
      await ranch.open(tester);

      // Added on the 2025 map: from Jan 1, 2024, taken down on Jan 1, 2025.
      final added = await addOnPastYear(
        tester,
        ranch,
        gp(30.75, -98.66),
        since: DateTime(2024, 1, 1),
        takenDown: DateTime(2025, 1, 1),
      );
      expect(mapSnack('Feeder 5 added. Your filters hide it.'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(SnackBarAction, MapFilterTexts.show),
      );
      await tester.pumpAndSettle();
      // Its last year, 2024, has no work: the switch goes off.
      expect(
        await ranch.storedFilter(),
        MapFilter(year: 2024, onlyWithWork: false),
      );
      expect(ranch.drawn.contains(added), isTrue);
    });
  });

  group('S05-11: a past year\'s "Add" on the map', () {
    testWidgets('S05-11 AC5: saved, the map stays on 2023 and says "Feeder 5 '
        'added to the 2023 map."; the feature is drawn', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      final added = await addOnPastYear(tester, ranch, gp(30.75, -98.66));
      expect(mapSnack('Feeder 5 added to the 2023 map.'), findsOneWidget);
      expect(yearCard, findsOneWidget);
      expect(
        await ranch.storedFilter(),
        MapFilter(year: 2023, onlyWithWork: false),
      );
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4, added});
    });

    testWidgets('S05-11 AC5: with "Only features with work logged" on, the '
        'new feature is hidden: "Feeder 5 added. Your filters hide it.", and '
        '"Show" turns the switch off and keeps the year (6.3)', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023));
      await ranch.open(tester);
      final added = await addOnPastYear(tester, ranch, gp(30.75, -98.66));
      expect(ranch.drawn, {ranch.f1});
      expect(mapSnack('Feeder 5 added. Your filters hide it.'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(SnackBarAction, MapFilterTexts.show),
      );
      await tester.pumpAndSettle();
      expect(
        await ranch.storedFilter(),
        MapFilter(year: 2023, onlyWithWork: false),
      );
      expect(yearCard, findsOneWidget);
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4, added});
    });

    testWidgets('S05-11 AC5: a line drawn on the 2023 map is added the same '
        'way, and the drawing ends', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.line));
      await tester.pumpAndSettle();
      ranch.map.surface.tap(gp(30.75, -98.66));
      ranch.map.surface.tap(gp(30.76, -98.66));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(DrawingBar),
          matching: find.text(DrawingTexts.finish),
        ),
      );
      await tester.pumpAndSettle();
      expect(appBarText('New line'), findsOneWidget);
      expect(formFieldText(tester, 'On the property since'), 'Jan 1, 2023');
      await tapInForm(tester, find.byKey(const ValueKey('feature-type')));
      await tester.tap(find.text('Fence').last);
      await tester.pumpAndSettle();
      await saveFeatureForm(tester);
      await addInYearAddBox(tester);
      expect(find.byType(DrawingBar), findsNothing);
      final added = (await addedTo(ranch))!;
      expect(mapSnack('${added.name} added to the 2023 map.'), findsOneWidget);
      expect(await placementRows(ranch, added.id), [
        ('2023-01-01', added.geometry),
      ]);
      expect(ranch.drawn.contains(added.id), isTrue);
    });

    testWidgets('S05-11 AC8: on the map on a date "Add" isn\'t offered: no '
        'button, and a long-press opens nothing; on a past year it is', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      expect(find.text(addLabel), findsOneWidget);
      // Feeder 1 had moved by Feb 3, 2025: its link visits that day.
      await goTo(
        tester,
        AppRoutes.mapFeature(
          ranch.property.id,
          ranch.f1,
          on: DateTime.utc(2025, 2, 3),
        ),
      );
      expect(find.text('Showing the map on Feb 3, 2025'), findsOneWidget);
      await closeFeatureSheet(tester);
      expect(find.text(addLabel), findsNothing);
      ranch.map.surface.longPress(gp(30.75, -98.66));
      await tester.pumpAndSettle();
      expect(find.text('New point'), findsNothing);
      expect(find.byType(MapScreen), findsOneWidget);
    });
  });

  group('S05-3 AC9: a place this version can\'t read', () {
    testWidgets('S05-3 AC9 (D16): the year\'s placement has a shape this '
        'version can\'t read: the feature is listed and not drawn', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.map.rawPlacement(
        'p1-odd',
        ranch.property.id,
        ranch.f1,
        from: '2023-01-01',
        shape: collectionGeoJson,
      );
      final entry = await ranch.map.app.logWork(
        propertyId: ranch.property.id,
        activity: Activity.supplementalFood,
        description: 'Filled the feeder',
        date: DateTime.utc(2023, 8, 1),
      );
      await ranch.map.links.setFeatures(entry.id, [ranch.f1]);
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      expect(ranch.drawn, {ranch.f2, ranch.f4});

      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.text('Location on map: Feeder 1'));
      await tester.pumpAndSettle();
      expect(featureSheet, findsOneWidget);
      expect(
        inFeatureSheet(find.text("Shape can't be shown in this version")),
        findsOneWidget,
      );
      expect(featureSheetButton(FeatureSheetTexts.move), findsNothing);
    });
  });

  // QA Sprint 5 round 6 (2026-12-06): a feature with no placement rows, the
  // count against what is drawn, the camera on a year change, and what a
  // view change ends with nothing asked (the developer's reading 3).
  group('QA S05-3 (round 6)', () {
    testWidgets('QA S05-3 AC1 (round 6, observation 30): a feature written '
        'with no placement row reads as one place from the beginning, so it '
        'is drawn on a past year, the current year and today\'s map', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      final bare = await ranch.map.feeder(
        ranch.property.id,
        'Feeder 9',
        at: gp(30.711, -98.635),
      );
      await ranch.map.db.customStatement(
        'DELETE FROM map_feature_placements WHERE map_feature_id = ?',
        [bare.info.id],
      );
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      expect(ranch.drawn, contains(bare.info.id));
      expect(ranch.pointOf(bare.info.id), gp(30.711, -98.635));
      ranch.map.surface.tapFeature(bare.info.id);
      await tester.pumpAndSettle();
      expect(inFeatureSheet(find.text('Here in every year')), findsOneWidget);
      await closeFeatureSheet(tester);

      for (final filter in [
        MapFilter(year: 2026, onlyWithWork: false),
        MapFilter(),
      ]) {
        await ranch.saveFilter(filter);
        await tester.pumpAndSettle();
        expect(ranch.drawn, contains(bare.info.id), reason: '$filter');
      }
      // Today's map: one place and no date, so no line (as before).
      ranch.map.surface.tapFeature(bare.info.id);
      await tester.pumpAndSettle();
      expect(inFeatureSheet(find.text('Feeder 9')), findsOneWidget);
      expect(placeLineFinder, findsNothing);
    });

    testWidgets('QA S05-3 AC3 (round 6): the count counts what is drawn, for '
        'every year in "Filters", the switch on and off, and an activity '
        'hidden', (tester) async {
      final ranch = await YearRanch.make();
      final line = await ranch.map.add(
        ranch.property.id,
        'Census line',
        LineGeometry([gp(30.70, -98.60), gp(30.72, -98.62)]),
        activity: Activity.census,
      );
      await ranch.open(tester);
      for (final year in [2023, 2024, 2025, 2026, null]) {
        for (final onlyWithWork in [true, false]) {
          for (final hidden in [
            <Activity>[],
            const [Activity.census],
          ]) {
            final filter = MapFilter(
              year: year,
              onlyWithWork: onlyWithWork,
              hiddenActivities: hidden,
            );
            await ranch.saveFilter(filter);
            await tester.pumpAndSettle();
            // There that year, with the census line in every year: Feeders
            // 1, 2 and 4 in 2023 and 2024; 1, 3 and 4 in 2025 and 2026
            // (Feeder 4 taken down this year); 1 and 3 on today's map.
            final there = year == null ? 3 : 4;
            final drawn = ranch.drawn.length;
            final count = find.text(MapFilterTexts.showing(drawn, there));
            expect(
              count,
              drawn == there ? findsNothing : findsOneWidget,
              reason: '$filter',
            );
            expect(
              ranch.drawn.contains(line.info.id),
              hidden.isEmpty && (year == null || !onlyWithWork),
              reason: '$filter',
            );
          }
        }
      }
    });

    testWidgets('QA S05-3 AC3 (round 6): changing the year with features in '
        'both views doesn\'t move the camera', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      final camera = ranch.map.surface.camera!;
      final moves = [...camera.moves];
      for (final year in [2023, 2025, 2026, null]) {
        await openFiltersSheet(tester);
        await tapInSheet(tester, yearChip(year));
        await closeFiltersSheet(tester);
        expect(camera.moves, moves, reason: '$year');
      }
    });

    // Changed on 2026-12-06 by S05-20 (AC9, D43; reading 3 is closed by
    // it): the year now asks "Discard changes to the shape of Food plot 1
    // on Hilltop Ranch?" first, and "Discard" ends the edit. Was "QA S05-3
    // (round 6, reading 3): a year chosen during "Edit shape" with the
    // shape changed ends the edit with no question; the change is lost,
    // nothing is saved and nothing is left to ask about", which read the
    // forms' registry.
    testWidgets('QA S05-3 (round 6, reading 3), S05-20 AC9: a year chosen '
        'during "Edit shape" with the shape changed asks S05-20\'s question; '
        '"Discard" ends the edit, nothing is saved and nothing is left to '
        'ask about', (tester) async {
      final ranch = await YearRanch.make();
      final plot = await ranch.map.add(
        ranch.property.id,
        'Food plot 1',
        rectangle,
        activity: Activity.supplementalFood,
      );
      await ranch.open(tester);
      ranch.map.surface.tapFeature(plot.info.id);
      await tester.pumpAndSettle();
      await tester.tap(featureSheetButton(FeatureSheetTexts.editShape));
      await tester.pumpAndSettle();
      final editBar = find.byKey(const ValueKey('shape-edit-bar'));
      expect(editBar, findsOneWidget);
      ranch.map.surface.dragVertex(plot.info.id, 0, [gp(29.99, -98.0)]);
      await tester.pumpAndSettle();
      final tools = ProviderScope.containerOf(
        tester.element(find.byType(MapScreen)),
      ).read(toolGuardsProvider);
      expect(tools.asksFor('another property'), isTrue);

      await openFiltersSheet(tester);
      await tapInSheet(tester, yearChip(2023));
      expect(
        toolDiscardTitled(
          'Discard changes to the shape of Food plot 1 on Hilltop Ranch?',
        ),
        findsOneWidget,
      );
      await answerToolQuestion(tester, discard: true);
      await closeFiltersSheet(tester);
      expect(editBar, findsNothing);
      expect(find.text(DrawingTexts.discardShapeTitle), findsNothing);
      expect(tools.asksFor('another property'), isFalse);
      final stored = await ranch.map.features.getFeature(plot.info.id);
      expect(stored!.info.geometry, rectangle);
      expect(yearCard, findsOneWidget);
    });

    testWidgets('QA S05-3 (round 6, reading 3): a year chosen during "Move", '
        'or while "Point at the center of the map" shows its crosshair, ends '
        'the tool; the point stays where it was', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      ranch.map.surface.tapFeature(ranch.f3);
      await tester.pumpAndSettle();
      await tester.tap(featureSheetButton(FeatureSheetTexts.move));
      await tester.pumpAndSettle();
      expect(find.text(MoveTexts.prompt('Feeder 3')), findsOneWidget);
      // (Once the point is let go, "Move Feeder 3 here?" covers "Filters",
      // so the view can change only before that.)

      await openFiltersSheet(tester);
      await tapInSheet(tester, yearChip(2025));
      await closeFiltersSheet(tester);
      expect(find.text(MoveTexts.prompt('Feeder 3')), findsNothing);
      expect(ranch.map.surface.scene.points.where((p) => p.draggable), isEmpty);
      final stored = await ranch.map.features.getFeature(ranch.f3);
      expect(stored!.info.geometry, PointGeometry(gp(30.731, -98.655)));

      // Today's map, the crosshair, then the current year: a view change
      // too (design 6.1), so the crosshair goes.
      await tester.tap(yearCardShowToday);
      await tester.pumpAndSettle();
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.pointAtCenter));
      await tester.pumpAndSettle();
      expect(find.byType(MapCrosshair), findsOneWidget);
      await openFiltersSheet(tester);
      await tapInSheet(tester, yearChip(2026));
      await closeFiltersSheet(tester);
      expect(find.byType(MapCrosshair), findsNothing);
      expect(find.text(addLabel), findsOneWidget);
    });
  });

  group('D05-4: "Clear" on the current year\'s map', () {
    // D05-4 (fixed 2026-12-06 in S05-4's batch): QA's "(as built, D05-4)"
    // test in the group above is deleted (T3); this one pins the fix.
    testWidgets('D05-4: with the current year chosen and a filter hiding '
        'something, the filter bar\'s "Clear" during a drawing keeps the '
        'year and the drawing goes on with its points, as with "Any year"', (
      tester,
    ) async {
      for (final year in [2026, null]) {
        final ranch = await YearRanch.make();
        await ranch.map.add(
          ranch.property.id,
          'Census route',
          route,
          activity: Activity.census,
        );
        await ranch.saveFilter(
          MapFilter(year: year, hiddenActivities: [Activity.census]),
        );
        await ranch.open(tester);
        expect(filterBar, findsOneWidget, reason: '$year');
        await tester.tap(find.text(addLabel));
        await tester.pumpAndSettle();
        await tester.tap(find.text(AddSheetTexts.line));
        await tester.pumpAndSettle();
        ranch.map.surface.tap(gp(30.75, -98.66));
        ranch.map.surface.tap(gp(30.76, -98.66));
        await tester.pumpAndSettle();
        expect(find.byType(DrawingBar), findsOneWidget, reason: '$year');

        await tester.tap(
          find.descendant(of: filterBar, matching: find.text('Clear')),
        );
        await tester.pumpAndSettle();
        expect(
          await ranch.storedFilter(),
          year == null
              ? MapFilter.none()
              : MapFilter(year: year, onlyWithWork: false),
          reason: '$year',
        );
        expect(filterBar, findsNothing, reason: '$year');
        expect(find.text(DrawingTexts.discardTitle), findsNothing);
        expect(find.byType(DrawingBar), findsOneWidget, reason: '$year');
        // The drawing still has its two points: "Finish" is offered.
        expect(
          find.descendant(
            of: find.byType(DrawingBar),
            matching: find.text(DrawingTexts.finish),
          ),
          findsOneWidget,
          reason: '$year',
        );
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('QA S05-3 (round 8): D05-4 retest', () {
    testWidgets('QA S05-3 AC5 (round 8, D05-4): with the current year chosen '
        'and a filter hiding something, "Clear" during "Edit shape" keeps '
        'the year; the edit goes on with its moves, still guarded, and Save '
        'writes them', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.map.add(
        ranch.property.id,
        'Census route',
        route,
        activity: Activity.census,
      );
      final plot = await ranch.map.add(
        ranch.property.id,
        'Food plot 1',
        rectangle,
        activity: Activity.supplementalFood,
      );
      // With the switch off, so the plot (no work logged) is drawn.
      await ranch.saveFilter(
        MapFilter(
          year: 2026,
          onlyWithWork: false,
          hiddenActivities: [Activity.census],
        ),
      );
      await ranch.open(tester);
      ranch.map.surface.tapFeature(plot.info.id);
      await tester.pumpAndSettle();
      await tester.tap(featureSheetButton(FeatureSheetTexts.editShape));
      await tester.pumpAndSettle();
      final editBar = find.byKey(const ValueKey('shape-edit-bar'));
      expect(editBar, findsOneWidget);
      final moved = gp(29.99, -98.0);
      ranch.map.surface.dragVertex(plot.info.id, 0, [moved]);
      await tester.pumpAndSettle();
      // Changed on 2026-12-06 for S05-20 (D43): the shape edit is no
      // longer a form guard but one of the map's tool guards, so "still
      // guarded" reads that a change of property would ask about it.
      final tools = ProviderScope.containerOf(
        tester.element(find.byType(MapScreen)),
      ).read(toolGuardsProvider);
      expect(tools.asksFor('another property'), isTrue);

      expect(filterBar, findsOneWidget);
      await tester.tap(
        find.descendant(of: filterBar, matching: find.text('Clear')),
      );
      await tester.pumpAndSettle();
      expect(
        await ranch.storedFilter(),
        MapFilter(year: 2026, onlyWithWork: false),
      );
      expect(find.text(DrawingTexts.discardShapeTitle), findsNothing);
      expect(editBar, findsOneWidget);
      expect(tools.asksFor('another property'), isTrue);

      await tester.tap(
        find.descendant(of: editBar, matching: find.text(DrawingTexts.save)),
      );
      await tester.pumpAndSettle();
      // Added today: the plain case, a fix with no box (S05-4 AC4).
      expect(editBar, findsNothing);
      final stored = await ranch.map.features.getFeature(plot.info.id);
      expect(
        stored!.info.geometry,
        AreaGeometry.ring([...rectangle.parts.first.outer]..[0] = moved),
      );
    });
  });
}
