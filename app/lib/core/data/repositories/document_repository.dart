import 'package:drift/drift.dart';

import '../../domain/attachments.dart';
import '../../domain/document_kind.dart';
import '../../domain/stored_files.dart';
import '../../domain/write_refusal.dart';
import '../attachment_service.dart';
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

  // Receipts and documents on entries and the property (S03-18).

  /// Stores [prepared] receipts or documents of [propertyId], on the entry
  /// [entryId] when given, else on the property, with each one's local
  /// `file_states` row (kind `document`), in one transaction that joins the
  /// caller's (S03-18 AC2, AC11). Returns the rows in order.
  ///
  /// Throws, writing nothing, a [WriteRefused] with the reason `limit`
  /// when the entry would pass [maxEntryDocuments] or the property
  /// [maxPropertyDocuments] (Q61, S05-21 AC2), and an [ArgumentError] when
  /// a document was copied for another property or the entry doesn't exist
  /// or belongs to another property. A deleted entry doesn't stop it (O18,
  /// Q110).
  Future<List<Document>> addAttached(
    List<PreparedDocument> prepared, {
    required String propertyId,
    String? entryId,
  }) async {
    if (prepared.isEmpty) return const [];
    for (final document in prepared) {
      if (document.propertyId != propertyId) {
        throw ArgumentError.value(
          document.propertyId,
          'prepared',
          'Document ${document.id} was copied for another property',
        );
      }
      if (document.kind == DocumentKind.planSource) {
        throw ArgumentError.value(document.kind, 'kind', 'Not an attachment');
      }
    }
    final s = await stamp();
    return db.transaction(() async {
      if (entryId != null) {
        final entry = await (db.select(
          db.logEntries,
        )..where((e) => e.id.equals(entryId))).getSingleOrNull();
        if (entry == null || entry.propertyId != propertyId) {
          throw ArgumentError.value(entryId, 'entryId', 'Not on this property');
        }
      }
      final existing = entryId != null
          ? (await _onEntry(entryId).get()).length
          : (await _onProperty(propertyId).get()).length;
      final limit = entryId != null ? maxEntryDocuments : maxPropertyDocuments;
      if (existing + prepared.length > limit) {
        throw WriteRefused(
          WriteRefusalReason.limit,
          '${prepared.length} documents: the '
          '${entryId != null ? 'entry' : 'property'} has $existing and '
          'takes at most $limit',
        );
      }
      final at = stampTime(s.at);
      final rows = <Document>[];
      for (final document in prepared) {
        final key = PreparedDocumentKey(document).key;
        rows.add(
          await writer.insert(
            db.documents,
            DocumentsCompanion(
              id: Value(document.id),
              propertyId: Value(propertyId),
              logEntryId: Value(entryId),
              kind: Value(document.kind),
              fileName: Value(document.fileName),
              // Written for older versions, never read (S03-23).
              localPath: Value(key?.relativePath ?? ''),
              mimeType: Value(document.mimeType),
              sizeBytes: Value(document.sizeBytes),
              contentHash: Value(document.contentHash),
            ),
            s,
          ),
        );
        await db
            .into(db.fileStates)
            .insert(
              FileStatesCompanion.insert(
                id: newId(),
                createdAt: at,
                createdBy: s.by,
                updatedAt: at,
                updatedBy: s.by,
                fileId: document.id,
                kind: 'document',
                hasOriginal: const Value(true),
                uploadState: const Value('queued'),
                galleryCopy: Value(document.galleryCopy?.name),
              ),
            );
      }
      return rows;
    });
  }

  SimpleSelectStatement<$DocumentsTable, Document> _onEntry(String entryId) =>
      db.select(db.documents)
        ..where((d) => d.logEntryId.equals(entryId) & d.deletedAt.isNull())
        ..orderBy([
          (d) => OrderingTerm.asc(d.createdAt),
          (d) => OrderingTerm.asc(d.id),
        ]);

  SimpleSelectStatement<$DocumentsTable, Document> _onProperty(
    String propertyId,
  ) => db.select(db.documents)
    ..where(
      (d) =>
          d.propertyId.equals(propertyId) &
          d.logEntryId.isNull() &
          d.kind.equalsValue(DocumentKind.planSource).not() &
          d.deletedAt.isNull(),
    )
    ..orderBy([
      (d) => OrderingTerm.asc(d.createdAt),
      (d) => OrderingTerm.asc(d.id),
    ]);

  /// How many live receipts and documents each of property [propertyId]'s
  /// entries has, by entry id; an entry with none isn't listed (S09-5).
  Stream<Map<String, int>> watchCountsByEntry(String propertyId) {
    final documents = db.documents;
    final count = documents.id.count();
    final query = db.selectOnly(documents)
      ..addColumns([documents.logEntryId, count])
      ..where(
        documents.propertyId.equals(propertyId) &
            documents.logEntryId.isNotNull() &
            documents.deletedAt.isNull(),
      )
      ..groupBy([documents.logEntryId]);
    return query.watch().map(
      (rows) => {
        for (final row in rows)
          row.read(documents.logEntryId)!: row.read(count)!,
      },
    );
  }

  /// The entry's receipts and documents that aren't deleted, oldest first
  /// (S03-18 AC11).
  Stream<List<Document>> watchForEntry(String entryId) =>
      _onEntry(entryId).watch();

  /// The property's documents that belong to no entry and aren't plan
  /// files, and aren't deleted, oldest first (S03-18 AC9, AC11).
  /// ([watchForProperty] keeps S01-6's meaning: every live document.)
  Stream<List<Document>> watchPropertyDocuments(String propertyId) =>
      _onProperty(propertyId).watch();

  /// [rows] with this phone's file state, as the rows show them.
  Stream<List<DocumentItem>> _items(
    SimpleSelectStatement<$DocumentsTable, Document> query,
  ) => query.watch().asyncMap((rows) async {
    final states = rows.isEmpty
        ? const <String, FileState>{}
        : {
            for (final state in await (db.select(
              db.fileStates,
            )..where((f) => f.fileId.isIn([for (final r in rows) r.id]))).get())
              state.fileId: state,
          };
    return [
      for (final row in rows)
        DocumentItem(
          id: row.id,
          propertyId: row.propertyId,
          kind: row.kind,
          fileName: row.fileName,
          mimeType: row.mimeType,
          sizeBytes: row.sizeBytes,
          hasGalleryCopy: states[row.id]?.galleryCopy == 'saved',
        ),
    ];
  });

  /// [watchForEntry] as rows show them, with the gallery copy (AC1, AC7).
  Stream<List<DocumentItem>> watchItemsForEntry(String entryId) =>
      _items(_onEntry(entryId));

  /// [watchPropertyDocuments] as rows show them.
  Stream<List<DocumentItem>> watchPropertyItems(String propertyId) =>
      _items(_onProperty(propertyId));

  /// Sets receipt or document [id]'s kind (S03-18 AC3), stamped. A plan
  /// file's kind never changes here.
  Future<Document?> setKind(String id, DocumentKind kind) async {
    if (kind == DocumentKind.planSource) {
      throw ArgumentError.value(kind, 'kind', 'Not an attachment kind');
    }
    final row = await getById(id);
    if (row == null || row.kind == DocumentKind.planSource) return null;
    final s = await stamp();
    return writer.update(
      db.documents,
      id,
      DocumentsCompanion(kind: Value(kind)),
      s,
    );
  }

  /// Applies a form's [changes] to entry [entryId]'s receipts and documents
  /// (S03-18 AC2, AC3), in one transaction that joins the caller's:
  /// removals, kinds, then the new ones.
  Future<void> applyChanges(
    DocumentChanges changes, {
    required String propertyId,
    required String entryId,
  }) async {
    if (changes.isEmpty) return;
    await db.transaction(() async {
      for (final id in changes.removed) {
        await softDelete(id);
      }
      for (final MapEntry(key: id, value: kind) in changes.kinds.entries) {
        if (changes.removed.contains(id)) continue;
        await setKind(id, kind);
      }
      await addAttached(
        changes.added,
        propertyId: propertyId,
        entryId: entryId,
      );
    });
  }

  /// Marks the entry's receipts and documents deleted at [at], the entry's
  /// own `deleted_at` (S03-18 AC7, Q63, D3).
  Future<void> softDeleteForEntry(String entryId, DateTime at) async {
    final s = (at: at, by: (await stamp()).by);
    await db.transaction(() async {
      for (final row in await _onEntry(entryId).get()) {
        await writer.softDelete(db.documents, row.id, s);
      }
    });
  }

  /// Clears `deleted_at` on the entry's receipts and documents deleted at
  /// [deletedAt] with it, when that delete is undone (D3).
  Future<void> restoreDeletedWith(String entryId, DateTime deletedAt) async {
    final s = await stamp();
    await db.transaction(() async {
      final rows =
          await (db.select(db.documents)..where(
                (d) =>
                    d.logEntryId.equals(entryId) &
                    d.deletedAt.equals(stampTime(deletedAt)),
              ))
              .get();
      for (final row in rows) {
        await writer.update(
          db.documents,
          row.id,
          const DocumentsCompanion(deletedAt: Value(null)),
          s,
        );
      }
    });
  }
}

/// The file key of a [PreparedDocument], built as `Document.fileKey`
/// builds it.
extension type PreparedDocumentKey(PreparedDocument document) {
  FileKey? get key => DocumentItem(
    id: document.id,
    propertyId: document.propertyId,
    kind: document.kind,
    fileName: document.fileName,
    mimeType: document.mimeType,
  ).fileKey;
}
