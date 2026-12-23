// S08-8 L6 (2026-12-21): plain words in the finders: "Who did it" was
// "Performed by".
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'dart:async';

// S02-14: the Entry screen, editing an entry and deleting it, showing who
// logged and changed it and when. S07-9 AC13: "Continue counting" on the
// count in progress.
import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/details/entry_marks.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entry_screen.dart';

import '../../support/count_form_helpers.dart' as counts;
import '../../support/home_helpers.dart';
import '../../support/marked_entry_helpers.dart';
import '../../support/places_helpers.dart' show squareArea, storedAcres;
import '../../support/schedule_helpers.dart' as schedule;
import '../../support/tally_helpers.dart' as tallies;
import '../../support/test_app.dart';
import '../../support/test_dates.dart' as dates;

/// A UTC instant whose local wall clock is the given time, so the "Logged
/// by" texts read the same in every time zone.
DateTime localAt(int y, int m, int d, [int h = 0, int min = 0]) =>
    DateTime(y, m, d, h, min).toUtc();

/// "Home Ranch" (1,250 total acres), current, with a 2026 plan of brush
/// (60 acres) and spotlight counts, or [practices].
Future<(TestApp, Property, List<PlannedPractice>)> ranch({
  DateTime? now,
  int startYear = 2026,
  int? endYear,
  List<PracticeFields>? practices,
}) async {
  final app = TestApp(now: now);
  final property = await app.addProperty('Home Ranch', totalAcres: 1250);
  await app.setLastProperty(property.id);
  final (_, added) = await app.addPlan(
    property.id,
    startYear: startYear,
    endYear: endYear,
    practices:
        practices ??
        [
          practiceFields(
            'Brush management',
            Activity.habitatControl,
            target: 60,
          ),
          practiceFields(
            'Spotlight counts',
            Activity.census,
            unit: PracticeUnit.each,
          ),
        ],
  );
  return (app, property, added);
}

/// Stores an entry through [repository] (or the app's), at the clock's
/// time.
Future<LogEntry> addEntry(
  TestApp app,
  Property property, {
  PlannedPractice? practice,
  Activity? activity,
  required DateTime date,
  DateTime? end,
  double? amount,
  PracticeUnit? unit,
  String? description,
  double? hours,
  int? costCents,
  String? performedBy,
  String? notes,
  LogEntryRepository? repository,
}) => (repository ?? app.entries).add(
  EntryFields(
    propertyId: property.id,
    practiceKey: practice?.practiceKey,
    activity: practice?.activity ?? activity!,
    startDate: date,
    endDate: end,
    amount: amount,
    unit: unit ?? practice?.unit,
    description: description,
    hours: hours,
    costCents: costCents,
    performedBy: performedBy,
    notes: notes,
  ),
);

GoRouter routerOf(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(WildlifePlanTrackerApp)),
).read(routerProvider);

/// The location of the screen of type [T] on top.
String location<T extends Widget>(WidgetTester tester) =>
    GoRouterState.of(tester.element(find.byType(T))).uri.path;

/// The user the setup repositories stamp, as the app's own id.
const testUser = 'local:test-user';

/// Pumps the app, with the setup repositories' user as this install's
/// user, as in the app, where both are the same.
Future<void> pumpApp(WidgetTester tester, TestApp app) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...app.overrides,
        currentUserIdProvider.overrideWithValue(() async => testUser),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder entryRow(LogEntry entry) => find.byKey(ValueKey('entry-${entry.id}'));

Finder entryField(String key) => find.byKey(ValueKey('entry-field-$key'));

/// The texts inside the Entry screen's field [key].
List<String?> fieldTexts(WidgetTester tester, String key) =>
    textsIn(tester, entryField(key));

/// Opens [entry] from the Entries tab.
Future<void> openFromEntries(WidgetTester tester, LogEntry entry) async {
  await tester.tap(navTab('Entries'));
  await tester.pumpAndSettle();
  await tapVisible(tester, entryRow(entry));
}

/// Opens the Entry screen of [entryId] directly, as Home's "Recent
/// entries" will.
Future<void> pushEntry(WidgetTester tester, String entryId) async {
  unawaited(routerOf(tester).push(AppRoutes.entry(entryId)));
  await tester.pumpAndSettle();
}

Future<void> tapEdit(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Edit entry'));
  await tester.pumpAndSettle();
}

Future<void> tapDelete(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Delete entry'));
  await tester.pumpAndSettle();
}

Future<void> saveForm(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

/// The [TextField] inside the form field labeled [label].
TextField textFieldOf(WidgetTester tester, String label) => tester.widget(
  find.descendant(of: field(label), matching: find.byType(TextField)),
);

Finder dateField(String label) => find.byKey(ValueKey('date-$label'));

String dateText(WidgetTester tester, String label) => tester
    .widget<TextField>(
      find.descendant(of: dateField(label), matching: find.byType(TextField)),
    )
    .controller!
    .text;

Finder inPicker(Finder finder) =>
    find.descendant(of: find.byType(DatePickerDialog), matching: finder);

/// Picks [day] in the date picker opened from [label], moving [months]
/// months first (negative goes back).
Future<void> pickDay(
  WidgetTester tester,
  String label,
  int day, {
  int months = 0,
}) async {
  await tapVisible(tester, dateField(label));
  for (var i = 0; i < months.abs(); i++) {
    await tester.tap(
      inPicker(find.byTooltip(months < 0 ? 'Previous month' : 'Next month')),
    );
    await tester.pumpAndSettle();
  }
  await tester.tap(inPicker(find.text('$day')));
  await tester.pumpAndSettle();
  await tester.tap(inPicker(find.text('OK')));
  await tester.pumpAndSettle();
}

Future<LogEntry> stored(TestApp app, String id) => (app.db.select(
  app.db.logEntries,
)..where((e) => e.id.equals(id))).getSingle();

Future<List<ChangeRecord>> changesOf(TestApp app, String id) =>
    ChangeRecorder(app.db).changesFor(logEntriesTable, id);

void main() {
  group('The Entry screen', () {
    testWidgets(
      'S02-14 AC1: tapping an Entries row opens "Entry" at /log/<id> with '
      'every field, the version and who logged it when',
      (tester) async {
        useTallScreen(tester);
        final (app, property, [brush, _]) = await ranch(
          now: localAt(2026, 3, 14, 15, 42),
        );
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 14),
          amount: 12.5,
          hours: 3.5,
          costCents: 125000,
          performedBy: 'Jane Doe',
          notes: 'North pasture, second pass',
        );
        await pumpApp(tester, app);

        await openFromEntries(tester, entry);

        expect(appBarText('Entry'), findsOneWidget);
        expect(location<EntryScreen>(tester), '/log/${entry.id}');
        expect(find.byType(EntryScreen), findsOneWidget);
        expect(find.text('Mar 14, 2026'), findsOneWidget);
        expect(find.text('Brush management'), findsOneWidget);
        expect(find.text('Habitat control'), findsOneWidget);
        expect(fieldTexts(tester, 'amount'), ['Amount', '12.5 acres']);
        expect(fieldTexts(tester, 'hours'), ['Hours worked', '3.5 hours']);
        expect(fieldTexts(tester, 'cost'), ['Cost', r'$1,250.00']);
        expect(fieldTexts(tester, 'performed-by'), ['Who did it', 'Jane Doe']);
        expect(fieldTexts(tester, 'notes'), [
          'Notes',
          'North pasture, second pass',
        ]);
        expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 1']);
        expect(
          find.text('Logged by You on Mar 14, 2026 at 3:42 PM'),
          findsOneWidget,
        );
        expect(find.textContaining('Last changed'), findsNothing);
        for (final chip in ['Unplanned', 'Outside plan years', 'Late']) {
          expect(find.text(chip), findsNothing, reason: chip);
        }

        // Back returns to Entries.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(appBarText('Entries'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-14 AC1: unplanned work shows "What was done", the "Unplanned" and '
      '"Late" chips and "None", and leaves out empty fields',
      (tester) async {
        final (app, property, _) = await ranch(now: localAt(2026, 1, 5, 8));
        // Dated before the plan's first version takes effect, logged in
        // the next year.
        final entry = await addEntry(
          app,
          property,
          activity: Activity.census,
          date: DateTime.utc(2025, 12, 30),
          end: DateTime.utc(2025, 12, 31),
          description: 'Counted turkeys',
        );
        await pumpApp(tester, app);

        await pushEntry(tester, entry.id);

        expect(find.text('Dec 30, 2025 – Dec 31, 2025'), findsOneWidget);
        expect(find.text('Counted turkeys'), findsOneWidget);
        expect(find.text('Census counts'), findsOneWidget);
        expect(find.text('Unplanned'), findsOneWidget);
        expect(find.text('Late'), findsOneWidget);
        expect(find.text('Outside plan years'), findsNothing);
        for (final key in [
          'amount',
          'hours',
          'cost',
          'performed-by',
          'notes',
        ]) {
          expect(entryField(key), findsNothing, reason: key);
        }
        expect(fieldTexts(tester, 'version'), ['Plan version', 'None']);
        expect(
          find.text('Logged by You on Jan 5, 2026 at 8:00 AM'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S02-14 AC1: a practice dated in a year the plan doesn\'t include it '
      'shows "Outside plan years"',
      (tester) async {
        final (app, property, [brush]) = await ranch(
          endYear: 2027,
          practices: [
            practiceFields(
              'Brush management',
              Activity.habitatControl,
              target: 60,
              years: [2027],
            ),
          ],
        );
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 5, 1),
          amount: 4,
        );
        await pumpApp(tester, app);

        await pushEntry(tester, entry.id);

        expect(find.text('Brush management'), findsOneWidget);
        expect(find.text('Outside plan years'), findsOneWidget);
        expect(find.text('Unplanned'), findsNothing);
      },
    );
  });

  group('Who and when', () {
    testWidgets(
      'S02-14 AC2: an edited entry shows "Last changed by You …"; another '
      'user\'s entry reads "Logged by Another user …"',
      (tester) async {
        final (app, property, [brush, _]) = await ranch(
          now: localAt(2026, 3, 14, 15, 42),
        );
        final someoneElse = LogEntryRepository(
          app.db,
          clock: app.clock,
          currentUserId: () async => 'local:someone-else',
        );
        final theirs = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 10),
          amount: 10,
          repository: someoneElse,
        );
        app.now = localAt(2026, 3, 15, 9, 5);
        await app.entries.update(
          theirs.id,
          EntryFields(
            propertyId: property.id,
            practiceKey: brush.practiceKey,
            activity: brush.activity,
            startDate: DateTime.utc(2026, 3, 10),
            amount: 11,
            unit: PracticeUnit.acres,
          ),
        );
        await pumpApp(tester, app);

        await pushEntry(tester, theirs.id);

        expect(
          find.text('Logged by Another user on Mar 14, 2026 at 3:42 PM'),
          findsOneWidget,
        );
        expect(
          find.text('Last changed by You on Mar 15, 2026 at 9:05 AM'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S02-14 AC2: an entry moved to a new plan version by saving the plan '
      'shows the new version and no "Last changed" line',
      (tester) async {
        final (app, property, [brush, _]) = await ranch();
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 8, 15),
          amount: 10,
        );
        app.now = app.now.add(const Duration(hours: 1));
        final draft = await app.plans.startEdit(property.id);
        final saved = await app.plans.saveEdit(
          draft.id,
          effectiveFrom: DateTime.utc(2026, 7),
          changeNote: 'New targets',
        );
        expect(saved.inPlace, isFalse);
        final moved = await stored(app, entry.id);
        expect(moved.planVersionId, saved.version.id);
        expect(moved.updatedAt, entry.updatedAt);
        await pumpApp(tester, app);

        await pushEntry(tester, entry.id);

        expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 2']);
        expect(find.textContaining('Logged by You on'), findsOneWidget);
        expect(find.textContaining('Last changed'), findsNothing);
      },
    );
  });

  group('Editing', () {
    testWidgets('S02-14 AC3: "Edit entry" opens the form filled with a planned '
        "entry's values; the practice and activity are text", (tester) async {
      useTallScreen(tester);
      final (app, property, [brush, _]) = await ranch();
      final entry = await addEntry(
        app,
        property,
        practice: brush,
        date: DateTime.utc(2026, 3, 14),
        amount: 12.5,
        hours: 3.5,
        costCents: 125050,
        performedBy: 'Jane Doe',
        notes: 'North pasture',
      );
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);

      await tapEdit(tester);

      expect(appBarText('Edit entry'), findsOneWidget);
      expect(location<EditEntryScreen>(tester), '/log/${entry.id}/edit');
      expect(dateText(tester, 'Date'), 'Mar 14, 2026');
      expect(
        find.byKey(const ValueKey('date-End date')).evaluate().isNotEmpty,
        isFalse,
      );
      expect(textFieldOf(tester, 'Acres').controller!.text, '12.5');
      expect(textFieldOf(tester, 'Hours worked').controller!.text, '3.5');
      expect(textFieldOf(tester, 'Cost').controller!.text, '1,250.50');
      expect(textFieldOf(tester, 'Who did it').controller!.text, 'Jane Doe');
      expect(textFieldOf(tester, 'Notes').controller!.text, 'North pasture');
      // The practice and activity are shown as text, not fields.
      final header = find.byKey(const ValueKey('log-header'));
      expect(textsIn(tester, header), ['Brush management', 'Habitat control']);
      expect(find.byType(DropdownButtonFormField<Activity>), findsNothing);
      expect(field('What was done'), findsNothing);
      expect(find.byType(DropdownButtonFormField<PracticeUnit>), findsNothing);
    });

    testWidgets(
      'S02-14 AC3: a range opens with "Date range" on; unplanned work can '
      'change its activity, "What was done" and unit (Q27)',
      (tester) async {
        useTallScreen(tester);
        final (app, property, _) = await ranch();
        final entry = await addEntry(
          app,
          property,
          activity: Activity.census,
          date: DateTime.utc(2026, 3, 2),
          end: DateTime.utc(2026, 3, 4),
          description: 'Counted turkeys',
          amount: 4,
          unit: PracticeUnit.each,
        );
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        await tapEdit(tester);

        expect(
          find.byKey(const ValueKey('date-End date')).evaluate().isNotEmpty,
          isTrue,
        );
        expect(dateText(tester, 'Start date'), 'Mar 2, 2026');
        expect(dateText(tester, 'End date'), 'Mar 4, 2026');
        expect(
          textFieldOf(tester, 'What was done').controller!.text,
          'Counted turkeys',
        );
        expect(
          find.descendant(
            of: find.byType(DropdownButtonFormField<Activity>),
            matching: find.text('Census counts'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(DropdownButtonFormField<PracticeUnit>),
            matching: find.text('each'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byType(DropdownButtonFormField<Activity>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Supplemental food').last);
        await tester.pumpAndSettle();
        await tester.enterText(field('What was done'), 'Filled feeders');
        await tester.tap(find.byType(DropdownButtonFormField<PracticeUnit>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('gallons').last);
        await tester.pumpAndSettle();
        await saveForm(tester);

        final row = await stored(app, entry.id);
        expect(row.activity, Activity.supplementalFood);
        expect(row.description, 'Filled feeders');
        expect(row.unit, PracticeUnit.gallons);
        expect(row.practiceKey, isNull);
        expect(appBarText('Entry'), findsOneWidget);
        expect(find.text('Filled feeders'), findsOneWidget);
        expect(fieldTexts(tester, 'amount'), ['Amount', '4 gallons']);
      },
    );

    testWidgets(
      'S02-14 AC4: changing Amount from 12.5 to 15 updates the entry, the '
      'Entry screen and Home, with "Entry updated"',
      (tester) async {
        useTallScreen(tester);
        final (app, property, [brush, _]) = await ranch();
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 14),
          amount: 12.5,
        );
        await pumpApp(tester, app);
        expect(inRow(brush, find.text('12.5 of 60 acres')), findsOneWidget);
        await openFromEntries(tester, entry);
        app.now = localAt(2026, 11, 28, 16, 20);
        await tapEdit(tester);

        await tester.enterText(field('Acres'), '15');
        await saveForm(tester);

        expect(appBarText('Entry'), findsOneWidget);
        expect(fieldTexts(tester, 'amount'), ['Amount', '15 acres']);
        expect(
          find.text('Last changed by You on Nov 28, 2026 at 4:20 PM'),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.text('Entry updated'),
          ),
          findsOneWidget,
        );
        final row = await stored(app, entry.id);
        expect(row.amount, 15);
        expect(row.updatedAt, app.now);
        // Back on Home, its row already shows it: the providers kept up
        // with the database, so nothing reloads or reopens.
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(navTab('Home'));
        await tester.pump();
        expect(inRow(brush, find.text('15 of 60 acres')), findsOneWidget);
      },
    );

    testWidgets(
      'S02-14 AC5: Save without a change closes the form with no snackbar '
      'and writes nothing',
      (tester) async {
        final (app, property, [brush, _]) = await ranch();
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 14),
          end: DateTime.utc(2026, 3, 16),
          amount: 1250.5,
          hours: 0.25,
          costCents: 125050,
          performedBy: 'Jane Doe',
          notes: 'North pasture',
        );
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        app.now = app.now.add(const Duration(hours: 1));
        await tapEdit(tester);

        await saveForm(tester);

        expect(appBarText('Entry'), findsOneWidget);
        expect(appBarText('Edit entry'), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        expect(await stored(app, entry.id), entry);
        expect(await changesOf(app, entry.id), isEmpty);
        expect(find.textContaining('Last changed'), findsNothing);
      },
    );

    testWidgets(
      "S02-14 AC6: S02-7's blocking rules stop Save as the user types; the "
      'acreage warning advises and Save still works',
      (tester) async {
        useTallScreen(tester);
        final (app, property, [brush, _]) = await ranch();
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 14),
          amount: 12.5,
        );
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        await tapEdit(tester);

        // The "Blocks" rows of the entry form (S02-7's table).
        final blocks = <(String, String, String)>[
          ('Acres', 'abc', 'Enter an amount greater than 0'),
          ('Acres', '0', 'Enter an amount greater than 0'),
          ('Acres', '1.234', 'Use at most 2 decimal places'),
          ('Acres', '10,000,000.01', 'Use 10,000,000 or less'),
          ('Hours worked', '0', 'Enter hours greater than 0'),
          ('Hours worked', '10,000.01', 'Use 10,000 or less'),
          ('Cost', '-0.01', 'Enter a cost of 0 or more'),
          ('Cost', '1.005', 'Use at most 2 decimal places'),
          ('Who did it', 'x' * 101, 'Use 100 characters or fewer'),
          ('Notes', 'x' * 2001, 'Use 2,000 characters or fewer'),
        ];
        for (final (label, text, message) in blocks) {
          final before = textFieldOf(tester, label).controller!.text;
          await tester.enterText(field(label), text);
          await tester.pump();
          // Shown as the user types, before Save.
          expect(find.text(message), findsOneWidget, reason: '$label $text');
          await saveForm(tester);
          expect(appBarText('Edit entry'), findsOneWidget, reason: label);
          expect(await stored(app, entry.id), entry, reason: label);
          await tester.enterText(field(label), before);
          await tester.pump();
          expect(find.text(message), findsNothing, reason: '$label $text');
        }

        // "Advises": an amount over the property's 1,250 total acres.
        await tester.enterText(field('Acres'), '2,000');
        await tester.pump();
        expect(
          find.text("More than this property's 1,250 total acres"),
          findsOneWidget,
        );
        await saveForm(tester);
        expect(appBarText('Entry'), findsOneWidget);
        expect((await stored(app, entry.id)).amount, 2000);
      },
    );

    testWidgets(
      'S02-14 AC6: an unplanned entry needs "What was done", and a unit with '
      'an amount; a range must not end before it starts',
      (tester) async {
        useTallScreen(tester);
        final (app, property, _) = await ranch();
        final entry = await addEntry(
          app,
          property,
          activity: Activity.census,
          date: DateTime.utc(2026, 3, 10),
          description: 'Counted turkeys',
        );
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        await tapEdit(tester);

        await tester.enterText(field('What was done'), '  ');
        await tester.pump();
        expect(find.text('Describe the work'), findsOneWidget);
        await tester.enterText(field('What was done'), 'Counted turkeys');
        await tester.enterText(field('Amount'), '4');
        await tester.pump();
        expect(find.text('Choose a unit'), findsOneWidget);
        await saveForm(tester);
        expect(appBarText('Edit entry'), findsOneWidget);
        expect(await stored(app, entry.id), entry);
        await tester.enterText(field('Amount'), '');
        await tester.pump();

        await tapVisible(
          tester,
          find.byKey(const ValueKey('date-range-toggle')),
        );
        await pickDay(tester, 'End date', 5);
        expect(
          find.text("End date can't be before the start date"),
          findsOneWidget,
        );
        await saveForm(tester);
        expect(appBarText('Edit entry'), findsOneWidget);
        expect(await stored(app, entry.id), entry);
      },
    );
  });

  group('A changed date', () {
    /// v1 from 2026-01-01 with brush and spotlight counts; v2 from
    /// 2026-07-01, saved with an entry under v1, drops brush when
    /// [dropBrush], else carries it over.
    Future<(TestApp, Property, PlannedPractice, LogEntry)> twoVersions({
      required bool dropBrush,
      DateTime? entryDate,
    }) async {
      final (app, property, [brush, _]) = await ranch();
      final entry = await addEntry(
        app,
        property,
        practice: brush,
        date: entryDate ?? DateTime.utc(2026, 6, 15),
        amount: 10,
      );
      final draft = await app.plans.startEdit(property.id);
      if (dropBrush) {
        final copies = await app.plans.getPractices(draft.id);
        await app.plans.deletePractice(
          copies.firstWhere((p) => p.practiceKey == brush.practiceKey).id,
        );
      }
      await app.plans.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 7),
        changeNote: dropBrush ? 'Dropped brush' : 'New targets',
      );
      return (app, property, brush, entry);
    }

    testWidgets(
      'S02-14 AC7, S02-23 AC7: moving a planned entry to a date whose '
      "version doesn't have the practice, which is retired in that year, "
      "shows S02-23 AC7's advice, and Save still works",
      (tester) async {
        useTallScreen(tester);
        final (app, _, _, entry) = await twoVersions(dropBrush: true);
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        await tapEdit(tester);
        final advice = find.byKey(const ValueKey('plan-year-advice'));
        // The start date is unchanged: no advice.
        expect(advice, findsNothing);

        await pickDay(tester, 'Date', 15, months: 1);

        expect(dateText(tester, 'Date'), 'Jul 15, 2026');
        expect(advice, findsOneWidget);
        // Changed by S02-23 AC7: brush, dropped by v2 from Jul 1, is retired
        // in 2026, so the advice says it was dropped and is marked
        // "Retired" (S02-19 AC17's "Outside plan years" before S02-23). The
        // next test keeps AC17's text for a change at the year boundary.
        expect(
          find.descendant(
            of: advice,
            matching: find.text(
              'Brush management was dropped from your plan on Jul 1, 2026, '
              "so this entry won't count toward 2026's targets or 3-of-7. "
              "It's kept with the practice and marked \"Retired\". If the "
              'work is part of your plan, update the plan.',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: advice, matching: find.text('Recommendation')),
          findsOneWidget,
        );
        await saveForm(tester);

        expect(appBarText('Entry'), findsOneWidget);
        final row = await stored(app, entry.id);
        expect(row.startDate, DateTime.utc(2026, 7, 15));
        expect(row.practiceKey, entry.practiceKey);
        // Changed by S02-16 AC8: brush, dropped by v2 from Jul 1, is retired
        // in 2026, and retired is checked before "Outside plan years"
        // (S02-19 AC18's note). The next test keeps AC7's "Outside plan
        // years" for a change at the year boundary, which retires nothing.
        expect(find.text('Retired'), findsOneWidget);
        expect(find.text('Outside plan years'), findsNothing);
        expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 2']);
      },
    );

    testWidgets(
      "S02-14 AC7: moving a planned entry into a year whose version doesn't "
      'have the practice shows the advice, and the entry becomes "Outside '
      'plan years"',
      (tester) async {
        useTallScreen(tester);
        // v2 from 2027-01-01 drops brush: a change at the year boundary,
        // so brush is never retired (S02-16 AC2).
        final (app, property, [brush, _]) = await ranch(
          now: DateTime.utc(2027, 3, 1, 15),
        );
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 12, 15),
          amount: 10,
        );
        final draft = await app.plans.startEdit(property.id);
        final copies = await app.plans.getPractices(draft.id);
        await app.plans.deletePractice(
          copies.firstWhere((p) => p.practiceKey == brush.practiceKey).id,
        );
        await app.plans.saveEdit(
          draft.id,
          effectiveFrom: DateTime.utc(2027),
          changeNote: 'Dropped brush',
        );
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        expect(find.text('Outside plan years'), findsNothing);
        await tapEdit(tester);

        await pickDay(tester, 'Date', 15, months: 1);

        expect(dateText(tester, 'Date'), 'Jan 15, 2027');
        expect(find.byKey(const ValueKey('plan-year-advice')), findsOneWidget);
        // S02-23 AC8: nothing is retired, so S02-19 AC17's text stays.
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('plan-year-advice')),
            matching: find.textContaining(
              "Brush management isn't in your plan for 2027",
            ),
          ),
          findsOneWidget,
        );
        await saveForm(tester);

        expect(appBarText('Entry'), findsOneWidget);
        expect(find.text('Outside plan years'), findsOneWidget);
        expect(find.text('Retired'), findsNothing);
        expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 2']);
      },
    );

    testWidgets(
      'S02-14 AC7: with the start date unchanged, an entry for a dropped '
      'practice has its notes fixed without the advice',
      (tester) async {
        final (app, _, _, entry) = await twoVersions(
          dropBrush: true,
          entryDate: DateTime.utc(2026, 8, 15),
        );
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        // Changed by S02-16 AC8: brush, dropped by v2 from Jul 1, is retired
        // in 2026, so its entry shows "Retired", not "Outside plan years".
        expect(find.text('Retired'), findsOneWidget);
        expect(find.text('Outside plan years'), findsNothing);
        await tapEdit(tester);

        await tester.enterText(field('Notes'), 'Fixed the notes');
        await tester.pump();
        expect(find.byKey(const ValueKey('plan-year-advice')), findsNothing);
        await saveForm(tester);

        expect(appBarText('Entry'), findsOneWidget);
        expect((await stored(app, entry.id)).notes, 'Fixed the notes');
      },
    );

    testWidgets(
      'S02-14 AC8: an entry dated 2026-06-15 under v1, moved to 2026-07-15, '
      'shows "Version 2"',
      (tester) async {
        final (app, _, _, entry) = await twoVersions(dropBrush: false);
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 1']);
        await tapEdit(tester);

        await pickDay(tester, 'Date', 15, months: 1);
        expect(find.byKey(const ValueKey('plan-year-advice')), findsNothing);
        await saveForm(tester);

        expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 2']);
        expect(find.text('Jul 15, 2026'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-14 AC9: an entry moved from 2026-02-20 to 2025-12-30 leaves 2026, '
      'and shows in 2025 with "Late" and counts toward its progress',
      (tester) async {
        useTallScreen(tester);
        final (app, property, [brush, _]) = await ranch(
          startYear: 2025,
          now: DateTime.utc(2026, 3, 1, 12),
        );
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 2, 20),
          amount: 20,
        );
        app.now = DateTime.utc(2026, 3, 2, 12);
        await pumpApp(tester, app);
        expect(inRow(brush, find.text('20 of 60 acres')), findsOneWidget);
        await openFromEntries(tester, entry);
        await tapEdit(tester);

        await pickDay(tester, 'Date', 30, months: -2);
        expect(dateText(tester, 'Date'), 'Dec 30, 2025');
        await saveForm(tester);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Gone from 2026's list and progress.
        expect(appBarText('Entries'), findsOneWidget);
        expect(entryRow(entry), findsNothing);
        expect(find.text('No work logged in 2026 yet.'), findsOneWidget);
        await tester.tap(navTab('Home'));
        await tester.pumpAndSettle();
        expect(inRow(brush, find.text('0 of 60 acres')), findsOneWidget);

        // In 2025's, late, and counted.
        await chooseYear(tester, 2025);
        expect(inRow(brush, find.text('20 of 60 acres')), findsOneWidget);
        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        expect(entryRow(entry), findsOneWidget);
        expect(
          find.descendant(of: entryRow(entry), matching: find.text('Late')),
          findsOneWidget,
        );
      },
    );
  });

  group('Deleting', () {
    testWidgets(
      'S02-14 AC10: "Delete entry" asks first; Cancel changes nothing, and '
      'Delete removes the entry from Entries and Home with "Entry deleted"',
      (tester) async {
        useTallScreen(tester);
        final (app, property, [brush, _]) = await ranch();
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 14),
          amount: 12,
        );
        await pumpApp(tester, app);
        await openFromEntries(tester, entry);

        await tapDelete(tester);
        final dialog = find.byType(AlertDialog);
        expect(
          find.descendant(
            of: dialog,
            matching: find.text('Delete this entry?'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dialog,
            matching: find.text(
              'It will no longer count toward 2026 progress.',
            ),
          ),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
        await tester.pumpAndSettle();
        expect(dialog, findsNothing);
        expect(appBarText('Entry'), findsOneWidget);
        expect(await stored(app, entry.id), entry);

        await tapDelete(tester);
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pumpAndSettle();

        expect(appBarText('Entries'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.text('Entry deleted'),
          ),
          findsOneWidget,
        );
        expect(entryRow(entry), findsNothing);
        expect((await stored(app, entry.id)).deletedAt, isNotNull);
        await tester.tap(navTab('Home'));
        await tester.pumpAndSettle();
        expect(inRow(brush, find.text('0 of 60 acres')), findsOneWidget);
      },
    );

    testWidgets(
      'S02-14 AC10 (D3): "Undo" on "Entry deleted" brings the entry back, '
      'stamped like an edit',
      (tester) async {
        final (app, property, [brush, _]) = await ranch();
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 14),
          amount: 12,
          notes: 'North pasture',
        );
        await pumpApp(tester, app);
        await openFromEntries(tester, entry);
        app.now = localAt(2026, 11, 28, 16);
        await tapDelete(tester);
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(entryRow(entry), findsNothing);
        final deletedAt = (await stored(app, entry.id)).deletedAt!;

        app.now = localAt(2026, 11, 28, 16, 1);
        await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
        await tester.pumpAndSettle();

        expect(entryRow(entry), findsOneWidget);
        final restored = await stored(app, entry.id);
        // Every value is back; the stamps record the restore (D5).
        expect(
          restored,
          entry.copyWith(updatedAt: app.now, updatedBy: testUser),
        );
        expect(restored.updatedAt.isAfter(deletedAt), isTrue);
        await tapVisible(tester, entryRow(entry));
        expect(
          find.text('Last changed by You on Nov 28, 2026 at 4:01 PM'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S02-14 AC11: deleting the 12-acre entry of a Done 60-acre practice '
      'leaves "48 of 60 acres", "Started", and one fewer activity met',
      (tester) async {
        useTallScreen(tester);
        final (app, property, [brush, _]) = await ranch();
        await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 1),
          amount: 48,
        );
        app.now = app.now.add(const Duration(seconds: 1));
        final twelve = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 2),
          amount: 12,
        );
        await pumpApp(tester, app);
        expect(inRow(brush, find.text('60 of 60 acres')), findsOneWidget);
        expect(inRow(brush, find.text('Done')), findsOneWidget);
        expect(
          find.descendant(
            of: threeOfSevenCard(),
            matching: find.text('1 of 7'),
          ),
          findsOneWidget,
        );

        await openFromEntries(tester, twelve);
        await tapDelete(tester);
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pumpAndSettle();
        await tester.tap(navTab('Home'));
        await tester.pumpAndSettle();

        expect(inRow(brush, find.text('48 of 60 acres')), findsOneWidget);
        // 2026-12-21 (S08-10, QA round 2): Home's chip says "Started",
        // matching the 3-of-7 card; it said "In progress".
        expect(inRow(brush, find.text('Started')), findsOneWidget);
        expect(
          find.descendant(
            of: threeOfSevenCard(),
            matching: find.text('0 of 7'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: activityRow(Activity.habitatControl),
            matching: find.text('Met'),
          ),
          findsNothing,
        );
      },
    );

    testWidgets('S02-14 AC12: a deleted or unknown entry shows "This entry was '
        'deleted." and "Back"', (tester) async {
      final (app, property, [brush, _]) = await ranch();
      final entry = await addEntry(
        app,
        property,
        practice: brush,
        date: DateTime.utc(2026, 3, 14),
        amount: 12,
      );
      await app.entries.softDelete(entry.id);
      await pumpApp(tester, app);
      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();

      for (final id in [entry.id, 'no-such-entry']) {
        await pushEntry(tester, id);
        expect(appBarText('Entry'), findsOneWidget, reason: id);
        expect(find.text('This entry was deleted.'), findsOneWidget);
        expect(find.byTooltip('Edit entry'), findsNothing);
        expect(find.byTooltip('Delete entry'), findsNothing);
        await tester.tap(find.widgetWithText(FilledButton, 'Back'));
        await tester.pumpAndSettle();
        expect(appBarText('Entries'), findsOneWidget, reason: id);
      }

      // The edit form of a deleted entry says the same.
      unawaited(routerOf(tester).push(AppRoutes.editEntry(entry.id)));
      await tester.pumpAndSettle();
      expect(appBarText('Edit entry'), findsOneWidget);
      expect(find.text('This entry was deleted.'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Save'), findsNothing);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'S02-14 AC13: the Entry screen and the edit form meet the tap target '
      'and text contrast guidelines (${brightness.name} theme)',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final handle = tester.ensureSemantics();
        useTallScreen(tester);
        final (app, property, [brush, _]) = await ranch(
          now: localAt(2027, 1, 10, 9),
          endYear: 2026,
        );
        // Late, edited, with every field.
        final planned = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 12, 28),
          end: DateTime.utc(2026, 12, 30),
          amount: 12.5,
          hours: 3.5,
          costCents: 125050,
          performedBy: 'Jane Doe',
          notes: 'North pasture',
        );
        app.now = app.now.add(const Duration(hours: 2));
        await app.entries.update(
          planned.id,
          EntryFields(
            propertyId: property.id,
            practiceKey: brush.practiceKey,
            activity: brush.activity,
            startDate: DateTime.utc(2026, 12, 28),
            endDate: DateTime.utc(2026, 12, 30),
            amount: 13,
            unit: PracticeUnit.acres,
            hours: 3.5,
            costCents: 125050,
            performedBy: 'Jane Doe',
            notes: 'North pasture',
          ),
        );
        final unplanned = await addEntry(
          app,
          property,
          activity: Activity.census,
          date: DateTime.utc(2027, 1, 2),
          description: 'Counted turkeys',
          amount: 4,
          unit: PracticeUnit.each,
          notes: 'Six hens',
        );
        await pumpApp(tester, app);

        for (final entry in [planned, unplanned]) {
          await pushEntry(tester, entry.id);
          expect(find.byType(EntryScreen), findsOneWidget);
          expect(
            find.textContaining('Last changed by You'),
            entry == planned ? findsOneWidget : findsNothing,
          );
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));

          await tapEdit(tester);
          expect(appBarText('Edit entry'), findsOneWidget);
          // With an error, and the acreage warning for the planned entry.
          await tester.enterText(field('Hours worked'), 'abc');
          await tester.enterText(
            field(entry == planned ? 'Acres' : 'Amount'),
            '2,000',
          );
          await tester.pump();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await tester.pageBack();
          await tester.pumpAndSettle();
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
        handle.dispose();
      },
    );
  }

  testWidgets('S07-9 AC13: the Entry screen of the count in progress has '
      '"Continue counting" as its first button, which opens the tally; '
      "another count's doesn't", (tester) async {
    tester.view.physicalSize = const Size(1080, 4800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final ranch = await counts.CountRanch.make();
    final other = await ranch.logCount(
      date: dates.localDate(ranch.app.now),
      startMinute: 13 * 60,
    );
    final running = await tallies.countInProgress(ranch);
    await ranch.pump(tester);
    await schedule.pushTo(tester, AppRoutes.entry(other.entry.id));
    expect(tallies.continueCountingButton, findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await schedule.pushTo(tester, AppRoutes.entry(running.entry.id));
    expect(tallies.continueCountingButton, findsOneWidget);
    expect(
      find.descendant(
        of: tallies.continueCountingButton,
        matching: find.text('Continue counting'),
      ),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(tallies.continueCountingButton).dy,
      lessThan(tester.getTopLeft(find.byKey(const ValueKey('entry-date'))).dy),
    );
    await tallies.tapAndSettle(tester, tallies.continueCountingButton);
    expect(tallies.tally, findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(EntryScreen), findsOneWidget);
  });

  group('S09-6: the record details at the foot (E4)', () {
    testWidgets('S09-6 E4: "Plan version", who logged it and when sit in one '
        'small gray "Record details" block, below the work', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await ranch();
      final entry = await addEntry(
        app,
        property,
        practice: practices.first,
        date: DateTime.utc(2026, 3, 14),
        amount: 12.5,
      );
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);
      final block = find.byKey(const ValueKey('entry-record-details'));
      expect(block, findsOneWidget);
      expect(
        find.descendant(of: block, matching: find.text('Record details')),
        findsOneWidget,
      );
      for (final key in ['entry-field-version', 'entry-logged']) {
        expect(
          find.descendant(of: block, matching: find.byKey(ValueKey(key))),
          findsOneWidget,
          reason: key,
        );
      }
      expect(
        tester.getTopLeft(block).dy,
        greaterThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('entry-field-amount')))
              .dy,
        ),
      );
      final gray = Theme.of(tester.element(block)).colorScheme.onSurfaceVariant;
      for (final text in tester.widgetList<Text>(
        find.descendant(of: block, matching: find.byType(Text)),
      )) {
        expect(text.style?.color, gray, reason: text.data);
      }
    });
  });

  group('S10-5: "Details" (log details design 6.9)', () {
    /// An entry with [answers] stored as another build may have written
    /// them.
    Future<LogEntry> withAnswers(
      TestApp app,
      Property property,
      PlannedPractice practice,
      Map<String, String?> answers,
    ) async {
      final entry = await addEntry(
        app,
        property,
        practice: practice,
        date: DateTime.utc(2026, 3, 14),
        amount: 12.5,
        notes: 'North pasture',
      );
      for (final MapEntry(:key, :value) in answers.entries) {
        await app.db
            .into(app.db.entryDetails)
            .insert(
              EntryDetailsCompanion.insert(
                id: '${entry.id}-$key',
                createdAt: app.now,
                createdBy: testUser,
                updatedAt: app.now,
                updatedBy: testUser,
                propertyId: property.id,
                logEntryId: entry.id,
                detailKey: key,
                value: drift.Value(value),
              ),
            );
      }
      return entry;
    }

    final block = find.byKey(const ValueKey('entry-details'));
    final unread = find.byKey(const ValueKey('entry-details-unread'));

    testWidgets('S10-5: each answered question is its label and its answer in '
        "the file's order, whatever the practice; a cleared or hidden one "
        "isn't shown", (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await ranch();
      final entry = await withAnswers(app, property, practices.first, {
        'food_plot.crops': 'Milo, cowpeas',
        'brush.rate': null,
        'brush.herbicide': 'Remedy',
        'brush.method': '["chemical","dozer"]',
        // Hidden: the pattern isn't strips.
        'brush.pattern': 'block',
        'brush.strip_width': '20 ft',
        'pond.cubic_yards': '1250.5',
      });
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);
      expect(textsIn(tester, block), [
        'Details',
        'How was the brush cleared?',
        'Dozer, Herbicide',
        'Herbicide',
        'Remedy',
        'Pattern',
        'Block',
        'Soil moved, cubic yards',
        '1,250.5',
        'What did you plant?',
        'Milo, cowpeas',
      ]);
      expect(unread, findsNothing);
      // Under the entry's own fields, above the record's.
      expect(
        tester.getTopLeft(block).dy,
        greaterThan(tester.getTopLeft(entryField('notes')).dy),
      );
      expect(
        tester.getTopLeft(block).dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('entry-record-details')))
              .dy,
        ),
      );
    });

    testWidgets("S10-5: answers this build can't read are one line, with what "
        'it can read above it', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await ranch();
      final one = await withAnswers(app, property, practices.first, {
        'laser.angle': '{"deg": 3}',
      });
      final two = await withAnswers(app, property, practices.first, {
        'laser.angle': '{"deg": 3}',
        'brush.method': '["dozer","laser"]',
      });
      await pumpApp(tester, app);
      await pushEntry(tester, one.id);
      expect(textsIn(tester, block), [
        'Details',
        '1 answer from a newer version of the app',
      ]);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await pushEntry(tester, two.id);
      expect(textsIn(tester, block), [
        'Details',
        'How was the brush cleared?',
        'Dozer',
        '2 answers from a newer version of the app',
      ]);
    });

    testWidgets('S10-5: an entry with no answers shows nothing', (
      tester,
    ) async {
      final (app, property, practices) = await ranch();
      final entry = await withAnswers(app, property, practices.first, {
        'brush.rate': null,
      });
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);
      expect(entryField('amount'), findsOneWidget);
      expect(block, findsNothing);
      expect(find.text('Details'), findsNothing);
    });
  });

  group("S13-1: the map against an entry's amount", () {
    final check = find.byKey(const ValueKey('entry-map-check'));
    final update = find.byKey(const ValueKey('entry-update-amount'));
    final small = squareArea(0.001);
    final large = squareArea(0.002);

    /// An entry of the plot "North", drawn as [small], whose amount is it.
    Future<(TestApp, LogEntry, String)> plotWork({bool marked = true}) async {
      final (app, property, practices) = await ranch(
        practices: [
          PracticeFields(
            activity: Activity.supplementalFood,
            description: 'Warm-season food plots',
            unit: PracticeUnit.acres,
            targetAmount: 10,
            catalogKey: 'food_plots_warm_season',
          ),
        ],
      );
      final plot = await featuresOf(app).add(
        property.id,
        MapFeatureFields(
          type: MapFeatureType.foodPlot,
          name: 'North',
          geometry: toGeoJson(small),
        ),
      );
      final entry = await addEntry(
        app,
        property,
        practice: practices.single,
        date: DateTime.utc(2026, 4, 12),
        amount: storedAcres(small),
        hours: 3.5,
        notes: 'Milo',
      );
      if (marked) await markFromPlaces(app, entry, [plot.id]);
      return (app, entry, plot.id);
    }

    testWidgets('S13-1: a corrected shape is advice and changes nothing; '
        '"Update amount" changes the amount alone, and the advice goes', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, entry, plot) = await plotWork();
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);
      expect(check, findsNothing);

      app.now = app.now.add(const Duration(minutes: 1));
      await featuresOf(app).setGeometry(plot, toGeoJson(large));
      await tester.pumpAndSettle();
      final now = storedAcres(large);
      expect(
        find.descendant(
          of: check,
          matching: find.text(
            'The map now measures ${formatNumber(now)} acres.',
          ),
        ),
        findsOneWidget,
      );
      expect(await stored(app, entry.id), entry);
      expect(tester.getSize(update).height, greaterThanOrEqualTo(48));

      await tester.tap(update);
      await tester.pumpAndSettle();
      expect(find.text('Entry updated'), findsOneWidget);
      expect(fieldTexts(tester, 'amount'), [
        'Amount',
        '${formatNumber(now)} acres',
      ]);
      expect(check, findsNothing);
      final after = await stored(app, entry.id);
      expect(
        after,
        entry.copyWith(amount: drift.Value(now), updatedAt: after.updatedAt),
      );
      expect(
        [for (final change in await changesOf(app, entry.id)) change.field],
        ['amount'],
      );
      // Its places are still where its amount comes from.
      final details = await app.db.select(app.db.entryDetails).get();
      expect(details.single.value, amountFromPlaces);
    });

    testWidgets('S13-1: a deleted place is said, with nothing to update', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, entry, plot) = await plotWork();
      await featuresOf(app).softDelete(plot);
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);
      expect(textsIn(tester, check), ['1 place was deleted from the map.']);
      expect(update, findsNothing);
    });

    testWidgets('S13-1: an entry with a typed amount says nothing of the '
        'map', (tester) async {
      useTallScreen(tester);
      final (app, entry, plot) = await plotWork(marked: false);
      await featuresOf(app).setGeometry(plot, toGeoJson(large));
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);
      expect(entryField('amount'), findsOneWidget);
      expect(check, findsNothing);
    });

    testWidgets('S13-1: an amount that can\'t be saved says so and stays', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, entry, plot) = await plotWork();
      await featuresOf(app).setGeometry(plot, toGeoJson(large));
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);
      await app.db.customStatement(
        'CREATE TRIGGER refuse BEFORE UPDATE ON log_entries '
        "BEGIN SELECT RAISE(ABORT, 'refused'); END",
      );
      await tester.tap(update);
      await tester.pumpAndSettle();
      expect(find.text(photoChangeFailedMessage), findsOneWidget);
      expect(check, findsOneWidget);
      expect((await stored(app, entry.id)).amount, entry.amount);
    });
  });
}
