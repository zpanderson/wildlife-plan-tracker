// S07-7: the census part of the Entry screen (census_entry_view.dart) and
// "Delete entry"'s question for a census entry (entry_screen.dart). S07-10
// AC4: an observation's part. S07-11 AC8, AC9: a harvest record's part.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/home_helpers.dart' show navTab, useTallScreen;
import '../../../support/photo_widget_helpers.dart' show preparedPhoto;
import '../../../support/schedule_helpers.dart' show pushTo;
import '../../../support/species_helpers.dart'
    show expectNoClippedText, useNarrowLargeText;
import '../../../support/test_app.dart' show TestApp;

/// The Entry screen's census part.
Finder get censusView => find.byKey(const ValueKey('entry-census'));

/// The census part's lines, top to bottom.
List<String> censusLines(WidgetTester tester) {
  final lines = <String>[];
  for (var i = 0; ; i++) {
    final line = find.byKey(ValueKey('entry-census-line-$i'));
    if (line.evaluate().isEmpty) return lines;
    lines.add(tester.widget<Text>(line).data!);
  }
}

/// The text of the census part's heading.
String headingOf(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const ValueKey('entry-census-heading')))
    .data!;

/// The delete dialog's text.
String deleteText(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byWidgetPredicate(
          (w) => w is Text && (w.data ?? '').startsWith('It will no longer'),
        ),
      ),
    )
    .data!;

Future<void> tapDelete(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Delete entry'));
  await tester.pumpAndSettle();
}

/// Deer counted 14, 36, 22 and 18; two feral hogs; a coyote.
const ninetyDeer = {
  deerBucks: 14,
  deerDoes: 36,
  deerFawns: 22,
  deerUnknown: 18,
  hogsUnknown: 2,
  (speciesKey: 'coyote', classKey: 'unidentified'): 1,
};

void main() {
  group('S07-7 AC8: the census part of the Entry screen', () {
    testWidgets('S07-7 AC8: an Other survey shows its heading, its name and '
        'its counts, one line a species, most first, under the entry\'s '
        'fields', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
        name: 'Stand count at the north feeder',
        counts: ninetyDeer,
        performedBy: 'Ana',
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(record.entry.id));

      expect(censusView, findsOneWidget);
      expect(headingOf(tester), 'Other survey');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('entry-census-name')),
          matching: find.text('Stand count at the north feeder'),
        ),
        findsOneWidget,
      );
      expect(censusLines(tester), [
        'White-tailed deer: 14 bucks, 36 does, 22 fawns, 18 unidentified (90)',
        'Feral hog: 2 unidentified (2)',
        'Coyote: 1',
      ]);
      // Under the entry's fields.
      expect(
        tester.getTopLeft(censusView).dy,
        greaterThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('entry-field-performed-by')),
              )
              .dy,
        ),
      );
      expect(
        tester.getTopLeft(censusView).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const ValueKey('entry-logged'))).dy,
        ),
      );
    });

    testWidgets('S07-7 AC8: "Unknown species" and "Other" as "Texts and '
        'labels" give them; a species with one class is its total', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
        counts: {deerBucks: 3},
      );
      final census = censusServiceOf(app);
      for (final key in [
        (speciesKey: 'white_tailed_deer', classKey: 'adult'),
        (speciesKey: 'white_tailed_deer', classKey: 'adult'),
        (speciesKey: 'bison', classKey: 'unidentified'),
        (speciesKey: 'bison', classKey: 'unidentified'),
        (speciesKey: 'bison', classKey: 'unidentified'),
        (speciesKey: 'songbirds', classKey: 'unidentified'),
      ]) {
        await census.addTap(record.detailId, key);
      }
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(record.entry.id));

      expect(censusLines(tester), [
        'White-tailed deer: 3 bucks, 2 other (5)',
        'Unknown species: 3',
        'Songbirds: 1',
      ]);
    });

    testWidgets('S07-7 AC8: a survey with no counts says "Nothing counted"', (
      tester,
    ) async {
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(record.entry.id));
      expect(censusLines(tester), ['Nothing counted']);
    });

    testWidgets('S07-7 AC8: the heading is the kind\'s: a method this build '
        'doesn\'t know is "Other survey", a spotlight survey "Spotlight '
        'count"', (tester) async {
      final (app, property, _) = await censusApp();
      Future<LogEntry> entry() {
        app.now = app.now.add(const Duration(seconds: 1));
        return app.entries.add(
          EntryFields(
            propertyId: property.id,
            activity: Activity.census,
            startDate: DateTime.utc(2026, 8, 3),
            description: 'Counted',
          ),
        );
      }

      final camera = await entry();
      await seedSurvey(app, camera.id, method: 'cameraTrap', name: 'Trail cam');
      final spotlight = await entry();
      await seedSurvey(app, spotlight.id, method: CensusMethods.spotlight);
      await pumpCensusApp(tester, app);

      await pushTo(tester, AppRoutes.entry(camera.id));
      expect(headingOf(tester), 'Other survey');
      expect(find.text('Trail cam'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await pushTo(tester, AppRoutes.entry(spotlight.id));
      expect(headingOf(tester), 'Spotlight count');
      expect(censusLines(tester), ['Nothing counted']);
    });

    testWidgets('S07-7 AC8: a plain entry shows no census part', (
      tester,
    ) async {
      final (app, property, practices) = await censusApp();
      final entry = await app.logWork(
        propertyId: property.id,
        practice: practices[0],
        date: DateTime.utc(2026, 8, 3),
        amount: 1,
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(find.byKey(const ValueKey('entry-title')), findsOneWidget);
      expect(censusView, findsNothing);
    });

    testWidgets('S07-7 AC8: the part follows the counts as they change', (
      tester,
    ) async {
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
        counts: {deerDoes: 2},
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(record.entry.id));
      expect(censusLines(tester), ['White-tailed deer: 2 does (2)']);

      await settle(
        tester,
        censusServiceOf(app).addTap(record.detailId, deerDoes),
      );
      await tester.pumpAndSettle();
      expect(censusLines(tester), ['White-tailed deer: 3 does (3)']);
    });
  });

  group('S07-7 AC9: "Delete entry" on a census entry', () {
    testWidgets('S07-7 AC9: a survey\'s question adds "Its counts are deleted '
        'with it."', (tester) async {
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
        counts: {deerBucks: 3},
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(record.entry.id));
      await tapDelete(tester);
      expect(
        deleteText(tester),
        'It will no longer count toward 2026 progress. Its counts are '
        'deleted with it.',
      );
    });

    testWidgets('S07-7 AC9: with photos, "Its counts and 2 photos are deleted '
        'with it."', (tester) async {
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
      );
      await PhotoRepository(
        app.db,
        clock: app.clock,
        currentUserId: () async => 'local:test-user',
      ).addAll([
        preparedPhoto(property.id, name: 'IMG_0001.jpg'),
        preparedPhoto(property.id, name: 'IMG_0002.jpg'),
      ], entryId: record.entry.id);
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(record.entry.id));
      await tapDelete(tester);
      expect(
        deleteText(tester),
        'It will no longer count toward 2026 progress. Its counts and 2 '
        'photos are deleted with it.',
      );
    });

    testWidgets('S07-7 AC9: a harvest record\'s question adds "Its harvest '
        'details are deleted with it."', (tester) async {
      final (app, property, _) = await censusApp();
      final record = await censusServiceOf(app).add(
        EntryFields(
          propertyId: property.id,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 11, 14),
          description: 'Harvest record',
        ),
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.male,
          ageYears: 3.5,
          weightLb: 142,
        ),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(record.entry.id));
      expect(headingOf(tester), 'Harvest record');
      // S07-11 (2026-12-15): the harvest's own lines (S07-11 AC8) in place
      // of its tile line, which S07-7 showed until then.
      expect(censusLines(tester), [
        'White-tailed deer · Buck',
        'Age: 3.5 years',
        'Weight: 142 lb',
      ]);
      await tapDelete(tester);
      expect(
        deleteText(tester),
        'It will no longer count toward 2026 progress. Its harvest details '
        'are deleted with it.',
      );
    });

    testWidgets('S07-7 AC9: a plain entry\'s question is as before', (
      tester,
    ) async {
      final (app, property, practices) = await censusApp();
      final entry = await app.logWork(
        propertyId: property.id,
        practice: practices[0],
        date: DateTime.utc(2026, 8, 3),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(entry.id));
      await tapDelete(tester);
      expect(
        deleteText(tester),
        'It will no longer count toward 2026 progress.',
      );
    });

    testWidgets('S07-7 AC9: after the delete, "Undo" restores the entry with '
        'its census rows, a line undone earlier staying deleted', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
        counts: {deerBucks: 3},
      );
      final census = censusServiceOf(app);
      final undone = await census.addTap(record.detailId, deerDoes);
      await census.undoTap(undone);
      await census.addTap(record.detailId, deerDoes);
      // The delete comes later than the undone tap (D3: a restore brings
      // back the rows deleted at the delete's moment only).
      app.now = app.now.add(const Duration(minutes: 1));
      await pumpCensusApp(tester, app);
      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('entry-${record.entry.id}')));
      await tester.pumpAndSettle();
      await tapDelete(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(await liveEntries(app), isEmpty);
      expect(await countsOf(app, record.detailId), isEmpty);
      expect(
        (await surveysOf(app, record.entry.id)).single.deletedAt,
        isNotNull,
      );

      await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
      await tester.pumpAndSettle();
      expect((await liveEntries(app)).single.id, record.entry.id);
      expect((await surveysOf(app, record.entry.id)).single.deletedAt, isNull);
      expect(await countsOf(app, record.detailId), {deerBucks: 3, deerDoes: 1});
      expect(find.byKey(ValueKey('entry-${record.entry.id}')), findsOneWidget);
    });
  });

  group('S07-7 AC11: the Entry screen at 320 dp and 200% text', () {
    for (final brightness in Brightness.values) {
      testWidgets('S07-7 AC11 (${brightness.name}): the census part doesn\'t '
          'overflow and no text is cut', (tester) async {
        final (app, property, practices) = await censusApp();
        final record = await logOtherSurvey(
          app,
          property.id,
          practice: practices[1],
          date: DateTime.utc(2026, 8, 3),
          name: 'A survey with a rather long name, to wrap on a phone',
          counts: ninetyDeer,
        );
        await useNarrowLargeText(tester, brightness);
        await pumpCensusApp(tester, app);
        await pushTo(tester, AppRoutes.entry(record.entry.id));
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('entry-census-line-2')),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expectNoClippedText(tester, censusView);
        final width = tester.getSize(censusView).width;
        expect(width, lessThanOrEqualTo(320));
      });
    }
  });

  group("S07-10 AC4: an observation's part of the Entry screen", () {
    /// An observation from [observedFrom] with [counts], logged under
    /// "Camera survey".
    Future<String> observation(
      TestApp app,
      String propertyId,
      PlannedPractice practice, {
      String? observedFrom,
      Map<CountKey, int> counts = const {},
    }) async {
      app.now = app.now.add(const Duration(seconds: 1));
      final record = await censusServiceOf(app).add(
        EntryFields(
          propertyId: propertyId,
          practiceKey: practice.practiceKey,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 8, 3),
        ),
        SurveyFields(
          method: CensusMethods.incidental,
          observedFrom: observedFrom,
        ),
        counts: counts,
      );
      return record.entry.id;
    }

    testWidgets('S07-10 AC4: it shows "Observation", "Observed from: Feeder" '
        'and its counts', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final id = await observation(
        app,
        property.id,
        practices[1],
        observedFrom: ObservedFromWords.feeder,
        counts: {deerBucks: 2, deerDoes: 5, deerFawns: 3},
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(id));

      expect(headingOf(tester), 'Observation');
      expect(censusLines(tester), [
        'Observed from: Feeder',
        'White-tailed deer: 2 bucks, 5 does, 3 fawns (10)',
      ]);
      expect(find.byKey(const ValueKey('entry-census-name')), findsNothing);
    });

    testWidgets("S07-10 AC4: a word this build doesn't know shows as stored; "
        'none recorded shows no line', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final unknown = await observation(
        app,
        property.id,
        practices[1],
        observedFrom: 'treeStand',
      );
      final none = await observation(app, property.id, practices[1]);
      await pumpCensusApp(tester, app);

      await pushTo(tester, AppRoutes.entry(unknown));
      expect(censusLines(tester), [
        'Observed from: treeStand',
        'Nothing counted',
      ]);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await pushTo(tester, AppRoutes.entry(none));
      expect(headingOf(tester), 'Observation');
      expect(censusLines(tester), ['Nothing counted']);
    });
  });

  group("S07-11 AC8, AC9: a harvest record's part", () {
    /// Logs a harvest record of [fields] on Nov 14, 2026.
    Future<String> logHarvest(
      TestApp app,
      String propertyId,
      HarvestFields fields,
    ) async {
      app.now = app.now.add(const Duration(seconds: 1));
      final record = await censusServiceOf(app).add(
        EntryFields(
          propertyId: propertyId,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 11, 14),
          description: 'Harvest record',
          performedBy: 'Ana',
        ),
        fields,
      );
      return record.entry.id;
    }

    Finder adviceIn(Finder view) => find.descendant(
      of: view,
      matching: find.byKey(const ValueKey('entry-census-advice')),
    );

    testWidgets('S07-11 AC8: the part shows the lines of "Texts and labels", '
        'and the tile "White-tailed deer · Buck · 3.5 years · 142 lb"', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, _) = await censusApp();
      final id = await logHarvest(
        app,
        property.id,
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.male,
          ageYears: 3.5,
          ageClass: AgeClasses.adult,
          weightLb: 142,
          weightKind: WeightKinds.fieldDressed,
          measurements: {
            HarvestMeasureKeys.pointsLeft: 4,
            HarvestMeasureKeys.pointsRight: 4,
            HarvestMeasureKeys.insideSpreadIn: 16.25,
            HarvestMeasureKeys.mainBeamLeftIn: 17.5,
            HarvestMeasureKeys.mainBeamRightIn: 17.375,
            HarvestMeasureKeys.baseLeftIn: 4.5,
            HarvestMeasureKeys.baseRightIn: 4.625,
            HarvestMeasureKeys.grossScoreIn: 142.625,
          },
        ),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(id));
      expect(headingOf(tester), 'Harvest record');
      expect(censusLines(tester), [
        'White-tailed deer · Buck',
        'Age: 3.5 years · Adult',
        'Weight: 142 lb, field dressed',
        'Antler points: 4 left, 4 right',
        'Inside spread: 16.25 in',
        'Main beam left: 17.5 in',
        'Main beam right: 17.375 in',
        'Base circumference left: 4.5 in',
        'Base circumference right: 4.625 in',
        'Gross score: 142.625 in',
      ]);
      // It has every datum TPWD asks for: no advice.
      expect(adviceIn(censusView), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(ValueKey('entry-$id')),
          matching: find.text('White-tailed deer · Buck · 3.5 years · 142 lb'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('S07-11 AC8: a bag of birds: "Number harvested: 12", and the '
        'tile "12 mourning doves"', (tester) async {
      useTallScreen(tester);
      final (app, property, _) = await censusApp();
      final id = await logHarvest(
        app,
        property.id,
        const HarvestFields(speciesKey: 'mourning_dove', quantity: 12),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(id));
      expect(censusLines(tester), ['Mourning dove', 'Number harvested: 12']);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(ValueKey('entry-$id')),
          matching: find.text('12 mourning doves'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('S07-11 AC9: a buck without antler data is advised on the '
        'Entry screen; a doe with her age and weight, or a hog, is not', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, _) = await censusApp();
      final buck = await logHarvest(
        app,
        property.id,
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.male,
          ageYears: 3.5,
          weightLb: 142,
        ),
      );
      final doe = await logHarvest(
        app,
        property.id,
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.female,
          ageYears: 2.5,
          weightLb: 98,
        ),
      );
      final hog = await logHarvest(
        app,
        property.id,
        const HarvestFields(speciesKey: 'feral_hog', sex: HarvestSexes.male),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.entry(buck));
      expect(adviceIn(censusView), findsOneWidget);
      expect(
        find.descendant(
          of: adviceIn(censusView),
          matching: find.textContaining(
            'TPWD asks for the age, weight and antler data of every deer '
            'harvested.',
          ),
        ),
        findsOneWidget,
      );
      for (final id in [doe, hog]) {
        await tester.pageBack();
        await tester.pumpAndSettle();
        await pushTo(tester, AppRoutes.entry(id));
        expect(censusView, findsOneWidget);
        expect(adviceIn(censusView), findsNothing, reason: id);
      }
    });
  });

  group('S07-31 AC2: the tile and the Entry screen say what it counts', () {
    testWidgets('S07-31 AC2: an amount in each reads "1 count", "3 '
        'observations", "2 surveys" on the tile and the Entry screen; other '
        'units are unchanged', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      Future<LogEntry> entry(double amount, PracticeUnit unit) {
        app.now = app.now.add(const Duration(seconds: 1));
        return app.entries.add(
          EntryFields(
            propertyId: property.id,
            activity: Activity.census,
            startDate: DateTime.utc(2026, 8, 3),
            description: 'Counted',
            amount: amount,
            unit: unit,
          ),
        );
      }

      final spotlight = await entry(1, PracticeUnit.each);
      await seedSurvey(app, spotlight.id, method: CensusMethods.spotlight);
      final observation = await entry(3, PracticeUnit.each);
      await seedSurvey(app, observation.id, method: CensusMethods.incidental);
      final survey = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 4),
        amount: 2,
      );
      final miles = await entry(4.5, PracticeUnit.miles);
      await seedSurvey(app, miles.id, method: CensusMethods.spotlight);
      final expected = {
        spotlight.id: '1 count',
        observation.id: '3 observations',
        survey.entry.id: '2 surveys',
        miles.id: '4.5 miles',
      };
      await pumpCensusApp(tester, app);
      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      for (final MapEntry(key: id, value: words) in expected.entries) {
        final tile = find.byKey(ValueKey('entry-$id'));
        await tester.ensureVisible(tile);
        expect(
          find.descendant(of: tile, matching: find.text(words)),
          findsOneWidget,
          reason: words,
        );
        expect(
          find.descendant(of: tile, matching: find.textContaining(' each')),
          findsNothing,
          reason: words,
        );
      }
      for (final MapEntry(key: id, value: words) in expected.entries) {
        await pushTo(tester, AppRoutes.entry(id));
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('entry-field-amount')),
            matching: find.text(words),
          ),
          findsOneWidget,
          reason: words,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });
  });
}
