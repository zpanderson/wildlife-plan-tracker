import 'package:drift/drift.dart';

import '../../domain/document_kind.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// Rows for files kept with a property. Copying and deleting the files
/// themselves is the file store's job (S01-8, S03-23).
class DocumentRepository extends StampedRepository {
  DocumentRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  /// Stores a document row and returns it. Pass [id] when the file is copied
  /// to a path named after the id before the row is saved.
  Future<Document> add({
    String? id,
    required String propertyId,
    required DocumentKind kind,
    required String fileName,
    required String localPath,
    String? mimeType,
    int? sizeBytes,
    String? contentHash,
  }) async {
    final s = await stamp();
    return writer.insert(
      db.documents,
      DocumentsCompanion(
        id: id == null ? const Value.absent() : Value(id),
        propertyId: Value(propertyId),
        kind: Value(kind),
        fileName: Value(fileName),
        localPath: Value(localPath),
        mimeType: Value(mimeType),
        sizeBytes: Value(sizeBytes),
        contentHash: Value(contentHash),
      ),
      s,
    );
  }

  /// Gives document [id], saved before it had one, its file's content hash
  /// (S03-7 AC13, D12). The hash is set once: the row isn't stamped, and a
  /// row that already has one keeps it (`RowWriter.fillSetOnce`).
  Future<void> fillContentHash(String id, String contentHash) =>
      writer.fillSetOnce(
        db.documents,
        id,
        DocumentsCompanion(contentHash: Value(contentHash)),
      );

  /// The live documents with no content hash yet, oldest first (AC13).
  Future<List<Document>> withoutContentHash() =>
      (db.select(db.documents)
            ..where((d) => d.contentHash.isNull() & d.deletedAt.isNull())
            ..orderBy([
              (d) => OrderingTerm.asc(d.createdAt),
              (d) => OrderingTerm.asc(d.id),
            ]))
          .get();

  SimpleSelectStatement<$DocumentsTable, Document> _byId(String id) =>
      db.select(db.documents)
        ..where((d) => d.id.equals(id) & d.deletedAt.isNull());

  /// The document [id], or null when there is none or it is deleted.
  Future<Document?> getById(String id) => _byId(id).getSingleOrNull();

  /// The document [id], emitted again whenever it changes.
  Stream<Document?> watchById(String id) => _byId(id).watchSingleOrNull();

  /// The property's documents, oldest first.
  Stream<List<Document>> watchForProperty(String propertyId) =>
      (db.select(db.documents)
            ..where(
              (d) => d.propertyId.equals(propertyId) & d.deletedAt.isNull(),
            )
            ..orderBy([
              (d) => OrderingTerm.asc(d.createdAt),
              (d) => OrderingTerm.asc(d.id),
            ]))
          .watch();

  /// Every document row, deleted or not (S03-23's sweep).
  Future<List<Document>> allIncludingDeleted() => db.select(db.documents).get();

  /// Marks the document [id] deleted. The row stays, for sync.
  Future<void> softDelete(String id) async {
    final s = await stamp();
    await writer.softDelete(db.documents, id, s);
  }
}
