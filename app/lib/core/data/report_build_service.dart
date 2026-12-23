/// Building the year's PDF and keeping it (S06-13; RPT-1, RPT-5; reports
/// design 6.8; D12, D51, D53): `ReportService`'s "recording a build".
///
/// A build runs design 6.8's steps:
///
/// 1. The year's inputs are read in one transaction
///    (`ReportService.readInputs`), and the model (`buildYearReport`), the
///    form's pages (`layoutForm`) and the evidence sections
///    (`layoutReport`, S06-12) are worked out: pure and fast.
/// 2. On the main isolate, the photos' and picture documents' report
///    copies are made (`ReportPhotoCopies`, S06-12), "Stop" read before
///    each picture (S06-23); they are deleted when the build ends, however
///    it ends. The attached PDFs' pages are counted
///    (`ReportAttachedPdfs`, S06-15), and the evidence sections are laid
///    out with them, so the index and "Page n of N" count them. The map
///    page's missing tiles are fetched meanwhile (`MapPageImagery`,
///    S13-3), and the map goes on what is on the phone at the end.
/// 3. In a spawned isolate, the renderer writes a temporary file
///    (`RenderRun`): "Stop" and the time limit kill it, and the file it was
///    writing goes. It leaves empty pages for the attached PDFs, and their
///    own pages are then put in those places (S06-15), "Stop" and the time
///    limit read as they go in (S06-24). When they can't be (F7), the file
///    is rendered again with those PDFs listed as "Sent separately", and
///    the build goes on.
/// 4. The file is hashed, moved into the file store under the new row's id
///    (a UUID v4 made before the move), and the `reports` row and its
///    `file_states` row are written in one transaction (D5).
///
/// A build that is stopped or fails before step 4's transaction leaves no
/// row and no file, the temporary one included. Recording (step 4's write)
/// is a step of its own after the render (design 6.11: a Viewer's build
/// will skip it once roles exist).
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../app_version.dart' as app;
import '../catalog/catalog.dart';
import '../catalog/county_directory.dart';
import '../catalog/references.dart';
import '../domain/census/species.dart' show SpeciesCatalog;
import '../domain/details/work_details.dart' show WorkDetails;
import '../domain/report/font_metrics.dart';
import '../domain/report/form_definition.dart';
import '../domain/report/form_layout.dart';
import '../domain/report/form_values.dart';
import '../domain/report/report_layout.dart';
import '../domain/report/report_map.dart';
import '../domain/report/report_properties.dart';
import '../domain/report/year_report.dart';
import '../map/map_page_imagery.dart';
import '../platform/file_store.dart';
import '../platform/plan_file_picker.dart' show PickedFile;
import '../report/render_isolate.dart';
import '../report/report_renderer.dart';
import 'report_attached_pdfs.dart';
import 'report_photo_copies.dart';
import 'report_service.dart';
import 'repositories/report_repository.dart';
import 'store_lock.dart';
import 'write/stamp.dart' show newId;

/// What a build is asked for: property [propertyId]'s report for [year],
/// on [form], measured with [fonts], with [today] the date built (D51).
/// [catalog], [counties], [species] and [references] only name things,
/// as on the review.
final class ReportBuildRequest {
  const ReportBuildRequest({
    required this.propertyId,
    required this.year,
    required this.form,
    required this.fonts,
    required this.today,
    this.catalog,
    this.counties,
    this.species,
    this.references,
    this.workDetails,
  });

  final String propertyId;
  final int year;
  final FormDefinition form;
  final FormFonts fonts;

  /// Today's local calendar date.
  final DateTime today;
  final Catalog? catalog;
  final CountyDirectory? counties;

  /// The species file, which names the census section's species (S07-13).
  final SpeciesCatalog? species;

  /// The references the census advice cites (S07-13 AC9).
  final References? references;

  /// The questions file, which reads what entries say about their jobs
  /// (S10-3).
  final WorkDetails? workDetails;
}

/// How a build ended.
sealed class ReportBuildOutcome {
  const ReportBuildOutcome();
}

/// The PDF is kept: [report] is its new row.
final class ReportBuilt extends ReportBuildOutcome {
  const ReportBuilt(this.report);

  final StoredReport report;

  int get pageCount => report.row.pageCount;
  int get sizeBytes => report.row.sizeBytes;
}

/// "Stop" ended it: no row and no file.
final class ReportBuildStopped extends ReportBuildOutcome {
  const ReportBuildStopped();
}

/// It failed, or the time limit ended it ([timedOut]): no row and no file.
final class ReportBuildFailed extends ReportBuildOutcome {
  const ReportBuildFailed({
    required this.timedOut,
    this.error,
    this.stackTrace,
    this.step,
  });

  final bool timedOut;

  /// What went wrong. The screen shows it only in "Details", made safe to
  /// share (D07-7, `buildFailureDetails`).
  final Object? error;

  /// Where it went wrong, when known: the stack trace's text.
  final String? stackTrace;

  /// The step the build was at, when known.
  final ReportBuildStep? step;
}

/// A build's steps (design 6.8), named in a failure's details (D07-7).
enum ReportBuildStep {
  /// Step 1: reading the inputs and laying out the pages.
  layout,

  /// Reading the bundled fonts and logo.
  assets,

  /// Step 2: the photos' and picture documents' report copies.
  copies,

  /// Step 2: counting the attached PDFs' pages.
  attachedPdfs,

  /// Step 2: the map page's tiles.
  mapImagery,

  /// Step 3: the render, in its own isolate.
  render,

  /// Putting the attached PDFs' pages in.
  insertPages,

  /// Step 4: hashing, moving into the store and recording.
  keep,
}

/// One build, running.
abstract interface class ReportBuild {
  /// "Stop": ends the build and keeps nothing, unless it is already
  /// writing its row. Does nothing once it has ended.
  void stop();

  /// How it ended. It never completes with an error.
  Future<ReportBuildOutcome> get outcome;
}

/// Starts builds. The report screen reads it through a provider; widget
/// tests use a fake.
abstract interface class ReportBuilder {
  ReportBuild start(ReportBuildRequest request);
}

/// The sections a build's file holds, in order (`reports.sections`): the
/// form, then the evidence sections [layout] laid out (O68: every report
/// prints the form first).
List<ReportSection> printedSections(ReportLayout layout) => layout.index;

/// Makes a build's report copies of [report]'s pictures, for the property
/// [propertyId] (`ReportPhotoCopies.make`, S06-12). [stopped] is read
/// before each picture; once it is true no other copy is started and the
/// copies made so far are returned (S06-23).
typedef ReportCopiesMaker = Future<ReportCopies> Function(
  YearReport report, {
  required String propertyId,
  bool Function()? stopped,
});

/// Gets the map page's tiles (`MapPageImagery.tilesFor`, S13-3), giving up
/// once [stopped] completes.
typedef MapTilesGetter = Future<MapPageTiles?> Function(
  ReportMap map, {
  Future<void>? stopped,
});

/// [ReportBuilder] on the database, the file store and the renderer.
class ReportBuildService implements ReportBuilder {
  ReportBuildService({
    required this.inputs,
    required this.reports,
    required this.store,
    required this.renderer,
    required this.workFolder,
    required this.readAsset,
    this.copies,
    this.attachedPdfs,
    this.mapTiles,
    this.lock,
    this.appVersion = app.appVersion,
    this.timeLimit = renderTimeLimit,
  });

  /// Reads the year's inputs (step 1).
  final ReportService inputs;

  /// Records the build (step 4).
  final ReportRepository reports;
  final FileStore store;
  final ReportRenderer renderer;

  /// Where the renderer writes its temporary file: a folder of the app's
  /// cache, made when missing.
  final Future<Directory> Function() workFolder;

  /// Reads a bundled asset's bytes (the fonts and the logo), by its path.
  final Future<Uint8List> Function(String asset) readAsset;

  /// Makes the report copies of the photos and picture documents (step 2;
  /// `ReportPhotoCopies.make`). Null makes none: each prints as an empty
  /// frame.
  final ReportCopiesMaker? copies;

  /// Counts the attached PDFs' pages and puts them in (step 2 and after
  /// step 3; S06-15). Null puts none in: each is listed as "Sent
  /// separately".
  final ReportAttachedPdfs? attachedPdfs;

  /// Gets the map page's tiles (step 2; S13-3). Null draws the map on a
  /// plain ground.
  final MapTilesGetter? mapTiles;

  /// Held while the file moves into the store and its rows are written, so
  /// a restore never swaps the store's files in between (S03-26).
  final StoreLock? lock;

  /// The app's version the row records (`appVersion`).
  final String appVersion;

  /// How long the render may take before it is ended as failed.
  final Duration timeLimit;

  @override
  ReportBuild start(ReportBuildRequest request) {
    final build = _Build();
    unawaited(
      _run(request, build).then(
        build._end,
        onError: (Object error, StackTrace stack) => build._end(
          ReportBuildFailed(
            timedOut: false,
            error: error,
            stackTrace: '$stack',
            step: build._step,
          ),
        ),
      ),
    );
    return build;
  }

  Future<ReportBuildOutcome> _run(
    ReportBuildRequest request,
    _Build build,
  ) async {
    // Step 1: the inputs in one transaction, then the pure steps.
    build._step = ReportBuildStep.layout;
    final read = await inputs.readInputs(
      request.propertyId,
      request.year,
      form: request.form,
      catalog: request.catalog,
      counties: request.counties,
      species: request.species,
      references: request.references,
      workDetails: request.workDetails,
    );
    if (read == null) {
      return ReportBuildFailed(
        timedOut: false,
        error: StateError('No property ${request.propertyId}'),
        step: ReportBuildStep.layout,
      );
    }
    final report = buildYearReport(
      read,
      year: request.year,
      today: request.today,
    );
    final pages = layoutForm(
      report.form,
      report.filledForm.printedValues,
      request.fonts,
    );
    MapPageTiles? mapPage;
    ReportLayout sectionsWith(Map<String, AttachedPdfFile> attached) =>
        layoutReport(
          report,
          form: pages,
          fonts: request.fonts,
          appVersion: appVersion,
          attachedPdfs: {
            for (final file in attached.values) file.documentId: file.pageCount,
          },
          mapImagery: mapPage?.imagery,
        );
    build._step = ReportBuildStep.assets;
    final fonts = {
      for (final file in FormFontFile.values) file: await readAsset(file.asset),
    };
    final logo = switch (report.form.logo) {
      final logo? => await readAsset(logo.asset),
      null => null,
    };
    if (build._stopped) return const ReportBuildStopped();

    // Step 2: the report copies, on this isolate; gone when the build ends.
    // "Stop" is read before each picture (S06-23). Then the attached PDFs'
    // pages, counted (never throws). The map's tiles come in meanwhile.
    final gettingMap = switch (report.map) {
      final map? => mapTiles?.call(map, stopped: build._whenStopped.future),
      null => null,
    };
    build._step = ReportBuildStep.copies;
    final made = await copies?.call(
      report,
      propertyId: request.propertyId,
      stopped: () => build._stopped,
    );
    try {
      if (build._stopped) return const ReportBuildStopped();
      build._step = ReportBuildStep.attachedPdfs;
      final attached =
          await attachedPdfs?.read(report, propertyId: request.propertyId) ??
          const <String, AttachedPdfFile>{};
      if (build._stopped) return const ReportBuildStopped();
      build._step = ReportBuildStep.mapImagery;
      mapPage = await gettingMap;
      if (build._stopped) return const ReportBuildStopped();
      build._step = ReportBuildStep.layout;
      final sections = sectionsWith(const {});
      RenderJob jobWith(Map<String, AttachedPdfFile> attached) => RenderJob(
        form: pages,
        fonts: fonts,
        logo: logo,
        properties: reportProperties(
          year: request.year,
          propertyName: report.cover.propertyName,
          form: report.form,
          appVersion: appVersion,
        ),
        sections: attached.isEmpty ? sections : sectionsWith(attached),
        images: made?.images ?? ReportImages.none,
        mapTiles: mapPage?.bytes ?? const {},
      );
      return await _render(
        request,
        build,
        jobWith(attached),
        (
          id: newId(),
          planVersionId: report.cover.planVersion?.id,
          formRevision: report.form.revision,
          sections: [for (final s in printedSections(sections)) s.name],
        ),
        attached: attached,
        withoutAttached: () => jobWith(const {}),
      );
    } finally {
      await made?.delete();
    }
  }

  /// Steps 3 and 4: renders [job] to a temporary file named by [planned]'s
  /// id, puts the [attached] PDFs' pages in the places it left for them,
  /// then hashes it, moves it into the store and records it with
  /// [planned]'s plan version, form revision and sections, and its pages,
  /// size and hash. When the attached pages can't be put in, it renders
  /// [withoutAttached]'s job instead (F7). The temporary file goes in
  /// every case.
  Future<ReportBuildOutcome> _render(
    ReportBuildRequest request,
    _Build build,
    RenderJob job,
    ({
      String id,
      String? planVersionId,
      String formRevision,
      List<String> sections,
    })
    planned, {
    Map<String, AttachedPdfFile> attached = const {},
    RenderJob Function()? withoutAttached,
  }) async {
    final id = planned.id;
    final folder = await workFolder();
    await folder.create(recursive: true);
    final temp = File(p.join(folder.path, '$id.pdf'));
    // The rendered file with the attached PDFs' pages put in.
    final withPages = File(p.join(folder.path, '$id.pages.pdf'));
    try {
      if (build._stopped) return const ReportBuildStopped();
      build._step = ReportBuildStep.render;
      final run = await RenderRun.start(
        renderer,
        job,
        temp.path,
        timeLimit: timeLimit,
      );
      build._attach(run);
      final rendered = await run.outcome;
      final RenderedReport done;
      switch (rendered) {
        case RenderStopped():
          return const ReportBuildStopped();
        case RenderFailed(:final timedOut, :final error, :final stackTrace):
          return ReportBuildFailed(
            timedOut: timedOut,
            error: error,
            stackTrace: stackTrace,
            step: ReportBuildStep.render,
          );
        case RenderDone(:final report):
          done = report;
      }
      if (build._stopped) return const ReportBuildStopped();

      // The attached PDFs' pages, in the places the render left for them.
      if (done.attached.isNotEmpty) {
        build._step = ReportBuildStep.insertPages;
        final put =
            await attachedPdfs?.insert(
              source: temp.path,
              target: withPages.path,
              places: done.attached,
              files: attached,
              timeLimit: timeLimit,
              stopped: () => build._stopped,
            ) ??
            false;
        if (build._stopped) return const ReportBuildStopped();
        if (put) {
          await withPages.rename(temp.path);
        } else if (withoutAttached != null) {
          // F7: rendered again, with the PDFs listed as "Sent separately".
          await _deleteQuietly(temp);
          return await _render(request, build, withoutAttached(), planned);
        } else {
          return ReportBuildFailed(
            timedOut: false,
            error: StateError("The attached PDFs' pages weren't put in"),
            step: ReportBuildStep.insertPages,
          );
        }
      }

      // Step 4: hash, move into the store, and record, the rows in one
      // transaction.
      build._step = ReportBuildStep.keep;
      final hash = await _sha256Of(temp.path);
      if (build._stopped) return const ReportBuildStopped();
      Future<ReportBuildOutcome> keep() => _keep(
        build,
        temp,
        propertyId: request.propertyId,
        id: id,
        fields: (size) => BuiltReportFields(
          id: id,
          propertyId: request.propertyId,
          year: request.year,
          planVersionId: planned.planVersionId,
          appVersion: appVersion,
          formRevision: planned.formRevision,
          sections: planned.sections,
          pageCount: done.pageCount,
          sizeBytes: size,
          contentHash: hash,
        ),
      );
      return await (lock?.run(keep) ?? keep());
    } finally {
      await _deleteQuietly(temp);
      await _deleteQuietly(withPages);
    }
  }

  /// Moves [temp] into the store as built report [id]'s file and records
  /// it with [fields] of the stored file's size. A file moved and then not
  /// recorded (stopped meanwhile, or the write failed) is deleted.
  Future<ReportBuildOutcome> _keep(
    _Build build,
    File temp, {
    required String propertyId,
    required String id,
    required BuiltReportFields Function(int sizeBytes) fields,
  }) async {
    if (build._stopped) return const ReportBuildStopped();
    final key = FileKey(
      kind: FileKind.report,
      propertyId: propertyId,
      rowId: id,
      extension: 'pdf',
    );
    final size = await store.save(
      key,
      PickedFile(
        name: '$id.pdf',
        sizeBytes: await temp.length(),
        openRead: temp.openRead,
      ),
    );
    try {
      if (build._stopped) {
        await store.delete(key);
        return const ReportBuildStopped();
      }
      // From here the build is kept, whatever "Stop" says.
      build._recording = true;
      return ReportBuilt(await reports.recordBuild(fields(size)));
    } on Object {
      await _quietly(() => store.delete(key));
      rethrow;
    }
  }
}

final class _Build implements ReportBuild {
  final _outcome = Completer<ReportBuildOutcome>();
  RenderRun? _run;
  var _stopped = false;

  /// Completes when "Stop" ends it.
  final _whenStopped = Completer<void>();

  /// The rows are being written: "Stop" comes too late.
  var _recording = false;

  /// The step the build is at, for a failure's details.
  ReportBuildStep? _step;

  @override
  Future<ReportBuildOutcome> get outcome => _outcome.future;

  @override
  void stop() {
    if (_stopped || _recording || _outcome.isCompleted) return;
    _stopped = true;
    _whenStopped.complete();
    _run?.stop();
  }

  void _attach(RenderRun run) {
    _run = run;
    if (_stopped) run.stop();
  }

  void _end(ReportBuildOutcome outcome) {
    if (!_outcome.isCompleted) _outcome.complete(outcome);
  }
}

/// The SHA-256 of the file at [path], read off the main isolate a chunk at
/// a time. A function of its own, so the isolate is sent the path alone.
Future<String> _sha256Of(String path) => Isolate.run(() => fileSha256(path));

Future<void> _deleteQuietly(File file) => _quietly(() async {
  if (await file.exists()) await file.delete();
});

Future<void> _quietly(Future<void> Function() action) async {
  try {
    await action();
  } on Object {
    // Left for the cache's own cleanup.
  }
}
