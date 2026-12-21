// S07-10: the observation's part of the Log work form (observation_part
// .dart): the five ways to `/log/new` with "Incidental observations",
// "Observed from" and its proposal from the entry's features
// (entry_form_screen.dart's features for the part), a stored word this
// build doesn't know, and the proposals of unplanned work.
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart'
    show PhotoSection;
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/discard_helpers.dart';
import '../../../support/fake_map_surface.dart';
import '../../../support/feature_helpers.dart'
    show FeatureTestApp, gp, openMapTab;
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/schedule_helpers.dart';
import '../../../support/test_app.dart';
import '../../../support/test_dates.dart' show localMoment;

/// The observation's part.
Finder get observationPart =>
    find.byKey(const ValueKey('census-part-observation'));

/// "Observed from"'s chip for [word].
Finder placeChip(String word) => find.byKey(ValueKey('observed-from-$word'));

/// The word of the "Observed from" chip selected, or null with none.
String? selectedPlace(WidgetTester tester) {
  final selected = [
    for (final word in ObservedFromWords.all)
      if (tester.widget<ChoiceChip>(placeChip(word)).selected) word,
  ];
  expect(selected.length, lessThanOrEqualTo(1));
  return selected.isEmpty ? null : selected.single;
}

/// The observation plan's practices, in order:
/// 0. Incidental observations (`incidental_observations`, each)
/// 1. Camera survey (Census, typed by hand)
List<PracticeFields> observationPractices() => [
  censusPractice(
    'Incidental observations',
    catalogKey: 'incidental_observations',
  ),
  censusPractice('Camera survey'),
];

/// A map feature of [type] named [name] on [propertyId], written as the
/// map's repository writes it.
Future<StoredMapFeature> addFeature(
  TestApp app,
  String propertyId,
  String name,
  MapFeatureType type, {
  Geometry? geometry,
}) =>
    MapFeatureRepository(
      app.db,
      clock: app.clock,
      currentUserId: () async => 'local:test-user',
    ).add(
      propertyId,
      MapFeatureFields(
        type: type,
        name: name,
        geometry: toGeoJson(
          geometry ??
              switch (type.kind) {
                GeometryKind.point => PointGeometry(gp(30.01, -98.01)),
                GeometryKind.line => LineGeometry([
                  gp(30.00, -98.00),
                  gp(30.02, -98.00),
                ]),
                GeometryKind.area => AreaGeometry.ring([
                  gp(30.00, -98.00),
                  gp(30.00, -98.01),
                  gp(30.01, -98.01),
                  gp(30.00, -98.00),
                ]),
              },
        ),
      ),
    );

/// The entries' links to map features, as the app writes them.
EntryFeatureRepository linksOf(TestApp app) => EntryFeatureRepository(
  app.db,
  clock: app.clock,
  currentUserId: () async => 'local:test-user',
);

/// Logs an observation from [observedFrom] on [date] with [counts], under
/// [practice], linked to [featureIds], through the census write path.
Future<CensusRecord> logObservation(
  TestApp app,
  String propertyId, {
  required PlannedPractice practice,
  DateTime? date,
  String? observedFrom,
  Map<CountKey, int> counts = const {},
  Iterable<String> featureIds = const [],
}) {
  app.now = app.now.add(const Duration(seconds: 1));
  return censusServiceOf(app).add(
    EntryFields(
      propertyId: propertyId,
      practiceKey: practice.practiceKey,
      activity: Activity.census,
      startDate: date ?? DateTime.utc(2026, 8, 3),
      amount: 1,
      unit: PracticeUnit.each,
      performedBy: 'Ana',
    ),
    SurveyFields(method: CensusMethods.incidental, observedFrom: observedFrom),
    counts: counts,
    featureIds: featureIds,
  );
}

/// Chooses exactly [features] in "Location on map".
Future<void> chooseLocations(
  WidgetTester tester,
  List<StoredMapFeature> features,
) async {
  await tapShown(tester, find.byKey(const ValueKey('location-on-map')));
  await tester.tap(find.text('Clear all'));
  await tester.pumpAndSettle();
  for (final feature in features) {
    final box = find.byKey(ValueKey('picker-feature-${feature.id}'));
    await tester.ensureVisible(box);
    await tester.pumpAndSettle();
    await tester.tap(box);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('Done'));
  await tester.pumpAndSettle();
}

/// The Log work form with the observation's part, for [description].
void expectObservationFor(String description, {required String path}) {
  expect(appBarText('Log work'), findsOneWidget, reason: path);
  expect(
    find.descendant(
      of: find.byKey(const ValueKey('log-header')),
      matching: find.text(description),
    ),
    findsOneWidget,
    reason: path,
  );
  expect(observationPart, findsOneWidget, reason: path);
  expect(otherSurveyPart, findsNothing, reason: path);
  expect(censusRow, findsNothing, reason: path);
}

/// Two observation practices on Dec 10, 2026: one scheduled this month
/// (Dec–Feb), one overdue (Sep–Oct).
Future<(TestApp, String, String, String)> observationSchedule() async {
  final (app, property, practices) = await scheduleApp(
    practices: [
      censusPractice(
        'Incidental observations',
        catalogKey: 'incidental_observations',
        window: TimingWindow(12, 2),
      ),
      censusPractice(
        'Fall observations',
        catalogKey: 'incidental_observations',
        window: TimingWindow(9, 10),
      ),
    ],
  );
  return (app, property.id, practices[0].practiceKey, practices[1].practiceKey);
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
  group('S07-10 AC1: the five ways to /log/new open the observation', () {
    testWidgets('S07-10 AC1: "Pick a practice" opens the observation\'s form', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, _, _) = await observationSchedule();
      await pumpCensusApp(tester, app);
      await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
      await tester.pumpAndSettle();
      await tapShown(tester, find.text('Incidental observations').first);
      expectObservationFor('Incidental observations', path: 'Pick a practice');
    });

    testWidgets('S07-10 AC1: Home\'s "Scheduled in December" and "Overdue '
        'practices" rows (S08-10: one list) open the observation\'s form', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, scheduled, overdue) = await observationSchedule();
      await pumpCensusApp(tester, app);

      // S08-10 (2026-12-21): Home's one list; its row opens the form.
      await tapShown(tester, find.byKey(ValueKey('practice-$scheduled')));
      expectObservationFor('Incidental observations', path: 'Scheduled in');
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tapShown(tester, find.byKey(ValueKey('practice-$overdue')));
      expectObservationFor('Fall observations', path: 'Overdue practices');
    });

    testWidgets("S07-10 AC1: the Agenda's row opens the observation's form", (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, propertyId, scheduled, _) = await observationSchedule();
      await pumpCensusApp(tester, app);
      await pushTo(
        tester,
        AppRoutes.agenda(propertyId, (year: 2026, month: 12)),
      );
      await tapShown(tester, find.byKey(ValueKey('agenda-2026-12-$scheduled')));
      expectObservationFor('Incidental observations', path: 'Agenda');
    });

    testWidgets('S07-10 AC1: a chore notification\'s route as v0.6.0 wrote it '
        'opens the observation\'s form', (tester) async {
      useTallScreen(tester);
      final (app, propertyId, scheduled, _) = await observationSchedule();
      await pumpCensusApp(tester, app);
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
        notificationPayload(
          route: route,
          fireAt: DateTime.utc(2026, 12, 10, 8),
        ),
      );
      await tester.pumpAndSettle();
      expectObservationFor(
        'Incidental observations',
        path: 'chore notification',
      );
    });

    testWidgets('S07-10 AC1, AC3: the map sheet\'s "Log work here" on a stand '
        'opens the observation\'s form with the stand as its place, and '
        '"Observed from" proposed "Blind"', (tester) async {
      useTallScreen(tester);
      final map = FeatureTestApp();
      final property = await map.property('Home Ranch');
      final (_, practices) = await map.app.addPlan(
        property.id,
        practices: observationPractices(),
      );
      final stand = await map.add(
        property.id,
        'Stand 3',
        PointGeometry(gp(30.01, -98.01)),
        type: MapFeatureType.blindOrStand,
        activity: Activity.census,
        practiceKey: practices[0].practiceKey,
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
      map.surface.tapFeature(stand.id);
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

      expectObservationFor('Incidental observations', path: 'Log work here');
      final place = find.byKey(const ValueKey('location-on-map'));
      await tester.ensureVisible(place);
      expect(
        find.descendant(of: place, matching: find.text('Stand 3')),
        findsOneWidget,
      );
      expect(selectedPlace(tester), ObservedFromWords.blind);
    });

    testWidgets('S07-10 AC1: the row now offers "Observation", which adds the '
        "observation's part", (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp(
        practices: observationPractices(),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logPractice(practices[1].practiceKey));
      await tapShown(tester, censusRow);
      expect(kindOption(CensusKind.observation), findsOneWidget);
      await tester.tap(kindOption(CensusKind.observation));
      await tester.pumpAndSettle();
      expect(observationPart, findsOneWidget);
      expect(censusRow, findsNothing);
    });
  });

  group("S07-10 AC2: the observation's form", () {
    testWidgets('S07-10 AC2: it shows the date (today), "Observed from" with '
        'its five places, "Location on map", the counts table, "Observers", '
        'notes and photos', (tester) async {
      useTallScreen(tester);
      // QA round 6 (2026-12-16, observation 23): the clock at 3 PM local
      // time, so today is Nov 28 in every zone (the default clock, 3 PM
      // UTC, is Nov 29 in Australia/Sydney).
      final (app, _, practices) = await censusApp(
        practices: observationPractices(),
        now: localMoment(2026, 11, 28),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logPractice(practices[0].practiceKey));

      expect(observationPart, findsOneWidget);
      // The date: today (Nov 28, 2026), one "Date", no "Date range".
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('date-Date')),
          matching: find.text('Nov 28, 2026'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('date-range-toggle')), findsNothing);
      expect(
        find.descendant(
          of: observationPart,
          matching: find.text('Observed from'),
        ),
        findsOneWidget,
      );
      expect(
        [
          for (final word in ObservedFromWords.all)
            ((tester.widget<ChoiceChip>(placeChip(word)).label as Text).data),
        ],
        ['Feeder', 'Food plot', 'Blind', 'Vehicle', 'Other'],
      );
      expect(selectedPlace(tester), isNull);
      expect(find.byKey(const ValueKey('location-on-map')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('location-on-map')),
          matching: find.text('Location on map'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: observationPart,
          matching: find.byKey(const ValueKey('counts-table')),
        ),
        findsOneWidget,
      );
      expect(find.text('Counts'), findsOneWidget);
      expect(find.text('Count another species'), findsOneWidget);
      expect(field('Observers'), findsOneWidget);
      expect(field('Notes'), findsOneWidget);
      expect(find.byKey(const ValueKey('photo-section')), findsOneWidget);
      // No survey name: that is another survey's.
      expect(surveyNameField, findsNothing);
    });

    testWidgets('S07-10 AC2: Save writes the entry with its features, and an '
        'incidental survey with its place and counts', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
      );
      final pasture = await addFeature(
        app,
        property.id,
        'East pasture',
        MapFeatureType.pasture,
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logPractice(practices[0].practiceKey));
      await tapShown(tester, placeChip(ObservedFromWords.vehicle));
      await chooseLocations(tester, [pasture]);
      await countSpecies(tester, 'white_tailed_deer');
      await enterCount(tester, deerBucks, '2');
      await enterCount(tester, deerDoes, '5');
      await enterCount(tester, deerFawns, '3');
      await tester.enterText(field('Observers'), 'Ana');
      await tapSave(tester);

      expect(observationPart, findsNothing);
      final entry = (await liveEntries(app)).single;
      expect(entry.practiceKey, practices[0].practiceKey);
      expect(entry.activity, Activity.census);
      expect(entry.performedBy, 'Ana');
      expect(entry.amount, 1);
      expect(await linksOf(app).featureIdsFor(entry.id), [pasture.id]);
      final survey = (await surveysOf(app, entry.id)).single;
      expect(survey.method, CensusMethods.incidental);
      expect(survey.observedFrom, ObservedFromWords.vehicle);
      expect(survey.methodName, isNull);
      expect(await countsOf(app, survey.id), {
        deerBucks: 2,
        deerDoes: 5,
        deerFawns: 3,
      });
    });

    testWidgets('S07-10 AC2: "Edit entry" opens the observation with its '
        'place and counts; a changed place is a change, and Save writes it', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
      );
      final record = await logObservation(
        app,
        property.id,
        practice: practices[0],
        observedFrom: ObservedFromWords.feeder,
        counts: {deerDoes: 4},
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(observationPart, findsOneWidget);
      expect(selectedPlace(tester), ObservedFromWords.feeder);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);

      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await tapShown(tester, placeChip(ObservedFromWords.foodPlot));
      expect(selectedPlace(tester), ObservedFromWords.foodPlot);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      // Tapping the selected chip leaves none: not recorded.
      await tapShown(tester, placeChip(ObservedFromWords.foodPlot));
      expect(selectedPlace(tester), isNull);
      await tapShown(tester, placeChip(ObservedFromWords.foodPlot));
      await tapSave(tester);

      final survey = (await surveysOf(app, record.entry.id)).single;
      expect(survey.observedFrom, ObservedFromWords.foodPlot);
      expect(await countsOf(app, survey.id), {deerDoes: 4});
    });
  });

  group("D07-4: an observation's Save keeps another writer's link", () {
    testWidgets('D07-4 (S07-8 AC3, D41): a link another writer adds while '
        '"Edit entry" of an observation is open stays when its counts and '
        'notes are saved; a link the user removes goes', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
      );
      final feeder = await addFeature(
        app,
        property.id,
        'North feeder',
        MapFeatureType.feeder,
      );
      final plot = await addFeature(
        app,
        property.id,
        'South plot',
        MapFeatureType.foodPlot,
      );
      final blind = await addFeature(
        app,
        property.id,
        'Blind 2',
        MapFeatureType.blindOrStand,
      );
      final record = await logObservation(
        app,
        property.id,
        practice: practices[0],
        observedFrom: ObservedFromWords.feeder,
        counts: {deerDoes: 4},
        featureIds: [feeder.id, plot.id],
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(observationPart, findsOneWidget);
      // Another writer (a later sync, say) links the blind.
      await settle(
        tester,
        EntryFeatureRepository(
          app.db,
          clock: app.clock,
          currentUserId: () async => 'other-user',
        ).setFeatures(record.entry.id, {feeder.id, plot.id, blind.id}),
      );
      await tester.pumpAndSettle();
      // The user takes the food plot off and changes the notes.
      await chooseLocations(tester, [feeder]);
      await tester.enterText(
        find.descendant(
          of: find.widgetWithText(TextFormField, 'Notes'),
          matching: find.byType(EditableText),
        ),
        'Seen at dusk',
      );
      await tapSave(tester);

      expect((await linksOf(app).featureIdsFor(record.entry.id)).toSet(), {
        feeder.id,
        blind.id,
      });
      final survey = (await surveysOf(app, record.entry.id)).single;
      expect(await countsOf(app, survey.id), {deerDoes: 4});
    });
  });

  group('S07-29: "Location on map" under "Observed from"', () {
    /// The tops of the observation form's fields, in the order expected.
    List<double> tops(WidgetTester tester) => [
      for (final finder in [
        find.descendant(
          of: observationPart,
          matching: find.text('Observed from'),
        ),
        find.byKey(const ValueKey('location-on-map')),
        find.byKey(const ValueKey('counts-table')),
        find.byKey(const ValueKey('date-Date')),
        field('Observers'),
        field('Notes'),
        find.byType(PhotoSection),
      ])
        topOf(tester, finder),
    ];

    testWidgets('S07-29 AC1, AC2: a new observation and its "Edit entry" '
        'show "Location on map" directly under "Observed from", the other '
        'fields in their order; a feeder picked there still proposes '
        '"Feeder"', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
        now: localMoment(2026, 11, 28),
      );
      final feeder = await addFeature(
        app,
        property.id,
        'North feeder',
        MapFeatureType.feeder,
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logPractice(practices[0].practiceKey));
      final opened = tops(tester);
      expect(opened, orderedEquals([...opened]..sort()));
      // Directly under: nothing of the form between the two.
      final chips = find.byKey(
        ValueKey('observed-from-${ObservedFromWords.other}'),
      );
      expect(
        topOf(tester, find.byKey(const ValueKey('location-on-map'))) -
            tester.getBottomLeft(chips).dy,
        lessThan(40),
      );

      await chooseLocations(tester, [feeder]);
      expect(selectedPlace(tester), ObservedFromWords.feeder);
      await tapSave(tester);
      final entry = (await liveEntries(app)).single;
      expect(
        (await surveysOf(app, entry.id)).single.observedFrom,
        ObservedFromWords.feeder,
      );

      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(observationPart, findsOneWidget);
      final edited = tops(tester);
      expect(edited, orderedEquals([...edited]..sort()));
    });
  });

  group('S07-10 AC3: "Observed from" proposed from a linked feature', () {
    for (final (type, word, place, label) in [
      (MapFeatureType.feeder, ObservedFromWords.feeder, 'a feeder', 'Feeder'),
      (
        MapFeatureType.foodPlot,
        ObservedFromWords.foodPlot,
        'a food plot',
        'Food plot',
      ),
      (
        MapFeatureType.blindOrStand,
        ObservedFromWords.blind,
        'a blind or stand',
        'Blind',
      ),
    ]) {
      testWidgets('S07-10 AC3: the form opened at $place proposes '
          '"$label", which '
          'is saved', (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await censusApp(
          practices: observationPractices(),
        );
        final feature = await addFeature(app, property.id, 'Place 1', type);
        await pumpCensusApp(tester, app);
        await pushTo(
          tester,
          AppRoutes.logPractice(
            practices[0].practiceKey,
            mapFeatureId: feature.id,
          ),
        );
        expect(selectedPlace(tester), word);
        await tapSave(tester);
        final entry = (await liveEntries(app)).single;
        expect((await surveysOf(app, entry.id)).single.observedFrom, word);
      });
    }

    testWidgets('S07-10 AC3: a feature chosen in "Location on map" proposes '
        'it once: choosing another place later doesn\'t change it', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
      );
      final plot = await addFeature(
        app,
        property.id,
        'North plot',
        MapFeatureType.foodPlot,
      );
      final feeder = await addFeature(
        app,
        property.id,
        'Feeder 1',
        MapFeatureType.feeder,
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logPractice(practices[0].practiceKey));
      expect(selectedPlace(tester), isNull);

      await chooseLocations(tester, [plot]);
      expect(selectedPlace(tester), ObservedFromWords.foodPlot);
      await chooseLocations(tester, [feeder]);
      expect(selectedPlace(tester), ObservedFromWords.foodPlot);
      await chooseLocations(tester, []);
      expect(selectedPlace(tester), ObservedFromWords.foodPlot);
    });

    testWidgets("S07-10 AC3: the user's choice stays: a feature chosen after "
        'it proposes nothing, and the choice is saved', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
      );
      final feeder = await addFeature(
        app,
        property.id,
        'Feeder 1',
        MapFeatureType.feeder,
      );
      final stand = await addFeature(
        app,
        property.id,
        'Stand 3',
        MapFeatureType.blindOrStand,
      );
      await pumpCensusApp(tester, app);
      await pushTo(
        tester,
        AppRoutes.logPractice(
          practices[0].practiceKey,
          mapFeatureId: feeder.id,
        ),
      );
      expect(selectedPlace(tester), ObservedFromWords.feeder);
      await tapShown(tester, placeChip(ObservedFromWords.vehicle));
      expect(selectedPlace(tester), ObservedFromWords.vehicle);
      await chooseLocations(tester, [stand]);
      expect(selectedPlace(tester), ObservedFromWords.vehicle);

      await tapSave(tester);
      final entry = (await liveEntries(app)).single;
      expect(
        (await surveysOf(app, entry.id)).single.observedFrom,
        ObservedFromWords.vehicle,
      );
    });

    testWidgets('S07-10 AC3: a place cleared by the user isn\'t proposed '
        'again', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
      );
      final feeder = await addFeature(
        app,
        property.id,
        'Feeder 1',
        MapFeatureType.feeder,
      );
      final plot = await addFeature(
        app,
        property.id,
        'North plot',
        MapFeatureType.foodPlot,
      );
      await pumpCensusApp(tester, app);
      await pushTo(
        tester,
        AppRoutes.logPractice(
          practices[0].practiceKey,
          mapFeatureId: feeder.id,
        ),
      );
      await tapShown(tester, placeChip(ObservedFromWords.feeder));
      expect(selectedPlace(tester), isNull);
      await chooseLocations(tester, [plot]);
      expect(selectedPlace(tester), isNull);
      await tapSave(tester);
      final entry = (await liveEntries(app)).single;
      expect((await surveysOf(app, entry.id)).single.observedFrom, isNull);
    });

    testWidgets('S07-10 AC3: a feature of another type, or features naming '
        'two places, propose nothing', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
      );
      final water = await addFeature(
        app,
        property.id,
        'Trough',
        MapFeatureType.waterSource,
      );
      final feeder = await addFeature(
        app,
        property.id,
        'Feeder 1',
        MapFeatureType.feeder,
      );
      final stand = await addFeature(
        app,
        property.id,
        'Stand 3',
        MapFeatureType.blindOrStand,
      );
      await pumpCensusApp(tester, app);
      await pushTo(
        tester,
        AppRoutes.logPractice(practices[0].practiceKey, mapFeatureId: water.id),
      );
      expect(selectedPlace(tester), isNull);
      await chooseLocations(tester, [feeder, stand]);
      expect(selectedPlace(tester), isNull);
      // Then one of them alone: the first proposal.
      await chooseLocations(tester, [stand]);
      expect(selectedPlace(tester), ObservedFromWords.blind);
    });

    testWidgets('S07-10 AC3: the proposal is not a change: leaving asks '
        'nothing', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
      );
      final feeder = await addFeature(
        app,
        property.id,
        'Feeder 1',
        MapFeatureType.feeder,
      );
      await pumpCensusApp(tester, app);
      await pushTo(
        tester,
        AppRoutes.logPractice(
          practices[0].practiceKey,
          mapFeatureId: feeder.id,
        ),
      );
      expect(selectedPlace(tester), ObservedFromWords.feeder);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(observationPart, findsNothing);
      expect(await liveEntries(app), isEmpty);
    });

    testWidgets('S07-10 AC3: "Edit entry" of a saved observation proposes '
        'nothing: its place is as stored', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
      );
      final feeder = await addFeature(
        app,
        property.id,
        'Feeder 1',
        MapFeatureType.feeder,
      );
      final record = await logObservation(
        app,
        property.id,
        practice: practices[0],
        featureIds: [feeder.id],
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(observationPart, findsOneWidget);
      expect(selectedPlace(tester), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
    });

    testWidgets('S07-10 AC3: the row on a saved plain entry at a feeder adds '
        'an observation proposed "Feeder"', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
      );
      final feeder = await addFeature(
        app,
        property.id,
        'Feeder 1',
        MapFeatureType.feeder,
      );
      app.now = app.now.add(const Duration(seconds: 1));
      final entry = await app.entries.add(
        EntryFields(
          propertyId: property.id,
          practiceKey: practices[1].practiceKey,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 8, 12),
        ),
      );
      await linksOf(app).setFeatures(entry.id, [feeder.id]);
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.observation));
      await tester.pumpAndSettle();
      expect(selectedPlace(tester), ObservedFromWords.feeder);
      await tapSave(tester);
      final survey = (await surveysOf(app, entry.id)).single;
      expect(survey.method, CensusMethods.incidental);
      expect(survey.observedFrom, ObservedFromWords.feeder);
    });
  });

  group("S07-10 AC4: a stored word this build doesn't know", () {
    testWidgets('S07-10 AC4: reads as not recorded in the form, and a Save '
        "that doesn't change it leaves it as stored", (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
      );
      final record = await logObservation(
        app,
        property.id,
        practice: practices[0],
        observedFrom: 'treeStand',
        counts: {deerBucks: 1},
      );
      final stored = (await surveysOf(app, record.entry.id)).single;
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(selectedPlace(tester), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);

      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await tester.enterText(field('Notes'), 'Two bucks sparring');
      await enterCount(tester, deerBucks, '2');
      await tapSave(tester);
      final survey = (await surveysOf(app, record.entry.id)).single;
      expect(survey.observedFrom, 'treeStand');
      // The survey row isn't written: nothing of its own changed (D41).
      expect(survey.updatedAt, stored.updatedAt);
      expect(await countsOf(app, survey.id), {deerBucks: 2});
      expect((await liveEntries(app)).single.notes, 'Two bucks sparring');
    });

    testWidgets('S07-10 AC4: a place chosen replaces the stored word', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: observationPractices(),
      );
      final record = await logObservation(
        app,
        property.id,
        practice: practices[0],
        observedFrom: 'treeStand',
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await tapShown(tester, placeChip(ObservedFromWords.blind));
      await tapSave(tester);
      expect(
        (await surveysOf(app, record.entry.id)).single.observedFrom,
        ObservedFromWords.blind,
      );
    });
  });

  group('S07-10 AC5: unplanned census work saved as an observation', () {
    testWidgets('S07-10 AC5: "What was done" is proposed "Incidental '
        'observation" when empty, and kept when typed', (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await censusApp(practices: observationPractices());
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.observation));
      await tester.pumpAndSettle();
      expect(observationPart, findsOneWidget);
      expect(_textOf(tester, 'What was done'), 'Incidental observation');
      await tapSave(tester);
      final entry = (await liveEntries(app)).single;
      expect(entry.practiceKey, isNull);
      expect(entry.description, 'Incidental observation');
      expect(
        (await surveysOf(app, entry.id)).single.method,
        CensusMethods.incidental,
      );

      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      await tester.enterText(field('What was done'), 'Deer at the tank');
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.observation));
      await tester.pumpAndSettle();
      expect(_textOf(tester, 'What was done'), 'Deer at the tank');
    });

    testWidgets('S07-10 AC5: "Counts as" is proposed 1 for a practice counted '
        '"each"', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp(
        practices: observationPractices(),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logPractice(practices[0].practiceKey));
      await tapShown(tester, moreDetails);
      expect(_textOf(tester, 'Counts as'), '1');
      await tapSave(tester);
      expect((await liveEntries(app)).single.amount, 1);
    });

    testWidgets('S07-10 AC5: "Counts as" is left blank for a practice counted '
        'in another unit', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp(
        practices: [
          censusPractice(
            'Incidental observations',
            catalogKey: 'incidental_observations',
            unit: PracticeUnit.hours,
          ),
        ],
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logPractice(practices[0].practiceKey));
      expect(observationPart, findsOneWidget);
      await tapShown(tester, moreDetails);
      expect(_textOf(tester, 'Counts as'), '');
    });
  });
}

/// The text of the text form field labeled [label].
String _textOf(WidgetTester tester, String label) => tester
    .widget<EditableText>(
      find.descendant(of: field(label), matching: find.byType(EditableText)),
    )
    .controller
    .text;
