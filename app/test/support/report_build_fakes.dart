// Builds of the year's PDF for S06-13's tests: renderers that write a
// small file in the isolate `RenderRun` spawns (or wait, or fail), the
// build service on a test's database, store and folders, and fakes of the
// builder and the share copier for the report screen's widget tests.
//
// Imports only `lib/` and packages (T2).
import 'dart:async';
import 'dart:convert' show utf8;
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/report_attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/data/report_build_service.dart';
import 'package:wildlife_plan_tracker/core/data/report_photo_copies.dart';
import 'package:wildlife_plan_tracker/core/data/report_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_answer_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_repository.dart';
import 'package:wildlife_plan_tracker/core/data/store_lock.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/report_share_copy.dart';
import 'package:wildlife_plan_tracker/core/report/render_isolate.dart';
import 'package:wildlife_plan_tracker/core/report/report_renderer.dart';

import 'forms/form_fonts.dart';
import 'test_app.dart';

/// Writes a small file: "%PDF-1.7", then the isolate it runs in, the path
/// it was given, the job's form page count, its title, its sections'
/// index, and each report copy's path with whether it was there, a line
/// each. Its page count is the form's.
final class WritingRenderer implements ReportRenderer {
  const WritingRenderer();

  @override
  Future<RenderedReport> render(RenderJob job, String path) async {
    final bytes = utf8.encode(
      '%PDF-1.7\n${Isolate.current.debugName}\n$path\n'
      '${job.form.pageCount}\n${job.properties.title}\n'
      '${job.sections?.index.map((s) => s.name).join(',')}\n'
      '${[for (final copy in job.images.all) '${copy.path} ${File(copy.path).existsSync()}'].join(';')}\n',
    );
    File(path).writeAsBytesSync(bytes);
    return RenderedReport(pageCount: job.form.pageCount, bytes: bytes.length);
  }
}

/// Writes part of a file, then waits an hour.
final class WaitingRenderer implements ReportRenderer {
  const WaitingRenderer();

  @override
  Future<RenderedReport> render(RenderJob job, String path) async {
    File(path).writeAsStringSync('%PDF-1.7 half');
    await Future<void>.delayed(const Duration(hours: 1));
    return const RenderedReport(pageCount: 1, bytes: 1);
  }
}

/// Writes part of a file, then throws.
final class ThrowingRenderer implements ReportRenderer {
  const ThrowingRenderer();

  @override
  Future<RenderedReport> render(RenderJob job, String path) async {
    File(path).writeAsStringSync('%PDF-1.7 half');
    throw StateError('The fake renderer failed');
  }
}

/// The year's PDF build for [propertyId] and [year] on the bundled form
/// and fonts, built on [today] (Mar 14, 2026, a local date, by default).
ReportBuildRequest reportBuildRequest(
  String propertyId, {
  int year = 2026,
  DateTime? today,
}) => ReportBuildRequest(
  propertyId: propertyId,
  year: year,
  form: bundledForm(),
  fonts: bundledFormFonts(),
  today: today ?? DateTime.utc(2026, 3, 14),
);

/// The build service on [db], with [store], writing its temporary files
/// in [work] and reading the bundled assets from disk (tests run from
/// app/); the rows stamped by [clock] as `local:test-user`, and the app at
/// version 0.6.0+7.
ReportBuildService testReportBuildService(
  AppDatabase db, {
  required FileStore store,
  required Directory work,
  ReportRenderer renderer = const WritingRenderer(),
  required Clock clock,
  Duration timeLimit = renderTimeLimit,
  StoreLock? lock,
  ReportRepository? reports,
  ReportCopiesMaker? copies,
  ReportAttachedPdfs? attachedPdfs,
  MapTilesGetter? mapTiles,
}) {
  Future<String> user() async => 'local:test-user';
  return ReportBuildService(
    inputs: ReportService(
      db: db,
      answers: ReportAnswerRepository(db, clock: clock, currentUserId: user),
    ),
    reports: reports ?? ReportRepository(db, clock: clock, currentUserId: user),
    store: store,
    renderer: renderer,
    workFolder: () async => work,
    readAsset: (asset) => File(asset).readAsBytes(),
    copies: copies,
    attachedPdfs: attachedPdfs,
    mapTiles: mapTiles,
    lock: lock,
    appVersion: '0.6.0+7',
    timeLimit: timeLimit,
  );
}

/// The files under [dir], by path relative to it, `/`-separated.
List<String> filesUnder(Directory dir) {
  if (!dir.existsSync()) return const [];
  return [
    for (final entity in dir.listSync(recursive: true))
      if (entity is File)
        p.posix.joinAll(p.split(p.relative(entity.path, from: dir.path))),
  ]..sort();
}

/// A build the test ends with [end]. "Stop" is counted, and ends it as
/// stopped when [endsOnStop].
class FakeReportBuild implements ReportBuild {
  FakeReportBuild({this.endsOnStop = true});

  final bool endsOnStop;
  final _outcome = Completer<ReportBuildOutcome>();
  var stops = 0;

  bool get ended => _outcome.isCompleted;

  void end(ReportBuildOutcome outcome) {
    if (!_outcome.isCompleted) _outcome.complete(outcome);
  }

  @override
  void stop() {
    stops++;
    if (endsOnStop) end(const ReportBuildStopped());
  }

  @override
  Future<ReportBuildOutcome> get outcome => _outcome.future;
}

/// A [ReportBuilder] that records each request and gives a
/// [FakeReportBuild] the test ends.
class FakeReportBuilder implements ReportBuilder {
  final requests = <ReportBuildRequest>[];
  final builds = <FakeReportBuild>[];

  /// Whether the next builds end as stopped when "Stop" is tapped.
  var endsOnStop = true;

  FakeReportBuild get last => builds.last;

  @override
  ReportBuild start(ReportBuildRequest request) {
    requests.add(request);
    final build = FakeReportBuild(endsOnStop: endsOnStop);
    builds.add(build);
    return build;
  }
}

/// A [ReportShareCopier] that records each copy and gives a file in
/// "/cache"; it throws [failWith] when that is set.
class FakeReportShareCopier implements ReportShareCopier {
  final copies = <({String source, String fileName})>[];
  Object? failWith;

  @override
  Future<File> copy(File source, String fileName) async {
    copies.add((source: source.path, fileName: fileName));
    if (failWith case final error?) throw error;
    return File('/cache/$fileName');
  }
}

/// Records a build of [propertyId]'s [year] on [app]'s database, as the
/// build service would after its render, stamped by [app]'s clock; the
/// fake store holds its file unless [onPhone] is false.
Future<StoredReport> recordTestBuild(
  TestApp app,
  String propertyId, {
  int year = 2026,
  String? planVersionId,
  String appVersion = '0.6.0+7',
  int pages = 38,
  int bytes = 4200000,
  bool onPhone = true,
}) {
  final id = newId();
  final key = FileKey(
    kind: FileKind.report,
    propertyId: propertyId,
    rowId: id,
    extension: 'pdf',
  );
  if (onPhone) app.store.files[key.relativePath] = bytes;
  return ReportRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => 'local:test-user',
  ).recordBuild(
    BuiltReportFields(
      id: id,
      propertyId: propertyId,
      year: year,
      planVersionId: planVersionId,
      appVersion: appVersion,
      formRevision: '07/08',
      sections: const ['form'],
      pageCount: pages,
      sizeBytes: bytes,
      contentHash: 'ab' * 32,
    ),
  );
}

/// A [ReportCopiesMaker] that makes one photo copy (a small file) in a new
/// folder under [cache] for each build, and records each folder.
class FolderCopies {
  FolderCopies(this.cache);

  final Directory cache;
  final folders = <Directory>[];

  Future<ReportCopies> call(
    YearReport report, {
    required String propertyId,
    bool Function()? stopped,
  }) async {
    final folder = Directory(
      p.join(cache.path, 'report_copies', 'build_${folders.length}'),
    )..createSync(recursive: true);
    folders.add(folder);
    final file = File(p.join(folder.path, 'photo_p1.jpg'))
      ..writeAsBytesSync(List.filled(10, 1));
    return ReportCopies(
      folder,
      ReportImages(
        photos: {
          'p1': ReportImageCopy(
            path: file.path,
            width: 4,
            height: 3,
            bytes: 10,
          ),
        },
      ),
    );
  }
}
