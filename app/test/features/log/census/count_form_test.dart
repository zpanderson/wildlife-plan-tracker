// S07-8: the count's form. The count's part of the Log work form
// (count_part.dart), its "Route" and picker (route_field.dart), its times
// (count_times.dart) and weather (weather_fields.dart), and what the Log
// work form gives it (entry_form_screen.dart's CensusFormHost). S07-9 AC1
// and AC12: "Start counting" on the count's form, and the banner on a new
// count's form.
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart'
    show censusYearOf;
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart'
    show LoggedFix;
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/features/home/home_screen.dart';
import 'package:wildlife_plan_tracker/features/log/census/counts_table.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entry_screen.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/count_form_helpers.dart';
import '../../../support/discard_helpers.dart';
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/route_visibility_helpers.dart' show routeLine;
import '../../../support/schedule_helpers.dart' show pushTo;
import '../../../support/species_helpers.dart'
    show expectNoClippedText, useNarrowLargeText;
import '../../../support/tally_helpers.dart';
import '../../../support/test_app.dart';
import '../../../support/test_dates.dart';

/// The text of the text form field labeled [label].
String textOf(WidgetTester tester, String label) => tester
    .widget<EditableText>(
      find.descendant(of: field(label), matching: find.byType(EditableText)),
    )
    .controller
    .text;

/// The text of the text form field [finder].
String fieldText(WidgetTester tester, Finder finder) => tester
    .widget<EditableText>(
      find.descendant(of: finder, matching: find.byType(EditableText)),
    )
    .controller
    .text;

/// The error under the text form field [finder], or null.
String? errorOf(WidgetTester tester, Finder finder) => tester
    .widget<InputDecorator>(
      find.descendant(of: finder, matching: find.byType(InputDecorator)),
    )
    .decoration
    .errorText;

/// The top of [finder] on screen.
double topOf(WidgetTester tester, Finder finder) =>
    tester.getTopLeft(finder).dy;

/// Opens Log work for [practice].
Future<void> openPractice(WidgetTester tester, PlannedPractice practice) =>
    pushTo(tester, AppRoutes.logPractice(practice.practiceKey));

/// The single live survey of the newest live entry.
Future<(LogEntry, CensusSurvey)> newestCount(CountRanch ranch) async {
  final entry = (await liveEntries(ranch.app)).last;
  final survey = (await surveysOf(ranch.app, entry.id)).single;
  return (entry, survey);
}

/// The routes' measurements, with route [slow]'s never arriving.
class _SlowRoute extends RouteVisibilityRepository {
  _SlowRoute(CountRanch ranch, {required this.slow})
    : super(
        ranch.db,
        clock: ranch.app.clock,
        currentUserId: () async => 'local:test-user',
      );

  final String slow;
  final _never = StreamController<List<RouteVisibilityInfo>>();

  @override
  Stream<List<RouteVisibilityInfo>> watchMeasurementsFor(String featureId) =>
      featureId == slow ? _never.stream : super.watchMeasurementsFor(featureId);
}

void main() {
  group('S07-8 AC2: a new count\'s form', () {
    testWidgets('S07-8 AC2: the date (today), the route (the last count\'s) '
        'and the observers (the last count\'s) come first, filled in; then '
        "TPWD's two counting rules; then the counts table, the times, the "
        'weather and "More details"', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.creekRoad.id},
        observers: 'Older crew',
      );
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {ranch.northLoop.id, ranch.feeder.id},
        observers: 'Ana and Ben',
      );
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);

      expect(countPart, findsOneWidget);
      expect(censusRow, findsNothing);
      expect(textOf(tester, 'Date'), 'Nov 28, 2026');
      expect(
        routeText(tester),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
      expect(textOf(tester, 'Observers'), 'Ana and Ben');
      expect(
        find.text(
          'TPWD: count a group as Unidentified unless every deer in it can '
          'be identified.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          "TPWD: don't count deer more than 250 yards from the vehicle.",
        ),
        findsOneWidget,
      );
      // 2026-12-21 (S08-5, C2): "Start counting" right under the route;
      // the weather, then TPWD's rules, folded after the times.
      final order = [
        find.byKey(const ValueKey('date-Date')),
        routeField,
        startCountingButton,
        field('Observers'),
        find.byKey(const ValueKey('counts-table')),
        startTimeField,
        endTimeField,
        find.byKey(const ValueKey('count-weather')),
        find.byKey(const ValueKey('count-rules')),
        moreDetails,
      ];
      for (var i = 1; i < order.length; i++) {
        expect(
          topOf(tester, order[i]),
          greaterThan(topOf(tester, order[i - 1])),
          reason: '${order[i]} after ${order[i - 1]}',
        );
      }
      // Nothing else is filled in.
      expect(timeText(tester, startTimeField), '');
      expect(timeText(tester, endTimeField), '');
      expect(fieldText(tester, temperatureField), '');
      expect(fieldText(tester, windField), '');
      expect(fieldText(tester, cloudField), '');
      expect(fieldText(tester, weatherNotesField), '');
      // Proposals aren't changes: leaving asks nothing (D42).
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(countPart, findsNothing);
    });

    testWidgets('S07-8 AC2: "Log work here" on a line names the route; on a '
        "point, the last count's route joins it", (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {ranch.northLoop.id},
        observers: 'Ana',
      );
      await ranch.pump(tester);
      await pushTo(
        tester,
        AppRoutes.logPractice(
          ranch.spotlight.practiceKey,
          mapFeatureId: ranch.creekRoad.id,
        ),
      );
      expect(routeText(tester), startsWith('Creek Road · '));
      expect(routeText(tester), endsWith(' miles · No visible acres'));
      await tester.pageBack();
      await tester.pumpAndSettle();

      await pushTo(
        tester,
        AppRoutes.logPractice(
          ranch.spotlight.practiceKey,
          mapFeatureId: ranch.feeder.id,
        ),
      );
      expect(
        routeText(tester),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
      await tapSave(tester);
      final (entry, _) = await newestCount(ranch);
      expect(await linksOf(ranch, entry.id), {
        ranch.feeder.id,
        ranch.northLoop.id,
      });
    });

    testWidgets('S07-8 AC2: with nothing to propose, the route and the '
        'observers are empty', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      expect(routeText(tester), 'No route');
      expect(textOf(tester, 'Observers'), '');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
    });

    testWidgets('S07-8 AC2: the form keeps what it opened with: a count '
        'saved meanwhile (another way in, or the form\'s own Save) never '
        'takes it away to load again', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {ranch.northLoop.id},
        observers: 'Ana',
      );
      // Creek Road's measurements never arrive, so a form that loaded its
      // proposals again would wait for them.
      await ranch.pump(
        tester,
        extra: [
          routeVisibilityRepositoryProvider.overrideWithValue(
            _SlowRoute(ranch, slow: ranch.creekRoad.id),
          ),
        ],
      );
      await openPractice(tester, ranch.spotlight);
      await typeInto(tester, field('Observers'), 'Zed');
      // A count on another route lands while the form is open.
      await settle(
        tester,
        ranch.logCount(
          date: DateTime.utc(2026, 8, 21),
          featureIds: {ranch.creekRoad.id},
          observers: 'Other phone',
        ),
      );
      await tester.pumpAndSettle();
      expect(countPart, findsOneWidget);
      expect(textOf(tester, 'Observers'), 'Zed');
      expect(
        routeText(tester),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
    });

    testWidgets("S07-8 AC2: the last count's route isn't proposed when it "
        "isn't on the map on the count's date", (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {ranch.ranchRoad.id},
        observers: 'Ana',
      );
      // Ranch Road is off the map from Nov 1 ("No longer there").
      await ranch.map.rawPlacement(
        'off-road',
        ranch.property.id,
        ranch.ranchRoad.id,
        from: '2026-11-01',
      );
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      expect(routeText(tester), 'No route');
      expect(textOf(tester, 'Observers'), 'Ana');
    });
  });

  group('D07-5: a line already on the form is the route', () {
    testWidgets('D07-5 (S07-8 AC2): unplanned census work with the road '
        '"Ranch Road" in "Location on map" before the row adds a count: the '
        "road is the route, the last count's route doesn't join it, and Save "
        'links the road alone', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {ranch.northLoop.id},
        observers: 'Ana and Ben',
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      await tapShown(tester, find.byKey(const ValueKey('location-on-map')));
      await tester.tap(
        find.byKey(ValueKey('picker-feature-${ranch.ranchRoad.id}')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.count));
      await tester.pumpAndSettle();

      expect(routeText(tester), startsWith('Ranch Road · '));
      expect(find.textContaining('This count names'), findsNothing);
      // The observers are still proposed.
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.widgetWithText(TextFormField, 'Observers'),
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        'Ana and Ben',
      );
      await tapSave(tester);
      final saved = (await liveEntries(ranch.app)).firstWhere(
        (entry) =>
            entry.performedBy == 'Ana and Ben' && entry.practiceKey == null,
      );
      expect(await linksOf(ranch, saved.id), {ranch.ranchRoad.id});
    });
  });

  group('S07-8 AC3: "Route"', () {
    testWidgets("S07-8 AC3: the picker lists the property's lines on the "
        "count's date, spotlight routes first, with their miles and visible "
        'acres, after "No route"; a line not on the map that day and a point '
        "aren't listed", (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.map.rawPlacement(
        'off-road',
        ranch.property.id,
        ranch.ranchRoad.id,
        from: '2026-11-01',
      );
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      await tapShown(tester, routeField);
      expect(routePicker, findsOneWidget);
      final rows = find.descendant(
        of: routePicker,
        matching: find.byType(ListTile),
      );
      expect(
        [for (final row in rows.evaluate()) row.widget.key],
        [
          const ValueKey('route-choice-none'),
          ValueKey('route-choice-${ranch.creekRoad.id}'),
          ValueKey('route-choice-${ranch.northLoop.id}'),
        ],
      );
      expect(choiceText(tester, noRouteChoice), 'No route');
      expect(
        choiceText(tester, routeChoice(ranch.northLoop.id)),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
      expect(
        choiceText(tester, routeChoice(ranch.creekRoad.id)),
        allOf(startsWith('Creek Road · 4.1'), endsWith(' · No visible acres')),
      );
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // On Aug 12 the road was on the map: it is listed, after the routes.
      await tapShown(tester, find.byKey(const ValueKey('date-Date')));
      await tester.tap(find.byTooltip('Switch to input'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.byType(TextField),
        ),
        '08/12/2026',
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tapShown(tester, routeField);
      expect(
        [
          for (final row
              in find
                  .descendant(of: routePicker, matching: find.byType(ListTile))
                  .evaluate())
            row.widget.key,
        ],
        [
          const ValueKey('route-choice-none'),
          ValueKey('route-choice-${ranch.creekRoad.id}'),
          ValueKey('route-choice-${ranch.northLoop.id}'),
          ValueKey('route-choice-${ranch.ranchRoad.id}'),
        ],
      );
      expect(
        choiceText(tester, routeChoice(ranch.ranchRoad.id)),
        allOf(startsWith('Ranch Road · 3.0'), endsWith(' · No visible acres')),
      );
    });

    testWidgets('S07-8 AC3: choosing a route changes only that link: the '
        "entry's other features stay (D41)", (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id, ranch.feeder.id},
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(
        routeText(tester),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
      await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
      expect(routeText(tester), startsWith('Creek Road · '));
      await tapSave(tester);
      expect(await linksOf(ranch, record.entry.id), {
        ranch.creekRoad.id,
        ranch.feeder.id,
      });

      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await chooseRoute(tester, noRouteChoice);
      expect(routeText(tester), 'No route');
      await tapSave(tester);
      expect(await linksOf(ranch, record.entry.id), {ranch.feeder.id});
    });

    testWidgets('S07-8 AC3: a count that names several lines shows them all '
        'with the advice, and choosing one removes the other lines only', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id, ranch.creekRoad.id, ranch.feeder.id},
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(
        routeText(tester),
        allOf(contains('North Loop'), contains('Creek Road')),
      );
      expect(
        find.descendant(
          of: routeAdvice,
          matching: find.text('This count names two routes. Remove one.'),
        ),
        findsOneWidget,
      );
      await chooseRoute(tester, routeChoice(ranch.northLoop.id));
      expect(
        find.text('This count names two routes. Remove one.'),
        findsNothing,
      );
      await tapSave(tester);
      expect(await linksOf(ranch, record.entry.id), {
        ranch.northLoop.id,
        ranch.feeder.id,
      });
    });
  });

  group('S07-8 AC4: "Start time" and "End time"', () {
    testWidgets('S07-8 AC4: an end earlier than the start is accepted with '
        '"Ends after midnight" under it (O78), and the Entry screen shows '
        '"10:40 PM to 12:50 AM (2 h 10 min)"', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      await pickTime(tester, startTimeField, 22, 40);
      expect(timeText(tester, startTimeField), '10:40 PM');
      expect(find.text('Ends after midnight'), findsNothing);
      await pickTime(tester, endTimeField, 0, 50);
      expect(timeText(tester, endTimeField), '12:50 AM');
      expect(
        find.descendant(
          of: endTimeField,
          matching: find.text('Ends after midnight'),
        ),
        findsOneWidget,
      );
      await tapSave(tester);
      final (entry, survey) = await newestCount(ranch);
      expect(survey.method, CensusMethods.spotlight);
      expect(survey.startMinute, 22 * 60 + 40);
      expect(survey.endMinute, 50);
      // The count belongs to the night it started (O78).
      expect(entry.startDate, DateTime.utc(2026, 11, 28));

      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('count-view-time'))).data,
        '10:40 PM to 12:50 AM (2 h 10 min)',
      );
    });

    testWidgets('S07-8 AC4: each is a time of day or empty: a time set can be '
        'emptied, and a count saves with neither', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        startMinute: 21 * 60 + 42,
        endMinute: 23 * 60 + 52,
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(timeText(tester, startTimeField), '9:42 PM');
      expect(timeText(tester, endTimeField), '11:52 PM');
      await tapShown(tester, find.byTooltip('Clear end time'));
      expect(timeText(tester, endTimeField), '');
      await tapShown(tester, find.byTooltip('Clear start time'));
      expect(timeText(tester, startTimeField), '');
      await tapSave(tester);
      final survey = (await surveysOf(ranch.app, record.entry.id)).single;
      expect(survey.startMinute, isNull);
      expect(survey.endMinute, isNull);
    });
  });

  group('S07-8 AC5: the weather', () {
    testWidgets('S07-8 AC5: each field is checked as typed ("Fields and their '
        'rules"), Temperature alone taking a "-"', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      const cases = [
        // (field, text, error)
        ('temperature', '-61', 'Enter a whole number from -60 to 140'),
        ('temperature', '-60', null),
        ('temperature', '140', null),
        ('temperature', '141', 'Enter a whole number from -60 to 140'),
        ('temperature', '72.0', 'Enter a whole number from -60 to 140'),
        ('wind', '-1', 'Enter a whole number from 0 to 200'),
        ('wind', '0', null),
        ('wind', '200', null),
        ('wind', '201', 'Enter a whole number from 0 to 200'),
        ('cloud', '100', null),
        ('cloud', '101', 'Enter a whole number from 0 to 100'),
        ('cloud', 'ten', 'Enter a whole number from 0 to 100'),
      ];
      for (final (name, text, error) in cases) {
        final finder = switch (name) {
          'temperature' => temperatureField,
          'wind' => windField,
          _ => cloudField,
        };
        await typeInto(tester, finder, text);
        expect(errorOf(tester, finder), error, reason: '$name "$text"');
      }
      await typeInto(tester, weatherNotesField, 'x' * 200);
      expect(errorOf(tester, weatherNotesField), isNull);
      await typeInto(tester, weatherNotesField, 'x' * 201);
      expect(errorOf(tester, weatherNotesField), 'Use 200 characters or fewer');
      // A value out of range blocks Save.
      await tapSave(tester);
      expect(countPart, findsOneWidget);
      expect(await liveEntries(ranch.app), isEmpty);
    });

    testWidgets('S07-8 AC5: "Wind direction" offers its ten words, and the '
        'weather is saved as typed', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      // 2026-12-21 (S08-5, C5): the direction is a row of chips, "None"
      // being no chip chosen.
      final chips = [
        for (final chip in tester.widgetList<ChoiceChip>(
          find.descendant(
            of: windDirectionField,
            matching: find.byType(ChoiceChip),
          ),
        ))
          ((chip.label as Text).data, chip.selected),
      ];
      expect(chips, [
        ('N', false),
        ('NE', false),
        ('E', false),
        ('SE', false),
        ('S', false),
        ('SW', false),
        ('W', false),
        ('NW', false),
        ('Calm', false),
        ('Variable', false),
      ]);
      await tapShown(
        tester,
        find.descendant(of: windDirectionField, matching: find.text('S')),
      );
      await typeInto(tester, temperatureField, '-5');
      await typeInto(tester, windField, '8');
      await typeInto(tester, cloudField, '20');
      await typeInto(tester, weatherNotesField, 'Light dew');
      await tapSave(tester);
      final (_, survey) = await newestCount(ranch);
      expect(survey.temperatureF, -5);
      expect(survey.windMph, 8);
      expect(survey.windDirection, 'S');
      expect(survey.cloudCoverPct, 20);
      expect(survey.weatherNotes, 'Light dew');
    });

    testWidgets('S07-8 AC5: a wind direction this build doesn\'t know is '
        'shown as stored and kept (D16)', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        windDirection: 'NNW',
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(
        find.descendant(of: windDirectionField, matching: find.text('NNW')),
        findsOneWidget,
      );
      await typeInto(tester, windField, '6');
      await tapSave(tester);
      final survey = (await surveysOf(ranch.app, record.entry.id)).single;
      expect(survey.windDirection, 'NNW');
      expect(survey.windMph, 6);
    });
  });

  group("S07-8 AC6: a count's advice on the form", () {
    testWidgets('S07-8 AC6: with no route, "Acres per deer needs the '
        'route\'s visible acres." without the button; with a route measured '
        'on its date, none', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      const needs = "Acres per deer needs the route's visible acres.";
      expect(
        find.descendant(of: routeAdvice, matching: find.text(needs)),
        findsOneWidget,
      );
      expect(addVisibleAcres, findsNothing);
      await chooseRoute(tester, routeChoice(ranch.northLoop.id));
      expect(find.text(needs), findsNothing);
    });

    testWidgets('S07-8 AC6: a route with no measurement on its date gets the '
        'advice with "Add visible acres", which opens the route\'s "Visible '
        'acres" (S07-6); the advice goes once it is measured', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
      // 2026-12-21 (S08-5, C7): "No visible acres yet." with "Add them", in
      // one line, in the place of the advice and a button lines lower.
      const needs = 'No visible acres yet.';
      expect(
        find.descendant(of: routeAdvice, matching: find.text(needs)),
        findsOneWidget,
      );
      await tapShown(tester, addVisibleAcres);
      expect(appBarText('Visible acres'), findsOneWidget);
      expect(find.text('Creek Road'), findsWidgets);
      await ranch.measure(300, featureId: ranch.creekRoad.id);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(countPart, findsOneWidget);
      expect(find.text(needs), findsNothing);
      expect(routeText(tester), endsWith(' · 300.00 visible acres'));
    });

    testWidgets('S07-8 AC6: "Two counts of North Loop on Nov 28. …" when '
        'another live count of the route is on the date', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.logCount(
        date: DateTime.utc(2026, 11, 28),
        featureIds: {ranch.northLoop.id},
      );
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      expect(
        find.descendant(
          of: routeAdvice,
          matching: find.text(
            'Two counts of North Loop on Nov 28. If they are one count, '
            'delete one: each adds its acres.',
          ),
        ),
        findsOneWidget,
      );
      await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
      expect(find.textContaining('Two counts of'), findsNothing);
    });

    testWidgets('S07-8 AC6: "The route changed on Sep 1, 2026, after its '
        'visible acres were measured. Measure again." on a count after the '
        'change', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.map.rawPlacement(
        'redrawn',
        ranch.property.id,
        ranch.northLoop.id,
        from: '2026-09-01',
        shape: toGeoJson(routeLine(8.1)),
      );
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      await chooseRoute(tester, routeChoice(ranch.northLoop.id));
      expect(
        find.descendant(
          of: routeAdvice,
          matching: find.text(
            'The route changed on Sep 1, 2026, after its visible acres were '
            'measured. Measure again.',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('S07-8 AC6: the wind over 20 mph, the cloud cover over 50% '
        'and a count over 6 hours advise; at the limits they don\'t; none '
        'blocks Save', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      final wind = find.byKey(const ValueKey('count-wind-advice'));
      final cloud = find.byKey(const ValueKey('count-cloud-advice'));
      final length = find.byKey(const ValueKey('count-length-advice'));
      await typeInto(tester, windField, '20');
      expect(wind, findsNothing);
      await typeInto(tester, windField, '25');
      expect(
        find.descendant(
          of: wind,
          matching: find.text('Wind 25 mph. TPWD: winds under 20 mph.'),
        ),
        findsOneWidget,
      );
      await typeInto(tester, cloudField, '50');
      expect(cloud, findsNothing);
      await typeInto(tester, cloudField, '80');
      expect(
        find.descendant(
          of: cloud,
          matching: find.text('Cloud cover 80%. TPWD: under 50%.'),
        ),
        findsOneWidget,
      );
      await pickTime(tester, startTimeField, 20, 0);
      await pickTime(tester, endTimeField, 2, 0);
      expect(length, findsNothing);
      await pickTime(tester, endTimeField, 5, 40);
      expect(
        find.descendant(
          of: length,
          matching: find.text('This count ran 9 h 40 min. Check the times.'),
        ),
        findsOneWidget,
      );
      await tapSave(tester);
      expect(countPart, findsNothing);
      final (_, survey) = await newestCount(ranch);
      expect(survey.windMph, 25);
      expect(survey.cloudCoverPct, 80);
      expect(survey.endMinute, 5 * 60 + 40);
    });
  });

  group('S07-8 AC8: "Save" on "Edit entry"', () {
    testWidgets('S07-8 AC8: the counts are saved as differences, and lines '
        'added by a tally meanwhile are kept', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerBucks: 3, deerDoes: 5},
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(
        tester
            .widget<EditableText>(textIn(countCell(deerBucks)))
            .controller
            .text,
        '3',
      );
      // A tally on this phone adds a buck and a doe while the form is open.
      final census = censusServiceOf(ranch.app);
      final surveyId = record.detailId;
      await settle(tester, census.addTap(surveyId, deerBucks));
      await settle(tester, census.addTap(surveyId, deerDoes));
      await enterCount(tester, deerBucks, '5');
      await tapSave(tester);
      final counts = await countsOf(ranch.app, surveyId);
      // Bucks: 3, the tally's 1, and the form's 2 more; does untouched.
      expect(counts[deerBucks], 6);
      expect(counts[deerDoes], 6);
      final lines = await (ranch.db.select(
        ranch.db.censusCounts,
      )..where((c) => c.surveyId.equals(surveyId))).get();
      expect(
        [
          for (final line in lines)
            if (line.classKey == deerBucks.classKey) line.count,
        ]..sort(),
        [1, 2, 3],
      );
    });
  });

  group('S07-8 AC9: "Counts as"', () {
    testWidgets('S07-8 AC9: 1 for a practice counted each, and the user\'s '
        'value stays', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      await tapShown(tester, moreDetails);
      expect(textOf(tester, 'Counts as'), '1');
      await tester.enterText(
        find.descendant(
          of: field('Counts as'),
          matching: find.byType(EditableText),
        ),
        '2',
      );
      await chooseRoute(tester, routeChoice(ranch.northLoop.id));
      expect(textOf(tester, 'Counts as'), '2');
    });

    testWidgets("S07-8 AC9: the run's miles for a practice counted in miles, "
        'proposed with the route and once chosen when empty; the user\'s '
        'value stays', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {ranch.northLoop.id},
        practice: ranch.spotlightMiles,
        amount: 7.7,
      );
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlightMiles);
      await tapShown(tester, moreDetails);
      expect(textOf(tester, 'Counts as'), '7.7');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);

      // With no route at first, choosing one proposes its miles.
      await pushTo(
        tester,
        AppRoutes.logPractice(
          ranch.spotlightMiles.practiceKey,
          mapFeatureId: ranch.feeder.id,
        ),
      );
      await chooseRoute(tester, noRouteChoice);
      await tapShown(tester, moreDetails);
      await tester.enterText(
        find.descendant(
          of: field('Counts as'),
          matching: find.byType(EditableText),
        ),
        '',
      );
      await tester.pumpAndSettle();
      await chooseRoute(tester, routeChoice(ranch.northLoop.id));
      expect(textOf(tester, 'Counts as'), '7.7');
      // A typed value stays when the route changes.
      await tester.enterText(
        find.descendant(
          of: field('Counts as'),
          matching: find.byType(EditableText),
        ),
        '9',
      );
      await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
      expect(textOf(tester, 'Counts as'), '9');
    });

    testWidgets('S07-8 AC9: blank for unplanned work, which has no unit', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.count));
      await tester.pumpAndSettle();
      expect(countPart, findsOneWidget);
      await tapShown(tester, moreDetails);
      expect(textOf(tester, 'Counts as'), '');
      expect(textOf(tester, 'What was done'), 'Spotlight count');
    });

    testWidgets('S07-8 AC9: "Edit entry" never proposes the amount', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        practice: ranch.spotlightMiles,
        amount: null,
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await chooseRoute(tester, routeChoice(ranch.northLoop.id));
      await tapShown(tester, moreDetails);
      expect(textOf(tester, 'Counts as'), '');
    });
  });

  group(
    'S07-23: "Counts as" follows the route while it holds the proposal',
    () {
      /// "Counts as", read whether "More details" is open or not.
      String amountText(WidgetTester tester) => tester
          .widget<TextFormField>(
            find.widgetWithText(
              TextFormField,
              'Counts as',
              skipOffstage: false,
            ),
          )
          .controller!
          .text;

      /// Whether "More details" is open.
      bool moreOpen(WidgetTester tester) => tester
          .widget<Visibility>(
            find
                .ancestor(
                  of: find.byKey(
                    const ValueKey('census-more-details-fields'),
                    skipOffstage: false,
                  ),
                  matching: find.byType(Visibility, skipOffstage: false),
                )
                .first,
          )
          .visible;

      /// Types [text] in "Counts as", opening "More details" first.
      Future<void> typeAmount(WidgetTester tester, String text) async {
        if (!moreOpen(tester)) await tapShown(tester, moreDetails);
        await tester.enterText(
          find.descendant(
            of: field('Counts as'),
            matching: find.byType(EditableText),
          ),
          text,
        );
        await tester.pumpAndSettle();
      }

      /// Moves the count's date to [day] (typed in the picker's input mode).
      Future<void> moveDate(WidgetTester tester, DateTime day) async {
        await tapShown(tester, find.widgetWithText(TextFormField, 'Date'));
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(TextField),
          ),
          '${day.month.toString().padLeft(2, '0')}/'
          '${day.day.toString().padLeft(2, '0')}/${day.year}',
        );
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      }

      /// A ranch whose last count was on North Loop, and a new count under
      /// "Spotlight miles" proposed on it.
      Future<CountRanch> proposedOnNorthLoop(WidgetTester tester) async {
        useTallScreen(tester);
        final ranch = await CountRanch.make();
        await ranch.logCount(
          date: DateTime.utc(2026, 8, 20),
          featureIds: {ranch.northLoop.id},
          practice: ranch.spotlightMiles,
          amount: 7.7,
        );
        return ranch;
      }

      testWidgets('S07-23 AC1, AC5: proposed on North Loop (7.7), Creek Road '
          'chosen: "Counts as" reads 4.1, "More details" stays closed, and '
          'Save writes 4.1', (tester) async {
        final ranch = await proposedOnNorthLoop(tester);
        await ranch.pump(tester);
        await openPractice(tester, ranch.spotlightMiles);
        expect(amountText(tester), '7.7');
        expect(moreOpen(tester), isFalse);
        await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
        expect(routeText(tester), startsWith('Creek Road · 4.10 miles'));
        expect(amountText(tester), '4.1');
        expect(moreOpen(tester), isFalse);
        await chooseRoute(tester, routeChoice(ranch.northLoop.id));
        expect(amountText(tester), '7.7');
        await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
        await tapSave(tester);
        final (entry, _) = await newestCount(ranch);
        expect(await linksOf(ranch, entry.id), {ranch.creekRoad.id});
        expect(entry.amount, 4.1);
      });

      testWidgets('S07-23 AC2: the date moved to a day with other miles (a '
          'measurement from Sep 1 says 8.10): "Counts as" follows that day\'s '
          'miles while it holds the proposal; a typed value stays', (
        tester,
      ) async {
        final ranch = await proposedOnNorthLoop(tester);
        await ranch.measure(
          400,
          featureId: ranch.northLoop.id,
          from: DateTime.utc(2026, 9, 1),
          miles: 8.1,
        );
        await ranch.pump(tester);
        await openPractice(tester, ranch.spotlightMiles);
        expect(amountText(tester), '8.1');
        await moveDate(tester, DateTime.utc(2026, 8, 20));
        expect(amountText(tester), '7.7');
        expect(moreOpen(tester), isFalse);
        await moveDate(tester, DateTime.utc(2026, 10, 2));
        expect(amountText(tester), '8.1');

        await typeAmount(tester, '8');
        await moveDate(tester, DateTime.utc(2026, 8, 20));
        expect(amountText(tester), '8');
      });

      testWidgets('S07-23 AC3: "No route" empties the proposal, and a route '
          'with no miles on the date moved to empties it too', (tester) async {
        final ranch = await proposedOnNorthLoop(tester);
        // Creek Road is off the map from Nov 1.
        await ranch.map.rawPlacement(
          'creek-gone',
          ranch.property.id,
          ranch.creekRoad.id,
          from: '2026-11-01',
        );
        await ranch.pump(tester);
        await openPractice(tester, ranch.spotlightMiles);
        expect(amountText(tester), '7.7');
        await chooseRoute(tester, noRouteChoice);
        expect(amountText(tester), '');
        expect(moreOpen(tester), isFalse);

        await moveDate(tester, DateTime.utc(2026, 8, 20));
        await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
        expect(amountText(tester), '4.1');
        await moveDate(tester, DateTime.utc(2026, 11, 20));
        expect(routeText(tester), 'Creek Road · No visible acres');
        expect(amountText(tester), '');
        await moveDate(tester, DateTime.utc(2026, 8, 21));
        expect(amountText(tester), '4.1');
      });

      testWidgets('S07-23 AC4: a typed 8 stays when another route is chosen; '
          'typed equal to the proposal, it reads as the proposal', (
        tester,
      ) async {
        final ranch = await proposedOnNorthLoop(tester);
        await ranch.pump(tester);
        await openPractice(tester, ranch.spotlightMiles);
        await typeAmount(tester, '8');
        await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
        expect(amountText(tester), '8');
        await chooseRoute(tester, routeChoice(ranch.northLoop.id));
        expect(amountText(tester), '8');

        await typeAmount(tester, '7.7');
        await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
        expect(amountText(tester), '4.1');
      });

      testWidgets('S07-23 AC6: "Edit entry" of a saved count, or a practice '
          'not counted in miles, proposes nothing when a route is chosen', (
        tester,
      ) async {
        final ranch = await proposedOnNorthLoop(tester);
        final saved = await ranch.logCount(
          date: DateTime.utc(2026, 8, 21),
          featureIds: {ranch.northLoop.id},
          practice: ranch.spotlightMiles,
          amount: 7.7,
        );
        await ranch.pump(tester);
        await pushTo(tester, AppRoutes.editEntry(saved.entry.id));
        await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
        expect(amountText(tester), '7.7');
        await moveDate(tester, DateTime.utc(2026, 8, 22));
        expect(amountText(tester), '7.7');
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();

        await openPractice(tester, ranch.spotlight);
        expect(amountText(tester), '1');
        await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
        expect(amountText(tester), '1');
        await chooseRoute(tester, noRouteChoice);
        expect(amountText(tester), '1');
      });
    },
  );

  group('S07-24: a deleted route on "Edit entry"', () {
    testWidgets('S07-24 AC1: "Edit entry" of a count whose route was '
        'deleted shows the acres advice without "Add visible acres", and '
        '"Route" still offers the live routes', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
      );
      await deleteRoute(ranch, ranch.northLoop.id);
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(routeText(tester), startsWith('North Loop (deleted)'));
      expect(
        find.descendant(
          of: routeAdvice,
          matching: find.text(
            "Acres per deer needs the route's visible acres.",
          ),
        ),
        findsOneWidget,
      );
      expect(addVisibleAcres, findsNothing);
      await tapShown(tester, routeField);
      expect(routeChoice(ranch.creekRoad.id), findsOneWidget);
      expect(routeChoice(ranch.northLoop.id), findsNothing);
      await tester.tap(routeChoice(ranch.creekRoad.id));
      await tester.pumpAndSettle();
      // A live route without acres gets the button again (S07-8 AC6).
      expect(addVisibleAcres, findsOneWidget);
    });
  });

  group('S07-8 AC10: a date moved to another year', () {
    testWidgets("S07-8 AC10: moved to a year the plan doesn't cover, the "
        "entry's existing advice shows; saved, the run joins that year's "
        'season', (tester) async {
      useTallScreen(tester);
      // A plan from 2025 whose practices are 2026's alone.
      final ranch = await CountRanch.make(startYear: 2025);
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
      );
      await ranch.db
          .update(ranch.db.plannedPractices)
          .write(const PlannedPracticesCompanion(years: Value([2026])));
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(find.byKey(const ValueKey('plan-year-advice')), findsNothing);
      await tapShown(tester, find.byKey(const ValueKey('date-Date')));
      await tester.tap(find.byTooltip('Switch to input'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.byType(TextField),
        ),
        '08/12/2025',
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('plan-year-advice')), findsOneWidget);
      await tapSave(tester);

      final runs = await ranch.app.db.select(ranch.app.db.logEntries).get();
      final moved = runs.singleWhere((e) => e.id == record.entry.id);
      expect(moved.startDate, DateTime.utc(2025, 8, 12));
      expect(censusYearOf(moved.startDate), 2025);
      final survey = (await surveysOf(ranch.app, record.entry.id)).single;
      expect(survey.deletedAt, isNull);
    });
  });

  group('S07-8 AC11: the count\'s form at 320 dp and 200% text', () {
    for (final brightness in Brightness.values) {
      testWidgets('S07-8 AC11 (${brightness.name}): the table scrolls, no '
          'field is squeezed or overflows, every field is at least 48 dp '
          'high; the discard question shows after any change', (tester) async {
        final ranch = await CountRanch.make();
        await ranch.logCount(
          date: DateTime.utc(2026, 8, 20),
          featureIds: {ranch.northLoop.id},
          observers: 'Ana and Ben',
        );
        await useNarrowLargeText(tester, brightness);
        await ranch.pump(tester);
        await openPractice(tester, ranch.spotlight);
        expect(tester.takeException(), isNull);
        await countSpecies(tester, 'white_tailed_deer');
        expect(tester.takeException(), isNull);
        final scrollable = find
            .descendant(
              of: find.byKey(const ValueKey('counts-table-scroll')),
              matching: find.byType(Scrollable),
            )
            .first;
        final position = tester.state<ScrollableState>(scrollable).position;
        expect(position.axis, Axis.horizontal);
        expect(position.maxScrollExtent, greaterThan(0));
        expect(
          tester.getSize(countCell(deerBucks)).width,
          CountsTable.cellWidth * 2,
        );
        await tapShown(tester, moreDetails);
        for (final finder in [
          find.byKey(const ValueKey('date-Date')),
          routeField,
          field('Observers'),
          startTimeField,
          endTimeField,
          temperatureField,
          windField,
          windDirectionField,
          cloudField,
          weatherNotesField,
          field('Counts as'),
        ]) {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          final size = tester.getSize(finder);
          expect(size.height, greaterThanOrEqualTo(48), reason: '$finder');
          expect(size.width, greaterThanOrEqualTo(280), reason: '$finder');
          expectNoClippedText(tester, finder);
        }
        expectNoClippedText(tester, countPart);
        expect(tester.takeException(), isNull);

        // A species added was a change; so is the weather alone.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(discardChangesDialog, findsOneWidget);
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();
        await openPractice(tester, ranch.spotlight);
        await typeInto(tester, cloudField, '20');
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(discardChangesDialog, findsOneWidget);
      });
    }
  });

  group('S07-9 AC1: "Start counting"', () {
    testWidgets('S07-9 AC1: from Home it is three taps ("Log work", '
        '"Spotlight counts", "Start counting"): the entry and the survey are '
        "saved with the start time (now) and the phone's position, "
        'census.activeRun names the count, the tally takes the form\'s place '
        'and Back from it returns home', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      ranch.app.entryLocation = _FixedLocation(_fix);
      await ranch.pump(tester);
      await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
      await tester.pumpAndSettle();
      await tapShown(tester, find.text('Spotlight counts').first);
      expect(countPart, findsOneWidget);
      // 2026-12-21 (S08-5, C2): right under the date and the route, before
      // the observers and TPWD's rules (now folded at the foot).
      expect(find.text('Start counting'), findsOneWidget);
      expect(
        topOf(tester, startCountingButton),
        greaterThan(topOf(tester, routeField)),
      );
      expect(
        topOf(tester, startCountingButton),
        lessThan(topOf(tester, field('Observers'))),
      );
      expect(
        topOf(tester, startCountingButton),
        lessThan(topOf(tester, find.byKey(const ValueKey('count-rules')))),
      );
      expect(
        topOf(tester, startCountingButton),
        lessThan(topOf(tester, find.byKey(const ValueKey('counts-table')))),
      );
      await tester.ensureVisible(startCountingButton);
      await tapAndSettle(tester, startCountingButton);

      expect(tally, findsOneWidget);
      final (entry, survey) = await newestCount(ranch);
      expect(entry.activity, Activity.census);
      expect(entry.practiceKey, ranch.spotlight.practiceKey);
      expect(entry.startDate, localDate(ranch.app.now));
      expect(entry.loggedLatitude, _fix.latitude);
      expect(entry.loggedLongitude, _fix.longitude);
      expect(survey.method, CensusMethods.spotlight);
      expect(survey.startMinute, 15 * 60);
      expect(survey.endMinute, isNull);
      expect(await activeRun(ranch.app), entry.id);

      // The form's session ended: Back from the tally asks nothing and
      // returns to where "Log work" was tapped.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(EntryFormScreen), findsNothing);
    });

    testWidgets('S07-9 AC1: a typed start time is kept, and what the form '
        'holds is saved with the count', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      await pickTime(tester, startTimeField, 14, 10);
      await tester.enterText(textIn(field('Observers')), 'Ana and Ben');
      await tester.pumpAndSettle();
      await tester.ensureVisible(startCountingButton);
      await tapAndSettle(tester, startCountingButton);
      expect(tally, findsOneWidget);
      final (entry, survey) = await newestCount(ranch);
      expect(survey.startMinute, 14 * 60 + 10);
      expect(entry.performedBy, 'Ana and Ben');
    });

    testWidgets("S07-9 AC1: \"Start counting\" runs the form's validations: "
        'an error saves nothing and the form stays', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      await tester.enterText(textIn(field('Observers')), 'x' * 101);
      await tester.pumpAndSettle();
      await tester.ensureVisible(startCountingButton);
      await tapAndSettle(tester, startCountingButton);
      expect(tally, findsNothing);
      expect(countPart, findsOneWidget);
      expect(find.text('Use 100 characters or fewer'), findsOneWidget);
      expect(await liveEntries(ranch.app), isEmpty);
      expect(await activeRun(ranch.app), isNull);
    });

    testWidgets('S07-9 AC1: a refused write says "The entry couldn\'t be '
        'saved." and the form stays', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final held = HeldCensus(ranch.app)
        ..startFails = WriteRefused(WriteRefusalReason.invalid, 'refused');
      await ranch.pump(
        tester,
        extra: [censusServiceProvider.overrideWithValue(held)],
      );
      await openPractice(tester, ranch.spotlight);
      await tester.ensureVisible(startCountingButton);
      await tapAndSettle(tester, startCountingButton);
      expect(tally, findsNothing);
      expect(countPart, findsOneWidget);
      expect(find.text("The entry couldn't be saved."), findsOneWidget);
      expect(await activeRun(ranch.app), isNull);
    });

    testWidgets('S07-9 AC1: it shows only while the date is today and the end '
        'time is empty', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final yesterday = await ranch.logCount(
        date: localDateAfter(ranch.app.now, -1),
      );
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      expect(startCountingButton, findsOneWidget);
      await pickTime(tester, endTimeField, 23, 0);
      expect(startCountingButton, findsNothing);
      await tapShown(tester, find.byTooltip('Clear end time'));
      expect(startCountingButton, findsOneWidget);

      await pushTo(tester, AppRoutes.editEntry(yesterday.entry.id));
      expect(find.byType(EditEntryScreen), findsOneWidget);
      expect(startCountingButton, findsNothing);
    });

    testWidgets('S07-9 AC1 (Q249): on "Edit entry" of a saved count of today '
        'with no start time, "Start counting" saves the form\'s changes '
        '(D41), sets the start to now, writes no position, moves '
        'census.activeRun from the count it named, and Back from the tally '
        'returns to the count\'s Entry screen', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      ranch.app.entryLocation = _FixedLocation(_fix);
      final other = await countInProgress(ranch);
      final saved = await ranch.logCount(
        date: localDate(ranch.app.now),
        observers: 'Ana',
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.entry(saved.entry.id));
      await tapAndSettle(tester, find.byTooltip('Edit entry'));
      expect(find.byType(EditEntryScreen), findsOneWidget);
      // Not a new count's form: no banner.
      expect(countBanner, findsNothing);
      expect(find.text('Start counting'), findsOneWidget);
      await tester.enterText(textIn(field('Observers')), 'Ana and Ben');
      await tester.pumpAndSettle();
      // Another writer changes the weather notes meanwhile.
      await ranch.db.customStatement(
        "UPDATE census_surveys SET weather_notes = 'Clear' WHERE id = ?",
        [saved.detailId],
      );
      await tester.ensureVisible(startCountingButton);
      await tapAndSettle(tester, startCountingButton);

      expect(tally, findsOneWidget);
      final survey = await liveSurveyOf(ranch.app, saved.entry.id);
      expect(survey.startMinute, 15 * 60);
      expect(survey.weatherNotes, 'Clear');
      final entry = (await liveEntries(ranch.app))
          .singleWhere((e) => e.id == saved.entry.id);
      expect(entry.performedBy, 'Ana and Ben');
      expect(entry.loggedLatitude, isNull);
      expect(await activeRun(ranch.app), saved.entry.id);
      // The count it named before is left as it was.
      final before = await liveSurveyOf(ranch.app, other.entry.id);
      expect(before.endMinute, isNull);
      expect(before.startMinute, 14 * 60);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(EntryScreen), findsOneWidget);
      expect(find.byType(EditEntryScreen), findsNothing);
    });

    testWidgets('S07-9 AC1 (Q249): a saved count with a start time reads '
        '"Continue counting", and its start is kept', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final saved = await ranch.logCount(
        date: localDate(ranch.app.now),
        startMinute: 13 * 60 + 5,
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(saved.entry.id));
      expect(find.text('Start counting'), findsNothing);
      expect(
        find.descendant(
          of: startCountingButton,
          matching: find.text('Continue counting'),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(startCountingButton);
      await tapAndSettle(tester, startCountingButton);
      expect(tally, findsOneWidget);
      expect(
        (await liveSurveyOf(ranch.app, saved.entry.id)).startMinute,
        13 * 60 + 5,
      );
      expect(await activeRun(ranch.app), saved.entry.id);
    });
  });

  group('S07-9 AC12: a new count\'s form while a count is in progress', () {
    testWidgets('S07-9 AC12: the banner shows on it as advice, and "Start '
        'counting" still works', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final other = await countInProgress(
        ranch,
        featureIds: {ranch.creekRoad.id},
      );
      await ranch.pump(tester);
      await openPractice(tester, ranch.spotlight);
      expect(countBanner, findsOneWidget);
      expect(
        bannerText(tester),
        'Count in progress · Creek Road · started 2:00 PM',
      );
      expect(
        topOf(tester, countBanner),
        lessThan(topOf(tester, find.byKey(const ValueKey('date-Date')))),
      );
      await tester.ensureVisible(startCountingButton);
      await tapAndSettle(tester, startCountingButton);
      expect(tally, findsOneWidget);
      final (entry, _) = await newestCount(ranch);
      expect(entry.id, isNot(other.entry.id));
      expect(await activeRun(ranch.app), entry.id);
      expect((await liveEntries(ranch.app)), hasLength(2));
    });
  });
}

final _fix = LoggedFix.tryCreate(30.0051234, -97.9951234, 8)!;

/// The phone's position, found at once.
class _FixedLocation implements EntryLocation {
  _FixedLocation(this.fix);

  final LoggedFix fix;

  @override
  Future<LoggedFix?> request() async => fix;
}
