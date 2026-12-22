// S03-18 AC2, AC3, AC7, AC11, AC12: receipts and documents in the
// database, with the entry's transaction, the sweep and S02-5's release.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';

import '../../support/write_refusal_matchers.dart';
import 'photo_test_helpers.dart';

PreparedDocument doc(
  String propertyId, {
  String name = 'Feed store.pdf',
  DocumentKind kind = DocumentKind.receipt,
  GalleryCopyState? galleryCopy,
}) => PreparedDocument(
  id: newId(),
  propertyId: propertyId,
  kind: kind,
  fileName: name,
  mimeType: name.endsWith('.jpg') ? 'image/jpeg' : 'application/pdf',
  sizeBytes: 1200000,
  contentHash: 'd' * 64,
  galleryCopy: galleryCopy,
);

void main() {
  late PhotoData data;
  late EntryService entries;
  late String propertyId;

  EntryFields fields() => EntryFields(
    propertyId: propertyId,
    activity: Activity.supplementalFood,
    startDate: DateTime.utc(2026, 3, 14),
    description: 'Feed',
  );

  setUp(() async {
    data = PhotoData();
    entries = EntryService(
      db: data.db,
      entries: data.data.entries,
      entryFeatures: EntryFeatureRepository(
        data.db,
        clock: data.data.stamps.clock,
        currentUserId: data.data.stamps.currentUserId,
      ),
      photos: data.photos,
      documents: data.data.documents,
    );
    propertyId = await data.property();
  });
  tearDown(() => data.close());

  Future<List<Document>> rowsOf(String entryId) => (data.db.select(
    data.db.documents,
  )..where((d) => d.logEntryId.equals(entryId))).get();

  group('S03-18 AC2: stored with the entry', () {
    test('S03-18 AC2: a receipt gets a documents row of kind receipt with its type, size and hash, log_entry_id set in the entry\'s transaction, and a file_states row', () async {
      final receipt = doc(propertyId, galleryCopy: GalleryCopyState.saved);
      final entry = await entries.add(
        fields(),
        documentChanges: DocumentChanges(added: [receipt]),
      );
      final row = (await rowsOf(entry.id)).single;
      expect(row.id, receipt.id);
      expect(row.kind, DocumentKind.receipt);
      expect(row.mimeType, 'application/pdf');
      expect(row.sizeBytes, 1200000);
      expect(row.contentHash, 'd' * 64);
      expect(
        row.fileKey!.relativePath,
        'documents/$propertyId/${receipt.id}.pdf',
      );
      final state = (await data.stateOf(receipt.id))!;
      expect(state.kind, 'document');
      expect(state.hasOriginal, isTrue);
      expect(state.uploadState, 'queued');
      expect(state.galleryCopy, 'saved');
    });

    test(
      "S03-18 AC2: when the documents can't be stored, nothing is",
      () async {
        final other = await data.property('Other Ranch');
        await expectLater(
          entries.add(
            fields(),
            documentChanges: DocumentChanges(added: [doc(other)]),
          ),
          throwsArgumentError,
        );
        expect(await data.db.select(data.db.logEntries).get(), isEmpty);
        expect(await data.db.select(data.db.documents).get(), isEmpty);
      },
    );

    test('S03-18 AC3: on the form, kinds and removals apply with Save; only files changing counts as a change and leaves updatedAt', () async {
      final a = doc(propertyId, name: 'a.pdf');
      final b = doc(propertyId, name: 'b.pdf');
      final entry = await entries.add(
        fields(),
        documentChanges: DocumentChanges(added: [a, b]),
      );
      data.data.stamps.advance(const Duration(days: 3));
      final result = await entries.update(
        entry.id,
        fields(),
        featureIds: const [],
        documentChanges: DocumentChanges(
          kinds: {a.id: DocumentKind.letter},
          removed: {b.id},
        ),
      );
      expect(result.changed, isTrue);
      expect(result.entry.updatedAt, entry.updatedAt);
      final rows = await rowsOf(entry.id);
      expect(rows.firstWhere((r) => r.id == a.id).kind, DocumentKind.letter);
      expect(rows.firstWhere((r) => r.id == b.id).deletedAt, isNotNull);
    });
  });

  group('S03-18 AC7: deleting an entry with its files', () {
    test('S03-18 AC7: the documents are soft-deleted with the entry, with the same deletedAt; Undo brings them back', () async {
      final entry = await entries.add(
        fields(),
        photoChanges: PhotoChanges(added: [prepared(propertyId)]),
        documentChanges: DocumentChanges(
          added: [
            doc(propertyId),
            doc(propertyId, name: 'b.pdf'),
          ],
        ),
      );
      data.data.stamps.advance(const Duration(hours: 1));
      final deletion = (await entries.softDelete(entry.id))!;
      expect((await rowsOf(entry.id)).map((r) => r.deletedAt).toSet(), {
        deletion.deletedAt,
      });
      expect(
        (await data.stateOf((await rowsOf(entry.id)).first.id))!.hasOriginal,
        isTrue,
      );
      await entries.restore(deletion);
      expect((await rowsOf(entry.id)).map((r) => r.deletedAt).toSet(), {null});
    });
  });

  group('S03-18 AC11: DocumentRepository', () {
    test('S03-18 AC11: watchForEntry and watchPropertyDocuments leave out deleted ones; the property list leaves out entries\' and plan files', () async {
      final documents = data.data.documents;
      final entryId = await data.entry(propertyId);
      final onEntry = await documents.addAttached(
        [doc(propertyId), doc(propertyId, name: 'gone.pdf')],
        propertyId: propertyId,
        entryId: entryId,
      );
      final onProperty = await documents.addAttached([
        doc(propertyId, name: 'Contract.pdf', kind: DocumentKind.letter),
      ], propertyId: propertyId);
      await documents.add(
        propertyId: propertyId,
        kind: DocumentKind.planSource,
        fileName: 'Plan.pdf',
        localPath: 'x',
        mimeType: 'application/pdf',
      );
      await documents.softDelete(onEntry.last.id);
      expect((await documents.watchForEntry(entryId).first).map((d) => d.id), [
        onEntry.first.id,
      ]);
      expect(
        (await documents.watchPropertyDocuments(propertyId).first).map(
          (d) => d.id,
        ),
        [onProperty.single.id],
      );
      expect(
        (await documents.watchPropertyItems(propertyId).first).single.fileName,
        'Contract.pdf',
      );
    });

    test(
      'S03-18 AC11: setKind and softDelete stamp the common columns',
      () async {
        final documents = data.data.documents;
        final row = (await documents.addAttached([
          doc(propertyId),
        ], propertyId: propertyId)).single;
        data.data.stamps.advance(const Duration(minutes: 5));
        data.data.stamps.user = 'user-2';
        final changed = (await documents.setKind(row.id, DocumentKind.other))!;
        expect(changed.kind, DocumentKind.other);
        expect(changed.updatedAt, data.data.stamps.stamp.at);
        expect(changed.updatedBy, 'user-2');
        data.data.stamps.advance(const Duration(minutes: 5));
        await documents.softDelete(row.id);
        final gone = await (data.db.select(
          data.db.documents,
        )..where((d) => d.id.equals(row.id))).getSingle();
        expect(gone.deletedAt, data.data.stamps.stamp.at);
        expect(gone.updatedAt, data.data.stamps.stamp.at);
      },
    );

    test('S03-18 AC11: adding to an entry of another property throws; a deleted entry doesn\'t stop it (O18, Q110)', () async {
      final documents = data.data.documents;
      final other = await data.property('Other Ranch');
      final theirEntry = await data.entry(other);
      await expectLater(
        documents.addAttached(
          [doc(propertyId)],
          propertyId: propertyId,
          entryId: theirEntry,
        ),
        throwsArgumentError,
      );
      final entryId = await data.entry(propertyId);
      await data.data.entries.softDelete(entryId);
      final rows = await documents.addAttached(
        [doc(propertyId)],
        propertyId: propertyId,
        entryId: entryId,
      );
      expect(rows.single.logEntryId, entryId);
    });

    test('S03-18 AC4, AC10: the repository refuses an 11th on an entry and a 101st on the property', () async {
      final documents = data.data.documents;
      final entryId = await data.entry(propertyId);
      await documents.addAttached(
        [for (var i = 0; i < 10; i++) doc(propertyId)],
        propertyId: propertyId,
        entryId: entryId,
      );
      // S05-21 AC2 (2026-12-06, D45): the limit refuses with a
      // WriteRefused whose reason is limit, no longer an ArgumentError.
      await expectLater(
        documents.addAttached(
          [doc(propertyId)],
          propertyId: propertyId,
          entryId: entryId,
        ),
        throwsRefused(WriteRefusalReason.limit),
      );
      await documents.addAttached([
        for (var i = 0; i < 100; i++)
          doc(propertyId, kind: DocumentKind.letter),
      ], propertyId: propertyId);
      await expectLater(
        documents.addAttached([doc(propertyId)], propertyId: propertyId),
        throwsRefused(WriteRefusalReason.limit),
      );
      // Nothing was written by either refusal.
      expect(await documents.watchForEntry(entryId).first, hasLength(10));
    });

    test(
      'S05-21 AC2: a document over the limit is a WriteRefused with the '
      'reason limit, and a refusal that isn\'t the limit is not one',
      () async {
        final documents = data.data.documents;
        await documents.addAttached([
          for (var i = 0; i < 100; i++)
            doc(propertyId, kind: DocumentKind.letter),
        ], propertyId: propertyId);
        Object? limit;
        try {
          await documents.addAttached([
            doc(propertyId),
          ], propertyId: propertyId);
        } catch (error) {
          limit = error;
        }
        expect(limit, isA<Exception>());
        expect(refusalReason(limit!), WriteRefusalReason.limit);
        expect(isWriteRefusal(limit), isTrue);

        // Another property's document: a caller's mistake, still an
        // ArgumentError until the existing throws convert (review L2).
        final other = await data.property('Other Ranch');
        Object? mistake;
        try {
          await documents.addAttached([doc(other)], propertyId: propertyId);
        } catch (error) {
          mistake = error;
        }
        expect(mistake, isArgumentError);
        expect(refusalReason(mistake!), isNull);
      },
    );

    test("S03-18 AC11: S02-5's release never touches a receipt or a property document", () async {
      final documents = data.data.documents;
      final entryId = await data.entry(propertyId);
      final receipt = (await documents.addAttached(
        [doc(propertyId)],
        propertyId: propertyId,
        entryId: entryId,
      )).single;
      final letter = (await documents.addAttached([
        doc(propertyId, kind: DocumentKind.letter),
      ], propertyId: propertyId)).single;
      expect(await data.data.planDocuments.release(receipt.id), isNull);
      expect(await data.data.planDocuments.release(letter.id), isNull);
      expect(await documents.getById(receipt.id), isNotNull);
      expect(await documents.getById(letter.id), isNotNull);
    });
  });

  group('S03-18 AC12: the sweep', () {
    late Directory root;
    late FileSweep sweep;
    late DateTime now;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('documents_sweep');
      now = DateTime.utc(2027, 3, 1, 12);
      sweep = FileSweep(
        store: LocalFileStore(() async => root),
        documents: data.data.documents,
        planDocuments: data.data.planDocuments,
        clock: () => now,
      );
    });
    tearDown(() => root.delete(recursive: true));

    File put(String relativePath) =>
        File(p.joinAll([root.path, ...p.posix.split(relativePath)]))
          ..parent.createSync(recursive: true)
          ..writeAsStringSync('x')
          ..setLastModifiedSync(DateTime.utc(2026, 1, 1));

    test('S03-18 AC12: files of receipts and property documents deleted more than 30 days ago are deleted; 29 days ago, kept; live ones kept', () async {
      final documents = data.data.documents;
      final entryId = await data.entry(propertyId);
      final rows = [
        ...await documents.addAttached(
          [doc(propertyId), doc(propertyId, name: 'b.pdf')],
          propertyId: propertyId,
          entryId: entryId,
        ),
        ...await documents.addAttached([
          doc(propertyId, kind: DocumentKind.letter),
          doc(propertyId, name: 'd.pdf', kind: DocumentKind.other),
        ], propertyId: propertyId),
      ];
      final files = [for (final row in rows) put(row.fileKey!.relativePath)];
      data.data.stamps.now = now.subtract(const Duration(days: 31));
      await documents.softDelete(rows[0].id);
      await documents.softDelete(rows[2].id);
      data.data.stamps.now = now.subtract(const Duration(days: 29));
      await documents.softDelete(rows[1].id);
      final deleted = await sweep.run();
      expect(
        deleted,
        unorderedEquals([
          rows[0].fileKey!.relativePath,
          rows[2].fileKey!.relativePath,
        ]),
      );
      expect(files.map((f) => f.existsSync()), [false, true, false, true]);
      expect(await documents.allIncludingDeleted(), hasLength(4));
    });

    test("S03-18 AC12: plan files keep S02-5's rules", () async {
      final documents = data.data.documents;
      final plan = await documents.add(
        id: newId(),
        propertyId: propertyId,
        kind: DocumentKind.planSource,
        fileName: 'Plan.pdf',
        localPath: 'x',
        mimeType: 'application/pdf',
      );
      put(plan.fileKey!.relativePath);
      // Live: kept whatever its age.
      expect(await sweep.run(), isEmpty);
    });
  });

  group('S09-5: receipts and documents counted by entry', () {
    test('S09-5: each entry with live receipts or documents, by entry id; '
        'removed ones aren\'t counted', () async {
      final a = doc(propertyId, name: 'a.pdf');
      final b = doc(propertyId, name: 'b.pdf');
      final first = await entries.add(
        fields(),
        documentChanges: DocumentChanges(added: [a, b]),
      );
      final second = await entries.add(
        fields(),
        documentChanges: DocumentChanges(added: [doc(propertyId)]),
      );
      await entries.add(fields());
      await entries.update(
        first.id,
        fields(),
        featureIds: const [],
        documentChanges: DocumentChanges(removed: {b.id}),
      );
      expect(await data.data.documents.watchCountsByEntry(propertyId).first, {
        first.id: 1,
        second.id: 1,
      });
    });
  });
}
