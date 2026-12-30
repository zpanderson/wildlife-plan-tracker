// S07-7 AC2: the five ways to `/log/new` open the form the census parts'
// map names, because the form is chosen at the route (entry_form_screen
// .dart, census_parts.dart). A test-only map makes "Spotlight counts" open
// the Other survey part; S07-8, S07-10 and S07-11 repeat this with their
// own parts. S07-8 AC1: with the built parts, each opens the count's form.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/count_form_helpers.dart' show countPart, routeText;
import '../../../support/fake_map_surface.dart';
import '../../../support/feature_helpers.dart'
    show FeatureTestApp, gp, openMapTab;
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/schedule_helpers.dart';
import '../../../support/test_app.dart';

/// Two spotlight practices on Dec 10, 2026: one scheduled this month
/// (Dec–Feb), one overdue (Sep–Oct).
Future<(TestApp, String, String, String)> spotlightPlan() async {
  final (app, property, practices) = await scheduleApp(
    practices: [
      censusPractice(
        'Spotlight counts',
        catalogKey: 'spotlight_counts',
        window: TimingWindow(12, 2),
      ),
      censusPractice(
        'Fall spotlight counts',
        catalogKey: 'spotlight_counts',
        window: TimingWindow(9, 10),
      ),
    ],
  );
  return (app, property.id, practices[0].practiceKey, practices[1].practiceKey);
}

/// The Log work form with the Other survey part, for [description].
void expectOtherSurveyFor(String description, {required String path}) {
  expect(appBarText('Log work'), findsOneWidget, reason: path);
  expect(
    find.descendant(
      of: find.byKey(const ValueKey('log-header')),
      matching: find.text(description),
    ),
    findsOneWidget,
    reason: path,
  );
  expect(otherSurveyPart, findsOneWidget, reason: path);
  expect(censusRow, findsNothing, reason: path);
}

/// The Log work form with the count's part (S07-8 AC1), for
/// [description].
void expectCountFor(String description, {required String path}) {
  expect(appBarText('Log work'), findsOneWidget, reason: path);
  expect(
    find.descendant(
      of: find.byKey(const ValueKey('log-header')),
      matching: find.text(description),
    ),
    findsOneWidget,
    reason: path,
  );
  expect(countPart, findsOneWidget, reason: path);
  expect(otherSurveyPart, findsNothing, reason: path);
  expect(censusRow, findsNothing, reason: path);
}

Finder get sheet => find.byType(FeatureSheet);

Finder sheetButton(String label) => find.descendant(
  of: sheet,
  matching: find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  ),
);

void main() {
  testWidgets('S07-7 AC2: "Pick a practice" opens the form the map names', (
    tester,
  ) async {
    useTallScreen(tester);
    final (app, _, _, _) = await spotlightPlan();
    await pumpCensusApp(tester, app, parts: spotlightOpensOtherSurvey);
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
    await tester.pumpAndSettle();
    await tapShown(tester, find.text('Spotlight counts').first);
    expectOtherSurveyFor('Spotlight counts', path: 'Pick a practice');
  });

  testWidgets('S07-7 AC2: Home\'s "Scheduled in December" and "Overdue '
      'practices" rows (S08-10: one list) open the form the map names', (
    tester,
  ) async {
    useTallScreen(tester);
    final (app, _, scheduled, overdue) = await spotlightPlan();
    await pumpCensusApp(tester, app, parts: spotlightOpensOtherSurvey);

    // S08-10 (2026-12-21): Home's one list; its row opens the form.
    await tapShown(tester, find.byKey(ValueKey('practice-$scheduled')));
    expectOtherSurveyFor('Spotlight counts', path: 'Scheduled in');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tapShown(tester, find.byKey(ValueKey('practice-$overdue')));
    expectOtherSurveyFor('Fall spotlight counts', path: 'Overdue practices');
  });

  testWidgets("S07-7 AC2: the Agenda's row opens the form the map names", (
    tester,
  ) async {
    useTallScreen(tester);
    final (app, propertyId, scheduled, _) = await spotlightPlan();
    await pumpCensusApp(tester, app, parts: spotlightOpensOtherSurvey);
    await pushTo(tester, AppRoutes.agenda(propertyId, (year: 2026, month: 12)));
    await tapShown(tester, find.byKey(ValueKey('agenda-2026-12-$scheduled')));
    expectOtherSurveyFor('Spotlight counts', path: 'Agenda');
  });

  testWidgets('S07-7 AC2: a chore notification\'s route as v0.6.0 wrote it '
      'opens the form the map names', (tester) async {
    useTallScreen(tester);
    final (app, propertyId, scheduled, _) = await spotlightPlan();
    await pumpCensusApp(tester, app, parts: spotlightOpensOtherSurvey);
    // `chore_reminders.dart`'s route for a practice chore (S03-3).
    final route = Uri(
      path: '/log/new',
      queryParameters: {
        'propertyId': propertyId,
        'practiceKey': scheduled,
        'date': 'today',
      },
    ).toString();
    app.notifications.tap(
      notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8)),
    );
    await tester.pumpAndSettle();
    expectOtherSurveyFor('Spotlight counts', path: 'chore notification');
  });

  testWidgets('S07-7 AC2: the map sheet\'s "Log work here" on a spotlight '
      'route opens the form the map names, with the route as its place', (
    tester,
  ) async {
    useTallScreen(tester);
    final map = FeatureTestApp();
    final property = await map.property('Home Ranch');
    final (_, practices) = await map.app.addPlan(
      property.id,
      practices: [
        censusPractice('Spotlight counts', catalogKey: 'spotlight_counts'),
      ],
    );
    final route = await map.add(
      property.id,
      'North Loop',
      LineGeometry([gp(30.00, -98.00), gp(30.02, -98.00)]),
      activity: Activity.census,
      practiceKey: practices.single.practiceKey,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...censusOverrides(map.app, parts: spotlightOpensOtherSurvey),
          ...mapOverrides(
            tiles: map.tiles,
            surface: map.surface,
            location: map.location,
          ),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openMapTab(tester);
    map.surface.tapFeature(route.id);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      sheetButton('Log work here'),
      100,
      scrollable: find
          .descendant(of: sheet, matching: find.byType(Scrollable))
          .first,
    );
    await tester.tap(sheetButton('Log work here'));
    await tester.pumpAndSettle();

    expectOtherSurveyFor('Spotlight counts', path: 'Log work here');
    final place = find.byKey(const ValueKey('location-on-map'));
    await tester.ensureVisible(place);
    expect(
      find.descendant(of: place, matching: find.text('North Loop')),
      findsOneWidget,
    );
  });

  group('S07-8 AC1: the five ways to /log/new open the count\'s form', () {
    testWidgets('S07-8 AC1: "Pick a practice"', (tester) async {
      useTallScreen(tester);
      final (app, _, _, _) = await spotlightPlan();
      await pumpCensusApp(tester, app);
      await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
      await tester.pumpAndSettle();
      await tapShown(tester, find.text('Spotlight counts').first);
      expectCountFor('Spotlight counts', path: 'Pick a practice');
    });

    testWidgets('S07-8 AC1: Home\'s "Scheduled in December" and "Overdue '
        'practices" rows', (tester) async {
      useTallScreen(tester);
      final (app, _, scheduled, overdue) = await spotlightPlan();
      await pumpCensusApp(tester, app);
      // S08-10 (2026-12-21): Home's one list; its row opens the form.
      await tapShown(tester, find.byKey(ValueKey('practice-$scheduled')));
      expectCountFor('Spotlight counts', path: 'Scheduled in');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapShown(tester, find.byKey(ValueKey('practice-$overdue')));
      expectCountFor('Fall spotlight counts', path: 'Overdue practices');
    });

    testWidgets("S07-8 AC1: the Agenda's row", (tester) async {
      useTallScreen(tester);
      final (app, propertyId, scheduled, _) = await spotlightPlan();
      await pumpCensusApp(tester, app);
      await pushTo(
        tester,
        AppRoutes.agenda(propertyId, (year: 2026, month: 12)),
      );
      await tapShown(tester, find.byKey(ValueKey('agenda-2026-12-$scheduled')));
      expectCountFor('Spotlight counts', path: 'Agenda');
    });

    testWidgets("S07-8 AC1: a chore notification's route as v0.6.0 wrote it", (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, propertyId, scheduled, _) = await spotlightPlan();
      await pumpCensusApp(tester, app);
      final route = Uri(
        path: '/log/new',
        queryParameters: {
          'propertyId': propertyId,
          'practiceKey': scheduled,
          'date': 'today',
        },
      ).toString();
      app.notifications.tap(
        notificationPayload(
          route: route,
          fireAt: DateTime.utc(2026, 12, 10, 8),
        ),
      );
      await tester.pumpAndSettle();
      expectCountFor('Spotlight counts', path: 'chore notification');
    });

    testWidgets('S07-8 AC1: the map sheet\'s "Log work here" on a spotlight '
        'route, with the route as its "Route"', (tester) async {
      useTallScreen(tester);
      final map = FeatureTestApp();
      final property = await map.property('Home Ranch');
      final (_, practices) = await map.app.addPlan(
        property.id,
        practices: [
          censusPractice('Spotlight counts', catalogKey: 'spotlight_counts'),
        ],
      );
      final route = await map.add(
        property.id,
        'North Loop',
        LineGeometry([gp(30.00, -98.00), gp(30.02, -98.00)]),
        activity: Activity.census,
        practiceKey: practices.single.practiceKey,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...censusOverrides(map.app),
            ...mapOverrides(
              tiles: map.tiles,
              surface: map.surface,
              location: map.location,
            ),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openMapTab(tester);
      map.surface.tapFeature(route.id);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        sheetButton('Log work here'),
        100,
        scrollable: find
            .descendant(of: sheet, matching: find.byType(Scrollable))
            .first,
      );
      await tester.tap(sheetButton('Log work here'));
      await tester.pumpAndSettle();

      expectCountFor('Spotlight counts', path: 'Log work here');
      expect(
        routeText(tester),
        allOf(startsWith('North Loop · '), endsWith(' · No visible acres')),
      );
    });

    testWidgets('S07-8 AC1: the row on a plain census entry now offers '
        '"Spotlight count" too', (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await censusApp();
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      await tapShown(tester, censusRow);
      final options = [
        for (final tile in tester.widgetList<ListTile>(
          find.descendant(of: kindChoice, matching: find.byType(ListTile)),
        ))
          (tile.title! as Text).data,
      ];
      // S07-10 (2026-12-14, at the merge): "Observation" is built too.
      // S07-11 (2026-12-15): and "Harvest record".
      // S17-5 (2026-12-29): and "Nest box check".
      expect(options, [
        'Spotlight count',
        'Observation',
        'Other survey',
        'Harvest record',
        'Nest box check',
      ]);
      await tester.tap(kindOption(CensusKind.count));
      await tester.pumpAndSettle();
      expect(countPart, findsOneWidget);
      expect(censusRow, findsNothing);
    });
  });
}
