// S07-8: a spotlight count's part of the Entry screen (count_view.dart): its
// times, its route and the link to the map, its weather, its counts and its
// advice.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/count_form_helpers.dart';
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/route_visibility_helpers.dart' show routeLine;
import '../../../support/schedule_helpers.dart' show pushTo;
import '../../../support/test_app.dart';

/// The text of the Entry screen's line keyed [key].
String lineText(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

/// The census part's counts, top to bottom.
List<String> countLines(WidgetTester tester) => [
  for (
    var i = 0;
    find.byKey(ValueKey('entry-census-line-$i')).evaluate().isNotEmpty;
    i++
  )
    lineText(tester, 'entry-census-line-$i'),
];

/// The advice texts under the count's part.
// S09-6 (2026-12-21; E2): the visible acres advice and its button moved
// to the top of the count's part ('count-view-acres'); the rest stay.
Finder get viewAdvice => find.byWidgetPredicate(
  (w) =>
      w.key == const ValueKey('count-view-advice') ||
      w.key == const ValueKey('count-view-acres'),
);
Finder adviceText(String text) =>
    find.descendant(of: viewAdvice, matching: find.text(text));

void main() {
  group("S07-8 AC7: a count's Entry screen", () {
    testWidgets('S07-8 AC7: its part shows the time, "North Loop · 7.70 '
        'miles", the weather line and notes, and the counts', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id, ranch.feeder.id},
        startMinute: 21 * 60 + 42,
        endMinute: 23 * 60 + 52,
        temperatureF: 72,
        windMph: 8,
        windDirection: 'S',
        cloudCoverPct: 20,
        weatherNotes: 'Light dew after 11 PM',
        counts: {deerBucks: 3, deerDoes: 5, hogsUnknown: 2},
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.entry(record.entry.id));

      expect(lineText(tester, 'entry-census-heading'), 'Spotlight count');
      expect(
        lineText(tester, 'count-view-time'),
        '9:42 PM to 11:52 PM (2 h 10 min)',
      );
      final route = find.byKey(
        ValueKey('count-view-route-${ranch.northLoop.id}'),
      );
      expect(
        find.descendant(
          of: route,
          matching: find.text('North Loop · 7.70 miles'),
        ),
        findsOneWidget,
      );
      expect(
        lineText(tester, 'count-view-weather'),
        '72 °F · Wind 8 mph S · Cloud cover 20%',
      );
      expect(
        lineText(tester, 'count-view-weather-notes'),
        'Light dew after 11 PM',
      );
      expect(countLines(tester), [
        'White-tailed deer: 3 bucks, 5 does (8)',
        'Feral hog: 2 unidentified (2)',
      ]);
      // Measured, one count on its date, fair weather: no advice.
      expect(viewAdvice, findsNothing);
    });

    testWidgets("S07-8 AC7: the route's link opens the map on the run's date "
        '(`AppRoutes.mapFeature(on:)`): a route redrawn since shows where it '
        'stood that night', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.map.rawPlacement(
        'redrawn',
        ranch.property.id,
        ranch.northLoop.id,
        from: '2026-09-01',
        shape: toGeoJson(routeLine(8.1, longitude: -98.6)),
      );
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.entry(record.entry.id));
      await tapShown(
        tester,
        find.byKey(ValueKey('count-view-route-${ranch.northLoop.id}')),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('map-visit-card')),
          matching: find.text('Showing the map on Aug 12, 2026'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('feature-sheet-name')))
            .data,
        'North Loop',
      );
    });

    testWidgets('S07-8 AC7: with no route, "No route"; with only a start, '
        '"Started 9:42 PM"; a weather part not recorded is left out; nothing '
        'counted, "Nothing counted"', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        startMinute: 21 * 60 + 42,
        windDirection: 'calm',
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.entry(record.entry.id));
      expect(lineText(tester, 'count-view-time'), 'Started 9:42 PM');
      expect(lineText(tester, 'count-view-no-route'), 'No route');
      expect(lineText(tester, 'count-view-weather'), 'Wind calm');
      expect(
        find.byKey(const ValueKey('count-view-weather-notes')),
        findsNothing,
      );
      expect(countLines(tester), ['Nothing counted']);
    });
  });

  group("S07-8 AC6: a count's advice on its Entry screen", () {
    testWidgets('S07-8 AC6: a route without visible acres advises with "Add '
        'visible acres", which opens its "Visible acres"; no route advises '
        'without it', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final creek = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.creekRoad.id},
      );
      final none = await ranch.logCount(date: DateTime.utc(2026, 8, 13));
      await ranch.pump(tester);
      const needs = "Acres per deer needs the route's visible acres.";

      await pushTo(tester, AppRoutes.entry(none.entry.id));
      expect(adviceText(needs), findsOneWidget);
      expect(addVisibleAcres, findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await pushTo(tester, AppRoutes.entry(creek.entry.id));
      expect(adviceText(needs), findsOneWidget);
      await tapShown(tester, addVisibleAcres);
      expect(appBarText('Visible acres'), findsOneWidget);
      expect(find.text('Creek Road'), findsWidgets);
    });

    testWidgets('S07-8 AC6: several routes, two counts of a route on one '
        'date, the wind, the cloud cover and a long count each advise', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final several = await ranch.logCount(
        date: DateTime.utc(2026, 8, 10),
        featureIds: {ranch.northLoop.id, ranch.creekRoad.id, ranch.feeder.id},
      );
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
      );
      final second = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
        startMinute: 20 * 60,
        endMinute: 5 * 60 + 40,
        windMph: 25,
        cloudCoverPct: 80,
      );
      await ranch.pump(tester);

      await pushTo(tester, AppRoutes.entry(several.entry.id));
      expect(
        adviceText('This count names two routes. Remove one.'),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('count-view-route-${ranch.northLoop.id}')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('count-view-route-${ranch.creekRoad.id}')),
        findsOneWidget,
      );
      // A count with two routes has no route of its own: no "Two counts".
      // S07-12 (2026-12-16): the count's part says nothing of it; the
      // season's advice under it names the year's two counts of North Loop
      // (S07-12 AC2), so the finder is the count's part's advice, and the
      // season's is checked beside it.
      expect(
        find.descendant(
          of: viewAdvice,
          matching: find.textContaining('Two counts of'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('season-advice')),
          matching: find.text(
            'Two counts of North Loop on Aug 12. If they are one count, '
            'delete one: each adds its acres.',
          ),
        ),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      await pushTo(tester, AppRoutes.entry(second.entry.id));
      for (final text in [
        'Two counts of North Loop on Aug 12. If they are one count, delete '
            'one: each adds its acres.',
        'Wind 25 mph. TPWD: winds under 20 mph.',
        'Cloud cover 80%. TPWD: under 50%.',
        'This count ran 9 h 40 min. Check the times.',
      ]) {
        expect(adviceText(text), findsOneWidget, reason: text);
      }
      expect(
        lineText(tester, 'count-view-time'),
        '8:00 PM to 5:40 AM (9 h 40 min)',
      );
    });
  });

  group('S07-24: a deleted route offers no "Add visible acres"', () {
    testWidgets('S07-24 AC2: a count whose route was deleted: its Entry '
        'screen shows the acres advice without the button, and "North Loop '
        '(deleted)" opens nothing', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
      );
      await deleteRoute(ranch, ranch.northLoop.id);
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.entry(record.entry.id));
      expect(
        adviceText("Acres per deer needs the route's visible acres."),
        findsOneWidget,
      );
      expect(addVisibleAcres, findsNothing);
      final line = find.byKey(
        ValueKey('count-view-route-${ranch.northLoop.id}'),
      );
      expect(
        find.descendant(
          of: line,
          matching: find.textContaining('North Loop (deleted)'),
        ),
        findsOneWidget,
      );
      expect(tester.widget<InkWell>(line).onTap, isNull);
    });

    testWidgets('S07-24 AC4: a live route without visible acres still '
        'offers "Add visible acres", which opens its "Visible acres"', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.creekRoad.id},
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.entry(record.entry.id));
      await tapShown(tester, addVisibleAcres);
      expect(appBarText('Visible acres'), findsOneWidget);
    });
  });
}
