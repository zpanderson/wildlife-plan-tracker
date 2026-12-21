// S06-13 AC7, AC10: "Build PDF" on the report screen
// (features/reports/build_progress.dart, report_screen.dart; reports design
// 6.1, 6.8; D43, D48): "Building the PDF…" with "Stop", how a build ended,
// "Stop building the PDF?" before the screen is left or replaced while a
// build runs, and nothing shown when a build ends after the screen was
// left. The builder is a fake the test ends; the build itself is
// report_build_service_test.dart's. D07-7: a failure's "Details".
//
// While a build runs its progress bar moves, so the tests pump frames
// rather than settle.
import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/report_providers.dart';
import 'package:wildlife_plan_tracker/core/app_version.dart' show appVersion;
import 'package:wildlife_plan_tracker/core/data/report_build_service.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/features/home/home_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/report_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/report_build_fakes.dart';
import '../../support/report_review_helpers.dart';
import '../../support/test_dates.dart';

void main() {
  late ReviewWorld w;
  late FakeReportBuilder builder;

  setUp(() {
    w = ReviewWorld();
    builder = FakeReportBuilder();
  });

  final buildButton = find.byKey(const ValueKey('build-pdf'));
  final progress = find.byKey(const ValueKey('build-progress'));
  final stopButton = find.byKey(const ValueKey('build-stop'));
  final stopDialog = find.widgetWithText(AlertDialog, 'Stop building the PDF?');

  /// The app with the ranch's report screen for 2026 open, scrolled to
  /// "Build PDF".
  Future<void> openReport(WidgetTester tester) async {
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
    await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
    await showInReview(tester, buildButton);
  }

  /// A few frames, past a route's or a dialog's transition.
  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> tapBuild(WidgetTester tester) async {
    await tester.tap(buildButton);
    await frames(tester);
  }

  /// Ends the running build with [outcome] and waits until its message
  /// would show.
  Future<void> end(WidgetTester tester, ReportBuildOutcome outcome) async {
    builder.last.end(outcome);
    await tester.pumpAndSettle();
  }

  group('S06-13 AC10: building, and how a build ends', () {
    testWidgets('S06-13 AC10: "Build PDF" starts the year\'s build for the '
        'screen\'s property, form and today, and shows "Building the PDF…" '
        'with "Stop" in its place; the year stays while it runs', (
      tester,
    ) async {
      await openReport(tester);
      await tapBuild(tester);
      final request = builder.requests.single;
      expect(request.propertyId, w.ranch.id);
      expect(request.year, 2026);
      expect(request.form, same(w.form));
      expect(request.today, localDate(w.app.now));
      expect(request.catalog, isNotNull);
      expect(progress, findsOneWidget);
      expect(
        find.descendant(of: progress, matching: find.text('Building the PDF…')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: stopButton, matching: find.text('Stop')),
        findsOneWidget,
      );
      expect(buildButton, findsNothing);
      expect(
        tester
            .widget<PopupMenuButton<int>>(
              find.byKey(const ValueKey('report-year')),
            )
            .enabled,
        isFalse,
      );
      await end(tester, const ReportBuildStopped());
      expect(
        tester
            .widget<PopupMenuButton<int>>(
              find.byKey(const ValueKey('report-year')),
            )
            .enabled,
        isTrue,
      );
    });

    testWidgets('S06-13 AC10: "Stop" stops the build and shows "Stopped. No '
        'PDF was saved."; "Build PDF" is back', (tester) async {
      await openReport(tester);
      await tapBuild(tester);
      await tester.tap(stopButton);
      await tester.pumpAndSettle();
      expect(builder.last.stops, 1);
      expect(find.text('Stopped. No PDF was saved.'), findsOneWidget);
      expect(progress, findsNothing);
      expect(buildButton, findsOneWidget);
    });

    testWidgets('S06-13 AC10: "Stop" is tapped once: while the build ends, it '
        'is off, and the build still shows', (tester) async {
      await openReport(tester);
      builder.endsOnStop = false;
      await tapBuild(tester);
      await tester.tap(stopButton);
      await frames(tester);
      expect(builder.last.stops, 1);
      expect(tester.widget<TextButton>(stopButton).onPressed, isNull);
      expect(progress, findsOneWidget);
      await end(tester, const ReportBuildStopped());
      expect(find.text('Stopped. No PDF was saved.'), findsOneWidget);
    });

    testWidgets('S06-13 AC10: a failed build shows "The PDF couldn\'t be '
        'built."; the time limit "The PDF took too long to build and was '
        'stopped."', (tester) async {
      await openReport(tester);
      for (final (outcome, message) in [
        (
          const ReportBuildFailed(timedOut: false),
          "The PDF couldn't be built.",
        ),
        (
          const ReportBuildFailed(timedOut: true),
          'The PDF took too long to build and was stopped.',
        ),
      ]) {
        await tapBuild(tester);
        await end(tester, outcome);
        expect(find.text(message), findsOneWidget);
        expect(buildButton, findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }
      // S08-11 A1, QA round 2 (2026-12-21): no PDF was saved, so no
      // "Built reports" (it said "No PDF built for 2026 yet.").
      expect(find.text('Built reports'), findsNothing);
      expect(find.text('No PDF built for 2026 yet.'), findsNothing);
    });

    testWidgets('D07-7: a failed build\'s message has "Details": the app\'s '
        'version, the step, the error and its stack trace, paths cut to the '
        'app\'s folder; "Copy details" copies them and says so', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await openReport(tester);
      await tapBuild(tester);
      await end(
        tester,
        const ReportBuildFailed(
          timedOut: false,
          step: ReportBuildStep.render,
          error:
              "FileSystemException: Cannot open file, path = '/data/user/0/"
              "com.wildlifeplantracker.app/cache/report-builds/r.pdf'",
          stackTrace:
              '#0      PdfReportRenderer.render (package:wildlife_plan_'
              'tracker/core/report/pdf/pdf_report_renderer.dart:29:5)',
        ),
      );
      expect(find.text("The PDF couldn't be built."), findsOneWidget);
      await tester.tap(find.widgetWithText(SnackBarAction, 'Details'));
      await tester.pumpAndSettle();
      final dialog = find.widgetWithText(AlertDialog, 'What went wrong');
      expect(dialog, findsOneWidget);
      final details = tester
          .widget<SelectableText>(
            find.byKey(const ValueKey('build-failure-details')),
          )
          .data!;
      expect(details.split('\n'), [
        'Wildlife Plan Tracker $appVersion',
        'Step: render',
        "Error: FileSystemException: Cannot open file, path = '<app>/cache/"
            "report-builds/r.pdf'",
        'Stack:',
        '#0      PdfReportRenderer.render (package:wildlife_plan_tracker/'
            'core/report/pdf/pdf_report_renderer.dart:29:5)',
      ]);
      await tester.tap(find.widgetWithText(TextButton, 'Copy details'));
      await tester.pumpAndSettle();
      expect(copied, details);
      expect(find.text('Details copied.'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Close'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(buildButton, findsOneWidget);
    });

    testWidgets('S06-13 AC10: success shows "PDF built: 38 pages, 4.2 MB." '
        'and the new report at the top of the list', (tester) async {
      await openReport(tester);
      final earlier = await recordTestBuild(w.app, w.ranch.id);
      w.app.now = w.app.now.add(const Duration(hours: 1));
      await tester.pumpAndSettle();
      await tapBuild(tester);
      final built = await recordTestBuild(w.app, w.ranch.id);
      await end(tester, ReportBuilt(built));
      expect(find.text('PDF built: 38 pages, 4.2 MB.'), findsOneWidget);
      final first = find.byKey(ValueKey('built-report-${built.id}'));
      final second = find.byKey(ValueKey('built-report-${earlier.id}'));
      await showInReview(tester, second);
      expect(first, findsOneWidget);
      expect(
        tester.getTopLeft(first).dy,
        lessThan(tester.getTopLeft(second).dy),
      );
    });
  });

  group('S06-13 AC7: leaving while a build runs (D43, D48)', () {
    for (final (name, back) in [
      ("the app bar's back", (WidgetTester tester) => tester.pageBack()),
      ('system back', (WidgetTester tester) => tester.binding.handlePopRoute()),
    ]) {
      testWidgets('S06-13 AC7: $name asks "Stop building the PDF?"; "Keep '
          'building" stays and the build goes on; "Stop and leave" stops it '
          'and leaves, and nothing is shown', (tester) async {
        await openReport(tester);
        await tapBuild(tester);
        await back(tester);
        await frames(tester);
        expect(stopDialog, findsOneWidget);
        expect(
          find.text("The PDF isn't finished. Leaving stops it."),
          findsOneWidget,
        );
        await tester.tap(dialogButton('Keep building'));
        await frames(tester);
        expect(stopDialog, findsNothing);
        expect(find.byType(ReportScreen), findsOneWidget);
        expect(progress, findsOneWidget);
        expect(builder.last.stops, 0);

        await back(tester);
        await frames(tester);
        await tester.tap(dialogButton('Stop and leave'));
        await tester.pumpAndSettle();
        expect(builder.last.stops, 1);
        expect(find.byType(ReportScreen), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
      });
    }

    testWidgets('S06-13 AC7: with no build running, Back leaves at once', (
      tester,
    ) async {
      await openReport(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(ReportScreen), findsNothing);
    });

    testWidgets("S06-13 AC7: a notification's route that replaces the stack "
        'asks "Stop building the PDF?" first; "Keep building" drops it; "Stop '
        'and leave" stops the build and goes', (tester) async {
      await openReport(tester);
      await tapBuild(tester);
      String payload() => notificationPayload(
        route: '/home?propertyId=${w.ranch.id}',
        fireAt: DateTime.utc(2026, 12, 10, 8),
      );
      w.app.notifications.tap(payload());
      await frames(tester);
      expect(stopDialog, findsOneWidget);
      await tester.tap(dialogButton('Keep building'));
      await frames(tester);
      expect(find.byType(ReportScreen), findsOneWidget);
      expect(builder.last.stops, 0);

      w.app.notifications.tap(payload());
      await frames(tester);
      await tester.tap(dialogButton('Stop and leave'));
      await tester.pumpAndSettle();
      expect(builder.last.stops, 1);
      expect(find.byType(ReportScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('S06-13 AC7 (D48): a build that ends while another screen is '
        'open over the report screen shows nothing there; back on the '
        'screen, the new report is listed', (tester) async {
      await openReport(tester);
      for (final success in [false, true]) {
        await tapBuild(tester);
        await w.push(tester, AppRoutes.plan(w.ranch.id));
        expect(find.byType(ReportScreen), findsNothing);
        final built = success ? await recordTestBuild(w.app, w.ranch.id) : null;
        builder.last.end(
          built == null
              ? const ReportBuildFailed(timedOut: false)
              : ReportBuilt(built),
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(SnackBar),
          findsNothing,
          reason: 'success: $success',
        );
        w.container(tester).read(routerProvider).pop();
        await tester.pumpAndSettle();
        expect(find.byType(ReportScreen), findsOneWidget);
        expect(
          find.byType(SnackBar),
          findsNothing,
          reason: 'success: $success',
        );
        if (built != null) {
          await showInReview(
            tester,
            find.byKey(ValueKey('built-report-${built.id}')),
          );
        }
        await showInReview(tester, buildButton);
      }
    });

    testWidgets('S06-13 AC7: a build still running when the screen goes is '
        'stopped', (tester) async {
      await openReport(tester);
      await tapBuild(tester);
      // The property's route goes for Home without asking, as when the
      // property is gone.
      w.container(tester).read(routerProvider).go('/home');
      await tester.pumpAndSettle();
      expect(find.byType(ReportScreen), findsNothing);
      expect(builder.last.stops, 1);
    });
  });
}
