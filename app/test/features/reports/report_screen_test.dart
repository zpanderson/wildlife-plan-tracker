// S06-7 AC1, AC2, AC5, AC6: the report screen's route and shell, and
// "Export CSV" (reports design 6.1, 6.9; D25, D28, D48).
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
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/report/csv_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';
import 'package:wildlife_plan_tracker/features/reports/csv_export.dart';
import 'package:wildlife_plan_tracker/features/reports/report_screen.dart';

import '../../support/csv_export_fakes.dart';
import '../../support/late_answer_scan.dart';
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
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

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
      await tapShown(tester, find.text('Annual report'));
      expect(find.byType(ReportScreen), findsOneWidget);
      expect(title('2026 annual report'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('report-property-name')),
        findsOneWidget,
      );
      expect(find.text('Home Ranch'), findsOneWidget);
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
      await tapShown(tester, find.text('Annual report'));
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
      expect(find.text('Other Place'), findsOneWidget);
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
      await tester.tap(find.text(exportCsvLabel));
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
      await tester.tap(find.text(exportCsvLabel));
      await tester.pumpAndSettle();
      final write = exporter.writes.single;
      expect(write.fileName, '2026 entries - Other Place.csv');
      expect(write.bytes, csvBytes(entryColumns, const <ExportedEntry>[]));
      expect(app.shareSheet.shared.single.path, '/cache/${write.fileName}');
    });
  });

  group('S06-7 AC5: a failed write', () {
    testWidgets('S06-7 AC5: "The CSV file couldn\'t be written." shows and '
        'nothing is shared', (tester) async {
      await seed();
      await pumpApp(tester);
      exporter.failWith = const FileSystemException('No space left');
      await go(tester, AppRoutes.annualReport(ranch.id, 2026));
      await tester.tap(find.text(exportCsvLabel));
      await tester.pumpAndSettle();
      expect(find.text("The CSV file couldn't be written."), findsOneWidget);
      expect(app.shareSheet.shared, isEmpty);
      // The button works again.
      exporter.failWith = null;
      await tester.tap(find.text(exportCsvLabel));
      await tester.pumpAndSettle();
      expect(app.shareSheet.shared, hasLength(1));
    });
  });

  group('S06-7 AC6: an export that finishes after the screen was left', () {
    testWidgets('S06-7 AC6: after Back, nothing is shared', (tester) async {
      await seed();
      await pumpApp(tester);
      await go(tester, AppRoutes.annualReport(ranch.id, 2026));
      exporter.hold = Completer<void>();
      await tester.tap(find.text(exportCsvLabel));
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
        await tester.tap(find.text(exportCsvLabel));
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
      await tester.tap(find.text(exportCsvLabel));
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
}
