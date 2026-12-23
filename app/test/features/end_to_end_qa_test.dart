// QA S01-11 AC15 (simulated): the developer's on-device script ("Owner's
// device checklist for v0.1.0" in docs/qa/sprint-01-report.md), followed
// step by step in a widget test, so the script's wording matches the app
// before the owner runs it on a phone. The real check (airplane mode, a
// real PDF, a force-stop) still needs a device.
//
// Reads go through plain queries, never `.first` of a stream the app
// watches (see test/support/test_app.dart).
// S08-8 L6 (2026-12-21): plain words in the finders: "Work that isn't in the
// plan" was "Unplanned work".
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'dart:convert' show utf8;
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx_engine/pdfrx_engine.dart' as engine;
import 'package:wildlife_plan_tracker/app.dart'
    show AppRoutes, WildlifePlanTrackerApp;
import 'package:wildlife_plan_tracker/core/app/report_providers.dart'
    show reportBuilderProvider;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart'
    show databaseProvider;
import 'package:wildlife_plan_tracker/core/data/report_build_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../support/food_plot_year.dart';
import '../support/home_helpers.dart';
import '../support/location_helpers.dart';
import '../support/places_helpers.dart';
import '../support/report_build_fakes.dart' show FakeReportBuilder;
import '../support/report_review_helpers.dart'
    show ReviewWorld, showInReview, tapInReview;
import '../support/test_app.dart';
import '../support/test_dates.dart';

Finder logWorkFab() => find.widgetWithText(FloatingActionButton, 'Log work');

Future<void> next(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));

Future<void> save(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

Finder inSection(Activity activity, Finder finder) => find.descendant(
  of: find.byKey(ValueKey('practices-${activity.name}')),
  matching: finder,
);

/// The dashboard row of the practice called [description].
Finder rowOf(String description) => find.ancestor(
  of: find.text(description),
  matching: find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('practice-'),
  ),
);

Finder inRowOf(String description, Finder finder) =>
    find.descendant(of: rowOf(description), matching: finder);

/// Step 15's state on Home and Entries, also checked after the restart.
Future<void> expectStep15(WidgetTester tester) async {
  expect(appBarText('Test Ranch'), findsOneWidget);
  expect(
    find.descendant(of: yearButton(), matching: find.text('2026')),
    findsOneWidget,
  );
  expect(find.text('1 of 7'), findsOneWidget);
  expect(find.text('Not met yet, 2 more needed'), findsOneWidget);
  expect(
    inRowOf('Brush management', find.text('40 of 60 acres')),
    findsOneWidget,
  );
  // S08-10 QA round 2 (2026-12-21): Home's chip says "Started".
  expect(inRowOf('Brush management', find.text('Started')), findsOneWidget);
  expect(inRowOf('Water source checks', find.text('Done')), findsOneWidget);
  expect(inRowOf('Water source checks', find.text('Undo')), findsOneWidget);
  expect(textsIn(tester, activityRow(Activity.supplementalWater)).last, 'Met');
  // S08-10 H4 (2026-12-21): the card's word is "Started".
  expect(textsIn(tester, activityRow(Activity.habitatControl)).last, 'Started');
  expect(
    textsIn(tester, activityRow(Activity.supplementalFood)).last,
    'Not in plan',
  );
  expect(
    textsIn(tester, find.byKey(const ValueKey('unplanned-supplementalFood'))),
    ['Supplemental food', '1 entry', 'Unplanned'],
  );
  // Nov 28 is after Oct 1: habitat (In progress) and water (Met) are on
  // track. November and December are left (S02-17 AC1).
  expect(
    find.text(
      'On track: 2 of 7 activities, with 2 months left in 2026. At least 3 '
      'are needed.',
    ),
    findsOneWidget,
  );
}

Future<void> expectEntriesOfStep12(WidgetTester tester) async {
  await tester.tap(navTab('Entries'));
  await tester.pumpAndSettle();
  final rows = find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('entry-'),
  );
  expect(rows, findsNWidgets(2));
  final [first, second] = [
    for (final element in rows.evaluate())
      textsIn(tester, find.byWidget(element.widget)),
  ];
  // S09-5 (2026-12-21): the practice, then one gray line.
  expect(first, [
    'Filled the deer feeder',
    'Nov 28 · Supplemental food',
    'Unplanned',
  ]);
  expect(second, ['Brush management', 'Nov 28 · Habitat control', '40 acres']);
  await tester.tap(navTab('Home'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'QA S01-11 AC15 (simulated): the owner\'s device script, steps 1 to 15, works in a widget test and its state survives a restart',
    (tester) async {
      useTallScreen(tester);
      final app = TestApp(
        // QA S08 round 2 (2026-12-21): a local clock, so Nov 28 is today in
        // every zone (test_dates.dart); in UTC it is the same moment.
        now: localMoment(2026, 11, 28),
      );
      app.picker.next = pickedFile('Wildlife plan.pdf');
      await app.pump(tester);

      // 1
      // S09-10 (2026-12-21; I2): Home's first run is the welcome.
      expect(find.byKey(const ValueKey('home-welcome')), findsOneWidget);

      // 2
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Add property'),
      );
      await tester.enterText(field('Name'), 'Test Ranch');
      // The county is picked from a list since S02-6.
      await pickCounty(tester, 'llano', 'Llano County');
      await tester.enterText(field('Total acres'), '1,250');
      await save(tester);
      expect(appBarText('Test Ranch'), findsOneWidget);
      expect(find.text('No plan yet'), findsOneWidget);

      // 3
      await tapVisible(tester, find.text('Import your plan'));
      expect(find.text('Step 1 of 5: Attach plan'), findsOneWidget);
      // S02-10 AC2 and AC3: "Choose documents", and a row per file that
      // opens it when tapped.
      await tapVisible(tester, find.text('Choose documents'));
      expect(find.text('Wildlife plan.pdf'), findsOneWidget);
      expect(find.text('Document · 2.4 MB'), findsOneWidget);

      // 4
      await tapVisible(tester, find.text('Wildlife plan.pdf'));
      expect(app.opener.calls.single.mimeType, 'application/pdf');
      await next(tester);

      // 5
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      await tester.enterText(field('Plan start year'), '2026');
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Ongoing plan'),
            )
            .value,
        isTrue,
      );
      await next(tester);

      // 6
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      for (final activity in [
        Activity.habitatControl,
        Activity.predatorControl,
        Activity.supplementalWater,
        Activity.census,
      ]) {
        await tapVisible(
          tester,
          find.widgetWithText(CheckboxListTile, activity.label),
        );
      }
      expect(find.textContaining('This plan covers'), findsNothing);
      await next(tester);

      // 7
      expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
      for (final (activity, name, target) in [
        (Activity.habitatControl, 'Brush management', '60'),
        (Activity.predatorControl, 'Feral hog control', '10'),
        (Activity.supplementalWater, 'Water source checks', null),
        (Activity.census, 'Spotlight counts', null),
      ]) {
        await tapVisible(
          tester,
          inSection(activity, find.text('Add from catalog')),
        );
        await tapVisible(tester, find.text(name));
        if (target != null) {
          await tester.enterText(field('Target amount'), target);
        }
        await save(tester);
        expect(inSection(activity, find.text(name)), findsOneWidget);
      }
      await next(tester);

      // 8
      expect(find.text('Step 5 of 5: Review'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Save plan'));
      expect(find.text('Plan saved as version 1'), findsOneWidget);
      expect(find.text('Activities met in 2026'), findsOneWidget);
      expect(find.text('0 of 7'), findsOneWidget);
      expect(
        find.descendant(of: yearButton(), matching: find.text('2026')),
        findsOneWidget,
      );
      expect(logWorkFab(), findsOneWidget);
      // Let the root snackbar go before tapping "Log work" (see the
      // report's observation on it).
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // 9
      await tester.tap(logWorkFab());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Brush management'));
      await tester.pumpAndSettle();
      await typeANumber(tester);
      await tester.enterText(field('Acres'), '40');
      await save(tester);
      expect(find.text('Entry saved'), findsOneWidget);
      expect(
        inRowOf('Brush management', find.text('40 of 60 acres')),
        findsOneWidget,
      );
      // S08-10 QA round 2 (2026-12-21): Home's chip says "Started".
      expect(inRowOf('Brush management', find.text('Started')), findsOneWidget);
      // S08-10 H4 (2026-12-21): the card's word is "Started".
      expect(
        textsIn(tester, activityRow(Activity.habitatControl)).last,
        'Started',
      );

      // 10
      app.now = app.now.add(const Duration(minutes: 1));
      await tester.tap(logWorkFab());
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text("Work that isn't in the plan"));
      await tester.tap(find.text('Supplemental food'));
      await tester.pumpAndSettle();
      await tester.enterText(field('What was done'), 'Filled the deer feeder');
      await save(tester);
      expect(find.text('Entry saved'), findsOneWidget);
      expect(
        textsIn(
          tester,
          find.byKey(const ValueKey('unplanned-supplementalFood')),
        ),
        ['Supplemental food', '1 entry', 'Unplanned'],
      );
      expect(
        textsIn(tester, activityRow(Activity.supplementalFood)).last,
        'Not in plan',
      );

      // 11
      await tapVisible(
        tester,
        inRowOf('Water source checks', find.text('Mark done')),
      );
      await expectStep15(tester);

      // 12
      await expectEntriesOfStep12(tester);

      // 14 and 15: a restart on the same database.
      await tester.pumpWidget(const SizedBox());
      await app.pump(tester);
      await expectStep15(tester);
      await expectEntriesOfStep12(tester);
    },
  );

  for (final (width, height) in [(360.0, 640.0), (320.0, 568.0)]) {
    testWidgets(
      'QA S01-11 D01-5: right after Save plan, Log work can be tapped at ${width.toInt()} x ${height.toInt()} dp',
      (tester) async {
        tester.view.physicalSize = Size(width * 2, height * 2);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final app = TestApp();
        final property = await app.addProperty('Home Ranch');
        await app.setLastProperty(property.id);
        final draft = await app.plans.getOrCreateDraft(property.id);
        await app.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(
            startYear: Value(2026),
            activities: Value([Activity.census]),
            importStep: Value(5),
          ),
        );
        await app.plans.addPractice(
          draft.id,
          PracticeFields(
            activity: Activity.census,
            description: 'Spotlight counts',
            unit: PracticeUnit.each,
          ),
        );
        await app.pump(tester);
        await tapVisible(tester, find.text('Continue'));
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Save plan'),
        );
        expect(find.text('Plan saved as version 1'), findsOneWidget);

        // Today the shell's snackbar sits on top of the button for its
        // 4 seconds, so the tap goes to the snackbar.
        final fab = tester.getRect(logWorkFab());
        final snackBar = tester.getRect(find.byType(SnackBar));
        expect(fab.overlaps(snackBar), isFalse);
        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        expect(appBarText('Pick a practice'), findsOneWidget);
      },
    );
  }

  // QA Sprint 10 round 1 (2026-12-22), probe 1: the owner's food plots by
  // tapping, from Home's "Log work" to the words of the built PDF. The tap
  // on "Build PDF" is the screen's; the build it asks for then runs for
  // real, outside the test's fake time.
  group('QA S10-6 (round 1): the owner\'s food plots, start to finish', () {
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    late Directory tmp;

    setUp(() {
      // The build reads the app's database through a second container.
      tmp = Directory.systemTemp.createTempSync('qa_s10_6_');
      Directory('${tmp.path}/cache').createSync();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            pathProvider,
            (call) async => switch (call.method) {
              'getApplicationDocumentsDirectory' => tmp.path,
              'getTemporaryDirectory' => '${tmp.path}/cache',
              _ => null,
            },
          );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProvider, null);
      tmp.deleteSync(recursive: true);
    });

    testWidgets(
      'QA S10-6 (round 1): both plantings logged with no details; the '
      'report marks four lines; "Add details" leads to each entry, whose '
      'crops are typed and saved, and to Fenced and Irrigated; the PDF '
      'prints "Size: 2", one line and one sentence for each season, and no '
      '4 in the item',
      (tester) async {
        useTallScreen(tester);
        final w = ReviewWorld(now: localMoment(2026, 12, 22, 9));
        final builder = FakeReportBuilder();
        final ranch = await w.app.addProperty(
          'Home Ranch',
          county: 'Llano',
          owners: ['Pat Smith'],
          accountNumbers: ['R-0001'],
        );
        await w.app.setLastProperty(ranch.id);
        await w.app.addPlan(ranch.id, practices: foodPlotPractices);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...w.overrides,
              reportBuilderProvider.overrideWithValue(builder),
            ],
            child: const WildlifePlanTrackerApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Log work, twice, as v0.7.3 left it: the date and the acres.
        for (final (practice, day, monthsBack) in [
          ('Warm-season food plots', 12, 8),
          ('Cool-season food plots', 3, 2),
        ]) {
          await tester.tap(logWorkFab());
          await tester.pumpAndSettle();
          await tapVisible(
            tester,
            find.widgetWithText(ListTile, practice).first,
          );
          expect(find.text('What did you plant?'), findsOneWidget);
          await tapVisible(tester, find.byKey(const ValueKey('date-Date')));
          Finder inPicker(Finder finder) => find.descendant(
            of: find.byType(DatePickerDialog),
            matching: finder,
          );
          for (var i = 0; i < monthsBack; i++) {
            await tester.tap(inPicker(find.byTooltip('Previous month')));
            await tester.pumpAndSettle();
          }
          await tester.tap(inPicker(find.text('$day')));
          await tester.pumpAndSettle();
          await tester.tap(inPicker(find.text('OK')));
          await tester.pumpAndSettle();
          await typeANumber(tester);
          await tester.enterText(field('Acres'), '2');
          await save(tester);
        }
        expect(await w.app.db.select(w.app.db.entryDetails).get(), isEmpty);
        final entries = await w.app.db.select(w.app.db.logEntries).get();
        final warm = entries.singleWhere((e) => e.startDate.month == 4);
        final cool = entries.singleWhere((e) => e.startDate.month == 10);

        // The report, from Home's card: the marks and the advice.
        await tapVisible(tester, find.text('2026 annual report'));
        const lines = [
          'fenced',
          'irrigated',
          'cool_season.crops',
          'warm_season.crops',
        ];
        for (final line in lines) {
          final mark = find.byKey(
            ValueKey('report-missing-${foodPlotField(line)}'),
          );
          await showInReview(tester, mark);
          expect(mark, findsOneWidget, reason: line);
        }
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .jumpTo(0);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Work you logged is missing details on 4 lines of the form.',
          ),
          findsOneWidget,
        );
        await tapInReview(tester, find.text('Add details'));

        // Each entry: open it, type the crops, save; its row leaves.
        Finder row(LogEntry entry) =>
            find.byKey(ValueKey('missing-entry-${entry.id}'));
        for (final (entry, crops) in [
          (warm, 'Milo, cowpeas'),
          (cool, 'Wheat, oats, clover'),
        ]) {
          expect(row(entry), findsOneWidget);
          await tapVisible(tester, row(entry));
          expect(appBarText('Edit entry'), findsOneWidget);
          await tester.enterText(
            find.descendant(
              of: find.byKey(const ValueKey('detail-$cropsKey')),
              matching: find.byType(TextFormField),
            ),
            crops,
          );
          await save(tester);
          expect(appBarText('Missing details'), findsOneWidget);
          expect(row(entry), findsNothing);
        }

        // Fenced and Irrigated, from the list.
        final setup = find.byKey(
          const ValueKey('missing-item-food.food_plots'),
        );
        await tapVisible(tester, setup);
        for (final choice in ['fenced-no', 'irrigated-yes']) {
          await tapVisible(
            tester,
            find.byKey(ValueKey('item-choice-${foodPlotField(choice)}')),
          );
        }
        await tapVisible(
          tester,
          find.byKey(const ValueKey('item-editor-save')),
        );
        expect(setup, findsNothing);
        expect(find.text('Nothing is missing.'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Add details'), findsNothing);
        expect(find.textContaining('missing details'), findsNothing);
        expect(find.textContaining('could say more'), findsNothing);

        // Build it, and read the item's words back.
        await tester.tap(find.byKey(const ValueKey('build-pdf')));
        await tester.pump();
        final request = builder.requests.single;
        final text = await tester.runAsync(() async {
          final container = ProviderContainer(
            overrides: [databaseProvider.overrideWithValue(w.app.db)],
          );
          final outcome = await container
              .read(reportBuilderProvider)
              .start(request)
              .outcome;
          expect(outcome, isA<ReportBuilt>());
          final id = (outcome as ReportBuilt).report.row.id;
          final pdf = await engine.PdfDocument.openFile(
            '${tmp.path}/reports/${ranch.id}/$id.pdf',
          );
          final all = [
            for (final page in pdf.pages)
              (await page.loadSearchText(ensureLoaded: true)) ?? '',
          ].join(' ').replaceAll(RegExp(r'\s+'), ' ');
          await pdf.dispose();
          container.dispose();
          return all;
        });
        builder.last.end(const ReportBuildStopped());
        await tester.pumpAndSettle();
        final from = text!.indexOf('Food plots');
        final item = text.substring(from, text.indexOf('Feeders', from));
        printOnFailure(item);
        for (final once in [
          'Size: 2 ',
          'Warm season annual crops: Milo, cowpeas (2 acres, Apr 12)',
          'Cool season annual crops: Wheat, oats, clover (2 acres, Oct 3)',
          'Warm-season food plots: 1 entry, 2 acres, Apr 12, 2026.',
          'Cool-season food plots: 1 entry, 2 acres, Oct 3, 2026.',
        ]) {
          expect(once.allMatches(item), hasLength(1), reason: once);
        }
        expect(item, isNot(contains('4')));
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    // QA Sprint 11 round 1 (2026-12-23), probe 3.
    testWidgets(
      'QA S11-3 (round 1): answers with commas, quotes, a line break and a '
      'leading "=" read the same on the Entry screen, in the PDF and in the '
      'CSV',
      (tester) async {
        useTallScreen(tester);
        final w = ReviewWorld(now: localMoment(2026, 12, 22, 9));
        final builder = FakeReportBuilder();
        final seeded = await seedFoodPlots(w.app);
        const typed = '=2+3 rows of "Red River", milo\ncowpeas, 20% rye';
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...w.overrides,
              reportBuilderProvider.overrideWithValue(builder),
            ],
            child: const WildlifePlanTrackerApp(),
          ),
        );
        await tester.pumpAndSettle();
        await w.push(tester, AppRoutes.editEntry(seeded.warm.id));
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('detail-$cropsKey')),
            matching: find.byType(TextFormField),
          ),
          typed,
        );
        await save(tester);

        await w.push(tester, AppRoutes.entry(seeded.warm.id));
        final block = find.byKey(const ValueKey('entry-detail-$cropsKey'));
        expect(
          find.descendant(of: block, matching: find.text(typed)),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: block,
            matching: find.text('What did you plant?'),
          ),
          findsOneWidget,
        );

        await w.push(tester, AppRoutes.annualReport(seeded.ranch.id, 2026));
        await tapInReview(tester, find.text('Export CSV'));
        final csv = utf8.decode(w.csv.writes.single.bytes);
        expect(
          csv,
          contains(
            ',"What did you plant? =2+3 rows of ""Red River"", milo\n'
            'cowpeas, 20% rye."\r\n',
          ),
        );

        final build = find.byKey(const ValueKey('build-pdf'));
        await showInReview(tester, build);
        await tester.tap(build);
        await tester.pump();
        final text = await tester.runAsync(
          () => _builtWords(w.app, tmp, seeded.ranch.id, builder),
        );
        builder.last.end(const ReportBuildStopped());
        await tester.pumpAndSettle();
        final from = text!.lastIndexOf('Work by activity');
        printOnFailure(text.substring(from));
        expect(
          text.substring(from),
          contains(
            'What did you plant? =2+3 rows of "Red River", milo '
            'cowpeas, 20% rye.',
          ),
        );
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  });
}

/// Builds the PDF [builder] was last asked for, for real, and reads its
/// words back, each run of white space as one space.
Future<String> _builtWords(
  TestApp app,
  Directory tmp,
  String propertyId,
  FakeReportBuilder builder,
) async {
  final container = ProviderContainer(
    overrides: [databaseProvider.overrideWithValue(app.db)],
  );
  final outcome = await container
      .read(reportBuilderProvider)
      .start(builder.requests.last)
      .outcome;
  expect(outcome, isA<ReportBuilt>());
  final id = (outcome as ReportBuilt).report.row.id;
  final pdf = await engine.PdfDocument.openFile(
    '${tmp.path}/reports/$propertyId/$id.pdf',
  );
  final words = [
    for (final page in pdf.pages)
      (await page.loadSearchText(ensureLoaded: true)) ?? '',
  ].join(' ').replaceAll(RegExp(r'\s+'), ' ');
  await pdf.dispose();
  container.dispose();
  return words;
}
