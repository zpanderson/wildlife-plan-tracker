// S08-8 L6 (2026-12-21): plain words in the finders: "Who did it" was
// "Performed by"; "Work that isn't in the plan" was "Unplanned work".
// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/feature_helpers.dart' show FeatureTestApp, pushTo;
import '../../support/home_helpers.dart';
import '../../support/places_helpers.dart' show squareArea;
import '../../support/source_links.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';

Finder logWorkFab() => find.widgetWithText(FloatingActionButton, 'Log work');

Finder pickSection(String name) => find.byKey(ValueKey('pick-$name'));

/// The list tile titles under [section], top to bottom.
List<String?> tileTitles(WidgetTester tester, Finder section) => tester
    .widgetList<ListTile>(
      find.descendant(of: section, matching: find.byType(ListTile)),
    )
    .map((tile) => (tile.title! as Text).data)
    .toList();

Finder dateField(String label) => find.byKey(ValueKey('date-$label'));

/// The [TextField] inside the form field labeled [label].
TextField textFieldOf(WidgetTester tester, String label) => tester.widget(
  find.descendant(of: field(label), matching: find.byType(TextField)),
);

Future<void> saveForm(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

Future<List<LogEntry>> storedEntries(TestApp app) =>
    app.db.select(app.db.logEntries).get();

Finder inDialog(Finder finder) =>
    find.descendant(of: find.byType(DatePickerDialog), matching: finder);

/// Picks [day] in the date picker opened from [label], going back
/// [monthsBack] months first.
Future<void> pickDay(
  WidgetTester tester,
  String label,
  int day, {
  int monthsBack = 0,
}) async {
  await tapVisible(tester, dateField(label));
  for (var i = 0; i < monthsBack; i++) {
    await tester.tap(inDialog(find.byTooltip('Previous month')));
    await tester.pumpAndSettle();
  }
  await tester.tap(inDialog(find.text('$day')));
  await tester.pumpAndSettle();
  await tester.tap(inDialog(find.text('OK')));
  await tester.pumpAndSettle();
}

/// The text shown in the date field [label].
String dateText(WidgetTester tester, String label) => tester
    .widget<TextField>(
      find.descendant(of: dateField(label), matching: find.byType(TextField)),
    )
    .controller!
    .text;

Finder entryRow(LogEntry entry) => find.byKey(ValueKey('entry-${entry.id}'));

List<PracticeFields> brushAndSpotlight() => [
  practiceFields('Brush management', Activity.habitatControl, target: 60),
  practiceFields('Spotlight counts', Activity.census, unit: PracticeUnit.each),
];

void main() {
  group('Quick add', () {
    testWidgets(
      'S01-11 AC1: Home and Entries show "Log work" with a saved plan',
      (tester) async {
        final (app, _, _) = await appWithPlan(brushAndSpotlight());
        await app.pump(tester);
        expect(logWorkFab(), findsOneWidget);

        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        expect(appBarText('Entries'), findsOneWidget);
        expect(logWorkFab(), findsOneWidget);
      },
    );

    testWidgets('S01-11 AC1: without a saved plan there is no "Log work"', (
      tester,
    ) async {
      final app = TestApp();
      final property = await app.addProperty('Home Ranch');
      await app.setLastProperty(property.id);
      await app.plans.getOrCreateDraft(property.id);
      await app.pump(tester);
      expect(find.text('Plan import in progress'), findsOneWidget);
      expect(logWorkFab(), findsNothing);

      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      expect(appBarText('Entries'), findsOneWidget);
      expect(logWorkFab(), findsNothing);
    });

    testWidgets(
      'S01-11 AC2: "Pick a practice" lists Recent (3 since S09-8, newest '
      'logged first), '
      'then each activity, then Unplanned work',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan([
          practiceFields('Brush management', Activity.habitatControl),
          practiceFields('Prescribed burning', Activity.habitatControl),
          practiceFields('Gully shaping', Activity.erosionControl),
          practiceFields(
            'Feral hog control',
            Activity.predatorControl,
            unit: PracticeUnit.head,
          ),
          practiceFields(
            'Camera survey',
            Activity.census,
            unit: PracticeUnit.each,
          ),
          practiceFields(
            'Water source checks',
            Activity.supplementalWater,
            unit: PracticeUnit.each,
          ),
          practiceFields(
            'Spotlight counts',
            Activity.census,
            unit: PracticeUnit.each,
          ),
        ]);
        final [brush, burning, gully, hogs, camera, water, spotlight] =
            practices;
        // Logged in this order; brush again last, so it is the newest.
        for (final practice in [burning, gully, hogs, water, spotlight]) {
          await app.logWork(
            propertyId: property.id,
            practice: practice,
            // Older work dates for later saves: createdAt decides.
            date: DateTime.utc(2026, 6, 30 - practices.indexOf(practice)),
          );
        }
        await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, 1, 1),
        );
        await app.logWork(
          propertyId: property.id,
          activity: Activity.census,
          date: DateTime.utc(2026, 7, 1),
          description: 'Counted turkeys',
        );
        await app.pump(tester);

        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        expect(appBarText('Pick a practice'), findsOneWidget);

        final recent = pickSection('recent');
        expect(
          find.descendant(of: recent, matching: find.text('Recent')),
          findsOneWidget,
        );
        // S09-8 (2026-12-21; L5): three, newest logged first.
        expect(tileTitles(tester, recent), [
          'Brush management',
          'Spotlight counts',
          'Water source checks',
        ]);

        final expected = {
          Activity.habitatControl: ['Brush management', 'Prescribed burning'],
          Activity.erosionControl: ['Gully shaping'],
          Activity.predatorControl: ['Feral hog control'],
          Activity.supplementalWater: ['Water source checks'],
          Activity.census: ['Camera survey', 'Spotlight counts'],
        };
        var lastTop = tester.getTopLeft(recent).dy;
        for (final MapEntry(key: activity, value: titles) in expected.entries) {
          final section = pickSection(activity.name);
          expect(
            find.descendant(of: section, matching: find.text(activity.label)),
            findsOneWidget,
          );
          expect(tileTitles(tester, section), titles, reason: activity.name);
          final top = tester.getTopLeft(section).dy;
          expect(top, greaterThan(lastTop), reason: activity.name);
          lastTop = top;
        }
        expect(pickSection(Activity.supplementalFood.name), findsNothing);
        expect(pickSection(Activity.supplementalShelter.name), findsNothing);
        expect(camera.practiceKey, isNotEmpty);

        final unplanned = pickSection('unplanned');
        expect(
          find.descendant(
            of: unplanned,
            matching: find.text("Work that isn't in the plan"),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: unplanned,
            // S08-8 L6 (2026-12-21): the title took these words; the
            // subtitle says what the row asks next.
            matching: find.text('Pick the activity it was for'),
          ),
          findsOneWidget,
        );
        expect(tester.getTopLeft(unplanned).dy, greaterThan(lastTop));
      },
    );

    testWidgets('S01-11 AC2: with no entries there is no Recent section', (
      tester,
    ) async {
      final (app, _, _) = await appWithPlan(brushAndSpotlight());
      await app.pump(tester);
      await tester.tap(logWorkFab());
      await tester.pumpAndSettle();

      expect(find.text('Recent'), findsNothing);
      expect(pickSection('recent'), findsNothing);
      expect(tileTitles(tester, pickSection(Activity.habitatControl.name)), [
        'Brush management',
      ]);
      expect(find.text("Work that isn't in the plan"), findsOneWidget);
    });

    testWidgets(
      'S01-11 AC3: the form for a planned practice has its header and '
      'fields, with the unit fixed',
      (tester) async {
        final (app, _, _) = await appWithPlan(brushAndSpotlight());
        await app.pump(tester);
        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Brush management'));
        await tester.pumpAndSettle();

        expect(appBarText('Log work'), findsOneWidget);
        final header = find.byKey(const ValueKey('log-header'));
        expect(
          find.descendant(of: header, matching: find.text('Brush management')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: header, matching: find.text('Habitat control')),
          findsOneWidget,
        );
        expect(dateField('Date'), findsOneWidget);
        expect(find.byKey(const ValueKey('date-range-toggle')), findsOneWidget);
        for (final label in ['Acres', 'Hours worked', 'Cost', 'Who did it']) {
          await tester.ensureVisible(field(label));
          expect(field(label), findsOneWidget, reason: label);
        }
        await tester.ensureVisible(field('Notes'));
        expect(field('Notes'), findsOneWidget);
        // D08-1: the label names the unit, so no suffix repeats it.
        expect(textFieldOf(tester, 'Acres').decoration!.suffixText, isNull);
        expect(textFieldOf(tester, 'Cost').decoration!.prefixText, r'$');
        expect(
          find.byType(DropdownButtonFormField<PracticeUnit>),
          findsNothing,
        );
        expect(find.text('Unit'), findsNothing);
        expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
      },
    );

    testWidgets(
      'S01-11 AC4: the date defaults to today, or Dec 31 of a past year; '
      'the picker runs from Jan 1 of the oldest year to today',
      (tester) async {
        // QA round 9 (2026-12-18): the clock at 3 PM local time, so today is
        // Nov 28 in every zone (the default clock, 3 PM UTC, is Nov 29 in Australia/Sydney).
        final (app, _, _) = await appWithPlan(
          brushAndSpotlight(),
          startYear: 2024,
          now: localMoment(2026, 11, 28),
        );
        await app.pump(tester);
        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Brush management'));
        await tester.pumpAndSettle();
        expect(dateText(tester, 'Date'), 'Nov 28, 2026');

        await tapVisible(tester, dateField('Date'));
        final dialog = tester.widget<DatePickerDialog>(
          find.byType(DatePickerDialog),
        );
        expect(dialog.firstDate, DateTime(2024));
        expect(dialog.lastDate, DateTime(2026, 11, 28));
        expect(dialog.initialDate, DateTime(2026, 11, 28));
        await tester.tap(inDialog(find.text('Cancel')));
        await tester.pumpAndSettle();
        expect(dateText(tester, 'Date'), 'Nov 28, 2026');

        // Back to Home, then the same for 2025.
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        await chooseYear(tester, 2025);
        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Brush management'));
        await tester.pumpAndSettle();
        expect(dateText(tester, 'Date'), 'Dec 31, 2025');
        await tapVisible(tester, dateField('Date'));
        final pastDialog = tester.widget<DatePickerDialog>(
          find.byType(DatePickerDialog),
        );
        expect(pastDialog.initialDate, DateTime(2025, 12, 31));
        expect(pastDialog.firstDate, DateTime(2024));
        expect(pastDialog.lastDate, DateTime(2026, 11, 28));
      },
    );

    testWidgets(
      'S01-11 AC5: Log work, Brush management, 12.5, Save stores the entry '
      'and Home shows "Entry saved" and "12.5 of 60 acres"',
      (tester) async {
        // Tall enough that Home builds the practice rows without scrolling.
        useTallScreen(tester);
        // QA round 9 (2026-12-18): the clock at 3 PM local time, so today is
        // Mar 14 in every zone (3 PM UTC is Mar 15 in Australia/Sydney).
        final (app, property, practices) = await appWithPlan(
          brushAndSpotlight(),
          now: localMoment(2026, 3, 14),
        );
        final brush = practices.first;
        final version = (await app.plans.getVersions(property.id)).single;
        await app.pump(tester);

        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Brush management'));
        await tester.pumpAndSettle();
        await tester.enterText(field('Acres'), '12.5');
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();

        final entry = (await storedEntries(app)).single;
        expect(entry.propertyId, property.id);
        expect(entry.practiceKey, brush.practiceKey);
        expect(entry.activity, Activity.habitatControl);
        expect(entry.startDate, DateTime.utc(2026, 3, 14));
        expect(entry.endDate, DateTime.utc(2026, 3, 14));
        expect(entry.amount, 12.5);
        expect(entry.unit, PracticeUnit.acres);
        expect(entry.planVersionId, version.id);
        expect(entry.description, isNull);

        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(find.text('Entry saved'), findsOneWidget);
        expect(inRow(brush, find.text('12.5 of 60 acres')), findsOneWidget);
        // S08-10 QA round 2 (2026-12-21): Home's chip says "Started".
        expect(inRow(brush, find.text('Started')), findsOneWidget);
      },
    );

    testWidgets(
      'S01-11 AC6: a no-target practice saved with no amount shows "1 '
      'entry" and "In progress"',
      (tester) async {
        useTallScreen(tester);
        // QA round 9 (2026-12-18): the clock at 3 PM local time, so today is
        // Nov 28 in every zone (the default clock, 3 PM UTC, is Nov 29 in Australia/Sydney).
        final (app, _, practices) = await appWithPlan(
          brushAndSpotlight(),
          now: localMoment(2026, 11, 28),
        );
        final spotlight = practices.last;
        await app.pump(tester);
        expect(inRow(spotlight, find.text('No entries')), findsOneWidget);

        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Spotlight counts'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();

        final entry = (await storedEntries(app)).single;
        expect(entry.practiceKey, spotlight.practiceKey);
        expect(entry.amount, isNull);
        expect(entry.unit, PracticeUnit.each);
        expect(entry.startDate, DateTime.utc(2026, 11, 28));
        expect(inRow(spotlight, find.text('1 entry')), findsOneWidget);
        // S08-10 QA round 2 (2026-12-21): Home's chip says "Started".
        expect(inRow(spotlight, find.text('Started')), findsOneWidget);
        expect(find.text('Entry saved'), findsOneWidget);
      },
    );
  });

  group('Validation', () {
    Future<TestApp> openBrushForm(
      WidgetTester tester, {
      DateTime? now,
      List<PracticeFields>? practices,
    }) async {
      useTallScreen(tester);
      final (app, _, _) = await appWithPlan(
        practices ?? brushAndSpotlight(),
        startYear: 2025,
        now: now ?? DateTime.utc(2026, 3, 14, 12),
      );
      await app.pump(tester);
      await tester.tap(logWorkFab());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Brush management'));
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets(
      'S01-11 AC7: a date range shows start and end; bad ranges and future '
      'dates show their messages and nothing is saved',
      (tester) async {
        final app = await openBrushForm(tester);

        await tapVisible(
          tester,
          find.byKey(const ValueKey('date-range-toggle')),
        );
        expect(dateField('Date'), findsNothing);
        expect(dateField('Start date'), findsOneWidget);
        expect(dateField('End date'), findsOneWidget);
        expect(dateText(tester, 'End date'), 'Mar 14, 2026');

        await pickDay(tester, 'End date', 10);
        expect(dateText(tester, 'End date'), 'Mar 10, 2026');
        await saveForm(tester);
        expect(
          find.text("End date can't be before the start date"),
          findsOneWidget,
        );
        expect(appBarText('Log work'), findsOneWidget);

        await pickDay(tester, 'Start date', 30, monthsBack: 3);
        expect(dateText(tester, 'Start date'), 'Dec 30, 2025');
        expect(
          find.text("End date can't be before the start date"),
          findsNothing,
        );
        expect(
          find.text(
            "A date range must stay within one year. Log each year's part "
            'separately.',
          ),
          findsOneWidget,
        );
        expect(await storedEntries(app), isEmpty);

        // The phone's clock moves back: the end is now in the future.
        app.now = DateTime.utc(2026, 3, 9, 12);
        await saveForm(tester);
        expect(find.text("Date can't be in the future"), findsOneWidget);
        expect(appBarText('Log work'), findsOneWidget);
        expect(await storedEntries(app), isEmpty);
      },
    );

    testWidgets(
      'S01-11 AC7: a single date after today shows "Date can\'t be in the '
      'future"',
      (tester) async {
        final app = await openBrushForm(tester);
        app.now = DateTime.utc(2026, 3, 13, 12);
        await saveForm(tester);

        expect(find.text("Date can't be in the future"), findsOneWidget);
        expect(await storedEntries(app), isEmpty);
      },
    );

    testWidgets(
      'S01-11 AC8: amount, hours, cost and performed-by messages; commas are '
      'ignored and cost is saved in cents',
      (tester) async {
        final app = await openBrushForm(tester);

        Future<void> expectError(
          String label,
          String text,
          String error,
        ) async {
          await tester.enterText(field(label), text);
          await saveForm(tester);
          expect(find.text(error), findsOneWidget, reason: '$label "$text"');
          expect(await storedEntries(app), isEmpty);
          await tester.enterText(field(label), '');
        }

        for (final amount in ['0', '-1', 'abc']) {
          await expectError('Acres', amount, 'Enter an amount greater than 0');
        }
        await expectError('Acres', '1.234', 'Use at most 2 decimal places');
        await expectError('Hours worked', '0', 'Enter hours greater than 0');
        for (final cost in ['-5', 'abc']) {
          await expectError('Cost', cost, 'Enter a cost of 0 or more');
        }
        await expectError(
          'Who did it',
          'a' * 101,
          'Use 100 characters or fewer',
        );

        await tester.enterText(field('Acres'), '1,250');
        await tester.enterText(field('Hours worked'), '3.5');
        await tester.enterText(field('Cost'), '1,250.5');
        await tester.enterText(field('Who did it'), ' Pat Smith ');
        await tester.enterText(field('Notes'), ' East pasture ');
        await saveForm(tester);

        final entry = (await storedEntries(app)).single;
        expect(entry.amount, 1250);
        expect(entry.hours, 3.5);
        expect(entry.costCents, 125050);
        expect(entry.performedBy, 'Pat Smith');
        expect(entry.notes, 'East pasture');
        expect(find.text('Entry saved'), findsOneWidget);
      },
    );

    // S02-19 AC17 changes S01-11 AC9: the date is no longer refused; a
    // caution Recommendation explains, and Save keeps the practice (Q87).
    testWidgets(
      "S02-19 AC17: a date in a year the practice isn't in the plan for "
      'shows a caution Recommendation based on 96-354, and Save keeps the '
      'entry with its practice',
      (tester) async {
        final app = await openBrushForm(
          tester,
          practices: [
            practiceFields(
              'Brush management',
              Activity.habitatControl,
              years: [2026],
            ),
          ],
        );
        await pickDay(tester, 'Date', 15, monthsBack: 3);
        expect(dateText(tester, 'Date'), 'Dec 15, 2025');

        final advice = find.byKey(const ValueKey('plan-year-advice'));
        expect(
          find.descendant(
            of: advice,
            matching: find.text(
              "Brush management isn't in your plan for 2025, so this entry "
              "won't count toward 2025's progress or 3-of-7. It's kept with "
              'the practice and marked "Outside plan years". If the work is '
              'part of your plan, update the plan.',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: advice, matching: find.text('Recommendation')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: advice,
            matching: sourceLinkContaining('Based on: Guidelines for '),
          ),
          findsOneWidget,
        );
        await saveForm(tester);

        final entry = (await storedEntries(app)).single;
        expect(entry.startDate, DateTime.utc(2025, 12, 15));
        final brush =
            (await app.db.select(app.db.plannedPractices).get()).single;
        expect(entry.practiceKey, brush.practiceKey);
        // The version in effect on the date: the plan runs from 2025.
        expect(entry.planVersionId, brush.planVersionId);
      },
    );
  });

  group('Unplanned work', () {
    testWidgets(
      'S01-11 AC11: unplanned work picks an activity, needs a description '
      'and a unit with an amount, and saves with no practice',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await appWithPlan(brushAndSpotlight());
        await app.pump(tester);
        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text("Work that isn't in the plan"));

        expect(appBarText("Work that isn't in the plan"), findsOneWidget);
        expect(
          tester
              .widgetList<ListTile>(find.byType(ListTile))
              .map((tile) => (tile.title! as Text).data),
          [for (final activity in Activity.values) activity.label],
        );
        await tester.tap(find.text('Census counts'));
        await tester.pumpAndSettle();

        expect(appBarText('Log work'), findsOneWidget);
        final activity = find.byType(DropdownButtonFormField<Activity>);
        expect(
          tester.state<FormFieldState<Activity>>(activity).value,
          Activity.census,
        );
        expect(field('What was done'), findsOneWidget);
        expect(field('Amount'), findsOneWidget);
        expect(
          find.byType(DropdownButtonFormField<PracticeUnit>),
          findsOneWidget,
        );
        for (final label in ['Hours worked', 'Cost', 'Who did it', 'Notes']) {
          expect(field(label), findsOneWidget, reason: label);
        }
        expect(dateField('Date'), findsOneWidget);

        await saveForm(tester);
        expect(find.text('Describe the work'), findsOneWidget);
        await tester.enterText(field('What was done'), ' Trapped hogs ');
        await tester.enterText(field('Amount'), '12');
        await saveForm(tester);
        expect(find.text('Describe the work'), findsNothing);
        expect(find.text('Choose a unit'), findsOneWidget);
        expect(await storedEntries(app), isEmpty);

        await tapVisible(tester, activity);
        await tester.tap(find.text('Predator control').last);
        await tester.pumpAndSettle();
        await tapVisible(
          tester,
          find.byType(DropdownButtonFormField<PracticeUnit>),
        );
        await tester.tap(find.text('head').last);
        await tester.pumpAndSettle();
        await saveForm(tester);

        final entry = (await storedEntries(app)).single;
        expect(entry.practiceKey, isNull);
        expect(entry.activity, Activity.predatorControl);
        expect(entry.description, 'Trapped hogs');
        expect(entry.amount, 12);
        expect(entry.unit, PracticeUnit.head);
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(find.text('Entry saved'), findsOneWidget);
        final unplanned = find.byKey(
          const ValueKey('unplanned-predatorControl'),
        );
        expect(textsIn(tester, unplanned), [
          'Predator control',
          '1 entry',
          'Unplanned',
        ]);
      },
    );
  });

  group('Entry list and late flag', () {
    testWidgets(
      'S01-11 AC12: Entries lists the year\'s entries newest first with '
      'date, practice, activity, amount and chips',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan(
          brushAndSpotlight(),
          startYear: 2025,
        );
        final [brush, spotlight] = practices;
        final march = await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, 3, 14),
          amount: 12.5,
        );
        app.now = app.now.add(const Duration(seconds: 1));
        final range = await app.entries.add(
          EntryFields(
            propertyId: property.id,
            practiceKey: brush.practiceKey,
            activity: Activity.habitatControl,
            startDate: DateTime.utc(2026, 4, 1),
            endDate: DateTime.utc(2026, 4, 3),
            amount: 1250,
            unit: PracticeUnit.acres,
          ),
        );
        final turkeys = await app.logWork(
          propertyId: property.id,
          activity: Activity.census,
          date: DateTime.utc(2026, 3, 14),
          description: 'Counted turkeys',
        );
        final january = await app.logWork(
          propertyId: property.id,
          practice: spotlight,
          date: DateTime.utc(2026, 1, 10),
        );
        final lastYear = await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2025, 6, 1),
          amount: 5,
        );
        await app.pump(tester);
        await chooseYear(tester, 2025);
        await chooseYear(tester, 2026);
        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();

        expect(
          find.descendant(of: yearButton(), matching: find.text('2026')),
          findsOneWidget,
        );
        final rows = [range, turkeys, march, january];
        final tops = [for (final e in rows) tester.getTopLeft(entryRow(e)).dy];
        expect(tops, orderedEquals([...tops]..sort()));
        expect(entryRow(lastYear), findsNothing);

        expect(textsIn(tester, entryRow(range)), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          'Brush management',
          'Apr 1 – Apr 3 · Habitat control',
          '1,250 acres',
        ]);
        expect(textsIn(tester, entryRow(turkeys)), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          'Counted turkeys',
          'Mar 14 · Census counts',
          'Unplanned',
        ]);
        expect(textsIn(tester, entryRow(march)), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          'Brush management',
          'Mar 14 · Habitat control',
          '12.5 acres',
        ]);
        expect(textsIn(tester, entryRow(january)), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          'Spotlight counts',
          'Jan 10 · Census counts',
        ]);

        // The entry for 2025 was saved in 2026, so it is late.
        await chooseYear(tester, 2025);
        expect(textsIn(tester, entryRow(lastYear)), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          'Brush management',
          'Jun 1 · Habitat control',
          'Late',
          '5 acres',
        ]);
        expect(entryRow(march), findsNothing);
      },
    );

    testWidgets(
      'S01-11 AC13: a year with no entries shows "No work logged in <year> '
      'yet."',
      (tester) async {
        final (app, _, _) = await appWithPlan(
          brushAndSpotlight(),
          startYear: 2025,
        );
        await app.pump(tester);
        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        expect(find.text('No work logged in 2026 yet.'), findsOneWidget);

        await chooseYear(tester, 2025);
        expect(find.text('No work logged in 2025 yet.'), findsOneWidget);
      },
    );

    testWidgets(
      'S01-11 AC14: on 2026-01-05 an entry dated Dec 31, 2025 is late and '
      'counts toward 2025; one dated 2026-01-02 is not late',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await appWithPlan(
          brushAndSpotlight(),
          startYear: 2025,
          now: DateTime.utc(2026, 1, 5, 12),
        );
        final brush = practices.first;
        await app.pump(tester);
        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        await chooseYear(tester, 2025);

        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Brush management'));
        await tester.pumpAndSettle();
        expect(dateText(tester, 'Date'), 'Dec 31, 2025');
        await tester.enterText(field('Acres'), '10');
        await saveForm(tester);

        expect(appBarText('Entries'), findsOneWidget);
        expect(find.text('Entry saved'), findsOneWidget);
        final late = (await storedEntries(app)).single;
        expect(late.startDate, DateTime.utc(2025, 12, 31));
        expect(textsIn(tester, entryRow(late)), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          'Brush management',
          'Dec 31 · Habitat control',
          'Late',
          '10 acres',
        ]);

        await tester.tap(navTab('Home'));
        await tester.pumpAndSettle();
        expect(find.text('Activities met in 2025'), findsOneWidget);
        expect(inRow(brush, find.text('10 of 60 acres')), findsOneWidget);

        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        await chooseYear(tester, 2026);
        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        // Brush is now under Recent as well as under Habitat control.
        await tester.tap(
          find.descendant(
            of: pickSection('recent'),
            matching: find.text('Brush management'),
          ),
        );
        await tester.pumpAndSettle();
        expect(dateText(tester, 'Date'), 'Jan 5, 2026');
        await pickDay(tester, 'Date', 2);
        await saveForm(tester);

        final onTime = (await storedEntries(app))
            .singleWhere((e) => e.id != late.id);
        expect(onTime.startDate, DateTime.utc(2026, 1, 2));
        expect(textsIn(tester, entryRow(onTime)), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          'Brush management',
          'Jan 2 · Habitat control',
        ]);
        expect(find.text('Late'), findsNothing);
      },
    );
  });

  group('S09-8: "Pick a practice" shows progress (L5)', () {
    testWidgets('S09-8 L5: each row\'s second line is its progress in the '
        'year: "30 of 60 acres", "Done", "No entries"; the location follows', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, property, practices) = await appWithPlan(fourPractices());
      final [brush, _, water, _] = practices;
      await app.logWork(
        propertyId: property.id,
        practice: brush,
        date: DateTime.utc(2026, 3, 1),
        amount: 30,
      );
      await app.completions.markDone(property.id, water.practiceKey, 2026);
      await app.pump(tester);
      await tester.tap(logWorkFab());
      await tester.pumpAndSettle();

      String? subtitleOf(String section, String title) {
        final tile = tester.widget<ListTile>(
          find.descendant(
            of: pickSection(section),
            matching: find.widgetWithText(ListTile, title),
          ),
        );
        return (tile.subtitle as Text?)?.data;
      }

      expect(
        subtitleOf('habitatControl', 'Brush management'),
        '30 of 60 acres',
      );
      expect(subtitleOf('recent', 'Brush management'), '30 of 60 acres');
      expect(
        subtitleOf('predatorControl', 'Feral hog control'),
        '0 of 10 head',
      );
      expect(subtitleOf('supplementalWater', 'Water source checks'), 'Done');
      expect(subtitleOf('census', 'Spotlight counts'), 'No entries');
    });

    testWidgets('S15-11: a row says its places on the map after its progress, '
        "else the plan's words", (tester) async {
      useTallScreen(tester);
      final map = FeatureTestApp();
      final property = await map.property('Home Ranch');
      final (_, [plots, brush]) = await map.app.addPlan(
        property.id,
        startYear: 2025,
        practices: [
          for (final what in ['Food plots', 'Brush management'])
            PracticeFields(
              activity: Activity.supplementalFood,
              description: what,
              unit: PracticeUnit.each,
              location: 'North pasture',
            ),
        ],
      );
      for (final name in ['Plot 10', 'Plot 2', 'Plot 3']) {
        await map.add(
          property.id,
          name,
          squareArea(0.001),
          practiceKey: plots.practiceKey,
        );
      }
      await map.pump(tester);
      await pushTo(tester, AppRoutes.logPick);
      expect(find.text('No entries · Plot 2 and 2 more'), findsOneWidget);
      expect(find.text('No entries · North pasture'), findsOneWidget);
      expect(brush.location, 'North pasture');
    });
  });
}
