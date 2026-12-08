import 'package:drift/drift.dart' show ResultSetImplementation;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../catalog/catalog_provider.dart';
import '../catalog/county_directory_provider.dart';
import '../catalog/form_file_provider.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/watch_providers.dart';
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
