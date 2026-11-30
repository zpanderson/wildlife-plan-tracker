import '../domain/document_kind.dart';
import '../domain/stored_files.dart';
import '../platform/file_store.dart';
import 'mappers.dart';
import 'repositories/document_repository.dart';
import 'repositories/plan_document_repository.dart';
import 'repositories/stamped_repository.dart';
import 'store_lock.dart';

/// The start-up sweep of stored files (S03-23 AC3, F7). It runs after the
/// first frame and never delays start-up (NFR-3).
///
/// A file under the store's folders is deleted when:
/// - no row names it, deleted or not, and it is older than a day; or
/// - it is a plan file whose `documents` row is deleted and linked by no
///   version, catching a copy that the after-commit delete missed.
///
/// Nothing else is: a deleted row keeps its file (Q63), apart from those
/// plan files. S03-15 and S03-18 add the 30-day rule for photos, receipts
/// and documents here.
class FileSweep {
  FileSweep({
    required this.store,
    required this.documents,
    required this.planDocuments,
    required this.clock,
    this.lock,
  });

  final FileStore store;
  final DocumentRepository documents;
  final PlanDocumentRepository planDocuments;
  final Clock clock;

  /// Held for the whole sweep, so a restore never unpacks or swaps files
  /// while it runs (S03-26).
  final StoreLock? lock;

  /// Sweeps once and returns the paths deleted.
  Future<List<String>> run() => lock?.run(_run) ?? _run();

  Future<List<String>> _run() async {
    final rule = await this.rule();
    return store.sweep(
      (file) => rule.removes(file.relativePath, file.modified),
    );
  }

  /// What a sweep now would delete, from the rows as they are.
  Future<FileSweepRule> rule() async {
    final now = clock();
    final rows = await documents.allIncludingDeleted();
    final linked = await planDocuments.linkedDocumentIds();
    final named = <String>{};
    final released = <String>{};
    for (final row in rows) {
      final path = row.fileKey?.relativePath;
      if (path == null) continue;
      final isReleased =
          row.kind == DocumentKind.planSource &&
          row.deletedAt != null &&
          !linked.contains(row.id);
      (isReleased ? released : named).add(path);
    }
    return FileSweepRule(named: named, released: released, now: now);
  }
}
