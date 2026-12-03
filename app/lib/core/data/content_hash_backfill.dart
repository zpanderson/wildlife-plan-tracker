import '../platform/file_store.dart';
import 'mappers.dart';
import 'repositories/document_repository.dart';
import 'store_lock.dart';

/// Gives documents saved before S03-7 their file's content hash (S03-7
/// AC13, D12, F7). It runs after the database opens, from the start-up
/// tasks after the first frame, never in the migration and never before
/// the first screen (D9, NFR-3).
///
/// Each live document with no hash gets its file's SHA-256 from the file
/// store. A document whose file is missing, can't be read, or whose ids
/// name no file the store can reach is skipped, and the pass goes on; it
/// is tried again on the next start.
class ContentHashBackfill {
  ContentHashBackfill({
    required this.store,
    required this.documents,
    this.lock,
  });

  final FileStore store;
  final DocumentRepository documents;

  /// Held for the whole pass, so a restore never swaps the files or the
  /// database under it (S03-26).
  final StoreLock? lock;

  /// Fills what it can and returns the ids of the documents it filled.
  Future<List<String>> run() => lock?.run(_run) ?? _run();

  Future<List<String>> _run() async {
    final filled = <String>[];
    for (final document in await documents.withoutContentHash()) {
      final key = document.fileKey;
      if (key == null) continue;
      try {
        final hash = await store.sha256Of(key);
        if (hash == null) continue;
        await documents.fillContentHash(document.id, hash);
        filled.add(document.id);
      } on Object {
        // Skipped; tried again on the next start.
      }
    }
    return filled;
  }
}
