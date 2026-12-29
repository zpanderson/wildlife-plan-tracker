import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/backup.dart' show shareSheetProvider;
import '../../core/app/entries_off_map_provider.dart';
import '../../core/app/report_providers.dart';
import '../../core/app/today.dart';
import '../../core/app/year_providers.dart';
import '../../core/app_version.dart' show appVersion;
import '../../core/catalog/catalog_provider.dart';
import '../../core/catalog/county_directory_provider.dart';
import '../../core/catalog/form_file_provider.dart';
import '../../core/catalog/form_fonts_provider.dart';
import '../../core/catalog/references_provider.dart';
import '../../core/catalog/species_provider.dart';
import '../../core/catalog/work_details_provider.dart';
import '../../core/data/providers.dart';
import '../../core/data/report_build_service.dart';
import '../../core/data/repositories/report_repository.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/about_texts.dart' show annualReportFormFailedMessage;
import '../../core/domain/report/answer_rules.dart';
import '../../core/domain/report/build_failure_details.dart';
import '../../core/domain/report/built_report_texts.dart';
import '../../core/domain/report/census_columns.dart';
import '../../core/domain/report/csv_text.dart';
import '../../core/domain/report/entry_columns.dart';
import '../../core/domain/report/export_names.dart';
import '../../core/domain/report/form_definition.dart';
import '../../core/domain/report/form_values.dart';
import '../../core/domain/report/harvest_columns.dart';
import '../../core/domain/report/nest_box_columns.dart';
import '../../core/domain/report/entries_off_map.dart';
import '../../core/domain/report/report_advice.dart';
import '../../core/domain/report/report_inputs.dart' show ReportDocument;
import '../../core/domain/report/report_labels.dart';
import '../../core/domain/report/report_review.dart';
import '../../core/domain/report/year_report.dart';
import '../../core/platform/document_opener.dart' show DocumentOpenResult;
import '../../core/widgets/action_bar.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/discard_guard.dart';
import '../../core/widgets/system_bar.dart';
import 'advice_list.dart';
import 'build_failure_dialog.dart';
import 'build_progress.dart';
import 'built_reports.dart';
import 'csv_export.dart';
import 'form_review.dart';
import 'package_section.dart';

/// The report screen's button that exports the year's entries (design
/// 6.1).
const exportCsvLabel = 'Export CSV';

/// The year choice's label: the year selector's (S06-7 AC1).
const reportYearLabel = 'Year';

/// Shown when the CSV couldn't be written (S06-7 AC5).
const csvExportFailedMessage = "The CSV file couldn't be written.";

/// Shown when the CSV was written but the share sheet failed (S06-13 AC11).
const csvShareFailedMessage = "The CSV file couldn't be shared.";

/// Shown when several CSV files were written but the share sheet failed
/// (S07-15 AC6).
const csvFilesShareFailedMessage = "The CSV files couldn't be shared.";

/// Shown when the property's year can't be worked out.
const reportLoadFailedMessage = "This year's report couldn't be loaded.";

/// The report screen for a property and a year (S06-7 AC1; design 6.1),
/// outside the shell: its title is "2026 annual report" with the
/// property's name under it, its year choice offers the year selector's
/// years for the property (`selectableYears`), and "Export CSV" writes the
/// year's entries from the year's report (S06-5's model) and opens the
/// share sheet.
///
/// S06-8 and S06-9 add the review, top to bottom (design 6.1): "Before you
/// build" (the year's advice), "The form" by part with each value's
/// source, and "The package"; tapping an item opens its editor, and the
/// menu's "Copy answers from 2025" fills the fields still unanswered. The
/// screen reads S06-5's model and lays out nothing itself (D52).
///
/// S06-13 adds "Built reports" and "Build PDF" (design 6.1, 6.8): a build
/// shows "Building the PDF…" with "Stop", and how it ended; while it runs,
/// it is unsaved work (D43): leaving the screen, or a notification's route
/// that replaces the stack, asks "Stop building the PDF?" first, and a
/// build that ends after the screen was left shows nothing (D48).
///
/// [year] is the route's; a year the choice doesn't offer (or none) opens
/// the latest it does. The route makes the property current
/// (`OpensForProperty`).
class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key, required this.propertyId, this.year});

  final String propertyId;
  final int? year;

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen>
    with SheetAsking<ReportScreen> {
  /// The year chosen on this screen; null until the user chooses one.
  int? _chosen;

  /// The form's parts the user opened (S08-11 A4), and the package's lists
  /// (S12-4).
  final _openParts = <String>{};
  var _exporting = false;

  /// The build running, if any (S06-13).
  ReportBuild? _build;

  /// "Stop" was tapped for [_build].
  var _stopping = false;

  /// Whether a build runs: what the screen's guard reads (D43).
  final _building = ValueNotifier<bool>(false);

  /// A build in progress is unsaved work (D43, S06-13 AC7): Back and a
  /// notification's route that replaces the stack ask "Stop building the
  /// PDF?", and "Stop and leave" stops it.
  late final _session = FormSession(
    inputs: () => _building,
    ask: () => askStopBuilding(context),
    discard: () async => _build?.stop(),
  );

  @override
  void dispose() {
    // Nothing on screen could stop it any more.
    _build?.stop();
    _session.dispose();
    _building.dispose();
    super.dispose();
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// A failed build's message, with "Details" (D07-7): what went wrong, to
  /// read or copy and send, paths cut to the app's own folder. It stays
  /// until it is closed, so there is time to tap "Details".
  void _showFailure(ReportBuildFailed failure) {
    final details = buildFailureDetails(
      appVersion: appVersion,
      step: failure.step?.name,
      timedOut: failure.timedOut,
      error: failure.error?.toString(),
      stackTrace: failure.stackTrace,
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            failure.timedOut ? buildTimedOutMessage : buildFailedMessage,
          ),
          showCloseIcon: true,
          action: SnackBarAction(
            label: buildFailureDetailsAction,
            onPressed: () => showBuildFailureDetails(context, details),
          ),
        ),
      );
  }

  /// Writes [report]'s entries as CSV, and its census counts, harvest records
  /// and nest box checks when it has any, and shares them in one share sheet (S06-7
  /// AC2, AC5; S07-15 AC6). A late answer is used only while this screen's
  /// route is current (D48, AC6): after it was left, nothing is shown or
  /// shared.
  Future<void> _exportCsv(YearReport report) async {
    final exporter = ref.read(csvExporterProvider);
    final shareSheet = ref.read(shareSheetProvider);
    final year = report.year;
    final property = report.cover.propertyName;
    final counts = exportedCensusCounts(report);
    final harvests = exportedHarvests(report);
    final boxChecks = exportedBoxChecks(report);
    final csvFiles = <CsvFile>[
      (
        fileName: csvExportFileName(year, property),
        bytes: csvBytes(entryColumns, report.exportedEntries),
      ),
      if (counts.isNotEmpty)
        (
          fileName: censusCountsFileName(year, property),
          bytes: csvBytes(censusCountColumns, counts),
        ),
      if (harvests.isNotEmpty)
        (
          fileName: harvestRecordsFileName(year, property),
          bytes: csvBytes(harvestColumns, harvests),
        ),
      if (boxChecks.isNotEmpty)
        (
          fileName: nestBoxChecksFileName(year, property),
          bytes: csvBytes(nestBoxCheckColumns, boxChecks),
        ),
    ];
    final asked = ask();
    setState(() => _exporting = true);
    try {
      final List<File> files;
      try {
        files = csvFiles.length == 1
            ? [
                await exporter.write(
                  csvFiles.single.fileName,
                  csvFiles.single.bytes,
                ),
              ]
            : await exporter.writeAll(csvFiles);
        if (!asked.still) return;
      } on Object {
        if (!asked.still) return;
        _show(csvExportFailedMessage);
        return;
      }
      // Written, but the share sheet failed (S06-13 AC11).
      try {
        if (files.length == 1) {
          await shareSheet.shareFile(files.single, mimeType: csvMimeType);
        } else {
          await shareSheet.shareFiles(files, mimeType: csvMimeType);
        }
        if (!asked.still) return;
      } on Object {
        if (!asked.still) return;
        _show(
          files.length == 1
              ? csvShareFailedMessage
              : csvFilesShareFailedMessage,
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  /// "Build PDF" (S06-13 AC1, AC10): starts [report]'s year's build and
  /// shows how it ended. A late answer is shown only while this screen's
  /// route is current (D48, AC7).
  Future<void> _buildPdf(YearReport report) async {
    final fonts = ref.read(formFontsProvider).value;
    if (fonts == null || _build != null) return;
    final build = ref
        .read(reportBuilderProvider)
        .start(
          ReportBuildRequest(
            propertyId: widget.propertyId,
            year: report.year,
            form: report.form,
            fonts: fonts,
            today: ref.read(todayProvider),
            catalog: ref.read(catalogProvider).value,
            counties: ref.read(countyDirectoryProvider).value,
            species: ref.read(speciesCatalogProvider).value,
            references: ref.read(referencesProvider).value,
            workDetails: ref.read(workDetailsProvider).value,
          ),
        );
    final asked = ask();
    setState(() {
      _build = build;
      _stopping = false;
    });
    _building.value = true;
    final ReportBuildOutcome outcome;
    try {
      outcome = await build.outcome;
    } finally {
      _buildEnded(build);
    }
    // "Stop and leave" stopped it: the screen is going, and says nothing
    // (D48), though its route is current until the pop.
    if (!asked.still || _session.discardStarted) return;
    if (outcome case ReportBuildFailed()) {
      _showFailure(outcome);
      return;
    }
    _show(switch (outcome) {
      ReportBuilt(:final pageCount, :final sizeBytes) => pdfBuiltMessage(
        pages: pageCount,
        bytes: sizeBytes,
      ),
      ReportBuildStopped() => buildStoppedMessage,
      // Shown by [_showFailure].
      ReportBuildFailed() => buildFailedMessage,
    });
  }

  void _buildEnded(ReportBuild build) {
    if (!identical(_build, build) || !mounted) return;
    setState(() => _build = null);
    _building.value = false;
  }

  /// "Stop" (S06-13 AC10).
  void _stopBuild() {
    _build?.stop();
    setState(() => _stopping = true);
  }

  /// "Open" (S06-13 AC5, S06-22 AC1): the file goes to the opener; a
  /// failure says why, in the documents section's words, while this
  /// screen's route is current (D48): "This file is no longer on this
  /// phone.", "No app on this phone can open PDF files. …" or "This file
  /// couldn't be opened.".
  Future<void> _open(StoredReport report) async {
    final files = ref.read(reportFilesProvider);
    final asked = ask();
    final result = await files.open(report.row, mimeType: pdfMimeType);
    if (!asked.still) return;
    final message = switch (result) {
      DocumentOpenResult.opened => null,
      DocumentOpenResult.fileNotFound => pdfNotOnPhoneMessage,
      DocumentOpenResult.noAppToOpen => pdfNoAppToOpenMessage,
      DocumentOpenResult.failed => pdfOpenFailedMessage,
    };
    if (message != null) _show(message);
  }

  /// "Share" (S06-13 AC5): a copy named "2026 Annual Report - Home
  /// Ranch.pdf" in the cache folder, earlier copies there deleted first,
  /// to the share sheet as `application/pdf`; a failure says "The PDF
  /// couldn't be shared." while this screen's route is current.
  Future<void> _share(StoredReport report, String propertyName) async {
    final files = ref.read(reportFilesProvider);
    final shareSheet = ref.read(shareSheetProvider);
    final name = reportShareFileName(report.row.year, propertyName);
    final asked = ask();
    try {
      final copy = await files.shareCopy(report.row, name);
      if (!asked.still) return;
      await shareSheet.shareFile(copy, mimeType: pdfMimeType);
      if (!asked.still) return;
    } on Object {
      if (!asked.still) return;
      _show(pdfShareFailedMessage);
    }
  }

  /// "Delete" (S06-13 AC6): "Delete this PDF?" asks; "Delete" soft-deletes
  /// the row, and the file is left for the sweep.
  Future<void> _delete(StoredReport report) async {
    final asked = ask();
    final delete = await askDeletePdf(context, report.row.createdAt.toLocal());
    if (!asked.still) return;
    if (!delete) return;
    try {
      await ref.read(reportRepositoryProvider).softDelete(report.id);
      if (!asked.still) return;
    } on Object {
      if (!asked.still) return;
      _show(pdfDeleteFailedMessage);
    }
  }

  /// "Mark as filed" (S06-14 AC1): the "Filed on" picker, on today, with
  /// no future day; the day picked is written to `filed_on` alone. A
  /// failed write says "The filing date couldn't be saved." while this
  /// screen's route is current (D48).
  Future<void> _markFiled(StoredReport report) async {
    ref.read(todayProvider.notifier).refresh();
    final today = ref.read(todayProvider);
    final asked = ask();
    final day = await pickFiledOn(
      context,
      builtOn: report.row.createdAt.toLocal(),
      today: today,
    );
    if (!asked.still || day == null) return;
    await _writeFiledOn(report, day);
  }

  /// Writes built report [report]'s `filed_on` (S06-14 AC1): [day], or
  /// null for "Not filed".
  Future<void> _writeFiledOn(StoredReport report, DateTime? day) async {
    final asked = ask();
    try {
      await ref.read(reportRepositoryProvider).setFiledOn(report.id, day);
      if (!asked.still) return;
    } on Object {
      if (!asked.still) return;
      _show(filedOnFailedMessage);
    }
  }

  /// Runs an answer's [write] (S06-9 AC4, AC7): shows the message it
  /// returns, or "The answers couldn't be saved." when it is refused or
  /// fails. A late answer is used only while this screen's route is current
  /// (D48, AC6): after the screen was left, nothing is shown.
  Future<void> _writeAnswers(Future<String?> Function() write) async {
    final asked = ask();
    try {
      final message = await write();
      if (!asked.still) return;
      if (message != null) _show(message);
    } on Object {
      if (!asked.still) return;
      _show(answersSaveFailedMessage);
    }
  }

  /// "Start from 2025's answers" and the menu's "Copy answers from 2025"
  /// (S06-9 AC4): one service call that copies the latest earlier year's
  /// carried answers into the fields still unanswered that the app leaves
  /// blank.
  void _copyAnswers(YearReport report) => _writeAnswers(
    () => ref
        .read(reportServiceProvider)
        .startFromYear(
          report.form,
          widget.propertyId,
          report.year,
          appFilled: appFilledIn(report),
        )
        .then(
          (copied) => copied == null
              ? null
              : copiedAnswersMessage(
                  copied: copied.copied,
                  fromYear: copied.fromYear,
                ),
        ),
  );

  /// "Keep" on a copied answer (S06-9 AC4): its mark is cleared.
  void _keep(YearReport report, FilledField field) => _writeAnswers(
    () => ref
        .read(reportAnswerRepositoryProvider)
        .keepAnswer(
          report.form,
          propertyId: widget.propertyId,
          year: report.year,
          fieldKey: field.key,
        )
        .then((_) => null),
  );

  /// "Put it here" ([here]) or "Take it out" (S06-9 AC7): `yes` or `no` to
  /// [item]'s `item_for` answer for [candidate]'s practice.
  void _place(
    YearReport report,
    FormItem item,
    ItemCandidate candidate,
    bool here,
  ) {
    final catalogKey = candidate.practice.catalogKey;
    if (catalogKey == null) return;
    _writeAnswers(
      () => ref
          .read(reportAnswerRepositoryProvider)
          .writeAnswer(
            report.form,
            propertyId: widget.propertyId,
            year: report.year,
            fieldKey: itemForKey(report.form, catalogKey, item.key),
            value: here ? answerYes : answerNo,
          )
          .then((_) => null),
    );
  }

  /// Puts one of the property's documents in the year's report ([include])
  /// or takes it out (S12-4): `yes` or `no` to its `package.document`
  /// answer.
  void _includeDocument(
    YearReport report,
    ReportDocument document,
    bool include,
  ) => _writeAnswers(
    () => ref
        .read(reportAnswerRepositoryProvider)
        .writeAnswer(
          report.form,
          propertyId: widget.propertyId,
          year: report.year,
          fieldKey: packageDocumentKey(document.id),
          value: include ? answerYes : answerNo,
        )
        .then((_) => null),
  );

  Widget _heading(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );

  /// The year's review (S06-8, S06-9) and "Export CSV".
  List<Widget> _review(BuildContext context, YearReport report) {
    final key = (propertyId: widget.propertyId, year: report.year);
    final pages = ref.watch(yearFormPagesProvider(key));
    final today = ref.watch(todayProvider);
    final filled = report.filledForm;
    // One answer for the advice and "The package" (S06-25 AC5).
    final pdfsGoIn = ref.watch(pdfsGoInProvider);
    final offMap = ref.watch(entriesOffMapProvider(key))?.length ?? 0;
    final advice = reportAdvice(
      report,
      today: today,
      // The form's places, then the evidence sections' (S06-21).
      unprintable: [
        if (pages != null) ...unprintablePlaces(report.form, pages.unprintable),
        ...ref.watch(yearSectionsUnprintableProvider(key)),
      ],
      formPages: pages?.pageCount,
      longAnswers: pages == null ? 0 : longAnswerCount(pages),
      pdfBytes: estimatedPdfBytes(report, pdfsGoIn: pdfsGoIn),
      pdfsGoIn: pdfsGoIn,
      mapImageryMissing:
          ref.watch(mapPageImageryOnPhoneProvider(key)).value == false,
      entriesOffMap: offMap,
    );
    final router = GoRouter.of(context);
    // "Built reports" is at the top once a PDF exists for the year (S08-11
    // A1, QA round 2): not while its list loads (so nothing jumps), nor
    // with none; a failed read still says so there.
    final listed = ref.watch(
      builtReportsProvider((propertyId: widget.propertyId, year: report.year)),
    );
    final showBuilt = listed.hasError || (listed.value?.isNotEmpty ?? false);
    final built = [
      _heading(context, builtReportsTitle),
      BuiltReportsList(
        propertyId: widget.propertyId,
        year: report.year,
        onOpen: _open,
        onShare: (built) => _share(built, report.cover.propertyName),
        onDelete: _delete,
        onMarkFiled: _markFiled,
        onNotFiled: (built) => _writeFiledOn(built, null),
      ),
    ];
    return [
      if (showBuilt) ...built,
      _heading(context, beforeYouBuildTitle),
      ReportAdviceList(
        advice: advice,
        actions: {
          // "Add details" (S10-6): advice, so it only opens the page.
          ?missingDetailsAdvice(filled): (
            label: addDetailsLabel,
            onPressed: () => router.push(
              AppRoutes.missingDetails(widget.propertyId, report.year),
            ),
          ),
          ?entriesOffMapAdvice(offMap): (
            label: choosePlacesLabel,
            onPressed: () => router.push(
              AppRoutes.entriesOffMap(widget.propertyId, report.year),
            ),
          ),
          // Saving needs a boundary (S03-28 AC4).
          if (report.boundary.area != null)
            mapImageryAdvice: (
              label: saveImageryLabel,
              onPressed: () =>
                  router.push(AppRoutes.propertyDetails(widget.propertyId)),
            ),
        },
      ),
      _heading(context, theFormTitle),
      FormReview(
        filled: filled,
        year: report.year,
        pastYear: report.year < today.year,
        signPage: pages == null ? null : signPage(pages, report.form),
        offerFromYear: ref.watch(startFromYearProvider(key)).value,
        openParts: _openParts,
        onPartChanged: (key, open) =>
            open ? _openParts.add(key) : _openParts.remove(key),
        actions: FormReviewActions(
          openItem: (item) => router.push(
            AppRoutes.reportItem(widget.propertyId, report.year, item.key),
          ),
          editPropertyDetails: () =>
              router.push(AppRoutes.propertyDetails(widget.propertyId)),
          keep: (field) => _keep(report, field),
          place: (item, candidate, here) =>
              _place(report, item, candidate, here),
          startFrom: (_) => _copyAnswers(report),
        ),
      ),
      _heading(context, thePackageTitle),
      PackageSection(
        report: report,
        openParts: _openParts,
        onPartChanged: (part, open) =>
            open ? _openParts.add(part) : _openParts.remove(part),
        onOpenPlacePhotos: (place) => router.push(
          AppRoutes.featurePhoto(place.placeId, place.photos.first.id),
        ),
        onDocumentChanged: (document, include) =>
            _includeDocument(report, document, include),
      ),
      const SizedBox(height: 8),
    ];
  }

  /// The screen's bottom bar (S08-11 A1): "Build PDF", filled, with
  /// "Export CSV" beside it; while a build runs, "Building the PDF…" with
  /// "Stop" in its place.
  Widget _actionBar(YearReport report) {
    final pages = ref.watch(
      yearFormPagesProvider((propertyId: widget.propertyId, year: report.year)),
    );
    if (_build != null) {
      final theme = Theme.of(context);
      return Material(
        key: const ValueKey('report-action-bar'),
        color: theme.colorScheme.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(height: 1),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: BuildProgress(onStop: _stopping ? null : _stopBuild),
              ),
            ),
          ],
        ),
      );
    }
    return BottomActionBar(
      key: const ValueKey('report-action-bar'),
      label: buildPdfLabel,
      buttonKey: const ValueKey('build-pdf'),
      onPressed: pages == null ? null : () => _buildPdf(report),
      // At most 128 dp, so "Build PDF" keeps the room at large text; the
      // label wraps instead.
      secondary: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 128),
        child: TextButton(
          key: const ValueKey('export-csv'),
          onPressed: _exporting ? null : () => _exportCsv(report),
          child: const Text(exportCsvLabel, textAlign: TextAlign.center),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final years = ref.watch(propertyYearsProvider(widget.propertyId));
    final property = ref.watch(propertyProvider(widget.propertyId));
    if (years == null) {
      return _frame(
        title: null,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final year = offeredYear(years, _chosen ?? widget.year ?? years.first);
    // "Built reports" leaves the tree when it scrolls out of view; held
    // here, its list stays read while the screen is open, so it is drawn
    // again in its first frame and "Build PDF" below it doesn't jump
    // (S06-22 AC2). Its first read starts with the screen's.
    ref.listen(
      builtReportsProvider((propertyId: widget.propertyId, year: year)),
      (_, _) {},
    );
    final report = ref.watch(
      yearReportProvider((propertyId: widget.propertyId, year: year)),
    );
    final name = property.value?.name;
    final theme = Theme.of(context);
    final Widget body;
    if (report.hasError) {
      body = _Message(
        ref.watch(formDefinitionProvider).hasError
            ? annualReportFormFailedMessage
            : reportLoadFailedMessage,
      );
    } else if (report.value case final loaded?) {
      body = ListView(
        padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
        children: [
          if (name != null)
            Text(
              name,
              key: const ValueKey('report-property-name'),
              style: theme.textTheme.titleMedium,
            ),
          ..._review(context, loaded),
        ],
      );
    } else {
      // Loading; or the property is gone, and the route leaves for Home.
      body = const Center(child: CircularProgressIndicator());
    }
    return _frame(
      title: annualReportTitle(year),
      actions: [
        _YearChoice(
          year: year,
          years: years,
          // A build is for its year: the year stays while it runs.
          enabled: _build == null,
          onChosen: (chosen) => setState(() => _chosen = chosen),
        ),
        if (report.value case final loaded?)
          if (ref
                  .watch(
                    earlierAnswersYearProvider((
                      propertyId: widget.propertyId,
                      year: loaded.year,
                    )),
                  )
                  .value
              case final from?)
            PopupMenuButton<int>(
              key: const ValueKey('report-menu'),
              onSelected: (_) => _copyAnswers(loaded),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: from,
                  child: Text(copyAnswersFromLabel(from)),
                ),
              ],
            ),
      ],
      body: body,
      bottomBar: switch (report) {
        AsyncValue(hasError: false, value: final loaded?) => _actionBar(loaded),
        _ => null,
      },
    );
  }

  Widget _frame({
    required String? title,
    List<Widget> actions = const [],
    required Widget body,
    Widget? bottomBar,
  }) => DiscardGuard(
    session: _session,
    child: Scaffold(
      appBar: AppBar(
        title: title == null ? null : Text(title),
        actions: actions,
      ),
      body: body,
      // Pinned (S08-11 A1).
      bottomNavigationBar: bottomBar,
    ),
  );
}

/// The screen's year choice (S06-7 AC1): the year selector's years for the
/// property, newest first, labeled "Year" as the year button is.
class _YearChoice extends StatelessWidget {
  const _YearChoice({
    required this.year,
    required this.years,
    required this.enabled,
    required this.onChosen,
  });

  final int year;
  final List<int> years;
  final bool enabled;
  final ValueChanged<int> onChosen;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      key: const ValueKey('report-year'),
      tooltip: reportYearLabel,
      enabled: enabled,
      initialValue: year,
      onSelected: onChosen,
      itemBuilder: (_) => [
        for (final y in years) PopupMenuItem(value: y, child: Text('$y')),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.only(left: 12, right: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$year', style: Theme.of(context).textTheme.titleMedium),
              const Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
