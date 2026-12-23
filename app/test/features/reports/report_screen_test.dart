// S06-7 AC1, AC2, AC5, AC6: the report screen's route and shell, and
// "Export CSV" (reports design 6.1, 6.9; D25, D28, D48). S06-8 AC1, AC6,
// AC7, AC9 and S06-9 AC4, AC6: the review's advice, package, updates and
// layout, and "Start from last year" (design 6.1, 6.6, 6.10). "The form"
// itself is form_review_test.dart's. S06-21 AC4: the characters that won't
// print, as the rows change. S06-25 AC5: "The package" and the advice
// give the same size before a build. S07-15 AC6: "Export CSV" with the
// census counts and the harvest records, in one share sheet.
// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/current_property.dart';
import 'package:wildlife_plan_tracker/core/app/report_providers.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file_provider.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart'
    show PreparedDocument;
import 'package:wildlife_plan_tracker/core/data/census_service.dart'
    show HarvestFields, SurveyFields;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart'
    show PropertyFields;
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart' show newId;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart'
    show CensusMethods, HarvestSexes;
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/report/census_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/csv_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/harvest_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_advice.dart'
    show mapImageryAdvice;
import 'package:wildlife_plan_tracker/core/domain/report/report_review.dart'
    show answersSaveFailedMessage;
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart'
    show NoPdfPages, pdfPagesProvider;
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart'
    show StoredMapFeature;
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart'
    show sourceLinkLabel;
import 'package:wildlife_plan_tracker/features/photos/photo_viewer_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/csv_export.dart';
import 'package:wildlife_plan_tracker/features/reports/report_screen.dart';

import '../../support/census_form_helpers.dart'
    show censusServiceOf, deerBucks, deerDoes;
import '../../support/csv_export_fakes.dart';
import '../../support/late_answer_scan.dart';
import '../../support/photo_widget_helpers.dart' show preparedPhoto;
import '../../support/report_map_fixtures.dart' show ranchBoundary;
import '../../support/report_review_helpers.dart';
import '../../support/source_links.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';

final _form = parseFormDefinition(
  File('assets/forms/pwd_888.json').readAsStringSync(),
);

void main() {
  late TestApp app;
  late FakeCsvExporter exporter;
  late Property ranch;
  late Property other;

  setUp(() {
    app = TestApp();
    exporter = FakeCsvExporter();
  });

  /// Home Ranch, current, with a plan from 2025 and two entries in 2026 and
  /// one in 2025; and Other Place, not current, with no plan.
  Future<void> seed() async {
    ranch = await app.addProperty('Home Ranch', owners: ['Pat Smith']);
    other = await app.addProperty('Other Place');
    final (_, practices) = await app.addPlan(
      ranch.id,
      startYear: 2025,
      practices: [practiceFields('Brush management', Activity.habitatControl)],
    );
    await app.logWork(
      propertyId: ranch.id,
      practice: practices.single,
      date: DateTime.utc(2026, 3, 1),
      amount: 12.5,
    );
    await app.logWork(
      propertyId: ranch.id,
      activity: Activity.predatorControl,
      date: DateTime.utc(2026, 2, 3),
      description: '=Hogs, trapped "near" the creek',
    );
    await app.logWork(
      propertyId: ranch.id,
      practice: practices.single,
      date: DateTime.utc(2025, 6, 1),
      amount: 3,
    );
    await app.setLastProperty(ranch.id);
  }

  Future<void> pumpApp(WidgetTester tester, {CsvExporter? csv}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          formDefinitionProvider.overrideWith((ref) async => _form),
          csvExporterProvider.overrideWithValue(csv ?? exporter),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

  Future<void> go(WidgetTester tester, String location) async {
    unawaited(container(tester).read(routerProvider).push(location));
    await tester.pumpAndSettle();
  }

  Finder title(String text) =>
      find.descendant(of: find.byType(AppBar), matching: find.text(text));

  Future<void> tapShown(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // Wholly in view (S08-10 H5's row ends the 3-of-7 card).
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// "Export CSV" is after the review (S06-8): scrolled into view.
  Future<void> scrollToExport(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text(exportCsvLabel),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  /// "Export CSV", scrolled into view and tapped.
  Future<void> tapExport(WidgetTester tester) async {
    await scrollToExport(tester);
    await tester.tap(find.text(exportCsvLabel));
  }

  /// The property's name under the title (the review's Part I repeats it
  /// as the tract's name, S06-8).
  Finder propertyName(String name) => find.descendant(
    of: find.byKey(const ValueKey('report-property-name')),
    matching: find.text(name),
    matchRoot: true,
  );

  Future<List<String>> yearChoices(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('report-year')));
    await tester.pumpAndSettle();
    final years = [
      for (final item in tester.widgetList<PopupMenuItem<int>>(
        find.byType(PopupMenuItem<int>),
      ))
        '${item.value}',
    ];
    await tester.tapAt(const Offset(10, 300));
    await tester.pumpAndSettle();
    return years;
  }

  group('S06-7 AC1: the route and the shell', () {
    testWidgets('S06-7 AC1: Home\'s "Annual report" opens the report screen '
        'for the property and the year shown, titled "2026 annual report" '
        "with the property's name under it", (tester) async {
      await seed();
      await pumpApp(tester);
      // S08-10 H5 (2026-12-21): the 3-of-7 card's report row.
      await tapShown(tester, find.byKey(const ValueKey('open-annual-report')));
      expect(find.byType(ReportScreen), findsOneWidget);
      expect(title('2026 annual report'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('report-property-name')),
        findsOneWidget,
      );
      expect(propertyName('Home Ranch'), findsOneWidget);
      await scrollToExport(tester);
      expect(find.text(exportCsvLabel), findsOneWidget);
    });

    testWidgets("S06-7 AC1: with 2025 shown on Home, it opens 2025's report", (
      tester,
    ) async {
      await seed();
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Year'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2025').last);
      await tester.pumpAndSettle();
      // S08-10 H5 (2026-12-21): the 3-of-7 card's report row.
      await tapShown(tester, find.byKey(const ValueKey('open-annual-report')));
      expect(title('2025 annual report'), findsOneWidget);
    });

    testWidgets('S06-7 AC1: Property details\' "2026 annual report" opens '
        'the screen for that property and selects it (D25, D28)', (
      tester,
    ) async {
      await seed();
      await pumpApp(tester);
      expect(container(tester).read(currentPropertyIdProvider), ranch.id);
      await go(tester, AppRoutes.propertyDetails(other.id));
      await tapShown(
        tester,
        find.byKey(const ValueKey('details-open-annual-report')),
      );
      expect(find.byType(ReportScreen), findsOneWidget);
      expect(title('2026 annual report'), findsOneWidget);
      expect(propertyName('Other Place'), findsOneWidget);
      expect(container(tester).read(currentPropertyIdProvider), other.id);
    });

    testWidgets("S06-7 AC1: Property details' row names the selected year "
        'when the property offers it, else the latest it does', (tester) async {
      await seed();
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Year'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2025').last);
      await tester.pumpAndSettle();
      await go(tester, AppRoutes.propertyDetails(ranch.id));
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('details-open-annual-report')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('2025 annual report'), findsOneWidget);
      // Other Place has no plan: only the current year.
      await go(tester, AppRoutes.propertyDetails(other.id));
      await tapShown(tester, find.text('2026 annual report'));
      expect(title('2026 annual report'), findsOneWidget);
    });

    testWidgets("S06-7 AC1: the year choice offers the year selector's years, "
        'the current year included and no future year; choosing one shows '
        'it', (tester) async {
      await seed();
      await pumpApp(tester);
      await go(tester, AppRoutes.annualReport(ranch.id, 2026));
      expect(await yearChoices(tester), ['2026', '2025']);
      await tester.tap(find.byKey(const ValueKey('report-year')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2025').last);
      await tester.pumpAndSettle();
      expect(title('2025 annual report'), findsOneWidget);
    });

    testWidgets('S06-7 AC1: a route naming a year not on the list (a future '
        'year, one before the plan, or none) opens the latest year on it', (
      tester,
    ) async {
      await seed();
      await pumpApp(tester);
      for (final location in [
        AppRoutes.annualReport(ranch.id, 2027),
        AppRoutes.annualReport(ranch.id, 2024),
        '/properties/${ranch.id}/annual-report?year=x',
        '/properties/${ranch.id}/annual-report',
      ]) {
        await go(tester, location);
        expect(title('2026 annual report'), findsOneWidget, reason: location);
        container(tester).read(routerProvider).pop();
        await tester.pumpAndSettle();
      }
    });

    testWidgets("S06-7 AC1: today is read in the phone's zone: just after "
        'midnight on Jan 1, 2027, local time, 2027 is the current year and '
        'offered, and 2028 is not', (tester) async {
      // In UTC it may still be Dec 31, 2026 (observation 85).
      app.now = localMoment(2027, 1, 1, 0, 30);
      await seed();
      await pumpApp(tester);
      await go(tester, AppRoutes.annualReport(ranch.id, 2028));
      expect(title('2027 annual report'), findsOneWidget);
      expect(await yearChoices(tester), ['2027', '2026', '2025']);
    });

    testWidgets('S06-7 AC1: a route naming an unknown property opens Home', (
      tester,
    ) async {
      await seed();
      await pumpApp(tester);
      await go(tester, AppRoutes.annualReport('no-such-property', 2026));
      expect(find.byType(ReportScreen), findsNothing);
      expect(container(tester).read(currentPropertyIdProvider), ranch.id);
    });
  });

  group('S06-7 AC2: "Export CSV"', () {
    testWidgets("S06-7 AC2: the year's live entries are written to the cache "
        'folder as "2026 entries - Home Ranch.csv", byte for byte '
        "S06-3's csvBytes of the year's report, byte order mark included, "
        'and shared as text/csv', (tester) async {
      await seed();
      final cache = Directory.systemTemp.createTempSync('report_screen_');
      addTearDown(() => cache.deleteSync(recursive: true));
      await pumpApp(
        tester,
        csv: CacheCsvExporter(cacheFolder: () async => cache),
      );
      // A deleted entry of the year is not exported.
      final deleted = await app.logWork(
        propertyId: ranch.id,
        activity: Activity.census,
        date: DateTime.utc(2026, 4, 1),
        description: 'Deer count',
      );
      await app.entries.softDelete(deleted.id);
      await go(tester, AppRoutes.annualReport(ranch.id, 2026));
      await tapExport(tester);
      // The real file system answers outside the test's fake time.
      for (var i = 0; i < 100 && app.shareSheet.shared.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump();
      }
      final shared = app.shareSheet.shared.single;
      expect(shared.mimeType, 'text/csv');
      expect(shared.path, p.join(cache.path, '2026 entries - Home Ranch.csv'));

      final report = container(tester)
          .read(yearReportProvider((propertyId: ranch.id, year: 2026)))
          .value!;
      expect(report.exportedEntries, hasLength(2));
      final expected = csvBytes(entryColumns, report.exportedEntries);
      final written = File(shared.path).readAsBytesSync();
      expect(written, expected);
      expect(written.take(3), [0xEF, 0xBB, 0xBF]);
      // Two rows of 2026, by start date; the 2025 entry and the deleted
      // one are not in it.
      final text = String.fromCharCodes(written);
      expect('\r\n'.allMatches(text), hasLength(3));
      // The note's guard and quoting are the CSV writer's (S06-3).
      expect(text, contains(',"\'=Hogs, trapped ""near"" the creek",'));
    });

    testWidgets('S06-7 AC2: a year with no entries exports the header alone', (
      tester,
    ) async {
      await seed();
      await pumpApp(tester);
      await go(tester, AppRoutes.annualReport(other.id, 2026));
      await tapExport(tester);
      await tester.pumpAndSettle();
      final write = exporter.writes.single;
      expect(write.fileName, '2026 entries - Other Place.csv');
      expect(write.bytes, csvBytes(entryColumns, const <ExportedEntry>[]));
      expect(app.shareSheet.shared.single.path, '/cache/${write.fileName}');
    });
  });

  group('S07-15 AC6: the census and harvest files', () {
    /// A spotlight count and a harvest record of Home Ranch in 2026, through
    /// the census write path; [count] false leaves the count out.
    Future<void> census({bool count = true}) async {
      final service = censusServiceOf(app);
      if (count) {
        await service.add(
          EntryFields(
            propertyId: ranch.id,
            activity: Activity.census,
            startDate: DateTime.utc(2026, 8, 12),
            description: 'Spotlight count',
          ),
          const SurveyFields(method: CensusMethods.spotlight),
          counts: const {deerBucks: 4, deerDoes: 10},
        );
      }
      await service.add(
        EntryFields(
          propertyId: ranch.id,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 11, 14),
          description: 'Harvest record',
        ),
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.male,
        ),
      );
    }

    const entries = '2026 entries - Home Ranch.csv';
    const counts = '2026 census counts - Home Ranch.csv';
    const records = '2026 harvest records - Home Ranch.csv';

    testWidgets('S07-15 AC6: with a count and a harvest record, the entries, '
        'the census counts and the harvest records are written and shared '
        "in one share sheet, each byte for byte the report's model's", (
      tester,
    ) async {
      await seed();
      await census();
      await pumpApp(tester);
      await go(tester, AppRoutes.annualReport(ranch.id, 2026));
      await tapExport(tester);
      await tester.pumpAndSettle();
      expect(exporter.batches.single, [entries, counts, records]);
      expect(app.shareSheet.sharedTogether.single, [
        for (final name in [entries, counts, records]) '/cache/$name',
      ]);
      expect({for (final s in app.shareSheet.shared) s.mimeType}, {'text/csv'});
      final report = container(tester)
          .read(yearReportProvider((propertyId: ranch.id, year: 2026)))
          .value!;
      final written = {for (final w in exporter.writes) w.fileName: w.bytes};
      expect(written[entries], csvBytes(entryColumns, report.exportedEntries));
      expect(
        written[counts],
        csvBytes(censusCountColumns, exportedCensusCounts(report)),
      );
      expect(
        written[records],
        csvBytes(harvestColumns, exportedHarvests(report)),
      );
      expect(exportedCensusCounts(report), hasLength(2));
      expect(exportedHarvests(report), hasLength(1));
    });

    testWidgets('S07-15 AC6: a file with no rows isn\'t written: a harvest '
        'record alone gives the entries and the harvest records; no census '
        'record, the entries file alone, shared as before', (tester) async {
      await seed();
      await census(count: false);
      await pumpApp(tester);
      await go(tester, AppRoutes.annualReport(ranch.id, 2026));
      await tapExport(tester);
      await tester.pumpAndSettle();
      expect(exporter.batches.single, [entries, records]);
      expect(app.shareSheet.sharedTogether.single, hasLength(2));

      await go(tester, AppRoutes.annualReport(other.id, 2026));
      await tapExport(tester);
      await tester.pumpAndSettle();
      expect(exporter.batches, hasLength(1), reason: 'one file: write()');
      expect(exporter.writes.last.fileName, '2026 entries - Other Place.csv');
      expect(app.shareSheet.sharedTogether, hasLength(1));
      expect(
        app.shareSheet.shared.last.path,
        '/cache/2026 entries - Other Place.csv',
      );
    });

    testWidgets('S07-15 AC6: a file not written says "The CSV file couldn\'t '
        'be written." and nothing is shared; files written but not shared '
        'say "The CSV files couldn\'t be shared."', (tester) async {
      await seed();
      await census();
      await pumpApp(tester);
      await go(tester, AppRoutes.annualReport(ranch.id, 2026));
      exporter.failWith = const FileSystemException('No space left');
      await tapExport(tester);
      await tester.pumpAndSettle();
      expect(find.text("The CSV file couldn't be written."), findsOneWidget);
      expect(app.shareSheet.shared, isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      exporter.failWith = null;
      app.shareSheet.failWith = StateError('No share sheet');
      await tapExport(tester);
      await tester.pumpAndSettle();
      expect(find.text("The CSV files couldn't be shared."), findsOneWidget);
      expect(find.text("The CSV file couldn't be shared."), findsNothing);
      expect(find.text("The CSV file couldn't be written."), findsNothing);
      expect(app.shareSheet.shared, isEmpty);
    });
  });

  group('S06-7 AC5: a failed write', () {
    testWidgets('S06-7 AC5: "The CSV file couldn\'t be written." shows and '
        'nothing is shared', (tester) async {
      await seed();
      await pumpApp(tester);
      exporter.failWith = const FileSystemException('No space left');
      await go(tester, AppRoutes.annualReport(ranch.id, 2026));
      await tapExport(tester);
      await tester.pumpAndSettle();
      expect(find.text("The CSV file couldn't be written."), findsOneWidget);
      expect(app.shareSheet.shared, isEmpty);
      // The button works again, once the message (over the screen's last
      // button since S06-8's review) has gone.
      exporter.failWith = null;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      await tapExport(tester);
      await tester.pumpAndSettle();
      expect(app.shareSheet.shared, hasLength(1));
    });
  });

  group('S06-13 AC11: a CSV written but not shared', () {
    testWidgets('S06-13 AC11: when the share sheet fails after the file is '
        'written, "The CSV file couldn\'t be shared." shows, not "The CSV '
        'file couldn\'t be written."; a write that fails still says '
        '"written"', (tester) async {
      await seed();
      await pumpApp(tester);
      await go(tester, AppRoutes.annualReport(ranch.id, 2026));
      app.shareSheet.failWith = StateError('No share sheet');
      await tapExport(tester);
      await tester.pumpAndSettle();
      expect(exporter.writes, hasLength(1));
      expect(find.text("The CSV file couldn't be shared."), findsOneWidget);
      expect(find.text("The CSV file couldn't be written."), findsNothing);
      expect(app.shareSheet.shared, isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      app.shareSheet.failWith = null;
      exporter.failWith = const FileSystemException('No space left');
      await tapExport(tester);
      await tester.pumpAndSettle();
      expect(find.text("The CSV file couldn't be written."), findsOneWidget);
      expect(find.text("The CSV file couldn't be shared."), findsNothing);
      expect(app.shareSheet.shared, isEmpty);
    });

    testWidgets('S06-13 AC11: a share sheet that fails after the screen was '
        'left shows nothing', (tester) async {
      await seed();
      await pumpApp(tester);
      await go(tester, AppRoutes.annualReport(ranch.id, 2026));
      app.shareSheet
        ..hold = Completer<void>()
        ..failWith = StateError('No share sheet');
      await tapExport(tester);
      await tester.pump();
      await go(tester, AppRoutes.plan(ranch.id));
      app.shareSheet.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('S06-7 AC6: an export that finishes after the screen was left', () {
    testWidgets('S06-7 AC6: after Back, nothing is shared', (tester) async {
      await seed();
      await pumpApp(tester);
      await go(tester, AppRoutes.annualReport(ranch.id, 2026));
      exporter.hold = Completer<void>();
      await tapExport(tester);
      await tester.pump();
      expect(exporter.writes, hasLength(1));
      container(tester).read(routerProvider).pop();
      await tester.pumpAndSettle();
      exporter.hold!.complete();
      await tester.pumpAndSettle();
      expect(app.shareSheet.shared, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('S06-7 AC6: with another screen opened over it, a write that '
        'fails shows nothing and one that succeeds shares nothing; back on '
        'the screen, it exports again', (tester) async {
      await seed();
      await pumpApp(tester);
      await go(tester, AppRoutes.annualReport(ranch.id, 2026));
      for (final fail in [true, false]) {
        exporter
          ..hold = Completer<void>()
          ..failWith = fail ? const FileSystemException('gone') : null;
        await tapExport(tester);
        await tester.pump();
        await go(tester, AppRoutes.plan(ranch.id));
        exporter.hold!.complete();
        await tester.pumpAndSettle();
        expect(app.shareSheet.shared, isEmpty, reason: 'fail: $fail');
        expect(find.byType(SnackBar), findsNothing, reason: 'fail: $fail');
        container(tester).read(routerProvider).pop();
        await tester.pumpAndSettle();
        expect(find.byType(ReportScreen), findsOneWidget);
      }
      exporter
        ..hold = null
        ..failWith = null;
      await tapExport(tester);
      await tester.pumpAndSettle();
      expect(app.shareSheet.shared, hasLength(1));
    });

    test('S06-7 AC6: every wait in the report screens is followed by the '
        "route's check (D48), by S05-18's scan", () {
      // The exporter's own waits are not a screen's: it shows nothing.
      final scan = scanLateAnswers(
        dir: 'lib/features/reports',
        skip: {'csv_export.dart'},
      );
      expect(scan.waits, greaterThan(0));
      expect(scan.problems, isEmpty);
      expect(scan.exemptions, isEmpty);
    });
  });

  // ------------------------------------------------ S06-8 and S06-9 (review)

  Future<ReviewWorld> review(WidgetTester tester, {int year = 2026}) async {
    final w = ReviewWorld();
    await w.seedRanch();
    await w.pump(tester);
    await w.push(tester, AppRoutes.annualReport(w.ranch.id, year));
    return w;
  }

  Finder advice() => find.byKey(const ValueKey('report-advice'));

  Future<void> backToTop(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('report-property-name')),
      -500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  /// Every button and tile of the screen is enabled, from its top to its
  /// end (S06-8 AC1).
  Future<void> expectNothingDisabled(WidgetTester tester) async {
    final scrollable = find.byType(Scrollable).first;
    for (var i = 0; i < 200; i++) {
      for (final button in tester.widgetList<ButtonStyleButton>(
        find.descendant(
          of: find.byType(ReportScreen),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      )) {
        expect(button.enabled, isTrue, reason: '${button.child}');
      }
      for (final tile in tester.widgetList<ListTile>(
        find.descendant(
          of: find.byType(ReportScreen),
          matching: find.byType(ListTile),
        ),
      )) {
        expect(tile.enabled, isTrue);
        expect(tile.onTap, isNotNull);
      }
      final position = tester.state<ScrollableState>(scrollable).position;
      if (position.pixels >= position.maxScrollExtent) break;
      await tester.drag(scrollable, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    expect(find.text(exportCsvLabel), findsOneWidget);
  }

  group('S08-11: the report screen', () {
    testWidgets('S08-11 A1: "Build PDF" and "Export CSV" are pinned in the '
        'bottom bar and stay put while the screen scrolls; no "Built '
        'reports" before the first PDF', (tester) async {
      await review(tester);
      final bar = find.byKey(const ValueKey('report-action-bar'));
      for (final key in ['build-pdf', 'export-csv']) {
        expect(
          find.descendant(of: bar, matching: find.byKey(ValueKey(key))),
          findsOneWidget,
          reason: key,
        );
      }
      final build = find.byKey(const ValueKey('build-pdf'));
      expect(tester.getSize(build).height, greaterThanOrEqualTo(48));
      final at = tester.getTopLeft(build);
      // QA round 2 (2026-12-21): no PDF yet, so no "Built reports".
      expect(find.text('Built reports'), findsNothing);
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(build), at);
    });

    testWidgets('S08-11 A2: the ticks not finished yet are one card with one '
        'source, not one per activity', (tester) async {
      await review(tester);
      final cards = find.descendant(
        of: advice(),
        matching: find.textContaining('ticked on the form but not finished'),
      );
      expect(cards, findsOneWidget);
      expect(find.textContaining('is checked in Part II'), findsNothing);
      final text = tester.widget<Text>(cards).data!;
      expect(text, contains('Habitat control'));
      expect(text, contains('The form will show it as done. Untick it'));
    });
  });

  group('S06-8 AC1: "Before you build"', () {
    testWidgets('S08-6 change 3: the report screen prints no citation; each '
        'source is a short "Source" link', (tester) async {
      await review(tester);
      final texts = textsIn(tester, find.byType(ReportScreen));
      expect(
        texts.where(
          (t) => t.startsWith('Source: ') || t.contains('Based on: '),
        ),
        isEmpty,
      );
      expect(texts.where((t) => t.contains('Tax Code')), isEmpty);
      expect(texts, contains(sourceLinkLabel));
    });

    testWidgets('S06-8 AC1: the year\'s advice is listed under "Before you '
        'build", each item with its source or "Recommendation", the form\'s '
        'revision last', (tester) async {
      await review(tester);
      expect(find.text('Before you build'), findsOneWidget);
      final texts = textsIn(tester, advice());
      // Sourced: the text, then the short "Source" link (S08-6, 2026-12-21:
      // its citation "Source: <title>" is the link's tooltip).
      final met = texts.indexOf(
        '1 of 7 activities is met for 2026. At least 3 are needed.',
      );
      expect(met, isNonNegative);
      expect(texts[met + 1], sourceLinkLabel);
      expect(
        find.descendant(
          of: advice(),
          matching: sourceLinkContaining('Source: '),
        ),
        findsWidgets,
      );
      // A Recommendation: its label, the text, the "Source" link whose
      // citation is "Based on: <title>".
      // S08-11 A2 (2026-12-21): one card for every tick not finished yet.
      final reading = texts.indexWhere(
        (t) => t.contains('ticked on the form but not finished yet'),
      );
      expect(reading, isNonNegative);
      expect(texts[reading - 1], 'Recommendation');
      expect(texts[reading + 1], sourceLinkLabel);
      expect(
        find.descendant(
          of: advice(),
          matching: sourceLinkContaining('Based on: '),
        ),
        findsWidgets,
      );
      // A note: the text alone.
      expect(
        texts,
        contains(
          'Your plan\'s "Riparian and wetland management" could go under '
          'more than one item. Choose where it goes in Part IV.',
        ),
      );
      expect(
        texts.last,
        "These pages are the app's copy of TPWD's form PWD 888-W7000 "
        "(07/08), not TPWD's file. Check with your appraisal district that "
        'it accepts them.',
      );
    });

    testWidgets('S06-8 AC1: nothing on the screen is disabled because of the '
        'advice', (tester) async {
      await review(tester);
      expect(textsIn(tester, advice()), isNotEmpty);
      await expectNothingDisabled(tester);
    });
  });

  group("S13-3: the map page's imagery, before a build", () {
    Future<ReviewWorld> openWith(
      WidgetTester tester, {
      required bool onPhone,
      bool boundary = true,
    }) async {
      final w = ReviewWorld();
      await w.seedRanch();
      if (boundary) {
        await w.app.properties.setBoundary(w.ranch.id, ranchBoundary);
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...w.overrides,
            mapPageImageryOnPhoneProvider.overrideWith(
              (ref, key) async => onPhone,
            ),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      return w;
    }

    final save = find.descendant(
      of: advice(),
      matching: find.widgetWithText(OutlinedButton, 'Save imagery'),
    );

    testWidgets('S13-3: missing, it is said with "Save imagery", which opens '
        'Property details', (tester) async {
      await openWith(tester, onPhone: false);
      expect(textsIn(tester, advice()), contains(mapImageryAdvice.text));
      await showInReview(tester, save);
      expect(tester.getSize(save).height, greaterThanOrEqualTo(48));
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
    });

    testWidgets('S13-3: with no boundary there is nothing to save, so no '
        'button', (tester) async {
      await openWith(tester, onPhone: false, boundary: false);
      expect(textsIn(tester, advice()), contains(mapImageryAdvice.text));
      expect(save, findsNothing);
    });

    testWidgets('S13-3: on the phone, nothing is said', (tester) async {
      await openWith(tester, onPhone: true);
      expect(textsIn(tester, advice()), isNot(contains(mapImageryAdvice.text)));
    });
  });

  group('S06-8 AC6: "The package"', () {
    testWidgets('S06-8 AC6: its sections, how many photos and documents, and '
        'about how big the PDF will be', (tester) async {
      final w = ReviewWorld();
      await w.seedRanch();
      final entry = await w.app.logWork(
        propertyId: w.ranch.id,
        practice: w.practices[0],
        date: DateTime.utc(2026, 6, 1),
        amount: 2,
      );
      await PhotoRepository(
        w.app.db,
        clock: w.app.clock,
        currentUserId: () async => 'local:test-user',
      ).addAll([
        for (var i = 0; i < 10; i++)
          preparedPhoto(w.ranch.id, name: 'IMG_$i.jpg'),
      ], entryId: entry.id);
      await w.app.documents.addAttached(
        [
          PreparedDocument(
            id: newId(),
            propertyId: w.ranch.id,
            kind: DocumentKind.receipt,
            fileName: 'Feed store.pdf',
            mimeType: 'application/pdf',
            sizeBytes: 1200000,
            contentHash: null,
          ),
        ],
        propertyId: w.ranch.id,
        entryId: entry.id,
      );
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      await showInReview(tester, find.byKey(const ValueKey('report-package')));
      expect(find.text('The package'), findsOneWidget);
      expect(
        find.text(
          'Sections: Form, Cover and index, Summary, Work by activity, '
          'Map, Photos, Supporting documents',
        ),
        findsOneWidget,
      );
      expect(find.text('10 photos, 1 document'), findsOneWidget);
      // 150 KB, 250 KB a photo and, since PDFs go in, the PDF's stored
      // 1.2 MB (S06-25), and the map page's 600 KB (S13-3): 4.45 MB.
      expect(find.text('About 4 MB'), findsOneWidget);
    });

    testWidgets('S06-8 AC6: a year with no work, photos or documents', (
      tester,
    ) async {
      final w = await review(tester, year: 2025);
      expect(w.ranch.name, 'Home Ranch');
      await showInReview(tester, find.byKey(const ValueKey('report-package')));
      expect(
        // The feeder of the seed was there in 2025 too (S13-3).
        find.text('Sections: Form, Cover and index, Summary, Map'),
        findsOneWidget,
      );
      expect(find.text('0 photos, 0 documents'), findsOneWidget);
      expect(find.text('About 1 MB'), findsOneWidget);
    });
  });

  group('S12-4: "The package" says what is left out', () {
    late ReviewWorld w;
    late StoredMapFeature feeder;

    /// Home Ranch's 2026 with two photos of its feeder, two documents of
    /// its own and a plan file.
    Future<void> openYear(WidgetTester tester) async {
      w = ReviewWorld();
      await w.seedRanch();
      feeder = await w.map.feeder(w.ranch.id, 'South feeder');
      await PhotoRepository(
        w.app.db,
        clock: w.app.clock,
        currentUserId: () async => 'local:test-user',
      ).addAll([
        for (var i = 0; i < 2; i++)
          preparedPhoto(w.ranch.id, name: 'IMG_$i.jpg'),
      ], featureId: feeder.id);
      for (final (kind, name) in [
        (DocumentKind.letter, 'Biologist letter.pdf'),
        (DocumentKind.other, 'Deed.pdf'),
        (DocumentKind.planSource, 'Plan.pdf'),
      ]) {
        await w.app.documents.add(
          propertyId: w.ranch.id,
          kind: kind,
          fileName: name,
          localPath: 'documents/$name',
        );
      }
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
    }

    final photosLine = find.text('2 photos of map places are not included');

    testWidgets('S12-4: a line for each kind; the photos open by place, at '
        'the photo, where "Include in report" puts it in', (tester) async {
      await openYear(tester);
      await showInReview(tester, find.byKey(const ValueKey('report-package')));
      expect(
        find.text("The plan's own files are never included."),
        findsOneWidget,
      );
      expect(
        find.text('2 property documents are not included'),
        findsOneWidget,
      );
      expect(find.text('0 photos, 0 documents'), findsOneWidget);
      await tapInReview(tester, photosLine);
      await expectReviewGuidelines(tester, 'the photos list');
      await tapInReview(
        tester,
        find.byKey(ValueKey('left-out-place-${feeder.id}')),
      );
      expect(find.byType(PhotoViewerScreen), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.text('1 photo of a map place is not included'),
        findsOneWidget,
      );
      expect(find.text('1 photo, 0 documents'), findsOneWidget);
    });

    testWidgets('S12-4: a property document goes in with a tap and comes out '
        'with another', (tester) async {
      await openYear(tester);
      await tapInReview(
        tester,
        find.text('2 property documents are not included'),
      );
      await expectReviewGuidelines(tester, 'the documents list');
      expect(find.text('Plan.pdf'), findsNothing);
      await tapInReview(tester, find.text('Deed.pdf'));
      expect(find.text('1 property document is not included'), findsOneWidget);
      expect(find.text('0 photos, 1 document'), findsOneWidget);
      await tapInReview(tester, find.text('Biologist letter.pdf'));
      expect(find.text('All property documents are included'), findsOneWidget);
      await tapInReview(tester, find.text('Deed.pdf'));
      expect(find.text('1 property document is not included'), findsOneWidget);
      expect((await w.storedAnswers(2026)).values.map((a) => a.$1).toSet(), {
        'yes',
        'no',
      });
    });

    testWidgets('S12-4: a refused tap says so and the document stays out', (
      tester,
    ) async {
      await openYear(tester);
      await tapInReview(
        tester,
        find.text('2 property documents are not included'),
      );
      w.answers.refuse = true;
      await tapInReview(tester, find.text('Deed.pdf'));
      expect(find.text(answersSaveFailedMessage), findsOneWidget);
      expect(
        find.text('2 property documents are not included'),
        findsOneWidget,
      );
    });

    testWidgets('S12-4: with nothing left out, no line', (tester) async {
      w = ReviewWorld();
      await w.seedRanch();
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      await showInReview(tester, find.byKey(const ValueKey('report-package')));
      expect(find.textContaining('included'), findsNothing);
    });

    testWidgets('S12-4: at 320 dp with text at 2.0x, both lists open', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 1600);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await openYear(tester);
      await tapInReview(tester, photosLine);
      await tapInReview(
        tester,
        find.text('2 property documents are not included'),
      );
      expect(tester.takeException(), isNull);
      await expectReviewGuidelines(tester, 'at 320 dp and 2.0x');
    });
  });

  group('S06-25 AC5: "The package" and the advice give the same size', () {
    /// Home Ranch's 2026 with 4 photos and two PDFs on this phone of
    /// 8,000,000 and 14,000,000 bytes, its report open; with [noPdfPages],
    /// the PDF reader is `NoPdfPages`.
    Future<void> openYear(
      WidgetTester tester, {
      required bool noPdfPages,
    }) async {
      final w = ReviewWorld();
      await w.seedRanch();
      final entry = await w.app.logWork(
        propertyId: w.ranch.id,
        practice: w.practices[0],
        date: DateTime.utc(2026, 6, 1),
        amount: 2,
      );
      await PhotoRepository(
        w.app.db,
        clock: w.app.clock,
        currentUserId: () async => 'local:test-user',
      ).addAll([
        for (var i = 0; i < 4; i++)
          preparedPhoto(w.ranch.id, name: 'IMG_$i.jpg'),
      ], entryId: entry.id);
      await w.app.documents.addAttached(
        [
          for (final (name, size) in [
            ('Survey.pdf', 8000000),
            ('Scan.pdf', 14000000),
          ])
            PreparedDocument(
              id: newId(),
              propertyId: w.ranch.id,
              kind: DocumentKind.other,
              fileName: name,
              mimeType: 'application/pdf',
              sizeBytes: size,
              contentHash: null,
            ),
        ],
        propertyId: w.ranch.id,
        entryId: entry.id,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...w.overrides,
            if (noPdfPages)
              pdfPagesProvider.overrideWithValue(const NoPdfPages()),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      expect(container(tester).read(pdfsGoInProvider), !noPdfPages);
    }

    const tooBig =
        'The PDF will be about 24 MB. Many mail services refuse files over '
        '20 MB.';

    testWidgets('S06-25 AC5: with PDFs going in, "About 24 MB" and "The PDF '
        'will be about 24 MB."', (tester) async {
      await openYear(tester, noPdfPages: false);
      expect(textsIn(tester, advice()), contains(tooBig));
      await showInReview(tester, find.byKey(const ValueKey('report-package')));
      expect(find.text('4 photos, 2 documents'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('package-size'))).data,
        // The map page's 600 KB too (S13-3).
        'About 24 MB',
      );
    });

    testWidgets('S06-25 AC5: with NoPdfPages, "About 2 MB" and no size '
        'advice', (tester) async {
      await openYear(tester, noPdfPages: true);
      final texts = textsIn(tester, advice());
      expect(texts, isNot(contains(tooBig)));
      expect(texts, isNot(contains(startsWith('The PDF will be about'))));
      await showInReview(tester, find.byKey(const ValueKey('report-package')));
      expect(find.text('4 photos, 2 documents'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('package-size'))).data,
        'About 2 MB',
      );
    });
  });

  group('S06-8 AC7: the screen follows the rows', () {
    testWidgets('S06-8 AC7: an entry, an answer and a property detail that '
        'change while the screen is open show at once', (tester) async {
      final w = await review(tester);
      Finder value(String key) => find.byKey(ValueKey('report-value-$key'));
      String shown(String key) => tester.widget<Text>(value(key)).data!;

      // An entry.
      await w.app.logWork(
        propertyId: w.ranch.id,
        practice: w.practices[0],
        date: DateTime.utc(2026, 4, 2),
        amount: 7.5,
      );
      await tester.pumpAndSettle();
      await showInReview(
        tester,
        value('pwd888.habitat.brush_management.acres'),
      );
      expect(shown('pwd888.habitat.brush_management.acres'), '20');

      // An answer.
      await w.answer(2026, {'pwd888.part3.association_name': 'Llano Co-op'});
      await tester.pumpAndSettle();
      await backToTop(tester);
      await showInReview(tester, value('pwd888.part3.association_name'));
      expect(shown('pwd888.part3.association_name'), 'Llano Co-op');

      // A property detail.
      await w.app.properties.update(
        w.ranch.id,
        const PropertyFields(name: 'Home Ranch', county: 'Burnet'),
      );
      await tester.pumpAndSettle();
      await backToTop(tester);
      await showInReview(tester, value('pwd888.part1.majority_county'));
      expect(shown('pwd888.part1.majority_county'), 'Burnet');
    });
  });

  group("S06-21 AC4: the characters that won't print follow the rows", () {
    testWidgets('S06-21 AC4: a note that gains or loses an emoji while the '
        'screen is open changes the advice at once, and nothing on the '
        'screen is disabled by it', (tester) async {
      final w = await review(tester);
      const deerAdvice =
          'Some characters can\'t be printed and will show as "?": '
          '"\u{1F98C}" in Work by activity, Feb 3, 2026.';
      expect(textsIn(tester, advice()), isNot(contains(deerAdvice)));

      EntryFields fields(String notes) => EntryFields(
        propertyId: w.ranch.id,
        activity: Activity.census,
        startDate: DateTime.utc(2026, 2, 3),
        description: 'Spotlight count',
        notes: notes,
      );
      final entry = await w.app.entries.add(fields('Saw a \u{1F98C}'));
      await tester.pumpAndSettle();
      await backToTop(tester);
      await showInReview(tester, find.text(deerAdvice));
      final texts = textsIn(tester, advice());
      expect(texts, contains(deerAdvice));
      expect(texts[texts.indexOf(deerAdvice) - 1], 'Recommendation');
      await backToTop(tester);
      await expectNothingDisabled(tester);

      await w.app.entries.update(entry.id, fields('Saw a deer'));
      await tester.pumpAndSettle();
      await backToTop(tester);
      expect(textsIn(tester, advice()), isNot(contains(deerAdvice)));
      expect(find.text(deerAdvice), findsNothing);
    });
  });

  group('S06-8 AC9: 320 dp wide at 200% text', () {
    for (final year in [2026, 2025]) {
      testWidgets('S06-8 AC9: nothing overflows and every target is at least '
          '48 dp, from the top of the screen to its end ($year)', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(640, 1600);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final w = ReviewWorld();
        await w.seedRanch();
        await w.answer(2025, {'pwd888.part3.member': 'yes'});
        await w.app.logWork(
          propertyId: w.ranch.id,
          practice: w.practices[1],
          date: DateTime.utc(2026, 5, 2),
          amount: 3,
        );
        await w.pump(tester);
        await w.push(tester, AppRoutes.annualReport(w.ranch.id, year));
        expect(tester.takeException(), isNull);
        final scrollable = find.byType(Scrollable).first;
        // Each closed group is opened once it shows, so its tiles are
        // checked too.
        final opened = <Key>{};
        var steps = 0;
        for (var i = 0; i < 300; i++) {
          steps++;
          for (final tile in tester.widgetList<ExpansionTile>(
            find.byType(ExpansionTile),
          )) {
            final key = tile.key!;
            if (!opened.add(key)) continue;
            final header = find.descendant(
              of: find.byKey(key),
              matching: find.byType(ListTile),
            );
            if (!tester
                .getRect(header.first)
                .overlaps(tester.getRect(scrollable))) {
              opened.remove(key);
              continue;
            }
            await tester.ensureVisible(header.first);
            await tester.pumpAndSettle();
            await tester.tap(header.first);
            await tester.pumpAndSettle();
          }
          await expectReviewGuidelines(tester, '$year, step $i');
          expect(tester.takeException(), isNull);
          final position = tester.state<ScrollableState>(scrollable).position;
          if (position.pixels >= position.maxScrollExtent) break;
          await tester.drag(scrollable, const Offset(0, -500));
          await tester.pumpAndSettle();
        }
        expect(find.text(exportCsvLabel), findsOneWidget);
        // Each of Part IV's seven activities had a closed group, opened;
        // and (S08-11 A4, 2026-12-21; QA round 2) each of the form's five
        // parts is a closed row, opened.
        expect(opened, hasLength(12));
        expect(steps, greaterThan(20));
      });
    }
  });

  group('S06-9 AC4: "Start from last year"', () {
    // S10-6 (2026-12-22): it showed only while the year had no answers; it
    // now shows while a copy would fill at least one field.
    testWidgets('S06-9 AC4, S10-6: "Start from 2025\'s answers" shows while '
        '2025 (the latest with answers) has one the year lacks', (
      tester,
    ) async {
      final w = ReviewWorld();
      await w.seedRanch();
      Finder offer() => find.byKey(const ValueKey('report-start-offer'));
      // No earlier answers: no offer, no menu.
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      await showInReview(tester, find.text('The form'));
      expect(offer(), findsNothing);
      expect(find.byKey(const ValueKey('report-menu')), findsNothing);
      // 2025's answers: offered, from 2025, with its line.
      await w.answer(2025, {'pwd888.part3.member': 'yes'});
      await tester.pumpAndSettle();
      await showInReview(tester, offer());
      expect(
        find.descendant(
          of: offer(),
          matching: find.text("Start from 2025's answers"),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: offer(),
          matching: find.text(
            // S10-6 (2026-12-22): the line's new words.
            'Copies what usually stays the same: Part III, your setup and '
            'Additional Information. It never changes an answer you already '
            'have.',
          ),
        ),
        findsOneWidget,
      );
      // Another answer of 2026: 2025's can still be copied.
      await w.answer(2026, {'pwd888.part3.association_name': 'Co-op'});
      await tester.pumpAndSettle();
      expect(offer(), findsOneWidget);
      // The same field's: nothing to copy, so no longer offered. The menu
      // stays.
      await w.answer(2026, {'pwd888.part3.member': 'no'});
      await tester.pumpAndSettle();
      expect(offer(), findsNothing);
      expect(find.byKey(const ValueKey('report-menu')), findsOneWidget);
      // 2025's own screen: 2024 has nothing, so no offer there.
      w.container(tester).read(routerProvider).pop();
      await tester.pumpAndSettle();
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2025));
      await showInReview(tester, find.text('The form'));
      expect(offer(), findsNothing);
    });

    testWidgets('S06-9 AC4: tapping it copies the answers, says "Copied 2 '
        'answers from 2025.", marks each "Copied from 2025" and the advice '
        'counts them', (tester) async {
      final w = ReviewWorld();
      await w.seedRanch();
      await w.answer(2025, {
        'pwd888.part3.member': 'yes',
        'pwd888.part3.association_name': 'Llano Co-op',
        // Not carried: Part I's override and an item's own box.
        'pwd888.part1.phone': '512-555-0100',
        'pwd888.habitat.brush_management.checked': 'yes',
      });
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      await tapInReview(
        tester,
        find.byKey(const ValueKey('report-start-from')),
      );
      expect(find.text('Copied 2 answers from 2025.'), findsOneWidget);
      expect(await w.storedAnswers(2026), {
        'pwd888.part3.member': ('yes', 2025),
        'pwd888.part3.association_name': ('Llano Co-op', 2025),
      });
      expect(find.byKey(const ValueKey('report-start-offer')), findsNothing);
      for (final key in ['member', 'association_name']) {
        await showInReview(
          tester,
          find.byKey(ValueKey('report-source-pwd888.part3.$key')),
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(ValueKey('report-source-pwd888.part3.$key')),
              )
              .data,
          'Copied from 2025',
        );
      }
      await backToTop(tester);
      await showInReview(tester, advice());
      expect(
        find.text("2 answers copied from 2025 haven't been looked at."),
        findsOneWidget,
      );
    });

    group('S13-2: the lines the app fills this year', () {
      const nest = 'pwd888.shelter.nest_boxes';
      const brush = 'pwd888.habitat.brush_management.additional';
      late ReviewWorld w;

      /// 2026 with 12.5 acres of brush work and [bats] on the map, after a
      /// 2025 that answered those lines and wrote about the brush.
      Future<void> open(
        WidgetTester tester, {
        required int bats,
        Map<String, String?> now = const {},
      }) async {
        w = ReviewWorld();
        await w.seedRanch();
        for (var i = 1; i <= bats; i++) {
          await w.map.add(
            w.ranch.id,
            'Bat house $i',
            PointGeometry(GeoPoint(30.75, -98 - i / 1000)),
            type: MapFeatureType.batHouse,
          );
        }
        await w.answer(2025, {
          '$nest.bat_boxes': 'yes',
          '$nest.bat_boxes.number': '5',
          brush: 'Grubbed mesquite.',
          'pwd888.part3.member': 'no',
        });
        await w.answer(2026, now);
        await w.pump(tester);
        await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
        await tapInReview(
          tester,
          find.byKey(const ValueKey('report-start-from')),
        );
      }

      /// What 2026's form says on [key].
      String line(WidgetTester tester, String key) => w
          .container(tester)
          .read(yearReportProvider((propertyId: w.ranch.id, year: 2026)))
          .requireValue!
          .filledForm[key]!
          .value;

      testWidgets('S13-2: "Start from 2025\'s answers" leaves the lines the '
          'map fills, and copies the words a person wrote', (tester) async {
        await open(tester, bats: 2);
        expect(find.text('Copied 2 answers from 2025.'), findsOneWidget);
        expect(await w.storedAnswers(2026), {
          brush: ('Grubbed mesquite.', 2025),
          'pwd888.part3.member': ('no', 2025),
        });
        expect(line(tester, '$nest.bat_boxes.number'), '2');
        expect(line(tester, brush), 'Grubbed mesquite.', reason: 'own words');
        expect(find.byKey(const ValueKey('report-start-offer')), findsNothing);
      });

      testWidgets("S13-2: with no such places on the map, last year's lines "
          'are copied', (tester) async {
        await open(tester, bats: 0);
        expect(await w.storedAnswers(2026), {
          brush: ('Grubbed mesquite.', 2025),
          '$nest.bat_boxes': ('yes', 2025),
          '$nest.bat_boxes.number': ('5', 2025),
          'pwd888.part3.member': ('no', 2025),
        });
        expect(line(tester, '$nest.bat_boxes.number'), '5');
      });

      testWidgets('S13-2: an answer already typed this year stays, and a '
          "number the map has isn't copied under a box unticked this year", (
        tester,
      ) async {
        await open(tester, bats: 2, now: {'$nest.bat_boxes': 'no'});
        expect(await w.storedAnswers(2026), {
          brush: ('Grubbed mesquite.', 2025),
          '$nest.bat_boxes': ('no', null),
          'pwd888.part3.member': ('no', 2025),
        });
        expect(line(tester, '$nest.bat_boxes.number'), isEmpty);
      });
    });

    testWidgets('S06-9 AC4: one answer copied says "Copied 1 answer from '
        '2025."', (tester) async {
      final w = ReviewWorld();
      await w.seedRanch();
      await w.answer(2025, {'pwd888.part3.member': 'no'});
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      await tapInReview(
        tester,
        find.byKey(const ValueKey('report-start-from')),
      );
      expect(find.text('Copied 1 answer from 2025.'), findsOneWidget);
    });

    testWidgets('S06-9 AC4: the menu\'s "Copy answers from 2025" fills only '
        'the fields still unanswered; with nothing left it says "No answers '
        'to copy from 2025."', (tester) async {
      final w = ReviewWorld();
      await w.seedRanch();
      await w.answer(2025, {
        'pwd888.part3.member': 'yes',
        'pwd888.part3.association_name': 'Llano Co-op',
      });
      await w.answer(2026, {'pwd888.part3.member': 'no'});
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      // S10-6 (2026-12-22): the offer shows beside the menu while there is
      // an answer to copy; it was hidden once 2026 had an answer.
      await showInReview(tester, find.text("Start from 2025's answers"));
      Future<void> copyFromMenu() async {
        await tester.tap(find.byKey(const ValueKey('report-menu')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Copy answers from 2025'));
        await tester.pumpAndSettle();
      }

      await copyFromMenu();
      expect(find.text('Copied 1 answer from 2025.'), findsOneWidget);
      expect(await w.storedAnswers(2026), {
        'pwd888.part3.member': ('no', null),
        'pwd888.part3.association_name': ('Llano Co-op', 2025),
      });
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await copyFromMenu();
      expect(find.text('No answers to copy from 2025.'), findsOneWidget);
    });
  });

  group('S06-9 AC5, AC6: a copy refused, or answering late', () {
    testWidgets('S06-9 AC5: a refused copy says "The answers couldn\'t be '
        'saved."', (tester) async {
      final w = ReviewWorld();
      await w.seedRanch();
      await w.answer(2025, {'pwd888.part3.member': 'yes'});
      w.service.refuse = true;
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      await tapInReview(
        tester,
        find.byKey(const ValueKey('report-start-from')),
      );
      expect(find.text("The answers couldn't be saved."), findsOneWidget);
      expect(await w.storedAnswers(2026), isEmpty);
    });

    testWidgets('S06-9 AC6: a copy that finishes after the screen was left '
        'shows nothing', (tester) async {
      final w = ReviewWorld();
      await w.seedRanch();
      await w.answer(2025, {'pwd888.part3.member': 'yes'});
      w.service.hold = Completer<void>();
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      await tapInReview(
        tester,
        find.byKey(const ValueKey('report-start-from')),
      );
      w.container(tester).read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(find.byType(ReportScreen), findsNothing);
      w.service.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      // The copy itself was written: only the screen's answer is dropped.
      expect(await w.storedAnswers(2026), {
        'pwd888.part3.member': ('yes', 2025),
      });
    });

    testWidgets('S06-9 AC6: with the Plan screen opened over it, a copy that '
        'finishes shows nothing', (tester) async {
      final w = ReviewWorld();
      await w.seedRanch();
      await w.answer(2025, {'pwd888.part3.member': 'yes'});
      w.service
        ..hold = Completer<void>()
        ..refuse = true;
      await w.pump(tester);
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      await tapInReview(
        tester,
        find.byKey(const ValueKey('report-start-from')),
      );
      await w.push(tester, AppRoutes.plan(w.ranch.id));
      w.service.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      w.container(tester).read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(find.byType(ReportScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });
  });
}
