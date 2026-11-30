import 'package:drift/drift.dart';

import '../database.dart';
import 'stamped_repository.dart';

/// The attached files of each plan version (PLN-3, IMP-1): documents and
/// page photos in one ordered list (Q41), kept at positions 1 to n.
///
/// The files themselves are the file store's job. A document's copy is
/// deleted only when no version or draft links it any more: see
/// [release].
class PlanDocumentRepository extends StampedRepository {
  PlanDocumentRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
  });

  Selectable<Document> _documents(String versionId) {
    final l = db.planDocuments;
    final d = db.documents;
    final query =
        db.select(d).join([innerJoin(l, l.documentId.equalsExp(d.id))])
          ..where(
            l.planVersionId.equals(versionId) &
                l.deletedAt.isNull() &
                d.deletedAt.isNull(),
          )
          ..orderBy([
            OrderingTerm.asc(l.position),
            OrderingTerm.asc(l.createdAt),
            OrderingTerm.asc(l.id),
          ]);
    return query.map((row) => row.readTable(d));
  }

  /// The files linked to version [versionId], by position. Deleted links
  /// and deleted documents are left out.
  Future<List<Document>> documentsFor(String versionId) =>
      _documents(versionId).get();

  /// The files of [documentsFor], emitted again whenever they change.
  Stream<List<Document>> watchDocumentsFor(String versionId) =>
      _documents(versionId).watch();

  /// The live links of version [versionId], by position.
  Future<List<PlanDocument>> linksFor(String versionId) =>
      (db.select(db.planDocuments)
            ..where(
              (l) => l.planVersionId.equals(versionId) & l.deletedAt.isNull(),
            )
            ..orderBy([
              (l) => OrderingTerm.asc(l.position),
              (l) => OrderingTerm.asc(l.createdAt),
              (l) => OrderingTerm.asc(l.id),
            ]))
          .get();

  /// Links [documentIds] to version [versionId], in that order, after its
  /// last file. Returns the version's links.
  ///
  /// Throws an [ArgumentError] when a document is missing or deleted,
  /// belongs to another property, is already linked to the version, or is
  /// listed twice; nothing is written then.
  Future<List<PlanDocument>> link(
    String versionId,
    List<String> documentIds,
  ) async {
    final s = await stamp();
    return db.transaction(() async {
      final version = await _version(versionId);
      final existing = await linksFor(versionId);
      final linked = {for (final l in existing) l.documentId};
      for (final documentId in documentIds) {
        final document =
            await (db.select(
                  db.documents,
                )..where((d) => d.id.equals(documentId) & d.deletedAt.isNull()))
                .getSingleOrNull();
        if (document == null) {
          throw ArgumentError.value(documentId, 'documentIds', 'no document');
        }
        if (document.propertyId != version.propertyId) {
          throw ArgumentError.value(
            documentId,
            'documentIds',
            "is another property's document",
          );
        }
        if (!linked.add(documentId)) {
          throw ArgumentError.value(documentId, 'documentIds', 'linked twice');
        }
      }
      await _renumber(existing, s);
      var position = existing.length;
      for (final documentId in documentIds) {
        position++;
        await db
            .into(db.planDocuments)
            .insert(
              PlanDocumentsCompanion.insert(
                id: newId(),
                createdAt: s.at,
                createdBy: s.by,
                updatedAt: s.at,
                updatedBy: s.by,
                planVersionId: versionId,
                documentId: documentId,
                position: position,
              ),
            );
      }
      return linksFor(versionId);
    });
  }

  /// Removes document [documentId] from version [versionId]'s list (the
  /// link is soft-deleted) and closes the gap. The document itself stays:
  /// call [release] afterwards. Does nothing when it isn't
  /// linked.
  Future<void> unlink(String versionId, String documentId) async {
    final s = await stamp();
    await db.transaction(() async {
      final links = await linksFor(versionId);
      final removed = links.where((l) => l.documentId == documentId).toList();
      if (removed.isEmpty) return;
      for (final link in removed) {
        await (db.update(
          db.planDocuments,
        )..where((l) => l.id.equals(link.id))).write(
          PlanDocumentsCompanion(
            updatedAt: Value(s.at),
            updatedBy: Value(s.by),
            deletedAt: Value(s.at),
          ),
        );
      }
      await _renumber([
        for (final link in links)
          if (link.documentId != documentId) link,
      ], s);
    });
  }

  /// Removes every file from version [versionId]'s list and returns the
  /// document ids, e.g. when a draft is discarded.
  Future<List<String>> unlinkAll(String versionId) async {
    final s = await stamp();
    return db.transaction(() async {
      final links = await linksFor(versionId);
      await (db.update(db.planDocuments)..where(
            (l) => l.planVersionId.equals(versionId) & l.deletedAt.isNull(),
          ))
          .write(
            PlanDocumentsCompanion(
              updatedAt: Value(s.at),
              updatedBy: Value(s.by),
              deletedAt: Value(s.at),
            ),
          );
      return [for (final link in links) link.documentId];
    });
  }

  /// Moves document [documentId] to [position] (1 to n) in version
  /// [versionId]'s list; the others keep their order.
  ///
  /// Throws an [ArgumentError] when it isn't linked or [position] is out of
  /// range.
  Future<void> move(String versionId, String documentId, int position) async {
    final s = await stamp();
    await db.transaction(() async {
      final links = await linksFor(versionId);
      final index = links.indexWhere((l) => l.documentId == documentId);
      if (index < 0) {
        throw ArgumentError.value(documentId, 'documentId', 'not linked');
      }
      if (position < 1 || position > links.length) {
        throw RangeError.range(position, 1, links.length, 'position');
      }
      final reordered = [...links];
      final moved = reordered.removeAt(index);
      reordered.insert(position - 1, moved);
      await _renumber(reordered, s);
    });
  }

  /// Makes version [versionId]'s list exactly [documentIds], in that order
  /// (S02-12): links to documents it keeps are renumbered, documents it
  /// didn't link are linked, and the others are removed (their links
  /// soft-deleted). Returns the ids of the documents removed, for
  /// [release].
  ///
  /// Throws an [ArgumentError] as [link] does, or when a document is listed
  /// twice; nothing is written then.
  Future<List<String>> replaceLinks(
    String versionId,
    List<String> documentIds,
  ) async {
    if (documentIds.toSet().length != documentIds.length) {
      throw ArgumentError.value(documentIds, 'documentIds', 'lists one twice');
    }
    final s = await stamp();
    return db.transaction(() async {
      final existing = await linksFor(versionId);
      final kept = documentIds.toSet();
      final linked = {for (final l in existing) l.documentId};
      final removed = <String>[];
      for (final l in existing) {
        if (kept.contains(l.documentId)) continue;
        await (db.update(
          db.planDocuments,
        )..where((row) => row.id.equals(l.id))).write(
          PlanDocumentsCompanion(
            updatedAt: Value(s.at),
            updatedBy: Value(s.by),
            deletedAt: Value(s.at),
          ),
        );
        removed.add(l.documentId);
      }
      final added = [
        for (final id in documentIds)
          if (!linked.contains(id)) id,
      ];
      if (added.isNotEmpty) await link(versionId, added);
      final byDocument = {
        for (final l in await linksFor(versionId)) l.documentId: l,
      };
      await _renumber([for (final id in documentIds) byDocument[id]!], s);
      return removed;
    });
  }

  /// Gives [links] the positions 1 to n in list order, writing only the
  /// ones that change.
  Future<void> _renumber(List<PlanDocument> links, Stamp s) async {
    for (var i = 0; i < links.length; i++) {
      if (links[i].position == i + 1) continue;
      await (db.update(
        db.planDocuments,
      )..where((l) => l.id.equals(links[i].id))).write(
        PlanDocumentsCompanion(
          position: Value(i + 1),
          updatedAt: Value(s.at),
          updatedBy: Value(s.by),
        ),
      );
    }
  }

  /// Soft-deletes document [documentId] when no version or draft that isn't
  /// deleted links it any more, and returns its row as it was before, so
  /// the caller can delete its copy after the transaction commits, at the
  /// path the file store builds from the row's ids (S03-23, D12; its stored
  /// `local_path` is never read). Returns null, and changes nothing, while
  /// any link remains or when it is already deleted.
  Future<Document?> release(String documentId) async {
    final s = await stamp();
    return db.transaction(() async {
      final document =
          await (db.select(db.documents)
                ..where((d) => d.id.equals(documentId) & d.deletedAt.isNull()))
              .getSingleOrNull();
      if (document == null) return null;
      final l = db.planDocuments;
      final v = db.planVersions;
      final count = l.id.count();
      final query =
          db.selectOnly(l).join([
              innerJoin(v, v.id.equalsExp(l.planVersionId), useColumns: false),
            ])
            ..addColumns([count])
            ..where(
              l.documentId.equals(documentId) &
                  l.deletedAt.isNull() &
                  v.deletedAt.isNull(),
            );
      final links = await query.map((row) => row.read(count)!).getSingle();
      if (links > 0) return null;
      await (db.update(
        db.documents,
      )..where((d) => d.id.equals(documentId))).write(
        DocumentsCompanion(
          updatedAt: Value(s.at),
          updatedBy: Value(s.by),
          deletedAt: Value(s.at),
        ),
      );
      return document;
    });
  }

  /// The ids of the documents that a version or draft that isn't deleted
  /// links (S03-23's sweep).
  Future<Set<String>> linkedDocumentIds() async {
    final l = db.planDocuments;
    final v = db.planVersions;
    final query =
        db.selectOnly(l, distinct: true).join([
            innerJoin(v, v.id.equalsExp(l.planVersionId), useColumns: false),
          ])
          ..addColumns([l.documentId])
          ..where(l.deletedAt.isNull() & v.deletedAt.isNull());
    return {for (final row in await query.get()) row.read(l.documentId)!};
  }

  Future<PlanVersion> _version(String versionId) async {
    final version =
        await (db.select(db.planVersions)
              ..where((v) => v.id.equals(versionId) & v.deletedAt.isNull()))
            .getSingleOrNull();
    if (version == null) throw StateError('No plan version $versionId');
    return version;
  }
}
