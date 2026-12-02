// QA round 12b, S03-16 to S03-18 in the database: each service write is one
// transaction (a failing write to photos or documents, forced with an
// SQLite trigger, leaves nothing behind), S01-6's watchForProperty keeps
// its meaning, S02-5's release never touches a receipt or a property
// document, and AC12's 30-day sweep only ever deletes the path built from
// the row's ids (S03-23, D12), whatever an old row's local_path says.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';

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
  late FeatureService features;
  late String propertyId;

  EntryFields fields({String description = 'Feed'}) => EntryFields(
    propertyId: propertyId,
    activity: Activity.supplementalFood,
    startDate: DateTime.utc(2026, 3, 14),
    description: description,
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
    features = FeatureService(
      db: data.db,
      features: data.features,
      photos: data.photos,
    );
    propertyId = await data.property();
  });
  tearDown(() => data.close());

  /// Makes every later UPDATE of [table] fail, as a full disk or a broken
  /// write would.
  Future<void> failUpdatesOf(String table) => data.db.customStatement(
    'CREATE TRIGGER qa_fail_$table BEFORE UPDATE ON $table '
    "BEGIN SELECT RAISE(ABORT, 'QA: refused'); END",
  );

  Future<void> allowUpdatesOf(String table) =>
      data.db.customStatement('DROP TRIGGER qa_fail_$table');

  Future<LogEntry> entryRow(String id) => (data.db.select(
    data.db.logEntries,
  )..where((e) => e.id.equals(id))).getSingle();

  Future<List<Document>> docsOf(String entryId) => (data.db.select(
    data.db.documents,
  )..where((d) => d.logEntryId.equals(entryId))).get();

  group('QA S03-16 AC13, S03-18 AC7, S03-17 AC5: one transaction each', () {
    test('QA S03-16 AC13, S03-18 AC7: when deleting the receipts fails, '
        'the entry and its photos stay as they were', () async {
      final entry = await entries.add(
        fields(),
        photoChanges: PhotoChanges(added: [prepared(propertyId)]),
        documentChanges: DocumentChanges(added: [doc(propertyId)]),
      );
      await failUpdatesOf('documents');
      await expectLater(entries.softDelete(entry.id), throwsA(anything));
      await allowUpdatesOf('documents');
      expect((await entryRow(entry.id)).deletedAt, isNull);
      expect((await data.allOn(entryId: entry.id)).single.deletedAt, isNull);
      expect((await docsOf(entry.id)).single.deletedAt, isNull);
    });

    test('QA S03-16 AC13 (LOG-9): when restoring the photos fails, Undo '
        'restores nothing, and a later Undo restores all of it', () async {
      final entry = await entries.add(
        fields(),
        photoChanges: PhotoChanges(added: [prepared(propertyId)]),
        documentChanges: DocumentChanges(added: [doc(propertyId)]),
      );
      final deletion = (await entries.softDelete(entry.id))!;
      data.data.stamps.now = data.data.stamps.now.add(
        const Duration(seconds: 5),
      );
      await failUpdatesOf('photos');
      await expectLater(entries.restore(deletion), throwsA(anything));
      await allowUpdatesOf('photos');
      expect((await entryRow(entry.id)).deletedAt, isNotNull);
      expect((await docsOf(entry.id)).single.deletedAt, isNotNull);

      expect(await entries.restore(deletion), isTrue);
      expect((await entryRow(entry.id)).deletedAt, isNull);
      expect((await data.allOn(entryId: entry.id)).single.deletedAt, isNull);
      expect((await docsOf(entry.id)).single.deletedAt, isNull);
    });

    test(
      'QA S03-16 AC3, S03-18 AC2: when the receipt write fails on an '
      "edit, the entry's change and its new photos are rolled back",
      () async {
        final entry = await entries.add(fields());
        final photosBefore = await data.allOn(entryId: entry.id);
        await data.db.customStatement(
          'CREATE TRIGGER qa_fail_insert BEFORE INSERT ON documents '
          "BEGIN SELECT RAISE(ABORT, 'QA: refused'); END",
        );
        data.data.stamps.now = data.data.stamps.now.add(
          const Duration(minutes: 1),
        );
        await expectLater(
          entries.update(
            entry.id,
            fields(description: 'Feed and salt'),
            featureIds: const [],
            photoChanges: PhotoChanges(added: [prepared(propertyId)]),
            documentChanges: DocumentChanges(added: [doc(propertyId)]),
          ),
          throwsA(anything),
        );
        final after = await entryRow(entry.id);
        expect(after.description, 'Feed');
        expect(after.updatedAt, entry.updatedAt);
        expect(await data.allOn(entryId: entry.id), photosBefore);
        expect(
          await data.db.select(data.db.fileStates).get(),
          isEmpty,
          reason: 'no local file state for rows that were rolled back',
        );
      },
    );

    test(
      'QA S03-17 AC5: when deleting the photos fails, the feature stays',
      () async {
        final featureId = await data.feature(propertyId);
        await features.addPhotos(featureId, [prepared(propertyId)]);
        await failUpdatesOf('photos');
        await expectLater(features.softDelete(featureId), throwsA(anything));
        await allowUpdatesOf('photos');
        final feature = await data.features.getFeature(featureId);
        expect(feature?.deletedAt, isNull);
        expect(
          (await data.allOn(featureId: featureId)).single.deletedAt,
          isNull,
        );
      },
    );

    test('QA S03-17 AC5: deleting a feature twice returns null the second '
        'time and leaves the first delete as it was', () async {
      final featureId = await data.feature(propertyId);
      await features.addPhotos(featureId, [prepared(propertyId)]);
      final first = await features.softDelete(featureId);
      data.data.stamps.now = data.data.stamps.now.add(
        const Duration(minutes: 1),
      );
      expect(await features.softDelete(featureId), isNull);
      expect((await data.allOn(featureId: featureId)).single.deletedAt, first);
    });
  });

  group("QA S03-18 AC11: S01-6's meaning and S02-5's release", () {
    test('QA S03-18 AC11: watchForProperty still lists every live '
        'document of the property (plan files, receipts and letters); '
        'watchPropertyDocuments only the letters and others not on an '
        'entry', () async {
      final documents = data.data.documents;
      final entryId = await data.entry(propertyId);
      final plan = await documents.add(
        id: newId(),
        propertyId: propertyId,
        kind: DocumentKind.planSource,
        fileName: 'Plan.pdf',
        localPath: 'x',
        mimeType: 'application/pdf',
      );
      final onEntry = await documents.addAttached(
        [doc(propertyId)],
        propertyId: propertyId,
        entryId: entryId,
      );
      final onProperty = await documents.addAttached([
        doc(propertyId, name: 'Letter.pdf', kind: DocumentKind.letter),
      ], propertyId: propertyId);
      expect(
        {
          for (final d in await documents.watchForProperty(propertyId).first)
            d.id,
        },
        {plan.id, onEntry.single.id, onProperty.single.id},
      );
      expect(
        [
          for (final d
              in await documents.watchPropertyDocuments(propertyId).first)
            d.id,
        ],
        [onProperty.single.id],
      );
    });

    test('QA S03-18 AC11: release() of a receipt, a property letter or a '
        'deleted one returns null and writes nothing', () async {
      final documents = data.data.documents;
      final entryId = await data.entry(propertyId);
      final receipt = (await documents.addAttached(
        [doc(propertyId)],
        propertyId: propertyId,
        entryId: entryId,
      )).single;
      final letter = (await documents.addAttached([
        doc(propertyId, name: 'Letter.pdf', kind: DocumentKind.letter),
      ], propertyId: propertyId)).single;
      final changesBefore = await data.db.select(data.db.changes).get();
      for (final row in [receipt, letter]) {
        expect(await data.data.planDocuments.release(row.id), isNull);
      }
      final after = await data.data.documents.allIncludingDeleted();
      expect(after.every((d) => d.deletedAt == null), isTrue);
      expect(await data.db.select(data.db.changes).get(), changesBefore);
    });

    test('QA S03-18 AC11: setKind never makes a plan file, and never '
        'changes one', () async {
      final documents = data.data.documents;
      final plan = await documents.add(
        id: newId(),
        propertyId: propertyId,
        kind: DocumentKind.planSource,
        fileName: 'Plan.pdf',
        localPath: 'x',
        mimeType: 'application/pdf',
      );
      expect(await documents.setKind(plan.id, DocumentKind.receipt), isNull);
      final letter = (await documents.addAttached([
        doc(propertyId, name: 'Letter.pdf', kind: DocumentKind.letter),
      ], propertyId: propertyId)).single;
      expect(
        () => documents.setKind(letter.id, DocumentKind.planSource),
        throwsArgumentError,
      );
      expect((await documents.getById(plan.id))!.kind, DocumentKind.planSource);
    });
  });

  group('QA S03-18 AC12 (S03-23, D12): the sweep and old rows', () {
    late Directory base;
    late Directory root;
    late FileSweep sweep;
    final now = DateTime.utc(2027, 3, 1, 12);

    setUp(() async {
      base = await Directory.systemTemp.createTemp('qa12b_docs_sweep');
      root = Directory(p.join(base.path, 'app'))..createSync();
      sweep = FileSweep(
        store: LocalFileStore(() async => root),
        documents: data.data.documents,
        planDocuments: data.data.planDocuments,
        clock: () => now,
      );
    });
    tearDown(() => base.delete(recursive: true));

    File put(String path) => File(path)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(path)
      ..setLastModifiedSync(DateTime.utc(2026, 1, 1));

    String inApp(String relative) =>
        p.joinAll([root.path, ...p.posix.split(relative)]);

    test(
      'QA S03-18 AC12: a receipt deleted 31 days ago whose local_path '
      'names the database, a file outside the app folder or another '
      "row's file: only documents/<propertyId>/<id>.<ext> is deleted",
      () async {
        final documents = data.data.documents;
        final entryId = await data.entry(propertyId);
        final database = put(inApp('wildlife_plan_tracker.sqlite'));
        final outside = put(p.join(base.path, 'outside.pdf'));
        final live = (await documents.addAttached(
          [doc(propertyId, name: 'Live.pdf')],
          propertyId: propertyId,
          entryId: entryId,
        )).single;
        final liveFile = put(inApp(live.fileKey!.relativePath));
        final hostile = <Document>[];
        for (final localPath in [
          'wildlife_plan_tracker.sqlite',
          '../outside.pdf',
          live.fileKey!.relativePath,
        ]) {
          final row = (await documents.addAttached(
            [doc(propertyId)],
            propertyId: propertyId,
            entryId: entryId,
          )).single;
          await data.db.customStatement(
            'UPDATE documents SET local_path = ? WHERE id = ?',
            [localPath, row.id],
          );
          put(inApp(row.fileKey!.relativePath));
          hostile.add(row);
        }
        final deletedAt = now.subtract(const Duration(days: 31));
        for (final row in hostile) {
          await data.db.customStatement(
            'UPDATE documents SET deleted_at = ? WHERE id = ?',
            [deletedAt.toIso8601String(), row.id],
          );
        }

        final deleted = await sweep.run();

        expect(
          deleted,
          unorderedEquals([
            for (final row in hostile) row.fileKey!.relativePath,
          ]),
        );
        expect(database.existsSync(), isTrue);
        expect(outside.existsSync(), isTrue);
        expect(liveFile.existsSync(), isTrue);
      },
    );

    test('QA S03-18 AC12: a property letter deleted exactly 30 days ago '
        'keeps its file; 30 days and 1 second ago, it goes', () async {
      final documents = data.data.documents;
      final letter = (await documents.addAttached([
        doc(propertyId, name: 'Letter.pdf', kind: DocumentKind.letter),
      ], propertyId: propertyId)).single;
      final file = put(inApp(letter.fileKey!.relativePath));
      Future<void> deleteAt(DateTime at) => data.db.customStatement(
        'UPDATE documents SET deleted_at = ? WHERE id = ?',
        [at.toIso8601String(), letter.id],
      );
      await deleteAt(now.subtract(const Duration(days: 30)));
      expect(await sweep.run(), isEmpty);
      expect(file.existsSync(), isTrue);
      await deleteAt(now.subtract(const Duration(days: 30, seconds: 1)));
      expect(await sweep.run(), [letter.fileKey!.relativePath]);
    });

    test(
      "QA S03-18 AC12 (observation 230): after the sweep deletes a receipt's "
      'file, its file_states row says the phone no longer has it and has '
      'nothing to upload, as S03-15 AC10 does for photos',
      () async {
        final documents = data.data.documents;
        final entryId = await data.entry(propertyId);
        final row = (await documents.addAttached(
          [doc(propertyId)],
          propertyId: propertyId,
          entryId: entryId,
        )).single;
        put(inApp(row.fileKey!.relativePath));
        await data.db.customStatement(
          'UPDATE documents SET deleted_at = ? WHERE id = ?',
          [now.subtract(const Duration(days: 31)).toIso8601String(), row.id],
        );
        expect(await sweep.run(), [row.fileKey!.relativePath]);
        final state = await (data.db.select(
          data.db.fileStates,
        )..where((f) => f.fileId.equals(row.id))).getSingle();
        expect(state.hasOriginal, isFalse);
        expect(state.uploadState, isNull);
      },
      skip:
          'Observation 230: no criterion brings document file_states in '
          'line with the files yet (S03-18 handoff); for the analyst',
    );
  });
}
