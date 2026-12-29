// S07-7: census in "Log work". The Log work form's one place for a census
// part (entry_form_screen.dart), the row "Add counts or a harvest record"
// and its choice (kind_choice_sheet.dart), the Other survey part
// (other_survey_part.dart) and its counts table (counts_table.dart).
// S08-8 L6 (2026-12-21): plain words in the finders: "Who did it" was
// "Performed by".
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart'
    show LoggedFix;
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/features/log/census/census_parts.dart';
import 'package:wildlife_plan_tracker/features/log/census/counts_table.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/census_helpers.dart' show buck;
import '../../../support/count_form_helpers.dart' show CountRanch;
import '../../../support/discard_helpers.dart';
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/nest_box_helpers.dart' show addNestBox;
import '../../../support/schedule_helpers.dart' show pushTo;
import '../../../support/species_helpers.dart'
    show expectNoClippedText, useNarrowLargeText;
import '../../../support/tally_helpers.dart' show startCountingButton, tally;
import '../../../support/test_app.dart';
import '../../../support/test_dates.dart' show localDate, localDateAfter;

/// The Log work form's heading, under the app bar.
Finder get header => find.byKey(const ValueKey('log-header'));

/// The activity dropdown of unplanned work.
Finder get activityField => find.byType(DropdownButtonFormField<Activity>);

/// "Date range".
Finder get dateRange => find.byKey(const ValueKey('date-range-toggle'));

/// The date field labeled [label].
Finder dateField(String label) => find.byKey(ValueKey('date-$label'));

/// The text of the text form field labeled [label].
String textOf(WidgetTester tester, String label) => tester
    .widget<EditableText>(
      find.descendant(of: field(label), matching: find.byType(EditableText)),
    )
    .controller
    .text;

/// The text in the counts table's cell of [key].
String cellText(WidgetTester tester, CountKey key) =>
    tester.widget<EditableText>(textIn(countCell(key))).controller.text;

/// The labels of [speciesKey]'s row, left to right.
List<String> rowLabels(WidgetTester tester, String speciesKey) => [
  for (final decorator in tester.widgetList<InputDecorator>(
    find.descendant(
      of: find.byKey(ValueKey('counts-row-$speciesKey')),
      matching: find.byType(InputDecorator),
    ),
  ))
    decorator.decoration.labelText!,
];

/// Opens Log work for [practice].
Future<void> openPractice(WidgetTester tester, PlannedPractice practice) =>
    pushTo(tester, AppRoutes.logPractice(practice.practiceKey));

/// A plain census entry under [practice] (made before v0.7.0), or
/// unplanned census work without one.
Future<LogEntry> plainCensusEntry(
  TestApp app,
  String propertyId, {
  PlannedPractice? practice,
  DateTime? date,
  double? hours,
}) {
  app.now = app.now.add(const Duration(seconds: 1));
  return app.entries.add(
    EntryFields(
      propertyId: propertyId,
      practiceKey: practice?.practiceKey,
      activity: Activity.census,
      startDate: date ?? DateTime.utc(2026, 8, 12),
      amount: practice == null ? null : 1,
      unit: practice?.unit,
      description: practice == null ? 'Counted deer' : null,
      performedBy: 'Ana',
      hours: hours,
    ),
  );
}

/// A census service whose writes fail with [error], or wait for [hold].
class _CensusFake extends CensusService {
  _CensusFake(TestApp app)
    : super(db: app.db, entryService: censusServiceOf(app).entryService);

  Object? error;
  Completer<void>? hold;
  var adds = 0;
  var updates = 0;

  @override
  Future<CensusRecord> add(
    EntryFields entry,
    CensusDetailFields detail, {
    Iterable<String> featureIds = const [],
    Map<CountKey, int> counts = const {},
    PhotoChanges photoChanges = PhotoChanges.none,
    DocumentChanges documentChanges = DocumentChanges.none,
    DetailChanges detailChanges = DetailChanges.none,
    LoggedFix? loggedPosition,
  }) async {
    adds++;
    await hold?.future;
    if (error case final error?) throw error;
    return super.add(
      entry,
      detail,
      featureIds: featureIds,
      counts: counts,
      photoChanges: photoChanges,
      documentChanges: documentChanges,
      detailChanges: detailChanges,
      loggedPosition: loggedPosition,
    );
  }

  @override
  Future<EntryUpdate> update(
    String entryId, {
    required CensusFormValues opened,
    required CensusFormValues now,
    PhotoChanges photoChanges = PhotoChanges.none,
    DocumentChanges documentChanges = DocumentChanges.none,
    DetailChanges detailChanges = DetailChanges.none,
  }) async {
    updates++;
    await hold?.future;
    if (error case final error?) throw error;
    return super.update(
      entryId,
      opened: opened,
      now: now,
      photoChanges: photoChanges,
      documentChanges: documentChanges,
      detailChanges: detailChanges,
    );
  }
}

/// Pumps the app with [census] as the census write path.
Future<void> pumpWithCensus(
  WidgetTester tester,
  TestApp app,
  CensusService census, {
  Map<CensusKind, CensusPartMaker>? parts,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...censusOverrides(app, parts: parts),
        censusServiceProvider.overrideWithValue(census),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('S07-7 AC1: the form is chosen at the route', () {
    testWidgets('S07-7 AC1: /log/new with a practice whose kind is built opens '
        'the Log work form with that part, and no row', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app, parts: spotlightOpensOtherSurvey);
      await openPractice(tester, practices[0]);

      expect(appBarText('Log work'), findsOneWidget);
      expect(
        find.descendant(of: header, matching: find.text('Spotlight counts')),
        findsOneWidget,
      );
      expect(otherSurveyPart, findsOneWidget);
      expect(censusRow, findsNothing);
    });

    testWidgets('S07-7 AC1: a kind not built yet ("Spotlight counts" with a '
        'map without the count) or none (a practice typed by hand, unplanned '
        'census work) opens the Log work form with the row', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      // S07-8 (2026-12-14): the built parts have the count now, so the map
      // without it stands for a kind not built.
      await pumpCensusApp(tester, app, parts: otherSurveyOnly);

      for (final route in [
        AppRoutes.logPractice(practices[0].practiceKey),
        AppRoutes.logPractice(practices[1].practiceKey),
        AppRoutes.logUnplannedWork(Activity.census),
      ]) {
        await pushTo(tester, route);
        expect(appBarText('Log work'), findsOneWidget, reason: route);
        expect(censusRow, findsOneWidget, reason: route);
        expect(otherSurveyPart, findsNothing, reason: route);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('S07-7 AC1: "Edit entry" follows what the entry has, never its '
        'practice: an Other survey under "Camera survey" opens its part with '
        'its name and counts', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
        name: 'Stand count at the north feeder',
        counts: {deerBucks: 3, deerDoes: 5, hogsUnknown: 2},
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));

      expect(appBarText('Edit entry'), findsOneWidget);
      expect(otherSurveyPart, findsOneWidget);
      expect(censusRow, findsNothing);
      expect(textOf(tester, 'Survey name'), 'Stand count at the north feeder');
      expect(cellText(tester, deerBucks), '3');
      expect(cellText(tester, deerDoes), '5');
      expect(cellText(tester, deerFawns), '');
      expect(cellText(tester, hogsUnknown), '2');
    });

    testWidgets('S07-7 AC1: an entry whose detail row is of a kind not built '
        '(a spotlight survey, with a map without the count) edits as the '
        'plain form, with no row (observation 9)', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final entry = await plainCensusEntry(
        app,
        property.id,
        practice: practices[0],
      );
      await seedSurvey(app, entry.id, method: CensusMethods.spotlight);
      // S07-8 (2026-12-14): the count is built now; the map without it.
      await pumpCensusApp(tester, app, parts: otherSurveyOnly);
      await pushTo(tester, AppRoutes.editEntry(entry.id));

      expect(appBarText('Edit entry'), findsOneWidget);
      expect(otherSurveyPart, findsNothing);
      expect(censusRow, findsNothing);
      expect(field('Who did it'), findsOneWidget);
    });
  });

  testWidgets('S07-7 AC1: unplanned census work with a detail row of a kind '
      'not built keeps its activity Census, with no row', (tester) async {
    useTallScreen(tester);
    final (app, property, _) = await censusApp();
    final entry = await plainCensusEntry(app, property.id);
    await seedSurvey(app, entry.id, method: CensusMethods.spotlight);
    // S07-8 (2026-12-14): the count is built now; the map without it.
    await pumpCensusApp(tester, app, parts: otherSurveyOnly);
    await pushTo(tester, AppRoutes.editEntry(entry.id));

    expect(censusRow, findsNothing);
    final dropdown = tester.widget<DropdownButton<Activity>>(
      find.descendant(
        of: activityField,
        matching: find.byType(DropdownButton<Activity>),
      ),
    );
    expect(dropdown.onChanged, isNull);
    expect(dropdown.value, Activity.census);
  });

  group('S07-7 AC3: a plain entry made before v0.7.0', () {
    testWidgets('S07-7 AC3: "Edit entry" of a plain entry under "Spotlight '
        'counts" is the plain Log work form with the row, even where '
        '"Spotlight counts" opens a part; saving changes its fields and adds '
        'no survey', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final entry = await plainCensusEntry(
        app,
        property.id,
        practice: practices[0],
      );
      await pumpCensusApp(tester, app, parts: spotlightOpensOtherSurvey);
      await pushTo(tester, AppRoutes.editEntry(entry.id));

      expect(otherSurveyPart, findsNothing);
      expect(censusRow, findsOneWidget);
      expect(field('Who did it'), findsOneWidget);
      expect(field('Counts'), findsOneWidget);
      expect(dateRange, findsOneWidget);

      await tester.enterText(field('Who did it'), 'Ana and Luis');
      await tapSave(tester);

      final saved = (await liveEntries(app)).single;
      expect(saved.performedBy, 'Ana and Luis');
      expect(await surveysOf(app, entry.id), isEmpty);
      expect(await app.db.select(app.db.censusCounts).get(), isEmpty);
    });
  });

  group('S07-7 AC4: "Add counts or a harvest record"', () {
    testWidgets('S07-7 AC4: the row shows at the top for unplanned census '
        'work, a practice typed by hand, a catalog census practice without '
        'a kind and a saved plain census entry', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp(
        practices: [
          ...censusPractices(),
          censusPractice('Aerial survey', catalogKey: 'aerial_surveys'),
        ],
      );
      final entry = await plainCensusEntry(app, property.id);
      await pumpCensusApp(tester, app);

      for (final route in [
        AppRoutes.logUnplannedWork(Activity.census),
        AppRoutes.logPractice(practices[1].practiceKey),
        AppRoutes.logPractice(practices[3].practiceKey),
        AppRoutes.editEntry(entry.id),
      ]) {
        await pushTo(tester, route);
        expect(censusRow, findsOneWidget, reason: route);
        expect(
          find.descendant(
            of: censusRow,
            matching: find.text('Add counts or a harvest record'),
          ),
          findsOneWidget,
        );
        // At the top: above the date and every entry field.
        expect(
          tester.getTopLeft(censusRow).dy,
          lessThan(tester.getTopLeft(dateField('Date')).dy),
          reason: route,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('S07-7 AC4: no row for work of another activity', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await openPractice(tester, practices[2]);
      expect(find.text('Brush management'), findsWidgets);
      expect(censusRow, findsNothing);
    });

    testWidgets('S07-7 AC4: it hides when "Date range" is turned on, and when '
        'the activity changes', (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await censusApp();
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      expect(censusRow, findsOneWidget);

      await tapShown(tester, dateRange);
      expect(censusRow, findsNothing);
      await tapShown(tester, dateRange);
      expect(censusRow, findsOneWidget);

      await tapShown(tester, activityField);
      await tester.tap(find.text('Habitat control').last);
      await tester.pumpAndSettle();
      expect(censusRow, findsNothing);
      await tapShown(tester, activityField);
      await tester.tap(find.text('Census counts').last);
      await tester.pumpAndSettle();
      expect(censusRow, findsOneWidget);
    });

    testWidgets('S07-7 AC4, S07-10 AC1, S07-11 AC1: tapping it offers the '
        'kinds built ("Observation", "Other survey", "Harvest record") with '
        '"Cancel", which adds nothing', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      // S07-8 (2026-12-14): the count is built now; the map without it.
      // S07-10 (2026-12-14, at the merge): with the observation, which the
      // row now offers.
      // S07-11 (2026-12-15): with the harvest, which the row now offers.
      await pumpCensusApp(
        tester,
        app,
        parts: {
          ...otherSurveyOnly,
          CensusKind.observation: builtCensusParts[CensusKind.observation]!,
          CensusKind.harvest: builtCensusParts[CensusKind.harvest]!,
        },
      );
      await openPractice(tester, practices[1]);

      await tapShown(tester, censusRow);
      expect(kindChoice, findsOneWidget);
      expect(
        find.descendant(
          of: kindChoice,
          matching: find.text('Add counts or a harvest record'),
        ),
        findsOneWidget,
      );
      expect(kindOption(CensusKind.otherSurvey), findsOneWidget);
      expect(find.text('Other survey'), findsOneWidget);
      // S07-10 AC1: the row now offers "Observation".
      expect(kindOption(CensusKind.observation), findsOneWidget);
      expect(find.text('Observation'), findsOneWidget);
      // S07-11 AC1: the row now offers "Harvest record".
      expect(kindOption(CensusKind.harvest), findsOneWidget);
      expect(find.text('Harvest record'), findsOneWidget);
      expect(kindOption(CensusKind.count), findsNothing);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(kindChoice, findsNothing);
      expect(otherSurveyPart, findsNothing);
      expect(
        find.byKey(const ValueKey('census-part-observation')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('census-part-harvest')), findsNothing);
      expect(censusRow, findsOneWidget);
    });

    testWidgets('S07-7 AC4: the choice offers the kinds of the map, in the '
        "row's order", (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app, parts: spotlightOpensOtherSurvey);
      await openPractice(tester, practices[1]);
      await tapShown(tester, censusRow);
      final options = [
        for (final tile in tester.widgetList<ListTile>(
          find.descendant(of: kindChoice, matching: find.byType(ListTile)),
        ))
          (tile.title! as Text).data,
      ];
      expect(options, ['Spotlight count', 'Other survey']);
    });

    testWidgets("S07-7 AC4: on a saved entry whose practice's catalogKey names "
        'a kind, that kind is added without asking', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final entry = await plainCensusEntry(
        app,
        property.id,
        practice: practices[0],
      );
      await pumpCensusApp(tester, app, parts: spotlightOpensOtherSurvey);
      await pushTo(tester, AppRoutes.editEntry(entry.id));

      await tapShown(tester, censusRow);
      expect(kindChoice, findsNothing);
      expect(otherSurveyPart, findsOneWidget);
      expect(censusRow, findsNothing);
    });

    testWidgets(
      'S07-7 AC4: once a kind is added, the activity stays Census and '
      '"Date range" is hidden',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await censusApp();
        await pumpCensusApp(tester, app);
        await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
        await addOtherSurvey(tester);

        expect(otherSurveyPart, findsOneWidget);
        expect(censusRow, findsNothing);
        expect(dateRange, findsNothing);
        final dropdown = tester.widget<DropdownButton<Activity>>(
          find.descendant(
            of: activityField,
            matching: find.byType(DropdownButton<Activity>),
          ),
        );
        expect(dropdown.onChanged, isNull);
        expect(dropdown.value, Activity.census);
      },
    );

    testWidgets('S07-7 AC4 (observation 9): the row shows only while the entry '
        'has no detail row: after the row\'s Save, "Edit entry" opens the '
        'part, not the row', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final entry = await plainCensusEntry(
        app,
        property.id,
        practice: practices[1],
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await addOtherSurvey(tester);
      await countSpecies(tester, 'white_tailed_deer');
      await enterCount(tester, deerBucks, '4');
      await tapSave(tester);
      expect(await surveysOf(app, entry.id), hasLength(1));

      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(censusRow, findsNothing);
      expect(otherSurveyPart, findsOneWidget);
      expect(cellText(tester, deerBucks), '4');
    });
  });

  group('S07-7 AC5: the Other survey part', () {
    testWidgets('S07-7 AC5: "Survey name" is proposed once from the planned '
        "practice's description, and the user's text then stays", (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await openPractice(tester, practices[1]);
      await addOtherSurvey(tester);
      expect(textOf(tester, 'Survey name'), 'Camera survey');

      await tester.enterText(surveyNameField, 'Feeder camera, week 2');
      await tester.pumpAndSettle();
      await countSpecies(tester, 'coyote');
      expect(textOf(tester, 'Survey name'), 'Feeder camera, week 2');
      await tapSave(tester);
      final entry = (await liveEntries(app)).single;
      expect(
        (await surveysOf(app, entry.id)).single.methodName,
        'Feeder camera, week 2',
      );
    });

    testWidgets(
      'S07-7 AC5: it is empty for unplanned work, and required: "Enter '
      'a survey name"; over 100 characters, "Use 100 characters or '
      'fewer"',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await censusApp();
        await pumpCensusApp(tester, app);
        await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
        await addOtherSurvey(tester);
        expect(textOf(tester, 'Survey name'), '');

        await tapSave(tester);
        expect(find.text('Enter a survey name'), findsOneWidget);
        expect(await liveEntries(app), isEmpty);

        await tester.enterText(surveyNameField, 'x' * 101);
        await tester.pumpAndSettle();
        expect(find.text('Use 100 characters or fewer'), findsOneWidget);
        await tapSave(tester);
        expect(await liveEntries(app), isEmpty);

        await tester.enterText(surveyNameField, 'x' * 100);
        await tester.pumpAndSettle();
        expect(find.text('Use 100 characters or fewer'), findsNothing);
        await tapSave(tester);
        final entry = (await liveEntries(app)).single;
        expect((await surveysOf(app, entry.id)).single.methodName, 'x' * 100);
      },
    );

    testWidgets("S07-7 AC5: the counts table: one row a species from S07-5's "
        "picker, one number field a class of the species' label set", (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await openPractice(tester, practices[1]);
      await addOtherSurvey(tester);
      expect(find.text('Counts'), findsOneWidget);
      expect(find.text('Count another species'), findsOneWidget);

      await countSpecies(tester, 'white_tailed_deer');
      await countSpecies(tester, 'feral_hog');
      await countSpecies(tester, 'coyote');
      // A species already in the table isn't added twice.
      await countSpecies(tester, 'coyote');

      expect(
        find.byKey(const ValueKey('counts-row-white_tailed_deer')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('counts-row-coyote')), findsOneWidget);
      expect(rowLabels(tester, 'white_tailed_deer'), [
        'Buck',
        'Doe',
        'Fawn',
        'Unidentified',
      ]);
      expect(rowLabels(tester, 'feral_hog'), [
        'Boar',
        'Sow',
        'Piglet',
        'Unidentified',
      ]);
      expect(rowLabels(tester, 'coyote'), ['Count']);
    });

    testWidgets('S07-7 AC5: a count is a whole number from 0 to 9,999, checked '
        'as typed; an empty cell is 0', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await openPractice(tester, practices[1]);
      await addOtherSurvey(tester);
      await countSpecies(tester, 'white_tailed_deer');

      for (final bad in ['12.0', '10000', '-1', 'ten']) {
        await enterCount(tester, deerBucks, bad);
        expect(
          find.text('Enter a whole number from 0 to 9,999'),
          findsOneWidget,
          reason: bad,
        );
      }
      await tapSave(tester);
      expect(await liveEntries(app), isEmpty);

      await enterCount(tester, deerBucks, '9,999');
      await enterCount(tester, deerDoes, '0');
      expect(find.text('Enter a whole number from 0 to 9,999'), findsNothing);
      await tapSave(tester);
      final entry = (await liveEntries(app)).single;
      final survey = (await surveysOf(app, entry.id)).single;
      expect(await countsOf(app, survey.id), {deerBucks: 9999});
    });

    testWidgets('S07-7 AC5: "Edit entry" shows the sums as stored: two lines '
        'of bucks show their total', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
        counts: {deerBucks: 10},
      );
      await censusServiceOf(app).addTap(record.detailId, deerBucks);
      await censusServiceOf(app).addTap(record.detailId, deerBucks);
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(cellText(tester, deerBucks), '12');
    });

    testWidgets('S07-7 AC5: a species and a class this build doesn\'t know '
        'show as "Unknown species" and "Other", with their sums', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
        counts: {deerBucks: 2},
      );
      final census = censusServiceOf(app);
      await census.addTap(record.detailId, (
        speciesKey: 'white_tailed_deer',
        classKey: 'adult',
      ));
      await census.addTap(record.detailId, (
        speciesKey: 'bison',
        classKey: 'unidentified',
      ));
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));

      expect(rowLabels(tester, 'white_tailed_deer'), [
        'Buck',
        'Doe',
        'Fawn',
        'Unidentified',
        'Other',
      ]);
      expect(
        cellText(tester, (speciesKey: 'white_tailed_deer', classKey: 'adult')),
        '1',
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('counts-row-bison')),
          matching: find.text('Unknown species'),
        ),
        findsOneWidget,
      );
      expect(rowLabels(tester, 'bison'), ['Other']);
    });
  });

  group('S07-7 AC6: the census form', () {
    testWidgets('S07-7 AC6: the census part comes first; one "Date" and no '
        '"Date range"; "Observers"; "Counts as", hours, cost and receipts '
        'under "More details", closed at first', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await openPractice(tester, practices[1]);
      await addOtherSurvey(tester);

      final partTop = tester.getTopLeft(otherSurveyPart).dy;
      expect(partTop, lessThan(tester.getTopLeft(dateField('Date')).dy));
      expect(dateField('Date'), findsOneWidget);
      expect(dateField('Start date'), findsNothing);
      expect(dateRange, findsNothing);
      expect(field('Observers'), findsOneWidget);
      expect(field('Who did it'), findsNothing);
      expect(partTop, lessThan(tester.getTopLeft(field('Observers')).dy));
      expect(moreDetails, findsOneWidget);
      for (final label in ['Counts as', 'Hours worked', 'Cost']) {
        expect(field(label), findsNothing, reason: label);
      }
      expect(find.text('Receipts and documents'), findsNothing);

      await tapShown(tester, moreDetails);
      for (final label in ['Counts as', 'Hours worked', 'Cost']) {
        expect(field(label), findsOneWidget, reason: label);
      }
      expect(find.text('Receipts and documents'), findsOneWidget);
      // "Counts as" is the amount, proposed: 1 for a survey under a
      // practice counted "each". S07-31 AC1 (2026-12-21): the word after
      // it says what is counted, "1 survey", not the unit's "each".
      expect(textOf(tester, 'Counts as'), '1');
      expect(
        tester
            .widget<InputDecorator>(
              find.descendant(
                of: field('Counts as'),
                matching: find.byType(InputDecorator),
              ),
            )
            .decoration
            .suffixText,
        'survey',
      );
    });

    testWidgets('S07-7 AC6: "More details" is open at first when any of its '
        'fields has a value', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final entry = await plainCensusEntry(
        app,
        property.id,
        practice: practices[1],
        hours: 2.5,
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await addOtherSurvey(tester);
      expect(field('Hours worked'), findsOneWidget);
      expect(textOf(tester, 'Hours worked'), '2.5');
    });

    testWidgets('S07-7 AC6: "Counts as" is proposed once, only when empty, and '
        "the user's amount stays", (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final entry = await app.entries.add(
        EntryFields(
          propertyId: property.id,
          practiceKey: practices[1].practiceKey,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 8, 12),
          amount: 3,
          unit: PracticeUnit.each,
        ),
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await addOtherSurvey(tester);
      // A value of the user's: "More details" is open.
      expect(textOf(tester, 'Counts as'), '3');
    });

    testWidgets('S07-7 AC6: "What was done" for unplanned work is proposed '
        '"Census survey" when it is empty, and kept when typed', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, _) = await censusApp();
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      await addOtherSurvey(tester);
      expect(textOf(tester, 'What was done'), 'Census survey');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await discardChanges(tester);

      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      await tester.enterText(field('What was done'), 'Counted quail');
      await addOtherSurvey(tester);
      expect(textOf(tester, 'What was done'), 'Counted quail');
    });

    testWidgets('S07-7 AC6: an error under a closed "More details" opens it '
        'on Save', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await openPractice(tester, practices[1]);
      await addOtherSurvey(tester);
      await tapShown(tester, moreDetails);
      await tester.enterText(field('Hours worked'), '-2');
      await tapShown(tester, moreDetails);
      expect(field('Hours worked'), findsNothing);

      await tapSave(tester);
      expect(field('Hours worked'), findsOneWidget);
      expect(await liveEntries(app), isEmpty);
    });
  });

  group('S07-7 AC7: Save', () {
    testWidgets('S07-7 AC7: a new census entry saves through CensusService '
        '(the entry, its survey and its counts) and returns as Log work does: '
        '"Entry saved" on Home', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
      await tester.pumpAndSettle();
      await tapShown(tester, find.text('Camera survey'));
      await addOtherSurvey(tester);
      await countSpecies(tester, 'white_tailed_deer');
      await enterCount(tester, deerBucks, '14');
      await enterCount(tester, deerDoes, '36');
      await countSpecies(tester, 'feral_hog');
      await enterCount(tester, hogsUnknown, '2');
      await tester.enterText(field('Observers'), 'Ana, Luis');
      await tapSave(tester);

      expect(find.text('Entry saved'), findsOneWidget);
      expect(otherSurveyPart, findsNothing);
      final entry = (await liveEntries(app)).single;
      expect(entry.practiceKey, practices[1].practiceKey);
      expect(entry.activity, Activity.census);
      expect(entry.performedBy, 'Ana, Luis');
      expect(entry.amount, 1);
      expect(entry.propertyId, property.id);
      final survey = (await surveysOf(app, entry.id)).single;
      expect(survey.method, CensusMethods.custom);
      expect(survey.methodName, 'Camera survey');
      expect(await countsOf(app, survey.id), {
        deerBucks: 14,
        deerDoes: 36,
        hogsUnknown: 2,
      });
    });

    testWidgets('S07-7 AC7: "Edit entry" gives the values it opened with: a '
        "Save of the counts alone writes no entry field, and another phone's "
        'lines arriving meanwhile are kept and add', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
        counts: {deerBucks: 3},
        performedBy: 'Ana',
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await enterCount(tester, deerBucks, '5');
      // Another phone's line, after the form opened.
      await settle(
        tester,
        censusServiceOf(app).addTap(record.detailId, deerBucks),
      );
      // And another writer's change to the entry's notes.
      app.now = app.now.add(const Duration(seconds: 5));
      final notesAt = await settle(
        tester,
        app.entries.update(
          record.entry.id,
          EntryFields(
            propertyId: property.id,
            practiceKey: practices[1].practiceKey,
            activity: Activity.census,
            startDate: DateTime.utc(2026, 8, 3),
            performedBy: 'Ana',
            notes: 'From the other phone',
          ),
        ),
      );
      app.now = app.now.add(const Duration(seconds: 5));
      await tapSave(tester);

      expect(find.text('Entry updated'), findsNothing);
      final entry = (await liveEntries(app)).single;
      expect(entry.notes, 'From the other phone');
      expect(entry.updatedAt, notesAt.updatedAt);
      // 3 opened, 5 typed: 2 added to the 4 stored.
      expect(await countsOf(app, record.detailId), {deerBucks: 6});
    });

    testWidgets('S07-7 AC7: a Save of the entry\'s fields alone writes no '
        'census row', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
        counts: {deerBucks: 3},
      );
      final survey = (await surveysOf(app, record.entry.id)).single;
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      app.now = app.now.add(const Duration(minutes: 1));
      await tester.enterText(field('Observers'), 'Luis');
      await tapSave(tester);

      final entry = (await liveEntries(app)).single;
      expect(entry.performedBy, 'Luis');
      final after = (await surveysOf(app, record.entry.id)).single;
      expect(after.updatedAt, survey.updatedAt);
      expect(await app.db.select(app.db.censusCounts).get(), hasLength(1));
    });

    testWidgets('S07-7 AC7: the row on a saved plain entry adds its survey and '
        'counts with the entry\'s changes, in one Save', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final entry = await plainCensusEntry(
        app,
        property.id,
        practice: practices[1],
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await addOtherSurvey(tester);
      await countSpecies(tester, 'coyote');
      await enterCount(tester, (
        speciesKey: 'coyote',
        classKey: 'unidentified',
      ), '2');
      await tester.enterText(field('Observers'), 'Luis');
      await tapSave(tester);

      final saved = (await liveEntries(app)).single;
      expect(saved.id, entry.id);
      expect(saved.performedBy, 'Luis');
      final survey = (await surveysOf(app, entry.id)).single;
      expect(survey.methodName, 'Camera survey');
      expect(await countsOf(app, survey.id), {
        (speciesKey: 'coyote', classKey: 'unidentified'): 2,
      });
    });

    testWidgets('S07-7 AC7: a refused Save shows "The entry couldn\'t be '
        'saved." and keeps the form', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      final census = _CensusFake(app)
        ..error = WriteRefused(WriteRefusalReason.invalid, 'test');
      await pumpWithCensus(tester, app, census);
      await openPractice(tester, practices[1]);
      await addOtherSurvey(tester);
      await tapSave(tester);

      expect(find.text("The entry couldn't be saved."), findsOneWidget);
      expect(otherSurveyPart, findsOneWidget);
      expect(textOf(tester, 'Survey name'), 'Camera survey');
      expect(await liveEntries(app), isEmpty);
    });

    testWidgets('S07-7 AC7: a failed Save of "Edit entry" shows "The entry '
        'couldn\'t be saved." and keeps the form with what was typed', (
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
      final census = _CensusFake(app)..error = Exception('disk full');
      await pumpWithCensus(tester, app, census);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await tester.enterText(surveyNameField, 'Renamed');
      await enterCount(tester, deerBucks, '8');
      await tapSave(tester);

      expect(census.updates, 1);
      expect(find.text("The entry couldn't be saved."), findsOneWidget);
      expect(otherSurveyPart, findsOneWidget);
      expect(textOf(tester, 'Survey name'), 'Renamed');
      expect(cellText(tester, deerBucks), '8');
      expect(await countsOf(app, record.detailId), {deerBucks: 3});
    });

    testWidgets('S07-7 AC7: leaving with a changed count asks the discard '
        'question; with nothing changed it doesn\'t', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final record = await logOtherSurvey(
        app,
        property.id,
        practice: practices[1],
        date: DateTime.utc(2026, 8, 3),
        counts: {deerBucks: 3},
      );
      await pumpCensusApp(tester, app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(otherSurveyPart, findsNothing);

      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await enterCount(tester, deerBucks, '4');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(cellText(tester, deerBucks), '4');
      await enterCount(tester, deerBucks, '3');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
    });

    testWidgets('S07-7 AC7: a kind added with the row is a change', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await openPractice(tester, practices[1]);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);

      await openPractice(tester, practices[1]);
      await addOtherSurvey(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(await liveEntries(app), isEmpty);
    });

    testWidgets('S07-7 AC7: a form opened with its part has no change; a '
        'species added to the table is one', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app, parts: spotlightOpensOtherSurvey);
      await openPractice(tester, practices[0]);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);

      await openPractice(tester, practices[0]);
      await countSpecies(tester, 'coyote');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(await liveEntries(app), isEmpty);
    });

    testWidgets('S07-7 AC7 (observation 9): Save is one-shot: a second tap '
        'while a save runs does nothing, so the counts are added once', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, practices) = await censusApp();
      final entry = await plainCensusEntry(
        app,
        property.id,
        practice: practices[1],
      );
      final census = _CensusFake(app)..hold = Completer<void>();
      await pumpWithCensus(tester, app, census);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await addOtherSurvey(tester);
      await countSpecies(tester, 'white_tailed_deer');
      await enterCount(tester, deerBucks, '7');

      // Two taps in one frame, then a third while the write waits.
      await tester.tap(saveButton);
      await tester.tap(saveButton, warnIfMissed: false);
      await tester.pump();
      await tester.tap(saveButton, warnIfMissed: false);
      await tester.pump();
      expect(census.updates, 1);
      census.hold!.complete();
      await tester.pumpAndSettle();

      expect(census.updates, 1);
      final survey = (await surveysOf(app, entry.id)).single;
      expect(await countsOf(app, survey.id), {deerBucks: 7});
      expect(otherSurveyPart, findsNothing);
    });

    testWidgets('S07-7 AC7 (observation 9): a double tap of a new census '
        "form's Save writes one entry and its counts once", (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await openPractice(tester, practices[1]);
      await addOtherSurvey(tester);
      await countSpecies(tester, 'white_tailed_deer');
      await enterCount(tester, deerDoes, '3');
      await tester.tap(saveButton);
      await tester.tap(saveButton, warnIfMissed: false);
      await tester.pumpAndSettle();

      final entry = (await liveEntries(app)).single;
      final survey = (await surveysOf(app, entry.id)).single;
      expect(await countsOf(app, survey.id), {deerDoes: 3});
    });
  });

  group('S07-7 AC11: the census form at 320 dp and 200% text', () {
    for (final brightness in Brightness.values) {
      testWidgets('S07-7 AC11 (${brightness.name}): the counts table scrolls '
          'sideways, no field is squeezed or overflows, and every field and '
          'button is at least 48 dp high', (tester) async {
        final (app, _, practices) = await censusApp();
        await useNarrowLargeText(tester, brightness);
        await pumpCensusApp(tester, app);
        await openPractice(tester, practices[1]);
        await tester.ensureVisible(censusRow);
        await tester.pumpAndSettle();
        expect(tester.getSize(censusRow).height, greaterThanOrEqualTo(48));
        expectNoClippedText(tester, censusRow);

        await tester.tap(censusRow);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(kindOption(CensusKind.otherSurvey)).height,
          greaterThanOrEqualTo(48),
        );
        expect(
          tester.getSize(find.widgetWithText(TextButton, 'Cancel')).height,
          greaterThanOrEqualTo(48),
        );
        expectNoClippedText(tester, kindChoice);
        await tester.tap(kindOption(CensusKind.otherSurvey));
        await tester.pumpAndSettle();

        await countSpecies(tester, 'white_tailed_deer');
        await countSpecies(tester, 'coyote');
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
        for (final key in [
          deerBucks,
          deerDoes,
          deerFawns,
          deerUnknown,
          (speciesKey: 'coyote', classKey: 'unidentified'),
        ]) {
          final size = tester.getSize(countCell(key));
          expect(size.width, CountsTable.cellWidth * 2, reason: '$key');
          expect(size.height, greaterThanOrEqualTo(48), reason: '$key');
        }
        expectNoClippedText(tester, otherSurveyPart);

        await tapShown(tester, moreDetails);
        for (final finder in [
          surveyNameField,
          find.byKey(const ValueKey('count-another-species')),
          dateField('Date'),
          field('Observers'),
          field('Notes'),
          moreDetails,
          field('Counts as'),
          field('Hours worked'),
          field('Cost'),
        ]) {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          expect(
            tester.getSize(finder).height,
            greaterThanOrEqualTo(48),
            reason: '$finder',
          );
        }
        expect(tester.getSize(saveButton).height, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group(
    'S07-25: a census entry stored with a date range keeps its end date',
    () {
      /// A census entry of [kind] stored from Aug 1 to Aug 5, 2026 (data this
      /// build's forms don't write), through the census write path.
      Future<String> rangedEntry(
        TestApp app,
        String propertyId,
        List<PlannedPractice> practices,
        CensusKind kind,
      ) async {
        app.now = app.now.add(const Duration(seconds: 1));
        final fields = EntryFields(
          propertyId: propertyId,
          practiceKey: kind == CensusKind.count
              ? practices[0].practiceKey
              : practices[1].practiceKey,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 8, 1),
          endDate: DateTime.utc(2026, 8, 5),
          amount: 1,
          unit: PracticeUnit.each,
        );
        final census = censusServiceOf(app);
        // S17-5: a round has checks of its boxes in place of a detail row.
        if (kind == CensusKind.nestBoxCheck) {
          final box = await addNestBox(app, propertyId, 'Box 1');
          final entry = await census.entryService.add(fields);
          await census.entryService.boxChecks.save(
            entry.id,
            box,
            BoxFinding(status: BoxStatuses.empty),
          );
          return entry.id;
        }
        final record = await switch (kind) {
          CensusKind.count => census.add(
            fields,
            const SurveyFields(method: CensusMethods.spotlight),
            counts: {deerDoes: 3},
          ),
          CensusKind.observation => census.add(
            fields,
            const SurveyFields(method: CensusMethods.incidental),
            counts: {deerDoes: 3},
          ),
          CensusKind.otherSurvey => census.add(
            fields,
            const SurveyFields(
              method: CensusMethods.custom,
              methodName: 'Old range',
            ),
            counts: {deerDoes: 3},
          ),
          CensusKind.harvest => census.add(fields, buck),
          CensusKind.nestBoxCheck => throw StateError('saved above'),
        };
        return record.entry.id;
      }

      Future<LogEntry> entryOf(TestApp app, String id) async =>
          (await liveEntries(app)).singleWhere((entry) => entry.id == id);

      /// The fields of `changes` written for entry [id].
      Future<Set<String>> changedFields(TestApp app, String id) async => {
        for (final change in await (app.db.select(
          app.db.changes,
        )..where((c) => c.changedRowId.equals(id))).get())
          change.field,
      };

      Finder notesField() => find.descendant(
        of: find.widgetWithText(TextFormField, 'Notes'),
        matching: find.byType(EditableText),
      );

      for (final kind in CensusKind.values) {
        testWidgets('S07-25 AC1 (${kind.name}): "Edit entry" that changes only '
            'the notes keeps the end date Aug 5; `changes` names the notes '
            'alone', (tester) async {
          useTallScreen(tester);
          final (app, property, practices) = await censusApp();
          final id = await tester.runAsync(
            () => rangedEntry(app, property.id, practices, kind),
          );
          final before = (await tester.runAsync(
            () => changedFields(app, id!),
          ))!;
          await pumpCensusApp(tester, app);
          await pushTo(tester, AppRoutes.editEntry(id!));
          expect(find.byKey(const ValueKey('date-range-toggle')), findsNothing);
          await tester.ensureVisible(notesField());
          await tester.enterText(notesField(), 'Checked again');
          await tester.pumpAndSettle();
          await tapSave(tester);

          final saved = (await tester.runAsync(() => entryOf(app, id)))!;
          expect(saved.notes, 'Checked again');
          expect(saved.startDate, DateTime.utc(2026, 8, 1));
          expect(saved.endDate, DateTime.utc(2026, 8, 5));
          final after = (await tester.runAsync(() => changedFields(app, id)))!;
          expect(after.difference(before), {'notes'});
        });
      }

      testWidgets('S07-25 AC2: "Date" changed to Aug 2: the entry is saved '
          'with the one date Aug 2', (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await censusApp();
        final id = await tester.runAsync(
          () =>
              rangedEntry(app, property.id, practices, CensusKind.otherSurvey),
        );
        await pumpCensusApp(tester, app);
        await pushTo(tester, AppRoutes.editEntry(id!));
        await tapShown(tester, find.widgetWithText(TextFormField, 'Date'));
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(TextField),
          ),
          '08/02/2026',
        );
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tapSave(tester);

        final saved = (await tester.runAsync(() => entryOf(app, id)))!;
        expect(saved.startDate, DateTime.utc(2026, 8, 2));
        expect(saved.endDate, DateTime.utc(2026, 8, 2));
      });

      for (final continues in [false, true]) {
        testWidgets('S07-25 AC3: "${continues ? 'Continue' : 'Start'} '
            'counting" on "Edit entry" of a count starting today and stored '
            'with an end date keeps that end date', (tester) async {
          useTallScreen(tester);
          final ranch = await CountRanch.make();
          final today = localDate(ranch.app.now);
          final tomorrow = localDateAfter(ranch.app.now, 1);
          final record = await ranch.logCount(
            date: today,
            featureIds: {ranch.northLoop.id},
            startMinute: continues ? 20 * 60 : null,
          );
          // Another version stored it with a range (no form here writes one).
          await (ranch.db.update(ranch.db.logEntries)
                ..where((e) => e.id.equals(record.entry.id)))
              .write(LogEntriesCompanion(endDate: Value(tomorrow)));
          await ranch.pump(tester);
          await pushTo(tester, AppRoutes.editEntry(record.entry.id));
          expect(
            find.descendant(
              of: startCountingButton,
              matching: find.text(
                continues ? 'Continue counting' : 'Start counting',
              ),
            ),
            findsOneWidget,
          );
          await tapShown(tester, startCountingButton);
          expect(tally, findsOneWidget);

          final saved = await (ranch.db.select(
            ranch.db.logEntries,
          )..where((e) => e.id.equals(record.entry.id))).getSingle();
          expect(saved.startDate, today);
          expect(saved.endDate, tomorrow);
        });
      }

      testWidgets('S07-25 AC4: the Entry screen shows the stored range', (
        tester,
      ) async {
        useTallScreen(tester);
        final (app, property, practices) = await censusApp();
        final id = await tester.runAsync(
          () =>
              rangedEntry(app, property.id, practices, CensusKind.observation),
        );
        await pumpCensusApp(tester, app);
        await pushTo(tester, AppRoutes.entry(id!));
        expect(find.text('Aug 1, 2026 – Aug 5, 2026'), findsOneWidget);
      });
    },
  );

  group('S07-31 AC1: "Counts as" says what it counts', () {
    String suffix(WidgetTester tester) => tester
        .widget<InputDecorator>(
          find.descendant(
            of: field('Counts as'),
            matching: find.byType(InputDecorator),
          ),
        )
        .decoration
        .suffixText!;

    Future<void> typeAmount(WidgetTester tester, String text) async {
      await tester.ensureVisible(field('Counts as'));
      await tester.enterText(field('Counts as'), text);
      await tester.pumpAndSettle();
    }

    testWidgets('S07-31 AC1: under a practice counted each, a spotlight count '
        'reads "1 count", then "counts" for more than one', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp();
      await pumpCensusApp(tester, app);
      await openPractice(tester, practices[0]);
      await tapShown(tester, moreDetails);
      expect(textOf(tester, 'Counts as'), '1');
      expect(suffix(tester), 'count');
      await typeAmount(tester, '3');
      expect(suffix(tester), 'counts');
    });

    for (final (kind, one, more) in [
      (CensusKind.observation, 'observation', 'observations'),
      (CensusKind.otherSurvey, 'survey', 'surveys'),
      (CensusKind.harvest, 'harvest record', 'harvest records'),
      (CensusKind.nestBoxCheck, 'check', 'checks'),
    ]) {
      testWidgets('S07-31 AC1: under a practice counted each, ${kind.name} '
          'reads "1 $one", then "2 $more"', (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await censusApp();
        await pumpCensusApp(tester, app);
        await openPractice(tester, practices[1]);
        await tapShown(tester, censusRow);
        await tester.tap(kindOption(kind));
        await tester.pumpAndSettle();
        await tapShown(tester, moreDetails);
        await typeAmount(tester, '1');
        expect(suffix(tester), one);
        await typeAmount(tester, '2');
        expect(suffix(tester), more);
        await typeAmount(tester, '');
        expect(suffix(tester), one);
      });
    }

    testWidgets('S07-31 AC1: other units keep their word: a count under a '
        'practice in miles reads "miles"; nothing stored changes', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, practices) = await censusApp(
        practices: [
          censusPractice(
            'Spotlight counts',
            catalogKey: 'spotlight_counts',
            unit: PracticeUnit.miles,
          ),
          censusPractice('Camera survey'),
        ],
      );
      await pumpCensusApp(tester, app);
      await openPractice(tester, practices[0]);
      await tapShown(tester, moreDetails);
      expect(suffix(tester), 'miles');
      await tester.pageBack();
      await tester.pumpAndSettle();

      await openPractice(tester, practices[1]);
      await addOtherSurvey(tester);
      await tapShown(tester, moreDetails);
      await typeAmount(tester, '2');
      expect(suffix(tester), 'surveys');
      await tester.enterText(surveyNameField, 'Trail cam');
      await tapSave(tester);
      final saved = (await liveEntries(app)).single;
      expect((saved.amount, saved.unit), (2.0, PracticeUnit.each));
    });
  });
}
