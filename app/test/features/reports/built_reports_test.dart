// S06-13 AC4 to AC6: "Built reports" on the report screen
// (features/reports/built_reports.dart, report_screen.dart; RPT-3, RPT-5;
// reports design 6.1, 6.8): each PDF built for the year with its date, plan
// version, app version, pages and size, the latest first; "Open" to the
// opener, "Share" a copy named for the share sheet, "Delete" after asking,
// the file left for the sweep.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/report_providers.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/platform/document_opener.dart';

import '../../support/discard_helpers.dart';
import '../../support/report_build_fakes.dart';
import '../../support/report_review_helpers.dart';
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
    testWidgets('S06-13 AC4: with none, "No PDF built for 2026 yet." under '
        '"Built reports", the screen\'s last part', (tester) async {
      await w.seedRanch();
      await openReport(tester);
      await showInReview(tester, find.text('No PDF built for 2026 yet.'));
      final heading = tester.getTopLeft(find.text('Built reports'));
      expect(
        tester.getTopLeft(find.text('No PDF built for 2026 yet.')).dy,
        greaterThan(heading.dy),
      );
      expect(
        tester.getTopLeft(find.text('The package')).dy,
        lessThan(heading.dy),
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

    testWidgets('S06-13 AC5: an open that fails, finds no app, or finds no '
        'file on this phone says "This file couldn\'t be opened."', (
      tester,
    ) async {
      await w.seedRanch();
      final built = await recordTestBuild(w.app, w.ranch.id);
      final missing = await recordTestBuild(w.app, w.ranch.id, onPhone: false);
      await openReport(tester);
      for (final result in [
        DocumentOpenResult.failed,
        DocumentOpenResult.noAppToOpen,
      ]) {
        w.app.opener.result = result;
        await tapInRow(tester, built, 'Open');
        expect(
          find.text("This file couldn't be opened."),
          findsOneWidget,
          reason: '$result',
        );
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }
      w.app.opener.result = DocumentOpenResult.opened;
      final calls = w.app.opener.calls.length;
      await tapInRow(tester, missing, 'Open');
      expect(find.text("This file couldn't be opened."), findsOneWidget);
      expect(w.app.opener.calls, hasLength(calls));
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
      expect(find.text('No PDF built for 2026 yet.'), findsOneWidget);
      // The file stays for the sweep (30 days, deletedFileRetention).
      expect(
        w.app.store.files,
        contains('reports/${w.ranch.id}/${built.id}.pdf'),
      );
      expect(w.app.store.deleted, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });
  });
}

/// [moment]'s UTC calendar date as the app writes a date.
String formatUtcDate(DateTime moment) {
  final utc = moment.toUtc();
  return formatDate(DateTime.utc(utc.year, utc.month, utc.day));
}
