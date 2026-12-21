// S06-13 AC4 to AC6: "Built reports" on the report screen
// (features/reports/built_reports.dart, report_screen.dart; RPT-3, RPT-5;
// reports design 6.1, 6.8): each PDF built for the year with its date, plan
// version, app version, pages and size, the latest first; "Open" to the
// opener, "Share" a copy named for the share sheet, "Delete" after asking,
// the file left for the sweep.
//
// S06-22 (observation 20, S06-13's reading 2): "Open"'s three messages by
// what failed, the list kept while the screen is open (no jump when it
// scrolls back into view), and its failed read.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/report_providers.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/report_build_service.dart';
import 'package:wildlife_plan_tracker/core/data/report_files.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/platform/document_opener.dart';
import 'package:wildlife_plan_tracker/core/platform/report_share_copy.dart';
import 'package:wildlife_plan_tracker/features/reports/report_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart' show enterPickerDate;
import '../../support/report_build_fakes.dart';
import '../../support/report_review_helpers.dart';
import '../../support/report_rows.dart' show reportColumns, storedRows;
import '../../support/test_app.dart' show TestApp;
import '../../support/test_dates.dart';

void main() {
  late ReviewWorld w;
  late FakeReportBuilder builder;
  late FakeReportShareCopier copier;

  setUp(() {
    w = ReviewWorld();
    builder = FakeReportBuilder();
    copier = FakeReportShareCopier();
  });

  /// The app with the ranch's report screen for 2026 open.
  Future<void> openReport(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...w.overrides,
          reportBuilderProvider.overrideWithValue(builder),
          reportShareCopierProvider.overrideWithValue(copier),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
  }

  Finder row(StoredReport report) =>
      find.byKey(ValueKey('built-report-${report.id}'));

  Finder inRow(StoredReport report, String text) =>
      find.descendant(of: row(report), matching: find.text(text));

  Future<void> tapInRow(
    WidgetTester tester,
    StoredReport report,
    String label,
  ) => tapInReview(tester, inRow(report, label));

  Future<List<Report>> rows() => w.app.db.select(w.app.db.reports).get();

  String storedPath(StoredReport report) =>
      '/app-docs/reports/${w.ranch.id}/${report.id}.pdf';

  group('S06-13 AC4: the list of built reports', () {
    // S08-11 A1, QA round 2 (2026-12-21): with no PDF built for the year,
    // the section isn't shown at all (it was "No PDF built for 2026 yet."
    // under the heading); the first build brings it, at the top.
    testWidgets('S08-11 A1 (S06-13 AC4): with none, no "Built reports"; '
        'once one is built, the section is first, before "Before you '
        'build"', (tester) async {
      await w.seedRanch();
      await openReport(tester);
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.text('Built reports'), findsNothing);
      expect(find.text('No PDF built for 2026 yet.'), findsNothing);
      position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.text('Built reports'), findsNothing);
      expect(find.text('Before you build'), findsOneWidget);

      final built = await recordTestBuild(w.app, w.ranch.id);
      await tester.pumpAndSettle();
      final heading = tester.getTopLeft(find.text('Built reports'));
      expect(row(built), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Before you build')).dy,
        greaterThan(heading.dy),
      );
    });

    testWidgets('S06-13 AC4: each with its date, plan version, app version, '
        'pages and size, the latest first; "No plan in effect" for a build '
        'with none; another year\'s and a deleted one are not listed; the '
        'date is the local date of a build near midnight (observation '
        '85)', (tester) async {
      await w.seedRanch();
      final plan = (await w.app.plans.getVersions(w.ranch.id)).single;
      // A moment whose UTC date isn't its local date in the zone the test
      // runs in (none differs in UTC).
      final offset = DateTime(2026, 12, 8).timeZoneOffset;
      final moment = localMoment(2026, 12, 8, offset.isNegative ? 23 : 0, 30);
      w.app.now = moment;
      final older = await recordTestBuild(
        w.app,
        w.ranch.id,
        planVersionId: plan.id,
      );
      w.app.now = moment.add(const Duration(minutes: 10));
      final newer = await recordTestBuild(
        w.app,
        w.ranch.id,
        appVersion: '0.6.1+8',
        pages: 9,
        bytes: 1240000,
      );
      final otherYear = await recordTestBuild(w.app, w.ranch.id, year: 2025);
      final deleted = await recordTestBuild(w.app, w.ranch.id);
      await ReportRepository(
        w.app.db,
        clock: w.app.clock,
        currentUserId: () async => 'local:test-user',
      ).softDelete(deleted.id);
      await openReport(tester);
      await showInReview(tester, row(older));

      expect(localDateText(moment), 'Dec 8, 2026');
      expect(textsIn(tester, row(newer)), [
        'Built Dec 8, 2026',
        'No plan in effect · App 0.6.1 · 9 pages · 1.2 MB',
        'Open',
        'Share',
        'Delete',
        // S06-14 AC1: a report not filed has "Mark as filed".
        'Mark as filed',
      ]);
      expect(textsIn(tester, row(older)).take(2), [
        'Built Dec 8, 2026',
        'Plan version 1 · App 0.6.0 · 38 pages · 4.2 MB',
      ]);
      if (offset != Duration.zero) {
        expect(find.text('Built ${formatUtcDate(moment)}'), findsNothing);
      }
      expect(
        tester.getTopLeft(row(newer)).dy,
        lessThan(tester.getTopLeft(row(older)).dy),
      );
      expect(row(otherYear), findsNothing);
      expect(row(deleted), findsNothing);
      expect(find.text('No PDF built for 2026 yet.'), findsNothing);
    });
  });

  group('S06-13 AC5: "Open" and "Share"', () {
    testWidgets('S06-13 AC5: "Open" hands the stored file to the opener as '
        'application/pdf', (tester) async {
      await w.seedRanch();
      final built = await recordTestBuild(w.app, w.ranch.id);
      await openReport(tester);
      await tapInRow(tester, built, 'Open');
      expect(w.app.opener.calls.single.path, storedPath(built));
      expect(w.app.opener.calls.single.mimeType, 'application/pdf');
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('S06-13 AC5: "Share" copies the stored file as "2026 Annual '
        'Report - Home Ranch.pdf" and opens the share sheet with that copy '
        'as application/pdf', (tester) async {
      await w.seedRanch();
      final built = await recordTestBuild(w.app, w.ranch.id);
      await openReport(tester);
      await tapInRow(tester, built, 'Share');
      expect(copier.copies.single.source, storedPath(built));
      expect(
        copier.copies.single.fileName,
        '2026 Annual Report - Home Ranch.pdf',
      );
      final shared = w.app.shareSheet.shared.single;
      expect(shared.path, '/cache/2026 Annual Report - Home Ranch.pdf');
      expect(shared.mimeType, 'application/pdf');
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('S06-13 AC5: a copy that fails, a file not on this phone, '
        'or a share sheet that fails says "The PDF couldn\'t be shared."', (
      tester,
    ) async {
      await w.seedRanch();
      final built = await recordTestBuild(w.app, w.ranch.id);
      final missing = await recordTestBuild(w.app, w.ranch.id, onPhone: false);
      await openReport(tester);
      Future<void> expectFailed(String why) async {
        expect(
          find.text("The PDF couldn't be shared."),
          findsOneWidget,
          reason: why,
        );
        expect(w.app.shareSheet.shared, isEmpty, reason: why);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }

      copier.failWith = const FileSystemException('No space left');
      await tapInRow(tester, built, 'Share');
      await expectFailed('the copy fails');
      copier.failWith = null;

      await tapInRow(tester, missing, 'Share');
      await expectFailed('not on this phone');

      w.app.shareSheet.failWith = StateError('No share sheet');
      await tapInRow(tester, built, 'Share');
      await expectFailed('the share sheet fails');
    });
  });

  group('S06-13 AC6: "Delete"', () {
    testWidgets('S06-13 AC6: "Delete this PDF?" asks, naming the date; '
        '"Cancel" keeps it; "Delete" soft-deletes the row and leaves the '
        'file for the sweep', (tester) async {
      await w.seedRanch();
      w.app.now = localMoment(2026, 12, 8, 10);
      final built = await recordTestBuild(w.app, w.ranch.id);
      w.app.now = localMoment(2026, 12, 9, 10);
      await openReport(tester);

      await tapInRow(tester, built, 'Delete');
      expect(find.text('Delete this PDF?'), findsOneWidget);
      expect(
        find.text(
          'The PDF built on Dec 8, 2026 will be removed from this phone.',
        ),
        findsOneWidget,
      );
      await tester.tap(dialogButton('Cancel'));
      await tester.pumpAndSettle();
      expect((await rows()).single.deletedAt, isNull);
      expect(row(built), findsOneWidget);

      await tapInRow(tester, built, 'Delete');
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();
      final stored = (await rows()).single;
      expect(stored.deletedAt, w.app.now);
      expect(row(built), findsNothing);
      // S08-11 A1, QA round 2 (2026-12-21): with none left, the section
      // goes (it said "No PDF built for 2026 yet.").
      expect(find.text('Built reports'), findsNothing);
      expect(find.text('No PDF built for 2026 yet.'), findsNothing);
      // The file stays for the sweep (30 days, deletedFileRetention).
      expect(
        w.app.store.files,
        contains('reports/${w.ranch.id}/${built.id}.pdf'),
      );
      expect(w.app.store.deleted, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });
    testWidgets('S08-7 E3: the row\'s "Delete" and the dialog\'s "Delete" '
        'are in the error color; "Cancel" is not', (tester) async {
      await w.seedRanch();
      final built = await recordTestBuild(w.app, w.ranch.id);
      await openReport(tester);
      Color? colorOf(Finder text) =>
          tester.renderObject<RenderParagraph>(text).text.style?.color;
      await showInReview(tester, inRow(built, 'Delete'));
      final error = Theme.of(tester.element(row(built))).colorScheme.error;
      expect(colorOf(inRow(built, 'Delete')), error);
      expect(colorOf(inRow(built, 'Share')), isNot(error));
      await tapInRow(tester, built, 'Delete');
      final dialog = find.byType(AlertDialog);
      expect(
        colorOf(find.descendant(of: dialog, matching: find.text('Delete'))),
        error,
      );
      expect(
        colorOf(find.descendant(of: dialog, matching: find.text('Cancel'))),
        isNot(error),
      );
    });
  });

  group('S06-14 AC1: "Mark as filed"', () {
    /// The `reports` columns other than filed_on and the stamp, of every
    /// row, as stored.
    Future<List<Map<String, Object?>>> unwritten() async => [
      for (final row in await storedRows(w.app.db, 'reports', reportColumns))
        {
          for (final MapEntry(:key, :value) in row.entries)
            if (!const [
              'filed_on',
              'updated_at',
              'updated_by',
            ].any((c) => key.endsWith('_$c')))
              key: value,
        },
    ];

    Future<String?> filedOn(StoredReport report) async =>
        (await rows()).singleWhere((r) => r.id == report.id).filedOn;

    testWidgets('S06-14 AC1: "Mark as filed" opens a date picker titled '
        '"Filed on" on today, the local date of a moment near midnight '
        '(observation 85), with no future day; OK writes today to '
        'filed_on alone, and the row shows "Filed Jan 20, 2027" and "Not '
        'filed" in place of "Mark as filed"', (tester) async {
      await w.seedRanch();
      w.app.now = localMoment(2027, 1, 10, 10);
      final built = await recordTestBuild(w.app, w.ranch.id);
      final other = await recordTestBuild(w.app, w.ranch.id);
      final offset = DateTime(2027, 1, 20).timeZoneOffset;
      final moment = localMoment(2027, 1, 20, offset.isNegative ? 23 : 0, 30);
      w.app.now = moment;
      await openReport(tester);
      final before = await unwritten();

      await tapInRow(tester, built, 'Mark as filed');
      expect(find.text('Filed on'), findsOneWidget);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(localDateText(moment), 'Jan 20, 2027');
      expect(picker.initialDate, DateTime(2027, 1, 20));
      expect(picker.lastDate, DateTime(2027, 1, 20));
      expect(picker.firstDate, DateTime(2027, 1, 10));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(await filedOn(built), '2027-01-20');
      expect(await filedOn(other), isNull);
      expect(await unwritten(), before);
      final stored = (await rows()).singleWhere((r) => r.id == built.id);
      expect(stored.updatedAt, moment.toUtc());
      final untouched = (await rows()).singleWhere((r) => r.id == other.id);
      expect(untouched.updatedAt, untouched.createdAt);
      await showInReview(tester, row(built));
      expect(textsIn(tester, row(built)), [
        'Built Jan 10, 2027',
        'No plan in effect · App 0.6.0 · 38 pages · 4.2 MB',
        'Filed Jan 20, 2027',
        'Open',
        'Share',
        'Delete',
        'Not filed',
      ]);
      if (offset != Duration.zero) {
        expect(find.text('Filed ${formatUtcDate(moment)}'), findsNothing);
      }
      expect(inRow(other, 'Mark as filed'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('S06-14 AC1: an earlier day typed in the picker is filed; a '
        'future day is refused by the picker and nothing is written; "Not '
        'filed" clears filed_on alone and "Mark as filed" is back', (
      tester,
    ) async {
      await w.seedRanch();
      w.app.now = localMoment(2027, 1, 10, 10);
      final built = await recordTestBuild(w.app, w.ranch.id);
      w.app.now = localMoment(2027, 1, 20, 10);
      await openReport(tester);
      final before = await unwritten();

      // A future day: the picker says so and stays open.
      await tapInRow(tester, built, 'Mark as filed');
      await tester.tap(find.byTooltip('Switch to input'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.byType(TextField),
        ),
        '01/21/2027',
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(find.text('Out of range.'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await filedOn(built), isNull);

      await tapInRow(tester, built, 'Mark as filed');
      await enterPickerDate(tester, DateTime(2027, 1, 15));
      expect(await filedOn(built), '2027-01-15');
      await showInReview(tester, row(built));
      expect(inRow(built, 'Filed Jan 15, 2027'), findsOneWidget);
      expect(inRow(built, 'Mark as filed'), findsNothing);

      await tapInRow(tester, built, 'Not filed');
      expect(await filedOn(built), isNull);
      expect(await unwritten(), before);
      expect(inRow(built, 'Mark as filed'), findsOneWidget);
      expect(inRow(built, 'Not filed'), findsNothing);
      expect(
        find.byKey(ValueKey('built-report-filed-${built.id}')),
        findsNothing,
      );
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('S06-14 AC1: "Cancel" in the picker writes nothing', (
      tester,
    ) async {
      await w.seedRanch();
      w.app.now = localMoment(2027, 1, 20, 10);
      final built = await recordTestBuild(w.app, w.ranch.id);
      await openReport(tester);
      final before = await storedRows(w.app.db, 'reports', reportColumns);
      await tapInRow(tester, built, 'Mark as filed');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await storedRows(w.app.db, 'reports', reportColumns), before);
      expect(inRow(built, 'Mark as filed'), findsOneWidget);
    });

    testWidgets('S06-14 AC1: a refused write of "Mark as filed" or "Not '
        'filed" says "The filing date couldn\'t be saved." and changes '
        'nothing', (tester) async {
      await w.seedRanch();
      w.app.now = localMoment(2027, 1, 20, 10);
      final built = await recordTestBuild(w.app, w.ranch.id);
      final filed = await recordTestBuild(w.app, w.ranch.id);
      await w.app.db.customStatement(
        "UPDATE reports SET filed_on = '2027-01-15' WHERE id = ?",
        [filed.id],
      );
      await openReport(tester);
      await w.app.db.customStatement(
        'CREATE TRIGGER refuse_filed BEFORE UPDATE OF filed_on ON reports '
        "BEGIN SELECT RAISE(ABORT, 'refused'); END",
      );
      final before = await storedRows(w.app.db, 'reports', reportColumns);

      await tapInRow(tester, built, 'Mark as filed');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text("The filing date couldn't be saved."), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tapInRow(tester, filed, 'Not filed');
      expect(find.text("The filing date couldn't be saved."), findsOneWidget);
      expect(await storedRows(w.app.db, 'reports', reportColumns), before);
    });
  });

  group('S06-22 AC1: "Open"\'s messages, by what failed', () {
    testWidgets('S06-22 AC1: a file not on this phone says "This file is no '
        'longer on this phone."; no app that opens PDFs says "No app on '
        'this phone can open PDF files. Install one from the Play Store and '
        'try again."; any other failure says "This file couldn\'t be '
        'opened."', (tester) async {
      await w.seedRanch();
      final built = await recordTestBuild(w.app, w.ranch.id);
      final missing = await recordTestBuild(w.app, w.ranch.id, onPhone: false);
      await openReport(tester);
      const notOnPhone = 'This file is no longer on this phone.';
      const noApp =
          'No app on this phone can open PDF files. Install one from the '
          'Play Store and try again.';
      const failed = "This file couldn't be opened.";
      Future<void> expectOnly(String message, String why) async {
        for (final text in const [notOnPhone, noApp, failed]) {
          expect(
            find.text(text),
            text == message ? findsOneWidget : findsNothing,
            reason: '$why: $text',
          );
        }
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }

      // Not on this phone: the opener isn't asked.
      await tapInRow(tester, missing, 'Open');
      expect(w.app.opener.calls, isEmpty);
      await expectOnly(notOnPhone, 'not on this phone');

      // The opener answers "file not found" (the file went after the check).
      w.app.opener.result = DocumentOpenResult.fileNotFound;
      await tapInRow(tester, built, 'Open');
      await expectOnly(notOnPhone, 'the opener finds no file');

      w.app.opener.result = DocumentOpenResult.noAppToOpen;
      await tapInRow(tester, built, 'Open');
      await expectOnly(noApp, 'no app');

      w.app.opener.result = DocumentOpenResult.failed;
      await tapInRow(tester, built, 'Open');
      await expectOnly(failed, 'another failure');

      w.app.opener.result = DocumentOpenResult.opened;
      await tapInRow(tester, built, 'Open');
      expect(find.byType(SnackBar), findsNothing);
      expect(w.app.opener.calls, hasLength(4));
    });

    testWidgets('S06-22 AC1: an answer that comes after the screen was left '
        'shows nothing (D48)', (tester) async {
      await w.seedRanch();
      final built = await recordTestBuild(w.app, w.ranch.id);
      final files = _HeldReportFiles(w.app, copier);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...w.overrides,
            reportBuilderProvider.overrideWithValue(builder),
            reportFilesProvider.overrideWithValue(files),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      for (final result in [
        DocumentOpenResult.fileNotFound,
        DocumentOpenResult.noAppToOpen,
        DocumentOpenResult.failed,
      ]) {
        files.held = Completer<DocumentOpenResult>();
        await tapInRow(tester, built, 'Open');
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(ReportScreen), findsNothing);
        files.held!.complete(result);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$result');
        expect(find.byType(SnackBar), findsNothing, reason: '$result');
        await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      }
    });
  });

  group('S06-22 AC2 to AC4: the list while it loads', () {
    final buildButton = find.byKey(const ValueKey('build-pdf'));
    final exportButton = find.byKey(const ValueKey('export-csv'));

    testWidgets('S06-22 AC2: when "Built reports" scrolls out of view and '
        'back, its rows are drawn in the first frame and the pinned "Build '
        'PDF" and "Export CSV" stay where they are, at 320 dp and 200% text '
        '(S08-11 A1)', (tester) async {
      tester.view.physicalSize = const Size(640, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await w.seedRanch();
      final older = await recordTestBuild(w.app, w.ranch.id);
      w.app.now = w.app.now.add(const Duration(minutes: 1));
      final newer = await recordTestBuild(w.app, w.ranch.id);
      await openReport(tester);
      // S08-11 A1 (2026-12-21): "Built reports" is at the top and "Build
      // PDF" and "Export CSV" are pinned under the list, so they no longer
      // move with it; scroll far enough down that the list leaves the
      // tree, then back.
      expect(row(newer), findsOneWidget);
      expect(row(older), findsOneWidget);
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      final buildAt = tester.getTopLeft(buildButton);
      final exportAt = tester.getTopLeft(exportButton);

      for (var round = 1; round <= 2; round++) {
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        // Out of view, and out of the tree.
        expect(
          find.byKey(const ValueKey('built-reports'), skipOffstage: false),
          findsNothing,
          reason: 'round $round',
        );
        expect(tester.getTopLeft(buildButton), buildAt, reason: '$round');

        position.jumpTo(0);
        await tester.pump();
        // The first frame it is drawn again.
        expect(row(newer), findsOneWidget, reason: 'round $round');
        expect(row(older), findsOneWidget, reason: 'round $round');
        expect(tester.getTopLeft(buildButton), buildAt, reason: '$round');
        expect(tester.getTopLeft(exportButton), exportAt, reason: '$round');
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(buildButton), buildAt, reason: '$round');
        expect(tester.getTopLeft(exportButton), exportAt, reason: '$round');
      }
      expect(tester.takeException(), isNull);
    });

    /// The app with the ranch's report screen for 2026 open, its list of
    /// built reports read from [reads].
    Future<void> openWithReads(
      WidgetTester tester,
      StreamController<List<ListedReport>> reads,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...w.overrides,
            reportBuilderProvider.overrideWithValue(builder),
            reportShareCopierProvider.overrideWithValue(copier),
            builtReportsProvider.overrideWith((ref, key) => reads.stream),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
    }

    testWidgets('S06-22 AC3: a failed read shows "The built reports '
        'couldn\'t be loaded." under "Built reports" in place of the list; '
        '"Build PDF" and "Export CSV" stay usable; the list comes back when '
        'a read succeeds', (tester) async {
      await w.seedRanch();
      final built = await recordTestBuild(w.app, w.ranch.id);
      final reads = StreamController<List<ListedReport>>.broadcast();
      addTearDown(reads.close);
      await openWithReads(tester, reads);
      reads.add([(report: built, planVersionNumber: null)]);
      await tester.pumpAndSettle();
      await showInReview(tester, row(built));

      const failed = "The built reports couldn't be loaded.";
      reads.addError(StateError('The database failed'));
      await tester.pumpAndSettle();
      await showInReview(tester, find.text(failed));
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text(failed)).dy,
        greaterThan(tester.getTopLeft(find.text('Built reports')).dy),
      );
      expect(row(built), findsNothing);
      expect(find.text('No PDF built for 2026 yet.'), findsNothing);

      // "Export CSV" writes the year's entries.
      await tapInReview(tester, exportButton);
      expect(w.csv.writes, hasLength(1));
      expect(find.byType(SnackBar), findsNothing);
      // "Build PDF" builds.
      await showInReview(tester, buildButton);
      await tester.tap(buildButton);
      await tester.pump();
      expect(builder.requests, hasLength(1));
      builder.last.end(const ReportBuildStopped());
      await tester.pumpAndSettle();
      expect(find.text('Stopped. No PDF was saved.'), findsOneWidget);
      expect(find.text(failed), findsOneWidget);

      reads.add([(report: built, planVersionNumber: null)]);
      await tester.pumpAndSettle();
      await showInReview(tester, row(built));
      expect(find.text(failed), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('S06-22 AC3: a failed read of the stored rows shows the '
        'text; a read that succeeds once the rows change brings the list '
        'back', (tester) async {
      await w.seedRanch();
      final built = await recordTestBuild(w.app, w.ranch.id);
      final repository = _FailingReportRepository(w.app);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...w.overrides,
            reportBuilderProvider.overrideWithValue(builder),
            reportShareCopierProvider.overrideWithValue(copier),
            reportRepositoryProvider.overrideWithValue(repository),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      repository.failing = true;
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      const failed = "The built reports couldn't be loaded.";
      await showInReview(tester, find.text(failed));
      expect(row(built), findsNothing);

      repository.failing = false;
      final newer = await recordTestBuild(w.app, w.ranch.id);
      await tester.pumpAndSettle();
      await showInReview(tester, row(built));
      expect(row(newer), findsOneWidget);
      expect(find.text(failed), findsNothing);
    });

    testWidgets('S06-22 AC4 (S08-11 A1): on the first read when the screen '
        'opens, "Built reports" shows nothing until the list arrives, and '
        'shows only with a PDF', (tester) async {
      await w.seedRanch();
      final reads = StreamController<List<ListedReport>>.broadcast();
      addTearDown(reads.close);
      await openWithReads(tester, reads);
      // S08-11 A1, QA round 2 (2026-12-21): until the list has arrived the
      // section isn't shown at all, so it doesn't jump; with none it stays
      // away, and the first PDF brings it.
      expect(find.text('Before you build'), findsOneWidget);
      expect(find.text('Built reports'), findsNothing);
      expect(find.text('No PDF built for 2026 yet.'), findsNothing);
      expect(find.text("The built reports couldn't be loaded."), findsNothing);
      expect(find.byKey(const ValueKey('built-reports')), findsNothing);
      expect(buildButton, findsOneWidget);

      reads.add(const []);
      await tester.pumpAndSettle();
      expect(find.text('Built reports'), findsNothing);
      expect(find.text('No PDF built for 2026 yet.'), findsNothing);

      final built = await recordTestBuild(w.app, w.ranch.id);
      reads.add([(report: built, planVersionNumber: null)]);
      await tester.pumpAndSettle();
      expect(find.text('Built reports'), findsOneWidget);
      expect(row(built), findsOneWidget);
    });
  });

  // QA Sprint 6 round 7 (2026-12-11): S06-14 AC1 as reworded on
  // 2026-12-11: the picker's first day (the build's local date, or today
  // when the phone's clock is behind it), a day across the year's end, a
  // stored date shown as stored, and a write the repository refuses.
  group('QA S06-14 AC1 (round 7)', () {
    Future<String?> filedOn(StoredReport report) async =>
        (await rows()).singleWhere((r) => r.id == report.id).filedOn;

    DatePickerDialog picker(WidgetTester tester) =>
        tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));

    /// Types [text] into the open picker's input field and taps OK.
    Future<void> typeInPicker(WidgetTester tester, String text) async {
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

    testWidgets('QA S06-14 AC1 (round 7): a build near midnight whose UTC '
        'date differs (observation 85): the first day is its local date, '
        'the day before it is "Out of range." and writes nothing, and the '
        'build\'s own day is filed', (tester) async {
      await w.seedRanch();
      final offset = DateTime(2027, 1, 10).timeZoneOffset;
      final builtAt = localMoment(2027, 1, 10, offset.isNegative ? 23 : 0, 30);
      w.app.now = builtAt;
      final built = await recordTestBuild(w.app, w.ranch.id);
      if (offset != Duration.zero) {
        expect(built.row.createdAt.toUtc().day, isNot(10));
      }
      w.app.now = localMoment(2027, 1, 20, 10);
      await openReport(tester);

      await tapInRow(tester, built, 'Mark as filed');
      expect(picker(tester).firstDate, DateTime(2027, 1, 10));
      await typeInPicker(tester, '01/09/2027');
      expect(find.text('Out of range.'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await filedOn(built), isNull);

      await tapInRow(tester, built, 'Mark as filed');
      await enterPickerDate(tester, DateTime(2027, 1, 10));
      expect(await filedOn(built), '2027-01-10');
      await showInReview(tester, row(built));
      expect(inRow(built, 'Filed Jan 10, 2027'), findsOneWidget);
    });

    testWidgets("QA S06-14 AC1 (round 7): when the phone's clock is behind "
        "the build's date, the picker's first and last day are today, it "
        'opens on today, and OK files today', (tester) async {
      await w.seedRanch();
      w.app.now = localMoment(2027, 1, 20, 10);
      final built = await recordTestBuild(w.app, w.ranch.id);
      w.app.now = localMoment(2027, 1, 15, 10);
      await openReport(tester);

      await tapInRow(tester, built, 'Mark as filed');
      expect(picker(tester).firstDate, DateTime(2027, 1, 15));
      expect(picker(tester).lastDate, DateTime(2027, 1, 15));
      expect(picker(tester).initialDate, DateTime(2027, 1, 15));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(await filedOn(built), '2027-01-15');
      expect(find.byType(SnackBar), findsNothing);
      await showInReview(tester, row(built));
      expect(inRow(built, 'Filed Jan 15, 2027'), findsOneWidget);
    });

    testWidgets('QA S06-14 AC1 (round 7): across the year\'s end, a 2026 '
        'report built Dec 30 and filed on Jan 2, 2027 offers Dec 30 to Jan '
        '2; Dec 31, 2026 typed is filed and shown', (tester) async {
      await w.seedRanch();
      w.app.now = localMoment(2026, 12, 30, 10);
      final built = await recordTestBuild(w.app, w.ranch.id);
      w.app.now = localMoment(2027, 1, 2, 10);
      await openReport(tester);

      await tapInRow(tester, built, 'Mark as filed');
      expect(picker(tester).firstDate, DateTime(2026, 12, 30));
      expect(picker(tester).lastDate, DateTime(2027, 1, 2));
      expect(picker(tester).initialDate, DateTime(2027, 1, 2));
      await typeInPicker(tester, '12/31/2026');
      expect(await filedOn(built), '2026-12-31');
      await showInReview(tester, row(built));
      expect(inRow(built, 'Filed Dec 31, 2026'), findsOneWidget);
    });

    testWidgets('QA S06-14 AC1 (round 7): a stored filed_on is shown as '
        'stored: a day before the build (a restored or synced row) and a '
        "day after today (another phone's clock) each read \"Filed …\" with "
        '"Not filed"; one that isn\'t a real date reads as not filed, and '
        '"Mark as filed" replaces it', (tester) async {
      await w.seedRanch();
      w.app.now = localMoment(2027, 1, 10, 10);
      final early = await recordTestBuild(w.app, w.ranch.id);
      final ahead = await recordTestBuild(w.app, w.ranch.id);
      final odd = await recordTestBuild(w.app, w.ranch.id);
      for (final (report, text) in [
        (early, '2027-01-05'),
        (ahead, '2027-02-01'),
        (odd, '2027-13-45'),
      ]) {
        await w.app.db.customStatement(
          'UPDATE reports SET filed_on = ? WHERE id = ?',
          [text, report.id],
        );
      }
      w.app.now = localMoment(2027, 1, 20, 10);
      await openReport(tester);

      await showInReview(tester, row(early));
      expect(textsIn(tester, row(early)), [
        'Built Jan 10, 2027',
        'No plan in effect · App 0.6.0 · 38 pages · 4.2 MB',
        'Filed Jan 5, 2027',
        'Open',
        'Share',
        'Delete',
        'Not filed',
      ]);
      await showInReview(tester, row(ahead));
      expect(inRow(ahead, 'Filed Feb 1, 2027'), findsOneWidget);
      expect(inRow(ahead, 'Not filed'), findsOneWidget);
      await showInReview(tester, row(odd));
      expect(
        find.byKey(ValueKey('built-report-filed-${odd.id}')),
        findsNothing,
      );
      expect(inRow(odd, 'Mark as filed'), findsOneWidget);
      expect(await filedOn(odd), '2027-13-45');

      await tapInRow(tester, odd, 'Mark as filed');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(await filedOn(odd), '2027-01-20');
      expect(await filedOn(early), '2027-01-05');
      expect(await filedOn(ahead), '2027-02-01');
      await showInReview(tester, row(odd));
      expect(inRow(odd, 'Filed Jan 20, 2027'), findsOneWidget);
    });

    testWidgets('QA S06-14 AC1 (round 7): writes the repository refuses '
        'say "The filing date couldn\'t be saved." and change nothing: the '
        "phone's clock moved back while the picker was open (a future day), "
        'and the report deleted meanwhile', (tester) async {
      await w.seedRanch();
      w.app.now = localMoment(2027, 1, 10, 10);
      final built = await recordTestBuild(w.app, w.ranch.id);
      final gone = await recordTestBuild(w.app, w.ranch.id);
      w.app.now = localMoment(2027, 1, 20, 10);
      await openReport(tester);
      final before = await storedRows(w.app.db, 'reports', reportColumns);

      // Today, Jan 20, picked; the clock reads Jan 19 when OK is tapped.
      await tapInRow(tester, built, 'Mark as filed');
      w.app.now = localMoment(2027, 1, 19, 10);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text("The filing date couldn't be saved."), findsOneWidget);
      expect(await storedRows(w.app.db, 'reports', reportColumns), before);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      w.app.now = localMoment(2027, 1, 20, 10);

      // The other report deleted (say, by sync) while its picker is open.
      await tapInRow(tester, gone, 'Mark as filed');
      await w.app.db.customStatement(
        'UPDATE reports SET deleted_at = ? WHERE id = ?',
        ['2027-01-20T16:00:00.000Z', gone.id],
      );
      final deleted = await storedRows(w.app.db, 'reports', reportColumns);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text("The filing date couldn't be saved."), findsOneWidget);
      expect(await storedRows(w.app.db, 'reports', reportColumns), deleted);
      expect(await filedOn(gone), isNull);
    });
  });
}

/// [moment]'s UTC calendar date as the app writes a date.
String formatUtcDate(DateTime moment) {
  final utc = moment.toUtc();
  return formatDate(DateTime.utc(utc.year, utc.month, utc.day));
}

/// "Open"'s files, answering only when a test completes [held].
class _HeldReportFiles extends BuiltReportFiles {
  _HeldReportFiles(TestApp app, ReportShareCopier copier)
    : super(store: app.store, opener: app.opener, copier: copier);

  Completer<DocumentOpenResult>? held;

  @override
  Future<DocumentOpenResult> open(Report row, {required String mimeType}) =>
      held!.future;
}

/// The app's report repository, whose list of built reports fails each
/// read while [failing].
class _FailingReportRepository extends ReportRepository {
  _FailingReportRepository(TestApp app)
    : super(
        app.db,
        clock: app.clock,
        currentUserId: () async => 'local:test-user',
      );

  var failing = false;

  @override
  Stream<List<ListedReport>> watchListed(String propertyId, int year) => super
      .watchListed(propertyId, year)
      .map(
        (listed) => failing ? throw StateError('The database failed') : listed,
      );
}
