import '../domain/document_kind.dart';
import '../domain/stored_files.dart';
import '../platform/file_store.dart';
import 'mappers.dart';
import 'repositories/document_repository.dart';
import 'repositories/photo_repository.dart';
import 'repositories/plan_document_repository.dart';
import 'repositories/report_repository.dart';
import 'repositories/stamped_repository.dart';
import 'store_lock.dart';

/// The start-up sweep of stored files (S03-23 AC3, F7; S03-15 AC10). It
/// runs after the first frame and never delays start-up (NFR-3).
///
/// A file under the store's folders is deleted when:
/// - no row names it, deleted or not, and it is older than a day; or
/// - it is a plan file whose `documents` row is deleted and linked by no
///   version, catching a copy that the after-commit delete missed; or
/// - it is a photo's original or display copy, a receipt's or property
///   document's file, or a built report's PDF, and its row was deleted
///   more than 30 days ago (Q63; S03-15 AC10, S03-18 AC12, S06-1 AC7).
///   The row stays.
///
/// Nothing else is: a deleted row keeps its file (Q63), apart from those.
///
/// A row names its file by its stem, whatever the extension, so a file of
/// a type this version doesn't know is kept with its row (observations 196
/// and 231, D16, O15).
///
/// After deleting, each photo's, document's and built report's
/// `file_states` row is brought in line with the files actually there, so a database restored from
/// another phone or a backup never claims a file this phone doesn't have
/// (S03-15 AC10; S03-18 AC12 with observation 230).
class FileSweep {
  FileSweep({
    required this.store,
    required this.documents,
    required this.planDocuments,
    required this.clock,
    this.lock,
    PhotoFileStates? photoFiles,
    ReportFileStates? reportFiles,
  }) : photoFiles = photoFiles ?? PhotoFileStates(documents.db),
       reportFiles = reportFiles ?? ReportFileStates(documents.db);

  final FileStore store;
  final DocumentRepository documents;
  final PlanDocumentRepository planDocuments;
  final Clock clock;

  /// The photo rows and their `file_states` rows; by default on the
  /// documents' database.
  final PhotoFileStates photoFiles;

  /// The built reports' rows and their `file_states` rows (S06-1); by
  /// default on the documents' database.
  final ReportFileStates reportFiles;

  /// Held for the whole sweep, so a restore never unpacks or swaps files
  /// while it runs (S03-26).
  final StoreLock? lock;

  /// Sweeps once and returns the paths deleted.
  Future<List<String>> run() => lock?.run(_run) ?? _run();

  Future<List<String>> _run() async {
    final rule = await this.rule();
    // The files kept, as listed: an original of a type this version
    // doesn't know is found by its stem (observation 196).
    final kept = <String>{};
    final deleted = await store.sweep((file) {
      final removes = rule.removes(file.relativePath, file.modified);
      if (!removes) kept.add(file.relativePath);
      return removes;
    });
    await _reconcilePhotoStates(kept);
    await _reconcileDocumentStates(kept);
    await _reconcileReportStates(kept);
    return deleted;
  }

  /// What a sweep now would delete, from the rows as they are.
  Future<FileSweepRule> rule() async {
    final now = clock();
    final rows = await documents.allIncludingDeleted();
    final linked = await planDocuments.linkedDocumentIds();
    final named = <String>{};
    final released = <String>{};
    final namedStems = <String>{};
    final releasedStems = <String>{};
    for (final row in rows) {
      final path = row.fileKey?.relativePath;
      final deletedAt = row.deletedAt;
      // A plan file keeps S02-5's rule; a receipt or property document is
      // released 30 days after its delete, like a photo (S03-18 AC12).
      final isReleased = row.kind == DocumentKind.planSource
          ? deletedAt != null && !linked.contains(row.id)
          : deletedAt != null && isPastRetention(deletedAt, now);
      if (path != null) (isReleased ? released : named).add(path);
      // The row's file whatever its extension, so one of a type a newer
      // version knows is kept with its row (observation 231, D16, O15).
      final stem = documentStem(row.propertyId, row.id);
      if (stem != null) (isReleased ? releasedStems : namedStems).add(stem);
    }
    for (final photo in await photoFiles.allIncludingDeleted()) {
      final deletedAt = photo.deletedAt;
      final isReleased = deletedAt != null && isPastRetention(deletedAt, now);
      for (final key in [photo.originalKey, photo.displayKey]) {
        if (key == null) continue;
        (isReleased ? released : named).add(key.relativePath);
      }
      // The original whatever its extension, so one of a type a newer
      // version knows is kept with its row (observation 196, D16, O15).
      final stem = photoOriginalStem(photo.propertyId, photo.id);
      if (stem != null) (isReleased ? releasedStems : namedStems).add(stem);
    }
    // A built report's PDF is kept while its row is live, and for 30 days
    // after its delete, like a photo (S06-1 AC7).
    for (final report in await reportFiles.allIncludingDeleted()) {
      final deletedAt = report.deletedAt;
      final isReleased = deletedAt != null && isPastRetention(deletedAt, now);
      final path = report.fileKey?.relativePath;
      if (path != null) (isReleased ? released : named).add(path);
      final stem = reportStem(report.propertyId, report.id);
      if (stem != null) (isReleased ? releasedStems : namedStems).add(stem);
    }
    return FileSweepRule(
      named: named,
      released: released,
      now: now,
      namedStems: namedStems,
      releasedStems: releasedStems,
    );
  }

  /// Brings each photo's `file_states` row in line with [kept], the files
  /// the sweep listed and left.
  Future<void> _reconcilePhotoStates(Set<String> kept) async {
    final states = await photoFiles.photoStates();
    if (states.isEmpty) return;
    final keptStems = {for (final path in kept) ?pathStem(path)};
    final now = clock();
    for (final photo in await photoFiles.allIncludingDeleted()) {
      final state = states[photo.id];
      if (state == null) continue;
      try {
        final stem = photoOriginalStem(photo.propertyId, photo.id);
        final display = photo.displayKey;
        final hasOriginal = stem != null && keptStems.contains(stem);
        final displaySize =
            display != null && kept.contains(display.relativePath)
            ? await (await store.open(display)).length()
            : null;
        await photoFiles.reconcile(
          state,
          hasOriginal: hasOriginal,
          displaySizeBytes: displaySize,
          at: now,
        );
      } on Object {
        // Left as it is until the next start.
      }
    }
  }

  /// Brings each receipt's and document's `file_states` row in line with
  /// [kept], as [_reconcilePhotoStates] does for photos (observation 230):
  /// once the sweep has deleted a file, or a restored database names one
  /// this phone never had, its row says the phone has no original and
  /// nothing to upload. Documents have no display copy.
  Future<void> _reconcileDocumentStates(Set<String> kept) async {
    final states = await photoFiles.documentStates();
    if (states.isEmpty) return;
    final keptStems = {for (final path in kept) ?pathStem(path)};
    final now = clock();
    for (final row in await documents.allIncludingDeleted()) {
      final state = states[row.id];
      if (state == null) continue;
      try {
        final stem = documentStem(row.propertyId, row.id);
        await photoFiles.reconcile(
          state,
          hasOriginal: stem != null && keptStems.contains(stem),
          displaySizeBytes: null,
          at: now,
        );
      } on Object {
        // Left as it is until the next start.
      }
    }
  }

  /// Brings each built report's `file_states` row in line with [kept], as
  /// [_reconcileDocumentStates] does for documents (S06-1). Reports have no
  /// display copy.
  Future<void> _reconcileReportStates(Set<String> kept) async {
    final states = await reportFiles.states();
    if (states.isEmpty) return;
    final keptStems = {for (final path in kept) ?pathStem(path)};
    final now = clock();
    for (final report in await reportFiles.allIncludingDeleted()) {
      final state = states[report.id];
      if (state == null) continue;
      try {
        final stem = reportStem(report.propertyId, report.id);
        await photoFiles.reconcile(
          state,
          hasOriginal: stem != null && keptStems.contains(stem),
          displaySizeBytes: null,
          at: now,
        );
      } on Object {
        // Left as it is until the next start.
      }
    }
  }
}
