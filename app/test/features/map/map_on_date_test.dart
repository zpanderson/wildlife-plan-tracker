// S05-12: the map on a date. A Map route that names a feature and a date
// opens what design 6.1's "What an entry's link opens" says (AC2): in the
// saved view, or as a visit to a date with its card (AC3), which ends with
// its button, another property and the overview (AC4), with the tools off
// (AC5). S05-27 AC1 and AC2: a route with no date, or one that reads as
// none, opens a feature the saved view hasn't as case (c), with no line.
// With the fake surface; today is Nov 28, 2026, and the ranch is
// `YearRanch`: Feeder 1 moved on Jun 14, 2024, Feeder 2 taken down on Mar 1,
// 2024, Feeder 3 put in on May 1, 2025, Feeder 4 taken down on Apr 1, 2026.
// 2026-12-21 (S09-2, M2): "Remove" is inside the feature sheet's "Edit";
// removeFromSheet taps "Edit", then the form's "Remove".
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/widgets/asked.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_title.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart'
    show MapFilterTexts;
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';

import '../../support/discard_helpers.dart'
    show answerToolQuestion, toolDiscardTitled;
import '../../support/feature_helpers.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';
import '../../support/year_map_helpers.dart';

Finder get visitCard => find.byKey(const ValueKey('map-visit-card'));
Finder get visitCardEnd => find.byKey(const ValueKey('map-visit-card-end'));
Finder get visitCardCount => find.byKey(const ValueKey('map-visit-card-count'));
Finder get notThereLine =>
    find.byKey(const ValueKey('feature-sheet-not-there'));

/// [text] in the visit card.
Finder inVisitCard(String text) =>
    find.descendant(of: visitCard, matching: find.text(text));

/// The feature sheet's name line.
String sheetName(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('feature-sheet-name'))).data!;

/// The Map route for [featureId] on [date] (null: none).
String link(YearRanch ranch, String featureId, [DateTime? date]) =>
    AppRoutes.mapFeature(ranch.property.id, featureId, on: date);

/// The location the router shows.
String routeOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(MapScreen)))
        .routerDelegate
        .currentConfiguration
        .uri
        .toString();

/// The last camera move.
CameraMove? lastMove(YearRanch ranch) => ranch.map.surface.camera!.moves.last;

/// The property title in the Map tab's app bar.
Finder get mapTitle => find.descendant(
  of: find.byType(AppBar),
  matching: find.byType(PropertyTitle),
);

/// Chooses [row] (a property's name, or "All properties") from the Map
/// tab's title.
Future<void> chooseFromTitle(WidgetTester tester, Finder row) async {
  await tester.tap(mapTitle);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

Finder propertyRow(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(ListTile)).last;

Finder get allPropertiesRow =>
    find.byKey(const ValueKey('switcher-all-properties'));

void main() {
  group('S05-12 AC2: what a route with a feature and a date opens', () {
    testWidgets('S05-12 AC2 (a): there on the date at the place today\'s '
        'map has it: the map opens as today, with no card', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2025, 2, 3)));

      expect(visitCard, findsNothing);
      expect(yearCard, findsNothing);
      expect(featureSheet, findsOneWidget);
      expect(sheetName(tester), 'Feeder 1');
      expect(notThereLine, findsNothing);
      expect(lastMove(ranch), CenterOn(feeder1After, pointZoom));
      // Today's map: Feeder 2 and Feeder 4 were taken down.
      expect(ranch.drawn, {ranch.f1, ranch.f3});
      // The route is done with (S03-10 AC9).
      expect(routeOf(tester), AppRoutes.mapOf(ranch.property.id));
    });

    testWidgets('S05-12 AC2 (b): a feature moved in June: a February date '
        'opens the map on that day at the old place; a July date the new '
        'one', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2024, 2, 3)));

      expect(visitCard, findsOneWidget);
      expect(inVisitCard('Showing the map on Feb 3, 2024'), findsOneWidget);
      // Every feature as it stood that day: Feeder 2 not yet taken down,
      // Feeder 3 not yet put in.
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
      expect(ranch.pointOf(ranch.f1), feeder1Before);
      expect(lastMove(ranch), CenterOn(feeder1Before, pointZoom));
      expect(featureSheet, findsOneWidget);
      expect(sheetName(tester), 'Feeder 1');
      expect(
        inFeatureSheet(find.text('Here until Jun 13, 2024')),
        findsOneWidget,
      );
      expect(notThereLine, findsNothing);
      await closeFeatureSheet(tester);

      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2024, 7, 3)));
      // Today's map has it at the July place: as today, the visit ended.
      expect(visitCard, findsNothing);
      expect(ranch.drawn, {ranch.f1, ranch.f3});
      expect(lastMove(ranch), CenterOn(feeder1After, pointZoom));
      expect(featureSheet, findsOneWidget);
    });

    testWidgets("S05-12 AC2 (b): a feature today's map doesn't have opens "
        'the map on the date, centered on it with its sheet open', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2023, 5, 1)));

      expect(inVisitCard('Showing the map on May 1, 2023'), findsOneWidget);
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
      expect(lastMove(ranch), CenterOn(ranch.pointOf(ranch.f2)!, pointZoom));
      expect(sheetName(tester), 'Feeder 2');
      expect(inFeatureSheet(find.text('Removed Mar 1, 2024')), findsOneWidget);
    });

    testWidgets('S05-12 AC2 (b): the boundary is drawn as it stood that day', (
      tester,
    ) async {
      final ranch = await YearRanch.make(boundary: true);
      await ranch.open(tester);
      expect(ranch.boundaryDrawn, boundaryNow.parts.first.outer);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2023, 2, 3)));
      expect(visitCard, findsOneWidget);
      expect(ranch.boundaryDrawn, boundaryBefore.parts.first.outer);
      await closeFeatureSheet(tester);
      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();
      expect(ranch.boundaryDrawn, boundaryNow.parts.first.outer);
    });

    testWidgets('S05-12 AC2: with 2023 chosen in "Filters" and a feature '
        'moved in 2024, a 2026 date opens a visit, not the 2023 map', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      expect(ranch.pointOf(ranch.f1), feeder1Before);

      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2026, 3, 1)));
      expect(inVisitCard('Showing the map on Mar 1, 2026'), findsOneWidget);
      expect(yearCard, findsNothing);
      expect(ranch.pointOf(ranch.f1), feeder1After);
      // Mar 1, 2026: Feeder 4 not yet taken down, Feeder 3 put in.
      expect(ranch.drawn, {ranch.f1, ranch.f3, ranch.f4});
      expect(lastMove(ranch), CenterOn(feeder1After, pointZoom));
      expect(sheetName(tester), 'Feeder 1');
      // The saved filter keeps its year.
      expect((await ranch.storedFilter()).year, 2023);
    });

    testWidgets('S05-12 AC2 (a): with 2023 chosen, a 2023 date at the place '
        "2023's map has it opens the 2023 map, with no visit", (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2023, 8, 1)));
      expect(visitCard, findsNothing);
      expect(yearCard, findsOneWidget);
      expect(lastMove(ranch), CenterOn(feeder1Before, pointZoom));
      expect(sheetName(tester), 'Feeder 1');
    });

    testWidgets('S05-12 AC2 (a) (S04-31): at the place the saved year has it '
        'while the filters hide it: that year\'s map, and the sheet says so '
        'with "Show"', (tester) async {
      final ranch = await YearRanch.make();
      // 2024 with "Only features with work logged": Feeder 2, there until
      // Mar 1, 2024 at the place it had on Feb 3, 2023, had no work then.
      await ranch.saveFilter(MapFilter(year: 2024));
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2023, 2, 3)));
      expect(visitCard, findsNothing);
      expect(yearCard, findsOneWidget);
      expect(sheetName(tester), 'Feeder 2');
      expect(
        inFeatureSheet(find.text('Your filters hide this feature.')),
        findsOneWidget,
      );
      expect(notThereLine, findsNothing);
    });

    testWidgets("S05-12 AC2 (c): it wasn't there yet and today's map has it: "
        'as today, with "It wasn\'t on the map on Mar 3, 2021."', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f3, DateTime.utc(2021, 3, 3)));

      expect(visitCard, findsNothing);
      expect(sheetName(tester), 'Feeder 3');
      expect(
        inFeatureSheet(find.text("It wasn't on the map on Mar 3, 2021.")),
        findsOneWidget,
      );
      expect(lastMove(ranch), CenterOn(ranch.pointOf(ranch.f3)!, pointZoom));
      // No "Show": the saved filter never changes for an old entry.
      expect(inFeatureSheet(find.text('Show')), findsNothing);
    });

    testWidgets('S05-12 AC2 (c): it had been taken down: a visit to the last '
        'day of where it last stood, with the line', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2025, 1, 1)));

      expect(inVisitCard('Showing the map on Feb 29, 2024'), findsOneWidget);
      expect(ranch.drawn, contains(ranch.f2));
      expect(sheetName(tester), 'Feeder 2');
      expect(
        inFeatureSheet(find.text("It wasn't on the map on Jan 1, 2025.")),
        findsOneWidget,
      );
      expect(inFeatureSheet(find.text('Removed Mar 1, 2024')), findsOneWidget);
      expect(lastMove(ranch), CenterOn(ranch.pointOf(ranch.f2)!, pointZoom));
    });

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 66): today is
    // read from the clock in the zone the test runs in (D2), where it was
    // Nov 28, 2026, which is Nov 29 east of UTC+9. The clock and the
    // assertions are as they were.
    testWidgets("S05-12 AC2 (c): it wasn't there yet and 2023 is chosen: a "
        'visit to today, its place holding until today', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f3, DateTime.utc(2021, 3, 3)));
      expect(
        inVisitCard('Showing the map on ${localDateText(ranch.map.app.now)}'),
        findsOneWidget,
      );
      expect(inVisitCard('Show 2023'), findsOneWidget);
      expect(sheetName(tester), 'Feeder 3');
      expect(notThereLine, findsOneWidget);
      expect((await ranch.storedFilter()).year, 2023);
    });

    testWidgets('S05-12 AC2 (d): a deleted feature, or another property\'s, '
        'opens nothing', (tester) async {
      final ranch = await YearRanch.make();
      final other = await ranch.map.app.addProperty('Other Ranch');
      final theirs = await ranch.map.feeder(other.id, 'Their feeder');
      await ranch.map.features.softDelete(ranch.f2);
      await ranch.open(tester);
      final before = ranch.map.surface.camera!.moves.length;

      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2023, 5, 1)));
      expect(featureSheet, findsNothing);
      expect(visitCard, findsNothing);
      await goTo(
        tester,
        AppRoutes.mapFeature(
          ranch.property.id,
          theirs.info.id,
          on: DateTime.utc(2023, 5, 1),
        ),
      );
      expect(featureSheet, findsNothing);
      expect(visitCard, findsNothing);
      expect(ranch.map.surface.camera!.moves.length, before);
      expect(tester.takeException(), isNull);
    });

    // Changed on 2026-12-07 by S05-27 AC1 and AC2 (QA observation 40; the
    // second triage's decision 7): a date that reads as none opens as no
    // date, and today's map hasn't Feeder 2 (taken down on Mar 1, 2024),
    // so it opens as case (c): a visit to the last day it stood, with no
    // line. Was: today's map, with no card and Feeder 2's sheet over it.
    // The sheet's name and the missing line are as before. The future date
    // is the day after today in the local zone, as the app reads today
    // ("Dates in tests"): it was 2026-11-29, today east of UTC+9.
    testWidgets("S05-12 AC1, AC2, S05-27 AC2: a route's date in the future, "
        "or one that isn't a real date, reads as none: a feature today's map "
        "hasn't opens on a visit to the last day it stood, with no line", (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      final local = ranch.map.app.now.toLocal();
      final tomorrow = DateTime.utc(local.year, local.month, local.day + 1);
      await ranch.open(tester);
      for (final date in [
        tomorrow.toIso8601String().substring(0, 10),
        '2024-02-30',
        'Feb 3',
      ]) {
        await goTo(
          tester,
          Uri(
            path: AppRoutes.map,
            queryParameters: {
              'propertyId': ranch.property.id,
              AppRoutes.featureIdParam: ranch.f2,
              AppRoutes.mapDateParam: date,
            },
          ).toString(),
        );
        expect(
          inVisitCard('Showing the map on Feb 29, 2024'),
          findsOneWidget,
          reason: date,
        );
        expect(ranch.drawn, contains(ranch.f2), reason: date);
        expect(sheetName(tester), 'Feeder 2', reason: date);
        // Where it last stood, as an undated link opens it.
        expect(notThereLine, findsNothing, reason: date);
        await closeFeatureSheet(tester);
      }
    });
  });

  group('S05-27 AC1, AC2: a route with no date', () {
    testWidgets('S05-27 AC2: a hand-made route with no date to a feature '
        "today's map hasn't (taken down) opens a visit to the last day it "
        'stood, with the card, its sheet, the camera on it and no line; '
        'nothing is saved', (tester) async {
      final ranch = await YearRanch.make();
      final filter = await ranch.storedFilter();
      await ranch.open(tester);
      expect(ranch.drawn.contains(ranch.f2), isFalse);
      await goTo(tester, link(ranch, ranch.f2));

      expect(inVisitCard('Showing the map on Feb 29, 2024'), findsOneWidget);
      expect(inVisitCard('Show today'), findsOneWidget);
      expect(ranch.drawn, contains(ranch.f2));
      expect(sheetName(tester), 'Feeder 2');
      expect(notThereLine, findsNothing);
      expect(inFeatureSheet(find.text('Show')), findsNothing);
      expect(lastMove(ranch), CenterOn(gp(30.741, -98.665), pointZoom));
      expect(routeOf(tester), AppRoutes.mapOf(ranch.property.id));
      expect(await ranch.storedFilter(), filter);
    });

    testWidgets('S05-27 AC2: with 2023 chosen, a route with no date to a '
        'feature put in later opens a visit to today, where it is now, with '
        'no line; the 2023 filter stays', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      expect(ranch.drawn.contains(ranch.f3), isFalse);
      await goTo(tester, link(ranch, ranch.f3));

      // Today as the app reads it, in the local zone: the clock's Nov 28,
      // 2026 at 15:00 UTC is Nov 29 east of UTC+9 ("Dates in tests").
      final local = ranch.map.app.now.toLocal();
      expect(
        inVisitCard(
          MapFilterTexts.showingMapOn(
            DateTime(local.year, local.month, local.day),
          ),
        ),
        findsOneWidget,
      );
      expect(inVisitCard('Show 2023'), findsOneWidget);
      expect(ranch.drawn, contains(ranch.f3));
      expect(sheetName(tester), 'Feeder 3');
      expect(notThereLine, findsNothing);
      expect(lastMove(ranch), CenterOn(ranch.pointOf(ranch.f3)!, pointZoom));
      expect((await ranch.storedFilter()).year, 2023);
    });

    testWidgets('S05-27 AC1, AC2: a route with no date to a feature the saved '
        'view has opens in the saved view, as today: today\'s map, or the '
        'year chosen at the place it has there', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f1));
      expect(visitCard, findsNothing);
      expect(yearCard, findsNothing);
      expect(sheetName(tester), 'Feeder 1');
      expect(notThereLine, findsNothing);
      expect(lastMove(ranch), CenterOn(feeder1After, pointZoom));
      await closeFeatureSheet(tester);

      // 2023's map has Feeder 1 at its first place, and Feeder 2.
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await tester.pumpAndSettle();
      for (final (id, at) in [
        (ranch.f1, feeder1Before),
        (ranch.f2, gp(30.741, -98.665)),
      ]) {
        await goTo(tester, link(ranch, id));
        expect(visitCard, findsNothing, reason: id);
        expect(yearCard, findsOneWidget, reason: id);
        expect(ranch.pointOf(id), at, reason: id);
        expect(lastMove(ranch), CenterOn(at, pointZoom), reason: id);
        expect(notThereLine, findsNothing, reason: id);
        await closeFeatureSheet(tester);
      }
    });

    testWidgets('S05-27 AC1: a route with no date to a deleted feature opens '
        'nothing', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.map.features.softDelete(ranch.f2);
      await ranch.open(tester);
      final before = ranch.map.surface.camera!.moves.length;
      await goTo(tester, link(ranch, ranch.f2));
      expect(featureSheet, findsNothing);
      expect(visitCard, findsNothing);
      expect(ranch.map.surface.camera!.moves.length, before);
      expect(tester.takeException(), isNull);
    });
  });

  group('S05-12 AC3: the card of the map on a date', () {
    testWidgets('S05-12 AC3: "Show today" ends the visit, and nothing is '
        'saved', (tester) async {
      final ranch = await YearRanch.make();
      final filter = MapFilter(hiddenTypes: [MapFeatureType.gate]);
      await ranch.saveFilter(filter);
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2024, 2, 3)));
      await closeFeatureSheet(tester);
      expect(inVisitCard('Show today'), findsOneWidget);
      expect(await ranch.storedFilter(), filter);

      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();
      expect(visitCard, findsNothing);
      expect(ranch.drawn, {ranch.f1, ranch.f3});
      expect(ranch.pointOf(ranch.f1), feeder1After);
      expect(await ranch.storedFilter(), filter);
    });

    testWidgets('S05-12 AC3: with a year chosen, the button reads "Show '
        '2024" and goes back to that year\'s map; the year doesn\'t apply '
        'during the visit', (tester) async {
      final ranch = await YearRanch.make();
      // 2024 with "Only features with work logged": no feeder had work in
      // 2024, so the 2024 map shows none of them.
      final filter = MapFilter(year: 2024);
      await ranch.saveFilter(filter);
      await ranch.open(tester);
      expect(ranch.drawn, isEmpty);

      // Feeder 1 moved in 2024, so the 2024 map has it at its new place.
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2023, 2, 3)));
      expect(inVisitCard('Show 2024'), findsOneWidget);
      // Neither the year nor its switch applies: every feature there that
      // day shows.
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
      expect(visitCardCount, findsNothing);
      await closeFeatureSheet(tester);

      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();
      expect(visitCard, findsNothing);
      expect(yearCard, findsOneWidget);
      expect(ranch.drawn, isEmpty);
      expect(await ranch.storedFilter(), filter);
    });

    testWidgets('S05-12 AC3: the other filters apply during the visit, and '
        'the card counts what they hide, with no second button', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      final route = await ranch.map.add(
        ranch.property.id,
        'Route 1',
        LineGeometry([gp(30.70, -98.60), gp(30.72, -98.62)]),
        activity: Activity.census,
      );
      final filter = MapFilter(year: 2025, hiddenActivities: [Activity.census]);
      await ranch.saveFilter(filter);
      await ranch.open(tester);

      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2023, 2, 3)));
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
      expect(ranch.drawn, isNot(contains(route.info.id)));
      expect(visitCardCount, findsOneWidget);
      expect(inVisitCard('Showing 3 of 4 features'), findsOneWidget);
      expect(
        find.descendant(of: visitCard, matching: find.byType(TextButton)),
        findsOneWidget,
      );
      expect(inVisitCard('Show 2025'), findsOneWidget);
    });

    testWidgets('S05-12 AC3: "Show" on a feature the other filters hide '
        'during a visit shows its activity and keeps the year', (tester) async {
      final ranch = await YearRanch.make();
      final filter = MapFilter(
        year: 2025,
        hiddenActivities: [Activity.supplementalFood],
      );
      await ranch.saveFilter(filter);
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2023, 2, 3)));
      expect(visitCard, findsOneWidget);
      expect(ranch.drawn, isEmpty);
      expect(
        inFeatureSheet(find.text('Your filters hide this feature.')),
        findsOneWidget,
      );
      await tester.tap(inFeatureSheet(find.text('Show')));
      await tester.pumpAndSettle();
      expect(await ranch.storedFilter(), MapFilter(year: 2025));
      expect(visitCard, findsOneWidget);
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
    });
  });

  group('S05-12 AC4: how a visit ends', () {
    testWidgets('S05-12 AC4 (D25): another property becoming current ends '
        'the visit; coming back shows the saved view', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.map.app.addProperty('Other Ranch');
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2024, 2, 3)));
      await closeFeatureSheet(tester);
      expect(visitCard, findsOneWidget);

      await chooseFromTitle(tester, propertyRow('Other Ranch'));
      expect(appBarText('Other Ranch'), findsOneWidget);
      expect(visitCard, findsNothing);
      await chooseFromTitle(tester, propertyRow('Hilltop Ranch'));
      expect(appBarText('Hilltop Ranch'), findsOneWidget);
      expect(visitCard, findsNothing);
      expect(ranch.pointOf(ranch.f1), feeder1After);
    });

    testWidgets('S05-12 AC4 (D28): the overview ends the visit; leaving it '
        'shows the saved view', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.map.app.addProperty('Other Ranch');
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2024, 2, 3)));
      await closeFeatureSheet(tester);
      expect(visitCard, findsOneWidget);

      await chooseFromTitle(tester, allPropertiesRow);
      expect(find.byType(OverviewMap), findsOneWidget);
      expect(visitCard, findsNothing);
      await chooseFromTitle(tester, propertyRow('Hilltop Ranch'));
      expect(find.byType(OverviewMap), findsNothing);
      expect(visitCard, findsNothing);
      expect(ranch.pointOf(ranch.f1), feeder1After);
    });

    testWidgets('S05-12 AC4 (D28): a Map route that names a feature and a '
        'date ends the overview and opens the visit', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.map.app.addProperty('Other Ranch');
      await ranch.open(tester);
      await chooseFromTitle(tester, allPropertiesRow);
      expect(find.byType(OverviewMap), findsOneWidget);

      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2024, 2, 3)));
      expect(find.byType(OverviewMap), findsNothing);
      expect(inVisitCard('Showing the map on Feb 3, 2024'), findsOneWidget);
      expect(sheetName(tester), 'Feeder 1');
      expect(ranch.pointOf(ranch.f1), feeder1Before);
    });

    testWidgets('S05-12 AC4: a route with no date ends a visit and opens the '
        'feature in the saved view', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2024, 2, 3)));
      expect(visitCard, findsOneWidget);
      await goTo(tester, link(ranch, ranch.f1));
      expect(visitCard, findsNothing);
      expect(sheetName(tester), 'Feeder 1');
      expect(lastMove(ranch), CenterOn(feeder1After, pointZoom));
    });

    // Changed on 2026-12-06 by S05-20 (AC9, D43): the drawing has a point,
    // so the route asks "Discard your drawing on Hilltop Ranch?" first;
    // "Discard" ends it and the visit begins. Was: it ended with no
    // question. "Move" whose point hasn't moved still ends unasked (S05-20
    // AC5).
    testWidgets('S05-12 AC4 (D44), S05-20 AC9: a visit begun while a tool '
        'runs ends the tool with nothing saved: a drawing with a point after '
        'S05-20\'s question, and "Move" with none', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.line));
      await tester.pumpAndSettle();
      ranch.map.surface.tap(gp(30.75, -98.66));
      await tester.pumpAndSettle();
      expect(find.byType(DrawingBar), findsOneWidget);

      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2024, 2, 3)));
      expect(
        toolDiscardTitled('Discard your drawing on Hilltop Ranch?'),
        findsOneWidget,
      );
      await answerToolQuestion(tester, discard: true);
      expect(find.byType(DrawingBar), findsNothing);
      expect(visitCard, findsOneWidget);
      // The tool ended, so the sheet opens.
      expect(sheetName(tester), 'Feeder 1');
      await closeFeatureSheet(tester);
      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();

      // "Move" on today's map, then a visit.
      ranch.map.surface.tapFeature(ranch.f1);
      await tester.pumpAndSettle();
      await tester.tap(featureSheetButton(FeatureSheetTexts.move));
      await tester.pumpAndSettle();
      expect(find.text(MoveTexts.prompt('Feeder 1')), findsOneWidget);
      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2023, 5, 1)));
      expect(find.text(MoveTexts.prompt('Feeder 1')), findsNothing);
      expect(visitCard, findsOneWidget);
      expect(sheetName(tester), 'Feeder 2');
      expect(ranch.pointOf(ranch.f1), feeder1Before);
      // Nothing was saved: today's map still has Feeder 1 where it was.
      await closeFeatureSheet(tester);
      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();
      expect(ranch.pointOf(ranch.f1), feeder1After);
    });
  });

  group('S05-12 AC5: the tools during a visit', () {
    // Changed on 2026-12-06 by S05-10: "Move" and "Edit shape" are on
    // during a visit, so "This map can't be changed yet." no longer shows
    // beside them; "Delete" stays off until S05-14. Was: the line, and
    // "Move" off for both feeders.
    // S05-5 (2026-12-06): the sheet's "Delete" is now "Remove", still off
    // here until S05-14.
    // Changed on 2026-12-07 by S05-14 (AC4), which turns "Remove" on during
    // a visit ("Remove Feeder 4?", as on today's map). Was "S05-12 AC5,
    // S05-10: during a visit "Remove" is off and …", expecting "Remove"
    // off for both feeders.
    testWidgets('S05-12 AC5, S05-10, S05-14: during a visit "Remove", "Log '
        'work here", "Edit" and "Move" are on, so the sheet doesn\'t say '
        '"This map can\'t be changed yet."', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2024, 2, 3)));
      expect(
        inFeatureSheet(find.text("This map can't be changed yet.")),
        findsNothing,
      );
      expect(
        enabled(tester, featureSheetButton(FeatureSheetTexts.move)),
        isTrue,
      );
      expect(
        enabled(tester, featureSheetButton(FeatureSheetTexts.edit)),
        isTrue,
      );
      expect(
        enabled(tester, featureSheetButton(FeatureSheetTexts.logWorkHere)),
        isTrue,
      );
      expect(
        enabled(tester, featureSheetButton(FeatureSheetTexts.edit)),
        isTrue,
      );
      // A feature tapped during the visit: the same.
      await closeFeatureSheet(tester);
      ranch.map.surface.tapFeature(ranch.f4);
      await tester.pumpAndSettle();
      expect(sheetName(tester), 'Feeder 4');
      expect(
        enabled(tester, featureSheetButton(FeatureSheetTexts.move)),
        isTrue,
      );
      expect(
        enabled(tester, featureSheetButton(FeatureSheetTexts.edit)),
        isTrue,
      );
    });

    // Changed on 2026-12-06 by S05-10, which turns "Edit shape" on during
    // a visit. Was "S05-12 AC5: "Edit shape" is off during a visit".
    testWidgets('S05-12 AC5, S05-10: "Edit shape" is on during a visit', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      final route = await ranch.map.add(
        ranch.property.id,
        'Route 1',
        LineGeometry([gp(30.70, -98.60), gp(30.72, -98.62)]),
      );
      await ranch.open(tester);
      await goTo(tester, link(ranch, route.info.id, DateTime.utc(2023, 2, 3)));
      // Its one place, from the beginning, is today's: as today.
      expect(visitCard, findsNothing);
      await closeFeatureSheet(tester);
      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2023, 2, 3)));
      expect(visitCard, findsOneWidget);
      await closeFeatureSheet(tester);
      ranch.map.surface.tapFeature(route.info.id);
      await tester.pumpAndSettle();
      expect(
        enabled(tester, featureSheetButton(FeatureSheetTexts.editShape)),
        isTrue,
      );
    });

    testWidgets('S05-12 AC5: "Add" isn\'t offered: no button, and a '
        'long-press opens nothing; "Show today" brings it back', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      expect(find.text(addLabel), findsOneWidget);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2024, 2, 3)));
      await closeFeatureSheet(tester);
      expect(find.text(addLabel), findsNothing);
      ranch.map.surface.longPress(gp(30.75, -98.66));
      await tester.pumpAndSettle();
      expect(find.text('New point'), findsNothing);
      expect(find.byType(MapScreen), findsOneWidget);
      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();
      expect(find.text(addLabel), findsOneWidget);
    });

    testWidgets('S05-12 AC5: the boundary\'s sheet shows that day\'s boundary '
        'and its tools aren\'t offered', (tester) async {
      final ranch = await YearRanch.make(boundary: true);
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2023, 2, 3)));
      await closeFeatureSheet(tester);
      ranch.map.surface.tapBoundary();
      await tester.pumpAndSettle();
      expect(boundarySheet, findsOneWidget);
      // That day's boundary, measured.
      expect(
        inBoundarySheet(
          find.text(BoundaryTexts.measures(areaAcres(boundaryBefore)!)),
        ),
        findsOneWidget,
      );
      expect(
        inBoundarySheet(
          find.text("The boundary can be changed on today's map."),
        ),
        findsOneWidget,
      );
      Finder button(String label) => inBoundarySheet(
        find.ancestor(
          of: find.text(label),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(enabled(tester, button(BoundaryTexts.editShape)), isFalse);
      expect(enabled(tester, button(BoundaryTexts.delete)), isFalse);
      expect(button(BoundaryTexts.useAsTotalAcres), findsNothing);
    });
  });

  // QA Sprint 5 round 6 (2026-12-06): visits one after another (the keys
  // carry the visit, so no view is kept from the last), S05-18's token, the
  // filters during a visit, the year's end, the current year, and the place
  // the camera goes to read from the rows.
  group('QA S05-12 (round 6)', () {
    testWidgets('QA S05-12 AC2, AC3 (round 6): one visit after another, and '
        'back to the first, each draws its own day; the sheet shows each '
        'day\'s place', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      Future<void> expectMay2023() async {
        expect(inVisitCard('Showing the map on May 1, 2023'), findsOneWidget);
        expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
        expect(ranch.pointOf(ranch.f1), feeder1Before);
        expect(
          inFeatureSheet(find.text('Removed Mar 1, 2024')),
          findsOneWidget,
        );
        await closeFeatureSheet(tester);
        ranch.map.surface.tapFeature(ranch.f1);
        await tester.pumpAndSettle();
        expect(
          inFeatureSheet(find.text('Here until Jun 13, 2024')),
          findsOneWidget,
        );
        await closeFeatureSheet(tester);
      }

      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2023, 5, 1)));
      await expectMay2023();

      // Straight to another day, with no "Show today" between.
      await goTo(tester, link(ranch, ranch.f4, DateTime.utc(2025, 6, 1)));
      expect(inVisitCard('Showing the map on Jun 1, 2025'), findsOneWidget);
      expect(ranch.drawn, {ranch.f1, ranch.f3, ranch.f4});
      expect(ranch.pointOf(ranch.f1), feeder1After);
      expect(sheetName(tester), 'Feeder 4');
      expect(inFeatureSheet(find.text('Removed Apr 1, 2026')), findsOneWidget);
      await closeFeatureSheet(tester);
      ranch.map.surface.tapFeature(ranch.f1);
      await tester.pumpAndSettle();
      expect(
        inFeatureSheet(find.text('Here since Jun 14, 2024')),
        findsOneWidget,
      );
      await closeFeatureSheet(tester);

      // The first day again, then ended and visited once more.
      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2023, 5, 1)));
      await expectMay2023();
      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();
      expect(ranch.drawn, {ranch.f1, ranch.f3});
      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2023, 5, 1)));
      await expectMay2023();
    });

    testWidgets('QA S05-12 (round 6, D44, S05-18): a token taken before a '
        'visit is stale once it begins, one taken during it once it ends, '
        'and one taken on another day once that day changes', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      MapAsking<StatefulWidget> map() => tester.state(
        find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_PropertyMap',
        ),
      ) as MapAsking<StatefulWidget>;

      final onToday = map().ask();
      expect(onToday.still, isTrue);
      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2023, 5, 1)));
      await closeFeatureSheet(tester);
      expect(map().shownView, MapShown.on(DateTime.utc(2023, 5, 1)));
      expect(onToday.still, isFalse);

      final onMay = map().ask();
      expect(onMay.still, isTrue);
      await goTo(tester, link(ranch, ranch.f4, DateTime.utc(2025, 6, 1)));
      await closeFeatureSheet(tester);
      expect(onMay.still, isFalse);

      final onJune = map().ask();
      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();
      expect(onJune.still, isFalse);
      expect(map().shownView, MapShown.today);
      final after = map().ask();
      expect(after.still, isTrue);
      expect(after.view, onToday.view);
    });

    testWidgets('QA S05-12 AC3 (round 6, reading 3): "Filters" during a visit '
        'saves the filter: a year changes the card\'s button and keeps the '
        'visit, an activity hidden applies at once, and the button then goes '
        'to that year', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2023, 5, 1)));
      await closeFeatureSheet(tester);
      expect(inVisitCard('Show today'), findsOneWidget);

      await openFiltersSheet(tester);
      await tapInSheet(tester, yearChip(2025));
      await closeFiltersSheet(tester);
      expect(inVisitCard('Showing the map on May 1, 2023'), findsOneWidget);
      expect(inVisitCard('Show 2025'), findsOneWidget);
      expect(yearCard, findsNothing);
      // The year and its switch don't apply during the visit.
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
      expect(await ranch.storedFilter(), MapFilter(year: 2025));

      await ranch.saveFilter(
        MapFilter(year: 2025, hiddenActivities: [Activity.supplementalFood]),
      );
      await tester.pumpAndSettle();
      expect(ranch.drawn, isEmpty);
      expect(inVisitCard('Showing 0 of 3 features'), findsOneWidget);

      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();
      expect(visitCard, findsNothing);
      expect(yearCard, findsOneWidget);
      expect(
        find.descendant(
          of: yearCard,
          matching: find.text('Showing the 2025 map'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('QA S05-12 AC2 (round 6): the year\'s end: Dec 31, 2023 draws '
        'the boundary before its change, Jan 1, 2024 the one after', (
      tester,
    ) async {
      final ranch = await YearRanch.make(boundary: true);
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2023, 12, 31)));
      expect(inVisitCard('Showing the map on Dec 31, 2023'), findsOneWidget);
      expect(ranch.boundaryDrawn, boundaryBefore.parts.first.outer);
      await closeFeatureSheet(tester);
      await goTo(tester, link(ranch, ranch.f1, DateTime.utc(2024, 1, 1)));
      expect(inVisitCard('Showing the map on Jan 1, 2024'), findsOneWidget);
      expect(ranch.boundaryDrawn, boundaryNow.parts.first.outer);
      expect(ranch.pointOf(ranch.f1), feeder1Before);
    });

    testWidgets('QA S05-12 AC2 (c) (round 6): taken down earlier this year: '
        'with the current year chosen, the saved view has it there, so no '
        'visit; with "Any year", a visit to the day before it was taken '
        'down', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2026, onlyWithWork: false));
      await ranch.open(tester);
      await goTo(tester, link(ranch, ranch.f4, DateTime.utc(2026, 5, 1)));
      expect(visitCard, findsNothing);
      expect(sheetName(tester), 'Feeder 4');
      expect(
        inFeatureSheet(find.text("It wasn't on the map on May 1, 2026.")),
        findsOneWidget,
      );
      expect(inFeatureSheet(find.text('Removed Apr 1, 2026')), findsOneWidget);
      await closeFeatureSheet(tester);

      await ranch.saveFilter(MapFilter());
      await tester.pumpAndSettle();
      await goTo(tester, link(ranch, ranch.f4, DateTime.utc(2026, 5, 1)));
      expect(inVisitCard('Showing the map on Mar 31, 2026'), findsOneWidget);
      expect(ranch.drawn, contains(ranch.f4));
      expect(notThereLine, findsOneWidget);
    });

    testWidgets('QA S05-12 AC2 (round 6, observation 25): the camera goes to '
        'the place read from the rows, not the stored geometry', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      // The stored copy no longer agrees with the rows (only raw SQL can
      // do this).
      await ranch.map.db.customStatement(
        'UPDATE map_features SET geometry = ? WHERE id = ?',
        ['{"type":"Point","coordinates":[-97.5,31.5]}', ranch.f2],
      );
      await ranch.open(tester);
      final feeder2 = gp(30.741, -98.665);
      // A date it was there: a visit, at that day's place.
      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2023, 5, 1)));
      expect(lastMove(ranch), CenterOn(feeder2, pointZoom));
      await closeFeatureSheet(tester);
      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();
      // A date it wasn't there: where it last stood.
      await goTo(tester, link(ranch, ranch.f2, DateTime.utc(2025, 5, 1)));
      expect(lastMove(ranch), CenterOn(feeder2, pointZoom));
      await closeFeatureSheet(tester);
      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();
      // No date: where it last stood too.
      await goTo(tester, link(ranch, ranch.f2));
      expect(lastMove(ranch), CenterOn(feeder2, pointZoom));
      expect(sheetName(tester), 'Feeder 2');
    });
  });
}
