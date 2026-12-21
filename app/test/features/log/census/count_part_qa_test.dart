// QA for a spotlight count's part of the Log work form (features/log/
// census/count_part.dart, with what entry_form_screen.dart gives it; S07-8
// AC2, AC6, AC9, AC11), round 5: the discard question after a time, a wind
// direction or a route alone; proposals once and in order (the route, then
// the amount from its miles) after S07-8 and S07-10 were merged; "Edit
// entry" and the row on a saved plain entry proposing nothing; the route's
// advice never blocking Save; and "Counts as" after the route is changed.
//
// Round 7 (2026-12-17), D07-5's retest: a line the form already names is
// the count's route alone, while a point or an area still takes the last
// count's route, and the observers are proposed either way.
//
// 2026-12-17 (developer, S07-23): the "(as built, observation 18)" test of
// "Counts as" after the route changes is deleted (T3); S07-23's tests in
// `count_form_test.dart` take its place ("Counts as" follows the route).
//
// Round 9 (2026-12-18), S07-23: a "Counts as" the user emptied isn't
// followed when the date moves, and a route chosen then proposes again.
// S08-8 L6 (2026-12-21): plain words in the finders: "Who did it" was
// "Performed by".
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart'
    show AreaGeometry;

import '../../../support/census_form_helpers.dart';
import '../../../support/count_form_helpers.dart';
import '../../../support/discard_helpers.dart';
import '../../../support/feature_helpers.dart' show gp;
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/route_visibility_helpers.dart' show routeLine;
import '../../../support/schedule_helpers.dart' show pushTo;
import '../../../support/test_app.dart' show field;

/// The text of the text form field labeled [label].
String _textOf(WidgetTester tester, String label) => tester
    .widget<EditableText>(
      find.descendant(of: field(label), matching: find.byType(EditableText)),
    )
    .controller
    .text;

/// Leaves the form with Back: true when the discard question showed (it
/// is answered "Discard").
Future<bool> _leaveAsks(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
  final asked = discardChangesDialog.evaluate().isNotEmpty;
  if (asked) {
    await tester.tap(dialogButton('Discard'));
    await tester.pumpAndSettle();
  }
  expect(countPart, findsNothing);
  return asked;
}

void main() {
  group('QA S07-8 AC11 (round 5): the discard question after any change', () {
    testWidgets('QA S07-8 AC11 (round 5): a start time alone, an end time '
        'alone, a wind direction alone and a route alone each ask; opening '
        'and leaving asks nothing', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.pump(tester);
      Future<void> open() =>
          pushTo(tester, AppRoutes.logPractice(ranch.spotlight.practiceKey));

      await open();
      expect(await _leaveAsks(tester), isFalse);

      await open();
      await pickTime(tester, startTimeField, 21, 42);
      expect(await _leaveAsks(tester), isTrue, reason: 'start time');

      await open();
      await pickTime(tester, endTimeField, 0, 10);
      expect(await _leaveAsks(tester), isTrue, reason: 'end time');

      await open();
      // 2026-12-21 (S08-5, C5): a chip, not a menu.
      await tapShown(
        tester,
        find.descendant(of: windDirectionField, matching: find.text('Calm')),
      );
      expect(await _leaveAsks(tester), isTrue, reason: 'wind direction');

      await open();
      await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
      expect(await _leaveAsks(tester), isTrue, reason: 'route');

      // A time set and cleared again is no change.
      await open();
      await pickTime(tester, startTimeField, 21, 42);
      await tapShown(tester, find.byTooltip('Clear start time'));
      expect(await _leaveAsks(tester), isFalse, reason: 'cleared again');
      expect(await liveEntries(ranch.app), isEmpty);
    });
  });

  group('QA S07-8 AC2, AC9 (round 5): proposals once, in order', () {
    testWidgets('QA S07-8 AC2, AC9 (round 5): "Log work here" on a feeder '
        'under "Spotlight miles": the last count\'s route joins the feeder, '
        'then "Counts as" follows the route\'s miles; nothing asks on '
        'leaving, and Save links both', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {ranch.northLoop.id},
        practice: ranch.spotlightMiles,
        observers: 'Ana and Ben',
        amount: 7.7,
      );
      await ranch.pump(tester);
      final route = AppRoutes.logPractice(
        ranch.spotlightMiles.practiceKey,
        mapFeatureId: ranch.feeder.id,
      );
      await pushTo(tester, route);
      expect(
        routeText(tester),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
      expect(_textOf(tester, 'Observers'), 'Ana and Ben');
      await tapShown(tester, moreDetails);
      expect(_textOf(tester, 'Counts as'), '7.7');
      expect(await _leaveAsks(tester), isFalse);

      await pushTo(tester, route);
      await tapSave(tester);
      final entry = (await liveEntries(ranch.app)).last;
      expect(entry.amount, 7.7);
      expect(entry.performedBy, 'Ana and Ben');
      expect(await linksOf(ranch, entry.id), {
        ranch.feeder.id,
        ranch.northLoop.id,
      });
    });

    testWidgets('QA S07-8 AC2 (round 5): "Edit entry" of a count, and the '
        'row adding a count to a saved plain entry, propose no route and no '
        'observers, whatever the last count had', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final bare = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        amount: null,
      );
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {ranch.northLoop.id},
        observers: 'Ana and Ben',
      );
      final plain =
          await LogEntryRepository(
            ranch.db,
            clock: ranch.app.clock,
            currentUserId: () async => 'local:test-user',
          ).add(
            EntryFields(
              propertyId: ranch.property.id,
              practiceKey: ranch.camera.practiceKey,
              activity: Activity.census,
              startDate: DateTime.utc(2026, 8, 21),
            ),
          );
      await ranch.pump(tester);

      await pushTo(tester, AppRoutes.editEntry(bare.entry.id));
      expect(routeText(tester), 'No route');
      expect(_textOf(tester, 'Observers'), '');
      expect(await _leaveAsks(tester), isFalse);

      await pushTo(tester, AppRoutes.editEntry(plain.id));
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.count));
      await tester.pumpAndSettle();
      expect(countPart, findsOneWidget);
      expect(routeText(tester), 'No route');
      expect(_textOf(tester, 'Observers'), '');
    });
  });

  group('QA S07-8 AC2 (round 5): what the user typed or chose first stays', () {
    Future<CountRanch> unplannedWithLastCount(WidgetTester tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {ranch.northLoop.id},
        observers: 'Ana and Ben',
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      return ranch;
    }

    Future<void> addCount(WidgetTester tester) async {
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.count));
      await tester.pumpAndSettle();
      expect(countPart, findsOneWidget);
    }

    testWidgets('QA S07-8 AC2 (round 5): unplanned census work with '
        '"Performed by" typed before the row adds a count keeps it as '
        '"Observers"; the last count\'s observers aren\'t proposed over it', (
      tester,
    ) async {
      await unplannedWithLastCount(tester);
      await tester.enterText(
        find.descendant(
          of: field('Who did it'),
          matching: find.byType(EditableText),
        ),
        'Zed',
      );
      await tester.pumpAndSettle();
      await addCount(tester);
      expect(_textOf(tester, 'Observers'), 'Zed');
    });

    // D07-5: the count's proposal adds the last count's route beside a line
    // the form already names. Failed on the round 5 build ("Creek Road,
    // North Loop", with "This count names two routes."); unskipped with
    // the fix (developer, 2026-12-16).
    testWidgets(
      'QA S07-8 AC2 (round 5, D07-5): unplanned census work with Creek '
      'Road chosen in "Location on map" before the row adds a count: '
      '"Route" is Creek Road',
      (tester) async {
        final ranch = await unplannedWithLastCount(tester);
        await tapShown(tester, find.byKey(const ValueKey('location-on-map')));
        await tester.tap(
          find.byKey(ValueKey('picker-feature-${ranch.creekRoad.id}')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        await addCount(tester);
        expect(routeText(tester), startsWith('Creek Road · '));
        expect(
          find.text('This count names two routes. Remove one.'),
          findsNothing,
        );
      },
    );
  });

  group("QA S07-8 AC6 (round 5): the route's advice never blocks", () {
    testWidgets('QA S07-8 AC6 (round 5): a new count proposed on a route '
        'redrawn since its measurement, with another count of it that day, '
        'shows both pieces of advice and saves; "Edit entry" of a count with '
        'two routes saves its notes with the routes kept', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.map.rawPlacement(
        'redrawn',
        ranch.property.id,
        ranch.northLoop.id,
        from: '2026-09-01',
        shape: toGeoJson(routeLine(8.1)),
      );
      // Logged first: the last count (North Loop alone) is what a new count
      // proposes.
      final several = await ranch.logCount(
        date: DateTime.utc(2026, 8, 10),
        featureIds: {ranch.northLoop.id, ranch.creekRoad.id},
      );
      await ranch.logCount(
        date: DateTime.utc(2026, 11, 28),
        featureIds: {ranch.northLoop.id},
      );
      await ranch.pump(tester);

      await pushTo(tester, AppRoutes.logPractice(ranch.spotlight.practiceKey));
      for (final text in [
        'Two counts of North Loop on Nov 28. If they are one count, delete '
            'one: each adds its acres.',
        'The route changed on Sep 1, 2026, after its visible acres were '
            'measured. Measure again.',
      ]) {
        expect(
          find.descendant(of: routeAdvice, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      await tapSave(tester);
      expect(countPart, findsNothing);
      expect(await liveEntries(ranch.app), hasLength(3));

      await pushTo(tester, AppRoutes.editEntry(several.entry.id));
      expect(
        find.descendant(
          of: routeAdvice,
          matching: find.text('This count names two routes. Remove one.'),
        ),
        findsOneWidget,
      );
      await tester.enterText(
        find.descendant(
          of: field('Notes'),
          matching: find.byType(EditableText),
        ),
        'Two trucks',
      );
      await tapSave(tester);
      expect(countPart, findsNothing);
      final entry = (await liveEntries(ranch.app))
          .singleWhere((e) => e.id == several.entry.id);
      expect(entry.notes, 'Two trucks');
      expect(await linksOf(ranch, several.entry.id), {
        ranch.northLoop.id,
        ranch.creekRoad.id,
      });
    });
  });
  group('QA S07-8 AC2 (round 7): D07-5 retested: a line on the form is the '
      'route', () {
    /// Unplanned census work on a property whose last count ran North Loop
    /// with "Ana and Ben"; [chosen] picked in "Location on map", then the
    /// row adds a count.
    Future<CountRanch> countAfterChoosing(
      WidgetTester tester,
      Future<List<String>> Function(CountRanch ranch) chosen,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {ranch.northLoop.id},
        observers: 'Ana and Ben',
      );
      final ids = await chosen(ranch);
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      await tapShown(tester, find.byKey(const ValueKey('location-on-map')));
      for (final id in ids) {
        final box = find.byKey(ValueKey('picker-feature-$id'));
        await tester.ensureVisible(box);
        await tester.pumpAndSettle();
        await tester.tap(box);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.count));
      await tester.pumpAndSettle();
      expect(countPart, findsOneWidget);
      return ranch;
    }

    /// Saves and returns the new count's links.
    Future<Set<String>> savedLinks(
      WidgetTester tester,
      CountRanch ranch,
    ) async {
      await tapSave(tester);
      expect(countPart, findsNothing);
      final saved = (await liveEntries(ranch.app))
          .singleWhere((entry) => entry.practiceKey == null);
      expect(saved.performedBy, 'Ana and Ben');
      return linksOf(ranch, saved.id);
    }

    testWidgets('QA S07-8 AC2 (round 7, D07-5): a road and a feeder chosen '
        'first: "Route" is the road alone, the observers are proposed, no '
        '"two routes" advice, and Save links the road and the feeder', (
      tester,
    ) async {
      final ranch = await countAfterChoosing(
        tester,
        (ranch) async => [ranch.ranchRoad.id, ranch.feeder.id],
      );
      expect(routeText(tester), startsWith('Ranch Road · '));
      expect(_textOf(tester, 'Observers'), 'Ana and Ben');
      expect(find.textContaining('This count names'), findsNothing);
      expect(await savedLinks(tester, ranch), {
        ranch.ranchRoad.id,
        ranch.feeder.id,
      });
    });

    testWidgets('QA S07-8 AC2 (round 7, D07-5): the last count\'s own route '
        'chosen first is the route, once', (tester) async {
      final ranch = await countAfterChoosing(
        tester,
        (ranch) async => [ranch.northLoop.id],
      );
      expect(
        routeText(tester),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
      expect(find.textContaining('This count names'), findsNothing);
      expect(await savedLinks(tester, ranch), {ranch.northLoop.id});
    });

    testWidgets('QA S07-8 AC2 (round 7, D07-5): an area chosen first (a food '
        'plot) still takes the last count\'s route beside it, with the '
        'observers', (tester) async {
      late String plot;
      final ranch = await countAfterChoosing(tester, (ranch) async {
        plot = (await ranch.map.add(
          ranch.property.id,
          'East plot',
          AreaGeometry.ring([
            gp(30.00, -98.00),
            gp(30.00, -98.01),
            gp(30.01, -98.01),
            gp(30.00, -98.00),
          ]),
        )).id;
        return [plot];
      });
      expect(
        routeText(tester),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
      expect(_textOf(tester, 'Observers'), 'Ana and Ben');
      expect(await savedLinks(tester, ranch), {plot, ranch.northLoop.id});
    });
  });

  group('QA S07-23 (round 9)', () {
    /// "Counts as", read whether "More details" is open or not.
    String amountText(WidgetTester tester) => tester
        .widget<TextFormField>(
          find.widgetWithText(TextFormField, 'Counts as', skipOffstage: false),
        )
        .controller!
        .text;

    testWidgets('QA S07-23 AC2, AC4 (round 9): "Counts as" the user emptied '
        'stays empty when the date moves (an empty field is followed only '
        'when a route is chosen, S07-8 AC9), and a route chosen then '
        'proposes its miles again', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {ranch.northLoop.id},
        practice: ranch.spotlightMiles,
        amount: 7.7,
      );
      await ranch.measure(
        400,
        featureId: ranch.northLoop.id,
        from: DateTime.utc(2026, 9, 1),
        miles: 8.1,
      );
      await ranch.pump(tester);
      await pushTo(
        tester,
        AppRoutes.logPractice(ranch.spotlightMiles.practiceKey),
      );
      expect(amountText(tester), '8.1');

      await tapShown(tester, moreDetails);
      await tester.enterText(
        find.descendant(
          of: field('Counts as'),
          matching: find.byType(EditableText),
        ),
        '',
      );
      await tester.pumpAndSettle();
      // The date moved to Aug 20, when North Loop was 7.70 miles.
      await tapShown(tester, find.widgetWithText(TextFormField, 'Date'));
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(TextField),
        ),
        '08/20/2026',
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(routeText(tester), startsWith('North Loop · 7.70 miles'));
      expect(amountText(tester), '');

      await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
      expect(amountText(tester), '4.1');
    });
  });
}
