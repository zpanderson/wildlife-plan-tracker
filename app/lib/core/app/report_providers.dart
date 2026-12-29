import 'dart:io';

import 'package:drift/drift.dart' show ResultSetImplementation;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../catalog/catalog_provider.dart';
import '../catalog/county_directory_provider.dart';
import '../catalog/form_file_provider.dart';
import '../catalog/form_fonts_provider.dart';
import '../catalog/references_provider.dart';
import '../catalog/species_provider.dart';
import '../catalog/work_details_provider.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/report_attached_pdfs.dart';
import '../data/report_build_service.dart';
import '../data/report_files.dart';
import '../data/report_photo_copies.dart';
import '../data/report_service.dart';
import '../data/repositories/report_answer_repository.dart';
import '../data/repositories/report_repository.dart';
import '../data/watch_providers.dart';
import '../domain/report/form_definition.dart';
import '../domain/report/form_layout.dart';
import '../domain/report/form_values.dart';
import '../domain/report/printable_text.dart';
import '../domain/report/report_layout.dart';
import '../domain/report/setup_lines.dart';
import '../domain/report/year_report.dart';
import '../map/imagery_saver.dart';
import '../map/map_page_imagery.dart';
import '../map/map_providers.dart';
import '../platform/display_copy_maker.dart';
import '../platform/image_size_reader.dart';
import '../platform/pdf_pages.dart';
import '../platform/report_share_copy.dart';
import '../report/pdf/pdf_report_renderer.dart';
import '../report/report_renderer.dart';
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
      db.entryDetails,
      db.entryFeatures,
      db.mapFeatures,
      db.mapFeaturePlacements,
      db.featurePractices,
      db.featureFacts,
      db.nestBoxChecks,
      db.propertyBoundaries,
      db.practiceCompletions,
      db.photos,
      db.documents,
      db.fileStates,
      db.reportAnswers,
      db.censusSurveys,
      db.censusCounts,
      db.harvestRecords,
      db.routeVisibility,
      db.propertySpecies,
      db.mapSymbolChoices,
    ];

/// The year's report for a property and a year (S06-5; D51, D52): read by
/// `ReportService.readInputs` and worked out by `buildYearReport` with
/// today's local date, again whenever one of [reportTables] changes, and
/// when today or the form, catalog, county directory, species file,
/// references or questions file change (S06-8 AC7). Null when the property is missing or
/// deleted.
///
/// It waits for the form's file; a form that can't be loaded is this
/// provider's error. The catalog, the county directory, the species file
/// and the references are only names here: while one loads the report
/// waits, and one that fails gives none (a county code then reads "County
/// 48999"; a species, "Unknown species"; an advice prints no source). So
/// does the questions file (S10-3): without it, what was said about a job
/// fills nothing.
final yearReportProvider = StreamProvider.autoDispose
    .family<YearReport?, PropertyYear>((ref, key) {
      final form = ref.watch(formDefinitionProvider);
      final catalog = ref.watch(catalogProvider);
      final counties = ref.watch(countyDirectoryProvider);
      final species = ref.watch(speciesCatalogProvider);
      final references = ref.watch(referencesProvider);
      final workDetails = ref.watch(workDetailsProvider);
      final today = ref.watch(todayProvider);
      final service = ref.watch(reportServiceProvider);
      final db = ref.watch(databaseProvider);
      if (form case AsyncError(:final error, :final stackTrace)) {
        return Stream.error(error, stackTrace);
      }
      bool settled(AsyncValue<Object?> value) =>
          value.hasValue || value.hasError;
      if (!settled(form) ||
          !settled(catalog) ||
          !settled(counties) ||
          !settled(species) ||
          !settled(references) ||
          !settled(workDetails)) {
        return const Stream.empty();
      }
      Future<YearReport?> read() async {
        final inputs = await service.readInputs(
          key.propertyId,
          key.year,
          form: form.requireValue,
          catalog: catalog.value,
          counties: counties.value,
          species: species.value,
          references: references.value,
          workDetails: workDetails.value,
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

/// The characters the year's evidence sections can't print, with their
/// places in the package's order (S06-21): `reportUnprintablePlaces` of the
/// report in the bundled fonts, again whenever the report changes. The
/// review's advice lists them after the form's. It lays out no page: a
/// lookup in the fonts for each character of the sections' texts. Empty
/// while the report or the fonts load, and when either fails.
final yearSectionsUnprintableProvider = Provider.autoDispose
    .family<List<UnprintablePlace>, PropertyYear>((ref, key) {
      final report = ref.watch(yearReportProvider(key)).value;
      final fonts = ref.watch(formFontsProvider).value;
      if (report == null || fonts == null) return const [];
      return reportUnprintablePlaces(report, fonts: fonts);
    });

/// The latest year before the key's year with an answer of the property
/// that the copy takes (`ReportService.latestEarlierYear`; S06-4 AC5): what
/// the menu's "Copy answers from 2025" names (S06-9 AC4). Null when there
/// is none. Worked out again whenever the answers change.
final earlierAnswersYearProvider = StreamProvider.autoDispose
    .family<int?, PropertyYear>(
      (ref, key) => _watchAnswers(
        ref,
        (service, form) =>
            service.latestEarlierYear(form, key.propertyId, key.year),
      ),
      retry: (_, _) => null,
    );

/// The year "Start from 2025's answers" offers (S06-9 AC4, S10-6): that
/// one, while copying it would fill at least one field
/// (`ReportService.yearToStartFrom`); null otherwise. Worked out again
/// whenever the report changes: a line the app fills isn't copied (S13-2).
final startFromYearProvider = FutureProvider.autoDispose
    .family<int?, PropertyYear>((ref, key) async {
      final service = ref.watch(reportServiceProvider);
      final report = await ref.watch(yearReportProvider(key).future);
      if (report == null) return null;
      return service.yearToStartFrom(
        report.form,
        key.propertyId,
        key.year,
        appFilled: appFilledIn(report),
      );
    }, retry: (_, _) => null);

/// What an item's editor offers to fill in from an earlier year (S11-1;
/// `ReportService.earlierAnswersTo`): null while the year has an answer for
/// the item, or no earlier year has one for a line the app leaves blank
/// (S13-2). Worked out again whenever the report changes.
final earlierItemAnswersProvider = FutureProvider.autoDispose
    .family<EarlierAnswers?, ({String propertyId, int year, String itemKey})>((
      ref,
      key,
    ) async {
      final service = ref.watch(reportServiceProvider);
      final report = await ref.watch(
        yearReportProvider((propertyId: key.propertyId, year: key.year)).future,
      );
      if (report == null) return null;
      return service.earlierAnswersTo(
        report.form,
        key.propertyId,
        key.year,
        itemFieldKeys(report.form, key.itemKey),
        appFilled: appFilledIn(report),
      );
    }, retry: (_, _) => null);

/// What the app fills in [report], as a copy asks it (S13-2).
AppFilledKeys appFilledIn(YearReport report) =>
    (placing) => appFilledKeys(report, placing: placing);

/// [read] now and whenever the report's answers change, once the form's
/// file is loaded; a form that can't be loaded is the error.
Stream<T> _watchAnswers<T>(
  Ref ref,
  Future<T> Function(ReportService service, FormDefinition form) read,
) {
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
      .asyncMap((_) => read(service, form.requireValue));
}

/// The renderer a build uses (S06-11): `pdf`'s.
final reportRendererProvider = Provider<ReportRenderer>(
  (ref) => const PdfReportRenderer(),
);

/// The folder of the app's cache where a build's renderer writes its
/// temporary file (design 6.8, step 3).
Future<Directory> reportBuildFolder() async =>
    Directory(p.join((await getTemporaryDirectory()).path, 'report-builds'));

/// Gets the map page's tiles (S13-3), from the tile store every map uses.
final mapPageImageryProvider = Provider<MapPageImagery>(
  (ref) => MapPageImagery(
    store: ref.watch(tileStoreProvider),
    downloader: ref.watch(imageryDownloaderProvider),
    layer: () async => (await ref.read(baseLayersProvider.future)).defaultLayer,
  ),
);

/// Whether the year's map page would have imagery with no signal (S13-3):
/// what the review says before a build. True with no map page. Looked at
/// again when the report changes and when a save of imagery starts or ends.
final mapPageImageryOnPhoneProvider = FutureProvider.autoDispose
    .family<bool, PropertyYear>((ref, key) async {
      final map = ref.watch(yearReportProvider(key)).value?.map;
      ref.watch(imagerySaverProvider.select((saving) => saving?.running));
      if (map == null) return true;
      return ref.watch(mapPageImageryProvider).isOnPhone(map);
    }, retry: (_, _) => null);

/// Starts the year's PDF builds (S06-13; design 6.8). Widget tests
/// override it with a fake.
final reportBuilderProvider = Provider<ReportBuilder>(
  (ref) => ReportBuildService(
    inputs: ref.watch(reportServiceProvider),
    reports: ref.watch(reportRepositoryProvider),
    store: ref.watch(fileStoreProvider),
    renderer: ref.watch(reportRendererProvider),
    workFolder: reportBuildFolder,
    readAsset: (asset) async {
      final data = await rootBundle.load(asset);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    },
    copies: ReportPhotoCopies(
      store: ref.watch(fileStoreProvider),
      copyMaker: ref.watch(displayCopyMakerProvider),
      sizes: ref.watch(imageSizeReaderProvider),
      cacheFolder: getTemporaryDirectory,
    ).make,
    attachedPdfs: ReportAttachedPdfs(
      store: ref.watch(fileStoreProvider),
      pages: ref.watch(pdfPagesProvider),
    ),
    mapTiles: ref.watch(mapPageImageryProvider).tilesFor,
    lock: ref.watch(storeLockProvider),
  ),
);

/// Whether a build puts attached PDFs' pages in (S06-15 AC8): true unless
/// the PDF reader is [NoPdfPages]. The review's advice counts PDFs as
/// "Sent separately" only when it is false, so it says what the build does.
final pdfsGoInProvider = Provider<bool>(
  (ref) => ref.watch(pdfPagesProvider) is! NoPdfPages,
);

/// The list of built reports for a property and a year (S06-13 AC4; RPT-5):
/// the latest built first, again whenever the rows change. A failed read is
/// its error until the rows change and a read succeeds (S06-22 AC3): no
/// retry, as for the other watched rows.
final builtReportsProvider = StreamProvider.autoDispose
    .family<List<ListedReport>, PropertyYear>(
      (ref, key) => ref
          .watch(reportRepositoryProvider)
          .watchListed(key.propertyId, key.year),
      retry: noRetry,
    );

/// Makes "Share"'s copy of a built report in the cache folder (S06-13
/// AC5). Widget tests override it.
final reportShareCopierProvider = Provider<ReportShareCopier>(
  (ref) => const CacheReportShareCopier(cacheFolder: getTemporaryDirectory),
);

/// Opens a built report's file and copies it for "Share" (S06-13 AC5).
final reportFilesProvider = Provider<BuiltReportFiles>(
  (ref) => BuiltReportFiles(
    store: ref.watch(fileStoreProvider),
    opener: ref.watch(documentOpenerProvider),
    copier: ref.watch(reportShareCopierProvider),
  ),
);
