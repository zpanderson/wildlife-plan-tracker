// QA for a count's "Route" and its picker (features/log/census/
// route_field.dart; S07-8 AC3, AC6, AC11), round 5: the rows' miles and
// visible acres by the count's date (a route redrawn, a measurement from a
// later date), "Route" following a date moved, a link another writer added
// while the form was open (D41), and the picker at 320 dp and 200% text.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/count_form_helpers.dart';
import '../../../support/discard_helpers.dart' show discardChangesDialog;
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/route_visibility_helpers.dart' show routeLine;
import '../../../support/schedule_helpers.dart' show pushTo;
import '../../../support/species_helpers.dart'
    show expectNoClippedText, useNarrowLargeText;

const _needs = "Acres per deer needs the route's visible acres.";

/// Moves the form's date to [text] (MM/DD/YYYY) with the date picker.
Future<void> _moveDate(WidgetTester tester, String text) async {
  await tapShown(tester, find.byKey(const ValueKey('date-Date')));
  await tester.tap(find.byTooltip('Switch to input'));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    ),
    text,
  );
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// Closes the route picker without a choice.
Future<void> _closePicker(WidgetTester tester) async {
  await tester.tapAt(const Offset(10, 10));
  await tester.pumpAndSettle();
}

void main() {
  group('QA S07-8 AC3 (round 5): the rows on the count\'s date', () {
    testWidgets('QA S07-8 AC3, AC6 (round 5): a route redrawn on Sep 1 and '
        'measured from Sep 1 reads its new miles and acres on Nov 28 and its '
        'old miles with "No visible acres" on Aug 12, in the picker and in '
        '"Route", whose advice and "Add visible acres" follow the date', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.map.rawPlacement(
        'creek-redrawn',
        ranch.property.id,
        ranch.creekRoad.id,
        from: '2026-09-01',
        shape: toGeoJson(routeLine(5, longitude: -98.3)),
      );
      await ranch.measure(
        300,
        featureId: ranch.creekRoad.id,
        from: DateTime.utc(2026, 9, 1),
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.spotlight.practiceKey));

      // Nov 28: the redrawn line, measured.
      await tapShown(tester, routeField);
      expect(
        choiceText(tester, routeChoice(ranch.creekRoad.id)),
        allOf(
          startsWith('Creek Road · 5.0'),
          endsWith(' miles · 300.00 visible acres'),
        ),
      );
      expect(
        choiceText(tester, routeChoice(ranch.northLoop.id)),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
      await tester.tap(routeChoice(ranch.creekRoad.id));
      await tester.pumpAndSettle();
      expect(routeText(tester), endsWith(' · 300.00 visible acres'));
      expect(find.text(_needs), findsNothing);
      expect(addVisibleAcres, findsNothing);

      // Aug 12: the line as it stood, before its measurement.
      await _moveDate(tester, '08/12/2026');
      expect(
        routeText(tester),
        allOf(startsWith('Creek Road · 4.1'), endsWith(' · No visible acres')),
      );
      // 2026-12-21 (S08-5, C7): a live route without acres says so in one
      // line, "No visible acres yet." with "Add them", in the advice's
      // place.
      expect(
        find.descendant(
          of: routeAdvice,
          matching: find.text('No visible acres yet.'),
        ),
        findsOneWidget,
      );
      expect(addVisibleAcres, findsOneWidget);
      await tapShown(tester, routeField);
      expect(
        choiceText(tester, routeChoice(ranch.creekRoad.id)),
        allOf(startsWith('Creek Road · 4.1'), endsWith(' · No visible acres')),
      );
      // A measurement from the beginning is in effect on any date.
      expect(
        choiceText(tester, routeChoice(ranch.northLoop.id)),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
      await _closePicker(tester);

      // The advice never blocks: Save writes the count on Aug 12.
      await tapSave(tester);
      expect(countPart, findsNothing);
      final entry = (await liveEntries(ranch.app)).single;
      expect(entry.startDate, DateTime.utc(2026, 8, 12));
      expect(await linksOf(ranch, entry.id), {ranch.creekRoad.id});
    });

    testWidgets('QA S07-8 AC3 (round 5): a deleted line isn\'t offered, and '
        'a line put on the map after the count\'s date isn\'t either', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final gone = await ranch.map.add(
        ranch.property.id,
        'Old Loop',
        routeLine(2, longitude: -98.7),
        type: MapFeatureType.spotlightRoute,
      );
      await ranch.db.customStatement(
        "UPDATE map_features SET deleted_at = '2026-11-01T00:00:00.000Z' "
        'WHERE id = ?',
        [gone.id],
      );
      final late = await ranch.map.add(
        ranch.property.id,
        'New Loop',
        routeLine(2, longitude: -98.8),
        type: MapFeatureType.spotlightRoute,
      );
      // New Loop is on the map from Oct 1 only: its first placement dated.
      await ranch.db.customStatement(
        "UPDATE map_feature_placements SET effective_from = '2026-10-01' "
        'WHERE map_feature_id = ?',
        [late.id],
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.spotlight.practiceKey));
      await tapShown(tester, routeField);
      expect(routeChoice(gone.id), findsNothing);
      expect(routeChoice(late.id), findsOneWidget);
      await _closePicker(tester);
      await _moveDate(tester, '09/30/2026');
      await tapShown(tester, routeField);
      expect(routeChoice(gone.id), findsNothing);
      expect(routeChoice(late.id), findsNothing);
      expect(routeChoice(ranch.northLoop.id), findsOneWidget);
    });
  });

  group('QA S07-8 AC3 (round 5): only that link changes (D41)', () {
    // D07-4: the census Save's "opened" features are the edit screen's
    // current links (`widget.featureIds`), which follow the database, not
    // the ones the form opened with; so a link another writer adds while
    // the form is open reads as removed by the user. Both tests failed on
    // the round 5 build; unskipped with the fix (developer, 2026-12-16).
    Future<(CountRanch, String, String)> openWithLinkAdded(
      WidgetTester tester,
    ) async {
      final ranch = await CountRanch.make();
      final south = await ranch.map.feeder(ranch.property.id, 'South feeder');
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id, ranch.feeder.id},
        observers: 'Ana',
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(routeText(tester), startsWith('North Loop · '));
      // Another writer (a later sync, say) links the south feeder.
      await settle(
        tester,
        EntryFeatureRepository(
          ranch.db,
          clock: ranch.app.clock,
          currentUserId: () async => 'other-user',
        ).setFeatures(record.entry.id, {
          ranch.northLoop.id,
          ranch.feeder.id,
          south.id,
        }),
      );
      await tester.pumpAndSettle();
      expect(countPart, findsOneWidget);
      return (ranch, record.entry.id, south.id);
    }

    testWidgets('QA S07-8 AC3 (round 5, D07-4): a point another writer links '
        'to the count while "Edit entry" is open stays when the route is '
        "changed and saved; only the old route's link goes", (tester) async {
      useTallScreen(tester);
      final (ranch, entryId, south) = await openWithLinkAdded(tester);
      await chooseRoute(tester, routeChoice(ranch.creekRoad.id));
      await tapSave(tester);
      expect(await linksOf(ranch, entryId), {
        ranch.creekRoad.id,
        ranch.feeder.id,
        south,
      });
      // Failed on the round 5 build: the south feeder's link was removed.
    });

    testWidgets('QA S07-8 AC3 (round 5, D07-4): a Save of the notes alone '
        'keeps a link another writer added while "Edit entry" was open', (
      tester,
    ) async {
      useTallScreen(tester);
      final (ranch, entryId, south) = await openWithLinkAdded(tester);
      await tester.enterText(
        find.descendant(
          of: find.widgetWithText(TextFormField, 'Notes'),
          matching: find.byType(EditableText),
        ),
        'Clear night',
      );
      await tapSave(tester);
      expect(await linksOf(ranch, entryId), {
        ranch.northLoop.id,
        ranch.feeder.id,
        south,
      });
      // Failed on the round 5 build: the south feeder's link was removed.
    });

    testWidgets('QA S07-8 AC3 (round 5): choosing the route the count '
        'already has changes nothing: leaving asks nothing and Save writes '
        'no link', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id, ranch.feeder.id},
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await chooseRoute(tester, routeChoice(ranch.northLoop.id));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(countPart, findsNothing);
      expect(await linksOf(ranch, record.entry.id), {
        ranch.northLoop.id,
        ranch.feeder.id,
      });
    });
  });

  group('QA S07-8 AC11 (round 5): the picker at 320 dp and 200% text', () {
    for (final brightness in Brightness.values) {
      testWidgets('QA S07-8 AC11 (round 5, ${brightness.name}): the route '
          'picker and "Route" with a long name don\'t overflow or cut text, '
          'and each row is at least 48 dp high', (tester) async {
        final ranch = await CountRanch.make();
        final long = await ranch.map.add(
          ranch.property.id,
          'The very long north pasture spotlight loop past the creek crossing',
          routeLine(12.34, longitude: -98.9),
          type: MapFeatureType.spotlightRoute,
        );
        await useNarrowLargeText(tester, brightness);
        await ranch.pump(tester);
        await pushTo(
          tester,
          AppRoutes.logPractice(ranch.spotlight.practiceKey),
        );
        await tapShown(tester, routeField);
        expect(tester.takeException(), isNull);
        for (final row in [
          noRouteChoice,
          routeChoice(long.id),
          routeChoice(ranch.northLoop.id),
        ]) {
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          expect(
            tester.getSize(row).height,
            greaterThanOrEqualTo(48),
            reason: '$row',
          );
          expectNoClippedText(tester, row);
        }
        await tester.tap(routeChoice(long.id));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(routeText(tester), startsWith('The very long north pasture'));
        expectNoClippedText(tester, routeField);
        expect(tester.getSize(routeField).height, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
