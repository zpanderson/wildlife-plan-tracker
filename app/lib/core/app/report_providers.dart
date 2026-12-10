import 'package:drift/drift.dart' show ResultSetImplementation;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../catalog/catalog_provider.dart';
import '../catalog/county_directory_provider.dart';
import '../catalog/form_file_provider.dart';
import '../catalog/form_fonts_provider.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/watch_providers.dart';
import '../domain/report/form_layout.dart';
import '../domain/report/form_values.dart';
import '../domain/report/year_report.dart';
import 'today.dart';

/// The tables the year's report reads (`ReportService.readInputs`): a
/// change to any of them works the report out again.
List<ResultSetImplementation<dynamic, dynamic>> reportTables(AppDatabase db) =>
    [
      db.properties,
      db.propertyOwners,
      db.appraisalAccounts,
      db.planVersions,
      db.plannedPractices,
      db.logEntries,
      db.entryFeatures,
      db.mapFeatures,
      db.mapFeaturePlacements,
      db.propertyBoundaries,
      db.practiceCompletions,
      db.photos,
      db.documents,
      db.fileStates,
      db.reportAnswers,
    ];

/// The year's report for a property and a year (S06-5; D51, D52): read by
/// `ReportService.readInputs` and worked out by `buildYearReport` with
/// today's local date, again whenever one of [reportTables] changes, and
/// when today or the form, catalog or county directory changes (S06-8
/// AC7). Null when the property is missing or deleted.
///
/// It waits for the form's file; a form that can't be loaded is this
/// provider's error. The catalog and the county directory are only names
/// here: while either loads the report waits, and one that fails gives
/// none (a county code then reads "County 48999").
final yearReportProvider = StreamProvider.autoDispose
    .family<YearReport?, PropertyYear>((ref, key) {
      final form = ref.watch(formDefinitionProvider);
      final catalog = ref.watch(catalogProvider);
      final counties = ref.watch(countyDirectoryProvider);
      final today = ref.watch(todayProvider);
      final service = ref.watch(reportServiceProvider);
      final db = ref.watch(databaseProvider);
      if (form case AsyncError(:final error, :final stackTrace)) {
        return Stream.error(error, stackTrace);
      }
      bool settled(AsyncValue<Object?> value) =>
          value.hasValue || value.hasError;
      if (!settled(form) || !settled(catalog) || !settled(counties)) {
        return const Stream.empty();
      }
      Future<YearReport?> read() async {
        final inputs = await service.readInputs(
          key.propertyId,
          key.year,
          form: form.requireValue,
          catalog: catalog.value,
          counties: counties.value,
        );
        return inputs == null
            ? null
            : buildYearReport(inputs, year: key.year, today: today);
      }

      return db
          .customSelect('SELECT 1', readsFrom: reportTables(db).toSet())
          .watch()
          .asyncMap((_) => read());
    }, retry: (_, _) => null);

/// The form's pages for the year's report (S06-8 AC8; S06-10): `layoutForm`
/// of the form worked out (`printedValues`) in the bundled fonts, again
/// whenever the report changes. The review reads the page to sign, the
/// page count and the answers longer than their blanks from it. Null while
/// the report or the fonts load, when either fails, and when the form's
/// file has no `layout`.
final yearFormPagesProvider = Provider.autoDispose
    .family<FormPages?, PropertyYear>((ref, key) {
      final report = ref.watch(yearReportProvider(key)).value;
      final fonts = ref.watch(formFontsProvider).value;
      if (report == null || fonts == null || report.form.layout == null) {
        return null;
      }
      return layoutForm(report.form, report.filledForm.printedValues, fonts);
    });

/// The latest year before the key's year with an answer of the property
/// that the copy takes (`ReportService.latestEarlierYear`; S06-4 AC5):
/// what "Start from 2025's answers"
/// and "Copy answers from 2025" name (S06-9 AC4). Null when there is none.
/// Worked out again whenever the answers change.
final earlierAnswersYearProvider = StreamProvider.autoDispose
    .family<int?, PropertyYear>((ref, key) {
      final form = ref.watch(formDefinitionProvider);
      final service = ref.watch(reportServiceProvider);
      final db = ref.watch(databaseProvider);
      if (form case AsyncError(:final error, :final stackTrace)) {
        return Stream.error(error, stackTrace);
      }
      if (!form.hasValue) return const Stream.empty();
      return db
          .customSelect('SELECT 1', readsFrom: {db.reportAnswers})
          .watch()
          .asyncMap(
            (_) => service.latestEarlierYear(
              form.requireValue,
              key.propertyId,
              key.year,
            ),
          );
    }, retry: (_, _) => null);
