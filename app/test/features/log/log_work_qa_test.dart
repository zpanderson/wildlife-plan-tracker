// QA widget tests for S01-11 (log work and the entry list): amounts, hours
// and cost at their limits, a date range across Dec 31, late entries around
// midnight on Jan 1, Recent after saves made through the form, long text at
// 320 dp, double taps, Back, and the accessibility guidelines.
//
// Reads go through plain queries (`select(...).get()`), never `.first` of a
// stream the app watches (see test/support/test_app.dart).
// S08-8 L6 (2026-12-21): plain words in the finders: "Work that isn't in the
// plan" was "Unplanned work".
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/discard_helpers.dart';
import '../../support/home_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';

Finder logWorkFab() => find.widgetWithText(FloatingActionButton, 'Log work');

Finder pickSection(String name) => find.byKey(ValueKey('pick-$name'));

Finder dateField(String label) => find.byKey(ValueKey('date-$label'));

Finder entryRow(LogEntry entry) => find.byKey(ValueKey('entry-${entry.id}'));

Finder inDialog(Finder finder) =>
    find.descendant(of: find.byType(DatePickerDialog), matching: finder);

Future<List<LogEntry>> storedEntries(TestApp app) =>
    app.db.select(app.db.logEntries).get();

Future<void> saveForm(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

/// The text shown in the date field [label].
String dateText(WidgetTester tester, String label) => tester
    .widget<TextField>(
      find.descendant(of: dateField(label), matching: find.byType(TextField)),
    )
    .controller!
    .text;

/// Picks [day] in the date picker opened from [label], after moving
/// [months] months (negative: back).
Future<void> pickDay(
  WidgetTester tester,
  String label,
  int day, {
  int months = 0,
}) async {
  await tapVisible(tester, dateField(label));
  for (var i = 0; i < months.abs(); i++) {
    await tester.tap(
      inDialog(find.byTooltip(months < 0 ? 'Previous month' : 'Next month')),
    );
    await tester.pumpAndSettle();
  }
  await tester.tap(inDialog(find.text('$day')));
  await tester.pumpAndSettle();
  await tester.tap(inDialog(find.text('OK')));
  await tester.pumpAndSettle();
}

/// Taps "Log work", then [practice] under its activity's section.
Future<void> openForm(
  WidgetTester tester,
  String practice,
  Activity activity,
) async {
  await tester.tap(logWorkFab());
  await tester.pumpAndSettle();
  await tapVisible(
    tester,
    find.descendant(
      of: pickSection(activity.name),
      matching: find.text(practice),
    ),
  );
}

/// The list tile titles under [section], top to bottom.
List<String?> tileTitles(WidgetTester tester, Finder section) => tester
    .widgetList<ListTile>(
      find.descendant(of: section, matching: find.byType(ListTile)),
    )
    .map((tile) => (tile.title! as Text).data)
    .toList();

List<PracticeFields> brushAndSpotlight() => [
  practiceFields('Brush management', Activity.habitatControl, target: 60),
  practiceFields('Spotlight counts', Activity.census, unit: PracticeUnit.each),
];

/// A 320 x 2400 dp screen.
void useNarrowScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(640, 4800);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

void main() {
  group('number limits and cents (AC8)', () {
    testWidgets(
      'QA S01-11 AC8: amounts, hours and cost over their maximum show the maximum; at the maximum they save, and cost is whole cents',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await appWithPlan(brushAndSpotlight());
        await app.pump(tester);
        await openForm(tester, 'Brush management', Activity.habitatControl);

        await typeANumber(tester);
        await tester.enterText(field('Acres'), '10,000,000.01');
        await tester.enterText(field('Hours worked'), '10,000.5');
        await tester.enterText(field('Cost'), '10,000,000.01');
        await saveForm(tester);
        expect(find.text('Use 10,000,000 or less'), findsNWidgets(2));
        expect(find.text('Use 10,000 or less'), findsOneWidget);
        expect(appBarText('Log work'), findsOneWidget);
        expect(await storedEntries(app), isEmpty);

        await tester.enterText(field('Cost'), '1.005');
        await tester.pumpAndSettle();
        expect(find.text('Use at most 2 decimal places'), findsOneWidget);

        await tester.enterText(field('Acres'), '10,000,000');
        await tester.enterText(field('Hours worked'), '10,000');
        await tester.enterText(field('Cost'), '0.07');
        await tester.pumpAndSettle();
        expect(find.textContaining('or less'), findsNothing);
        await saveForm(tester);

        final entry = (await storedEntries(app)).single;
        expect(entry.amount, 10000000);
        expect(entry.hours, 10000);
        expect(entry.costCents, 7);
        expect(find.text('Entry saved'), findsOneWidget);
        expect(
          inRow(practices.first, find.text('10,000,000 of 60 acres')),
          findsOneWidget,
        );
        expect(inRow(practices.first, find.text('Done')), findsOneWidget);
      },
    );

    testWidgets(
      'QA S01-11 AC8: a cost of 0 is saved as 0 cents, and an empty cost as none',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await appWithPlan(brushAndSpotlight());
        await app.pump(tester);
        await openForm(tester, 'Spotlight counts', Activity.census);
        await tester.enterText(field('Cost'), '0');
        await saveForm(tester);
        await openForm(tester, 'Spotlight counts', Activity.census);
        await saveForm(tester);

        final entries = await storedEntries(app);
        expect(entries.map((e) => e.costCents), unorderedEquals([0, null]));
      },
    );
  });

  group('dates around the year end (AC7, AC14)', () {
    testWidgets(
      'QA S01-11 AC7 AC14: on 2026-01-05, Dec 30, 2025 to Jan 2, 2026 is refused; Dec 30–31, 2025 is saved as a late 2025 range',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await appWithPlan(
          brushAndSpotlight(),
          startYear: 2025,
          now: DateTime.utc(2026, 1, 5, 12),
        );
        final brush = practices.first;
        await app.pump(tester);
        await chooseYear(tester, 2025);
        await openForm(tester, 'Brush management', Activity.habitatControl);
        expect(dateText(tester, 'Date'), 'Dec 31, 2025');

        await tapVisible(
          tester,
          find.byKey(const ValueKey('date-range-toggle')),
        );
        await pickDay(tester, 'Start date', 30);
        await pickDay(tester, 'End date', 2, months: 1);
        expect(dateText(tester, 'Start date'), 'Dec 30, 2025');
        expect(dateText(tester, 'End date'), 'Jan 2, 2026');
        await typeANumber(tester);
        await tester.enterText(field('Acres'), '15');
        await saveForm(tester);
        expect(
          find.text(
            "A date range must stay within one year. Log each year's part "
            'separately.',
          ),
          findsOneWidget,
        );
        expect(await storedEntries(app), isEmpty);

        await pickDay(tester, 'End date', 31, months: -1);
        expect(find.textContaining('must stay within one year'), findsNothing);
        await saveForm(tester);

        final entry = (await storedEntries(app)).single;
        expect(entry.startDate, DateTime.utc(2025, 12, 30));
        expect(entry.endDate, DateTime.utc(2025, 12, 31));
        expect(find.text('Activities met in 2025'), findsOneWidget);
        expect(inRow(brush, find.text('15 of 60 acres')), findsOneWidget);

        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        expect(textsIn(tester, entryRow(entry)), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          'Brush management',
          'Dec 30 – Dec 31 · Habitat control',
          'Late',
          '15 acres',
        ]);
      },
    );

    testWidgets(
      'QA S01-11 AC12 AC14: around local midnight on Jan 1, an entry saved at 23:59 on Dec 31 is not late and one saved at 00:00 on Jan 1 is, listed newest saved first',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await appWithPlan(
          brushAndSpotlight(),
          startYear: 2025,
          now: DateTime(2025, 12, 31, 23, 59, 30).toUtc(),
        );
        final brush = practices.first;
        await app.pump(tester);
        expect(find.text('Activities met in 2025'), findsOneWidget);
        await openForm(tester, 'Brush management', Activity.habitatControl);
        expect(dateText(tester, 'Date'), 'Dec 31, 2025');
        await typeANumber(tester);
        await tester.enterText(field('Acres'), '10');
        await saveForm(tester);
        final onTime = (await storedEntries(app)).single;

        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        expect(textsIn(tester, entryRow(onTime)), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          'Brush management',
          'Dec 31 · Habitat control',
          '10 acres',
        ]);

        // A minute later it is Jan 1; the app is restarted.
        app.now = DateTime(2026, 1, 1, 0, 0, 30).toUtc();
        await tester.pumpWidget(const SizedBox());
        await app.pump(tester);
        expect(find.text('Activities met in 2026'), findsOneWidget);
        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        expect(find.text('No work logged in 2026 yet.'), findsOneWidget);
        await chooseYear(tester, 2025);
        expect(find.text('Late'), findsNothing);

        await openForm(tester, 'Brush management', Activity.habitatControl);
        expect(dateText(tester, 'Date'), 'Dec 31, 2025');
        await typeANumber(tester);
        await tester.enterText(field('Acres'), '5');
        await saveForm(tester);
        final late = (await storedEntries(app))
            .singleWhere((e) => e.id != onTime.id);
        expect(late.startDate, DateTime.utc(2025, 12, 31));

        expect(textsIn(tester, entryRow(late)), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          'Brush management',
          'Dec 31 · Habitat control',
          'Late',
          '5 acres',
        ]);
        expect(find.text('Late'), findsOneWidget);
        // Same start date: the one saved later is listed first.
        expect(
          tester.getTopLeft(entryRow(late)).dy,
          lessThan(tester.getTopLeft(entryRow(onTime)).dy),
        );

        await tester.tap(navTab('Home'));
        await tester.pumpAndSettle();
        expect(find.text('Activities met in 2025'), findsOneWidget);
        expect(inRow(brush, find.text('15 of 60 acres')), findsOneWidget);
      },
    );
  });

  group('Recent (AC2)', () {
    testWidgets(
      'QA S01-11 AC2: Recent follows saves made through the form, newest save first, and offers a practice only in years it applies in',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan([
          ...brushAndSpotlight(),
          practiceFields(
            'Feral hog control',
            Activity.predatorControl,
            unit: PracticeUnit.head,
            years: [2025],
          ),
        ], startYear: 2025);
        final hogs = practices[2];
        await app.pump(tester);

        Future<void> logThrough(String practice, Activity activity) async {
          app.now = app.now.add(const Duration(minutes: 1));
          await openForm(tester, practice, activity);
          await saveForm(tester);
          expect(find.text('Entry saved'), findsOneWidget);
        }

        await logThrough('Spotlight counts', Activity.census);
        await logThrough('Brush management', Activity.habitatControl);
        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        expect(tileTitles(tester, pickSection('recent')), [
          'Brush management',
          'Spotlight counts',
        ]);
        expect(find.text('Feral hog control'), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await logThrough('Spotlight counts', Activity.census);
        // Hogs, logged last but only in the plan for 2025.
        app.now = app.now.add(const Duration(minutes: 1));
        await app.entries.add(
          EntryFields(
            propertyId: property.id,
            practiceKey: hogs.practiceKey,
            activity: Activity.predatorControl,
            startDate: DateTime.utc(2025, 5, 1),
            unit: PracticeUnit.head,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        expect(tileTitles(tester, pickSection('recent')), [
          'Spotlight counts',
          'Brush management',
        ]);
        expect(pickSection(Activity.predatorControl.name), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await chooseYear(tester, 2025);
        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        expect(tileTitles(tester, pickSection('recent')), [
          'Feral hog control',
          'Spotlight counts',
          'Brush management',
        ]);
        expect(tileTitles(tester, pickSection(Activity.predatorControl.name)), [
          'Feral hog control',
        ]);
      },
    );
  });

  group('long text at 320 dp (AC12)', () {
    final longDescription = 'Brush management ${'and mesquite control ' * 9}'
        .substring(0, 200);
    final longWork = 'U' * 200;

    Future<TestApp> longData() async {
      final (app, property, practices) = await appWithPlan([
        practiceFields(
          longDescription,
          Activity.supplementalWater,
          unit: PracticeUnit.gallons,
          target: 10000000,
          location: 'North pasture ${'by the old windmill ' * 6}'.trim(),
        ),
        practiceFields(
          'Spotlight counts',
          Activity.census,
          unit: PracticeUnit.each,
        ),
      ], startYear: 2025);
      app.now = app.now.add(const Duration(seconds: 1));
      await app.entries.add(
        EntryFields(
          propertyId: property.id,
          practiceKey: practices.first.practiceKey,
          activity: Activity.supplementalWater,
          startDate: DateTime.utc(2026, 3, 14),
          endDate: DateTime.utc(
            2026,
            12,
            31,
          ).subtract(const Duration(days: 40)),
          amount: 9999999.99,
          unit: PracticeUnit.gallons,
        ),
      );
      await app.logWork(
        propertyId: property.id,
        activity: Activity.supplementalShelter,
        date: DateTime.utc(2026, 4, 1),
        description: longWork,
        amount: 10000000,
        unit: PracticeUnit.head,
      );
      // Unplanned and late: dated 2025, saved in 2026.
      await app.logWork(
        propertyId: property.id,
        activity: Activity.erosionControl,
        date: DateTime.utc(2025, 12, 31),
        description: 'W' * 200,
        amount: 1234567.89,
        unit: PracticeUnit.miles,
      );
      return app;
    }

    void expectOnScreen(WidgetTester tester, Finder finder) {
      expect(finder, findsOneWidget);
      final rect = tester.getRect(finder);
      expect(rect.left, greaterThanOrEqualTo(0), reason: '$finder');
      expect(rect.right, lessThanOrEqualTo(320), reason: '$finder');
    }

    testWidgets(
      'QA S01-11 AC12: 200-character titles, 10,000,000-unit amounts, ranges and both chips fit an entry row at 320 dp',
      (tester) async {
        useNarrowScreen(tester);
        final app = await longData();
        await app.pump(tester);
        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final entries = await storedEntries(app);
        final range = entries.singleWhere((e) => e.practiceKey != null);
        final work = entries.singleWhere((e) => e.description == longWork);
        final late = entries.singleWhere((e) => e.startDate.year == 2025);

        expect(textsIn(tester, entryRow(range)), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          longDescription,
          'Mar 14 – Nov 21 · Supplemental water',
          '9,999,999.99 gallons',
        ]);
        for (final text in [
          // S09-5 (2026-12-21): the date is in the gray line.
          'Mar 14 – Nov 21 · Supplemental water',
          longDescription,
          '9,999,999.99 gallons',
        ]) {
          expectOnScreen(
            tester,
            find.descendant(of: entryRow(range), matching: find.text(text)),
          );
        }
        for (final text in [longWork, '10,000,000 head', 'Unplanned']) {
          expectOnScreen(
            tester,
            find.descendant(of: entryRow(work), matching: find.text(text)),
          );
        }

        await chooseYear(tester, 2025);
        expect(tester.takeException(), isNull);
        expect(textsIn(tester, entryRow(late)), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          'W' * 200,
          'Dec 31 · Erosion control',
          'Unplanned',
          'Late',
          '1,234,567.89 miles',
        ]);
        for (final text in [
          'W' * 200,
          'Dec 31 · Erosion control',
          'Unplanned',
          'Late',
          '1,234,567.89 miles',
        ]) {
          expectOnScreen(
            tester,
            find.descendant(of: entryRow(late), matching: find.text(text)),
          );
        }
      },
    );

    testWidgets(
      'QA S01-11 AC2 AC3 AC11: the picker, the form header and the unplanned form fit 320 dp with long text',
      (tester) async {
        useNarrowScreen(tester);
        final app = await longData();
        await app.pump(tester);
        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expectOnScreen(
          tester,
          find.descendant(
            of: pickSection(Activity.supplementalWater.name),
            matching: find.text(longDescription),
          ),
        );

        await tapVisible(
          tester,
          find.descendant(
            of: pickSection(Activity.supplementalWater.name),
            matching: find.text(longDescription),
          ),
        );
        expect(tester.takeException(), isNull);
        expectOnScreen(
          tester,
          find.descendant(
            of: find.byKey(const ValueKey('log-header')),
            matching: find.text(longDescription),
          ),
        );
        await tester.enterText(field('Gallons'), '9,999,999.99');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // S04-19: the typed amount is a change, so Back asks.
        await pageBackDiscarding(tester);

        await tapVisible(tester, pickSection('unplanned'));
        await tester.tap(find.text('Supplemental shelter'));
        await tester.pumpAndSettle();
        await tester.enterText(field('What was done'), longWork);
        await tester.enterText(field('Amount'), '9,999,999.99');
        await tapVisible(
          tester,
          find.byType(DropdownButtonFormField<PracticeUnit>),
        );
        await tester.tap(find.text('gallons').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expectOnScreen(
          tester,
          find.byType(DropdownButtonFormField<PracticeUnit>),
        );
        await saveForm(tester);
        expect(find.text('Entry saved'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('taps and Back (AC3, AC5)', () {
    testWidgets('QA S01-11 AC5: tapping Save twice stores one entry', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, _) = await appWithPlan(brushAndSpotlight());
      await app.pump(tester);
      await openForm(tester, 'Brush management', Activity.habitatControl);
      await typeANumber(tester);
      await tester.enterText(field('Acres'), '12.5');
      final save = find.widgetWithText(FilledButton, 'Save');
      await tester.tap(save);
      await tester.tap(save, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(await storedEntries(app), hasLength(1));
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(find.text('Entry saved'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'QA S01-11 AC3: Back from the form returns to the picker and Back from the picker to Home; nothing is saved and no snackbar shows',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await appWithPlan(brushAndSpotlight());
        await app.pump(tester);
        await openForm(tester, 'Brush management', Activity.habitatControl);
        await typeANumber(tester);
        await tester.enterText(field('Acres'), '12.5');
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(appBarText('Pick a practice'), findsOneWidget);

        await tapVisible(tester, pickSection('unplanned'));
        await tester.tap(find.text('Census counts'));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(appBarText("Work that isn't in the plan"), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(appBarText('Pick a practice'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(find.text('Entry saved'), findsNothing);
        expect(await storedEntries(app), isEmpty);
      },
    );

    testWidgets(
      'QA S01-11 AC3 AC11: deep links to the form with an unknown practice key or activity show a message, have no Save, and store nothing',
      (tester) async {
        final (app, _, practices) = await appWithPlan(brushAndSpotlight());
        await app.pump(tester);
        final router = GoRouter.of(tester.element(find.byType(NavigationBar)));

        for (final (location, message) in [
          (
            AppRoutes.logPractice('no-such-key'),
            "This practice isn't in your plan for 2026.",
          ),
          ('/log/new?activity=water', 'Choose a practice first.'),
          ('/log/new', 'Choose a practice first.'),
        ]) {
          unawaited(router.push<bool>(location));
          await tester.pumpAndSettle();
          expect(appBarText('Log work'), findsOneWidget, reason: location);
          expect(find.text(message), findsOneWidget, reason: location);
          expect(find.widgetWithText(FilledButton, 'Save'), findsNothing);
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
        // A good key still opens the form.
        unawaited(
          router.push<bool>(AppRoutes.logPractice(practices.first.practiceKey)),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('log-header')), findsOneWidget);
        expect(await storedEntries(app), isEmpty);
      },
    );

    testWidgets(
      'QA S01-11 AC1: with no property, neither Home nor Entries offers Log work',
      (tester) async {
        final app = TestApp();
        await app.pump(tester);
        // S09-10 (2026-12-21): Home's first run is the welcome.
        expect(find.byKey(const ValueKey('home-welcome')), findsOneWidget);
        expect(logWorkFab(), findsNothing);
        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        expect(find.text('Add a property to get started'), findsOneWidget);
        expect(logWorkFab(), findsNothing);
        expect(yearButton(), findsNothing);
      },
    );
  });

  testWidgets(
    'QA S01-11 AC11 AC12: unplanned work with an amount lists "12 head" and Unplanned; a unit with no amount is kept (developer decision)',
    (tester) async {
      useTallScreen(tester);
      // QA round 9 (2026-12-18): the clock at 3 PM local time, so today is
      // Nov 28 in every zone (the default clock, 3 PM UTC, is Nov 29 in
      // Australia/Sydney).
      final (app, _, _) = await appWithPlan(
        brushAndSpotlight(),
        now: localMoment(2026, 11, 28),
      );
      await app.pump(tester);

      Future<void> logUnplanned(String work, {String? amount}) async {
        app.now = app.now.add(const Duration(minutes: 1));
        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        await tapVisible(tester, pickSection('unplanned'));
        await tester.tap(find.text('Predator control'));
        await tester.pumpAndSettle();
        await tester.enterText(field('What was done'), work);
        if (amount != null) await tester.enterText(field('Amount'), amount);
        await tapVisible(
          tester,
          find.byType(DropdownButtonFormField<PracticeUnit>),
        );
        await tester.tap(find.text('head').last);
        await tester.pumpAndSettle();
        await saveForm(tester);
        expect(find.text('Entry saved'), findsOneWidget);
      }

      await logUnplanned('Trapped hogs', amount: '12');
      await logUnplanned('Checked traps');
      final entries = await storedEntries(app);
      final trapped = entries.singleWhere(
        (e) => e.description == 'Trapped hogs',
      );
      final checked = entries.singleWhere(
        (e) => e.description == 'Checked traps',
      );
      expect(checked.amount, isNull);
      expect(checked.unit, PracticeUnit.head);

      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      expect(textsIn(tester, entryRow(trapped)), [
        // S09-5 (2026-12-21): the practice, then one gray line.
        'Trapped hogs',
        'Nov 28 · Predator control',
        'Unplanned',
        '12 head',
      ]);
      expect(textsIn(tester, entryRow(checked)), [
        // S09-5 (2026-12-21): the practice, then one gray line.
        'Checked traps',
        'Nov 28 · Predator control',
        'Unplanned',
      ]);
      expect(
        tester.getTopLeft(entryRow(checked)).dy,
        lessThan(tester.getTopLeft(entryRow(trapped)).dy),
      );
      await tester.tap(navTab('Home'));
      await tester.pumpAndSettle();
      expect(
        textsIn(
          tester,
          find.byKey(const ValueKey('unplanned-predatorControl')),
        ),
        ['Predator control', '2 entries', 'Unplanned'],
      );
      expect(find.text('0 of 7'), findsOneWidget);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'QA S01-11 NFR-5: Entries with both chips, the picker and both forms meet the tap-target and contrast guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final handle = tester.ensureSemantics();
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan(
          brushAndSpotlight(),
          startYear: 2025,
        );
        await app.logWork(
          propertyId: property.id,
          practice: practices.first,
          date: DateTime.utc(2025, 6, 1),
          amount: 5,
        );
        await app.logWork(
          propertyId: property.id,
          activity: Activity.census,
          date: DateTime.utc(2025, 7, 1),
          description: 'Counted turkeys',
        );
        await app.pump(tester);
        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        await chooseYear(tester, 2025);
        expect(find.text('Late'), findsNWidgets(2));
        expect(find.text('Unplanned'), findsOneWidget);
        expect(
          Theme.of(tester.element(find.text('Counted turkeys'))).brightness,
          brightness,
        );

        Future<void> checkGuidelines(String screen) async {
          for (final guideline in [
            androidTapTargetGuideline,
            labeledTapTargetGuideline,
            textContrastGuideline,
          ]) {
            await expectLater(
              tester,
              meetsGuideline(guideline),
              reason: '$screen: ${guideline.description}',
            );
          }
        }

        await checkGuidelines('Entries');
        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        expect(pickSection('recent'), findsOneWidget);
        await checkGuidelines('Pick a practice');

        await tapVisible(
          tester,
          find.descendant(
            of: pickSection(Activity.habitatControl.name),
            matching: find.text('Brush management'),
          ),
        );
        await tapVisible(
          tester,
          find.byKey(const ValueKey('date-range-toggle')),
        );
        await checkGuidelines('Log work (planned)');
        // S04-19: "Date range" turned on is a change, so Back asks.
        await pageBackDiscarding(tester);

        await tapVisible(tester, pickSection('unplanned'));
        await checkGuidelines("Work that isn't in the plan");
        await tester.tap(find.text('Census counts'));
        await tester.pumpAndSettle();
        await saveForm(tester);
        expect(find.text('Describe the work'), findsOneWidget);
        await checkGuidelines('Log work (unplanned, with an error)');
        handle.dispose();
      },
    );
  }
}
