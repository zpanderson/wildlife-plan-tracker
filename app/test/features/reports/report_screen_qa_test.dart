// QA's tests of the report screen (features/reports/report_screen.dart).
//
// QA Sprint 6 round 6 (2026-12-10), S06-13 AC7 and AC10 (D43, D48): a
// build that ends after the screen was left, by "Stop and leave", by a
// notification's route or by a navigation that asks nothing, shows
// nothing anywhere and throws nothing; "Keep building" keeps the build's
// own message; and once a build has ended, Back asks nothing. The builder
// is S06-13's fake, which the test ends.
//
// QA Sprint 6 round 7 (2026-12-11), S06-14: "Mark as filed", a filed
// row's line and "Not filed", and the "Filed on" picker at 320 dp and
// 200% text.
//
// QA Sprint 13 round 1 (2026-12-23), S13-2: both copies of last year's
// answers in a year with work, places and answers of its own; and D13-1,
// the same copy made before the year's work. Round 2, its fix: a box, work
// deleted since, and last year's number typed again.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/report_providers.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/report_build_service.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/features/home/home_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/report_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/food_plot_year.dart'
    show foodPlotField, foodPlotPractices;
import '../../support/report_build_fakes.dart';
import '../../support/report_review_helpers.dart';

void main() {
  late ReviewWorld w;
  late FakeReportBuilder builder;

  setUp(() {
    w = ReviewWorld();
    builder = FakeReportBuilder()..endsOnStop = false;
  });

  final buildButton = find.byKey(const ValueKey('build-pdf'));
  final stopDialog = find.widgetWithText(AlertDialog, 'Stop building the PDF?');

  /// Every message a build's end can show.
  const messages = [
    'Stopped. No PDF was saved.',
    "The PDF couldn't be built.",
    'The PDF took too long to build and was stopped.',
  ];

  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await w.seedRanch();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...w.overrides,
          reportBuilderProvider.overrideWithValue(builder),
          reportShareCopierProvider.overrideWithValue(FakeReportShareCopier()),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Opens the ranch's report screen for 2026 and taps "Build PDF".
  Future<FakeReportBuild> openAndBuild(WidgetTester tester) async {
    await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
    await showInReview(tester, buildButton);
    await tester.tap(buildButton);
    await frames(tester);
    return builder.last;
  }

  /// Nothing a build shows is on screen, and nothing was thrown.
  void expectNothingShown(WidgetTester tester, String why) {
    expect(tester.takeException(), isNull, reason: why);
    expect(find.byType(SnackBar), findsNothing, reason: why);
    for (final message in messages) {
      expect(find.text(message), findsNothing, reason: why);
    }
    expect(find.textContaining('PDF built:'), findsNothing, reason: why);
  }

  /// The three ways a build ends, the kept one recorded first.
  Future<List<(String, ReportBuildOutcome)>> outcomes() async => [
    ('built', ReportBuilt(await recordTestBuild(w.app, w.ranch.id))),
    ('failed', const ReportBuildFailed(timedOut: false)),
    ('timed out', const ReportBuildFailed(timedOut: true)),
    ('stopped', const ReportBuildStopped()),
  ];

  group('QA S06-13 AC7 (round 6): a build that ends after the screen was '
      'left shows nothing (D48)', () {
    testWidgets('QA S06-13 AC7 (round 6): Back, "Stop and leave", and the '
        'build ends only afterwards, kept, failed, timed out or stopped: '
        'the screen below shows nothing', (tester) async {
      await pumpApp(tester);
      for (final (why, outcome) in await outcomes()) {
        final build = await openAndBuild(tester);
        await tester.pageBack();
        await frames(tester);
        expect(stopDialog, findsOneWidget, reason: why);
        await tester.tap(dialogButton('Stop and leave'));
        await tester.pumpAndSettle();
        // "Stop and leave" stops it, and the screen's dispose again (the
        // service ignores a second "Stop": report_build_service_test.dart).
        expect(build.stops, isPositive, reason: why);
        expect(build.ended, isFalse, reason: why);
        expect(find.byType(ReportScreen), findsNothing, reason: why);
        build.end(outcome);
        await tester.pumpAndSettle();
        expectNothingShown(tester, why);
      }
    });

    testWidgets("QA S06-13 AC7 (round 6): a notification's route that "
        'replaces the stack, "Stop and leave", and the build ends only '
        'afterwards: Home shows nothing', (tester) async {
      await pumpApp(tester);
      final build = await openAndBuild(tester);
      w.app.notifications.tap(
        notificationPayload(
          route: '/home?propertyId=${w.ranch.id}',
          fireAt: DateTime.utc(2026, 12, 10, 8),
        ),
      );
      await frames(tester);
      await tester.tap(dialogButton('Stop and leave'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(build.stops, isPositive);
      build.end(ReportBuilt(await recordTestBuild(w.app, w.ranch.id)));
      await tester.pumpAndSettle();
      expectNothingShown(tester, 'notification');
    });

    testWidgets('QA S06-13 AC7 (round 6): a navigation that replaces the '
        'screen without asking stops the build; when it ends afterwards, '
        'nothing shows and nothing is thrown', (tester) async {
      await pumpApp(tester);
      for (final (why, outcome) in await outcomes()) {
        final build = await openAndBuild(tester);
        w.container(tester).read(routerProvider).go('/home');
        await tester.pumpAndSettle();
        expect(find.byType(ReportScreen), findsNothing, reason: why);
        expect(build.stops, 1, reason: why);
        build.end(outcome);
        await tester.pumpAndSettle();
        expectNothingShown(tester, why);
      }
    });
  });

  group('QA S06-13 AC7, AC10 (round 6): after "Keep building", and after a '
      'build', () {
    testWidgets('QA S06-13 AC7 (round 6): after "Keep building", the build\'s '
        'end still shows its message on the screen ("PDF built: 38 pages, '
        '4.2 MB."); then Back leaves at once, asking nothing', (tester) async {
      await pumpApp(tester);
      final build = await openAndBuild(tester);
      await tester.pageBack();
      await frames(tester);
      await tester.tap(dialogButton('Keep building'));
      await frames(tester);
      build.end(ReportBuilt(await recordTestBuild(w.app, w.ranch.id)));
      await tester.pumpAndSettle();
      expect(find.text('PDF built: 38 pages, 4.2 MB.'), findsOneWidget);
      expect(buildButton, findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(ReportScreen), findsNothing);
      expect(build.stops, 0);
    });

    testWidgets('QA S06-13 AC10 (round 6): after a build that failed or was '
        'stopped, Back and a notification\'s route ask nothing', (
      tester,
    ) async {
      await pumpApp(tester);
      var build = await openAndBuild(tester);
      build.end(const ReportBuildFailed(timedOut: false));
      await tester.pumpAndSettle();
      expect(find.text("The PDF couldn't be built."), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(ReportScreen), findsNothing);

      build = await openAndBuild(tester);
      await tester.tap(find.byKey(const ValueKey('build-stop')));
      build.end(const ReportBuildStopped());
      await tester.pumpAndSettle();
      expect(find.text('Stopped. No PDF was saved.'), findsOneWidget);
      w.app.notifications.tap(
        notificationPayload(
          route: '/home?propertyId=${w.ranch.id}',
          fireAt: DateTime.utc(2026, 12, 10, 8),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  // Not an acceptance criterion of S06-13: CLAUDE.md's 48 dp targets, at
  // S06-9 AC8's 320 dp and 200% text, on the parts S06-13 adds.
  group('QA S06-13 (round 6): "Built reports" and the build at 320 dp and '
      '200% text', () {
    testWidgets('QA S06-13 (round 6): two built reports with their Open, '
        'Share and Delete, then "Build PDF", then "Building the PDF…" with '
        '"Stop" and the question: nothing overflows and every target is at '
        'least 48 dp and labeled', (tester) async {
      tester.view.physicalSize = const Size(640, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester);
      final first = await recordTestBuild(w.app, w.ranch.id);
      w.app.now = w.app.now.add(const Duration(minutes: 1));
      await recordTestBuild(w.app, w.ranch.id, pages: 1, bytes: 999);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      // At 320 dp and 200% text the review is long: S06-13's parts are at
      // its end. The list of built reports loads as it comes into view and
      // pushes "Build PDF" down, so scroll again until it stays.
      final scrollable = find.byType(Scrollable).first;
      Future<void> reach(Finder finder, double step) async {
        for (var i = 0; i < 10 && finder.evaluate().isEmpty; i++) {
          await tester.scrollUntilVisible(
            finder,
            step,
            scrollable: scrollable,
            maxScrolls: 1000,
          );
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await reach(buildButton, 1000);
      await expectReviewGuidelines(tester, '"Build PDF"');
      await reach(find.byKey(ValueKey('built-report-${first.id}')), -300);
      await expectReviewGuidelines(tester, 'the older report');
      await reach(find.text('Built reports'), -300);
      await expectReviewGuidelines(tester, 'the list');
      await reach(buildButton, 300);
      await tester.tap(buildButton);
      await frames(tester);
      expect(tester.takeException(), isNull);
      await expectReviewGuidelines(tester, 'the progress');
      await tester.pageBack();
      await frames(tester);
      expect(stopDialog, findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectReviewGuidelines(tester, 'the question');
      await tester.tap(dialogButton('Stop and leave'));
      await tester.pumpAndSettle();
    });
  });

  // QA Sprint 6 round 7 (2026-12-11): S06-14's row parts at the same 320
  // dp and 200% text (its phone check's step 4 on the host): a filed row's
  // "Filed …" line and "Not filed", a row's "Mark as filed", and the
  // "Filed on" picker.
  group('QA S06-14 (round 7): "Mark as filed" at 320 dp and 200% text', () {
    testWidgets('QA S06-14 (round 7): a filed row with "Filed Jan 15, 2027" '
        'and "Not filed", a row with "Mark as filed", and the "Filed on" '
        'picker: nothing overflows and every target is at least 48 dp and '
        'labeled', (tester) async {
      tester.view.physicalSize = const Size(640, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester);
      final filed = await recordTestBuild(w.app, w.ranch.id);
      await w.app.db.customStatement(
        "UPDATE reports SET filed_on = '2027-01-15' WHERE id = ?",
        [filed.id],
      );
      w.app.now = w.app.now.add(const Duration(minutes: 1));
      final open = await recordTestBuild(w.app, w.ranch.id);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      final scrollable = find.byType(Scrollable).first;
      Future<void> reach(Finder finder, double step) async {
        for (var i = 0; i < 10 && finder.evaluate().isEmpty; i++) {
          await tester.scrollUntilVisible(
            finder,
            step,
            scrollable: scrollable,
            maxScrolls: 1000,
          );
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      final notFiled = find.descendant(
        of: find.byKey(ValueKey('built-report-${filed.id}')),
        matching: find.text('Not filed'),
      );
      await reach(notFiled, 1000);
      expect(find.text('Filed Jan 15, 2027'), findsOneWidget);
      await expectReviewGuidelines(tester, 'the filed row');
      final markFiled = find.descendant(
        of: find.byKey(ValueKey('built-report-${open.id}')),
        matching: find.text('Mark as filed'),
      );
      await reach(markFiled, -300);
      await expectReviewGuidelines(tester, 'the row not filed');
      await tester.tap(markFiled);
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(find.text('Filed on'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectReviewGuidelines(tester, 'the picker');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });
  });

  group("QA S13-2 (round 1): last year's answers and this year's numbers", () {
    const nest = 'pwd888.shelter.nest_boxes';
    final size = foodPlotField('size');
    final fenced = foodPlotField('fenced');
    final irrigated = foodPlotField('irrigated');
    final notes = foodPlotField('additional');
    final startFrom = find.byKey(const ValueKey('report-start-from'));

    /// A ranch with a plan of food plots, and 2025's answers.
    Future<void> seed() async {
      w.ranch = await w.app.addProperty('Home Ranch');
      await w.app.setLastProperty(w.ranch.id);
      final (_, practices) = await w.app.addPlan(
        w.ranch.id,
        startYear: 2025,
        practices: foodPlotPractices,
      );
      w.practices = practices;
      await w.answer(2025, {
        size: '7',
        fenced: 'no',
        irrigated: 'no',
        notes: 'Milo by the creek, for quail.',
        '$nest.cavity': 'yes',
        '$nest.cavity.number': '10',
        '$nest.raptor_poles': 'yes',
        '$nest.raptor_poles.number': '3',
        '$nest.additional': 'Bluebird boxes face east.',
      });
    }

    /// 2026: 2 acres planted, and one nest box on the map.
    Future<void> work() async {
      await w.app.logWork(
        propertyId: w.ranch.id,
        practice: w.practices.first,
        date: DateTime.utc(2026, 1, 1),
        amount: 2,
      );
      await w.map.add(
        w.ranch.id,
        'Box 1',
        PointGeometry(GeoPoint(30.75, -98)),
        type: MapFeatureType.nestBox,
      );
    }

    FilledField line(WidgetTester tester, String key) => w
        .container(tester)
        .read(yearReportProvider((propertyId: w.ranch.id, year: 2026)))
        .requireValue!
        .filledForm[key]!;

    testWidgets('QA S13-2 (round 1): with 2026 worked and partly answered, '
        '"Use 2025\'s answers" and then "Start from 2025\'s answers" keep '
        "the app's numbers and what was typed, a line left blank on purpose "
        "too, and copy last year's own words", (tester) async {
      await seed();
      await work();
      await w.answer(2026, {fenced: 'yes', irrigated: ''});
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      await w.push(
        tester,
        AppRoutes.reportItem(w.ranch.id, 2026, 'shelter.nest_boxes'),
      );
      await tester.tap(find.byKey(const ValueKey('item-use-earlier')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('item-editor-save')));
      await tester.pumpAndSettle();
      final copied = {
        fenced: ('yes', null),
        irrigated: ('', null),
        // The map has no raptor pole, so last year's stay.
        '$nest.raptor_poles': ('yes', 2025),
        '$nest.raptor_poles.number': ('3', 2025),
        '$nest.additional': ('Bluebird boxes face east.', 2025),
      };
      expect(await w.storedAnswers(2026), copied);

      await tapInReview(tester, startFrom);
      expect(await w.storedAnswers(2026), {
        ...copied,
        notes: ('Milo by the creek, for quail.', 2025),
      });
      expect(line(tester, size).value, '2');
      expect(line(tester, '$nest.cavity.number').value, '1');
      expect(line(tester, notes).value, 'Milo by the creek, for quail.');
      expect(line(tester, fenced).value, 'yes');
      expect(line(tester, irrigated).value, isEmpty);
    });

    testWidgets("QA S13-2 (round 1), D13-1: copied before the year's work, "
        "last year's 7 acres and 10 boxes give way to the 2 acres and 1 box "
        'logged since', (tester) async {
      await seed();
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      await tapInReview(tester, startFrom);
      await work();
      await tester.pumpAndSettle();
      for (final (key, app) in [(size, '2'), ('$nest.cavity.number', '1')]) {
        final field = line(tester, key);
        expect((field.value, field.copiedFromYear), (app, null), reason: key);
      }
    });

    testWidgets("QA S13-2 (round 2), D13-1: last year's \"no\" on a box gives "
        "way with its number; work deleted brings last year's 7 back, marked "
        'as copied; the same 7 typed stays over the work', (tester) async {
      await seed();
      await w.answer(2025, {'$nest.bat_boxes': 'no'});
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      await tapInReview(tester, startFrom);
      expect(line(tester, '$nest.bat_boxes').copiedFromYear, 2025);
      await work();
      await w.map.add(
        w.ranch.id,
        'Bat house 1',
        PointGeometry(GeoPoint(30.75, -98.001)),
        type: MapFeatureType.batHouse,
      );
      await tester.pumpAndSettle();
      expect(line(tester, '$nest.bat_boxes').value, 'yes');
      expect(line(tester, '$nest.bat_boxes.number').value, '1');
      expect(line(tester, size).value, '2');

      final entries = await w.app.entries.getForYear(w.ranch.id, 2026);
      await w
          .container(tester)
          .read(entryServiceProvider)
          .softDelete(entries.single.id);
      await tester.pumpAndSettle();
      expect(line(tester, size).value, '7');
      expect(line(tester, size).copiedFromYear, 2025);

      await work();
      await tester.pumpAndSettle();
      expect(line(tester, size).value, '2');
      await w.push(
        tester,
        AppRoutes.reportItem(w.ranch.id, 2026, 'food.food_plots'),
      );
      final field = find.byKey(ValueKey('item-text-$size'));
      await tester.ensureVisible(field);
      await tester.enterText(
        find.descendant(of: field, matching: find.byType(TextField)),
        '7',
      );
      await tester.tap(find.byKey(const ValueKey('item-editor-save')));
      await tester.pumpAndSettle();
      expect(line(tester, size).value, '7');
      expect(line(tester, size).copiedFromYear, isNull);
    });
  });
}
