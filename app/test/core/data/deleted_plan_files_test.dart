// S03-31 AC1 to AC4 and AC7 (data layer): a plan file whose `documents`
// row is deleted stays linked and listed (Q110 (b), O18). The link and the
// copy stay; only the document row is deleted.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/test_app.dart' show FakeFileStore, pickedFile;
import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late FakeFileStore store;
  late PlanImportService service;
  late Property property;

  setUp(() async {
    data = TestData();
    data.stamps.now = DateTime.utc(2026, 11, 29, 15);
    store = FakeFileStore(clock: data.stamps.clock);
    service = PlanImportService(
      db: data.db,
      plans: data.plans,
      properties: data.properties,
      documents: data.documents,
      planDocuments: data.planDocuments,
      store: store,
    );
    property = await data.property();
  });
  tearDown(() => data.close());

  /// A `planSource` document row of [propertyId] (this property by
  /// default), with no copy.
  Future<Document> documentRow(String name, {String? propertyId}) =>
      data.documents.add(
        propertyId: propertyId ?? property.id,
        kind: DocumentKind.planSource,
        fileName: name,
        localPath: 'documents/${propertyId ?? property.id}/$name',
        mimeType: 'application/pdf',
      );

  /// Row [id] of [table] as raw SQL sees it, deleted or not.
  Future<Map<String, Object?>> rawRow(String table, String id) async => Map.of(
    (await data.db
            .customSelect(
              'SELECT * FROM $table WHERE id = ?',
              variables: [Variable.withString(id)],
            )
            .getSingle())
        .data,
  );

  Future<List<Map<String, Object?>>> rawRows(String table) async => [
    for (final row
        in await data.db.customSelect('SELECT * FROM $table ORDER BY id').get())
      Map.of(row.data),
  ];

  Future<List<String>> titles(String versionId) async => [
    for (final d in await data.planDocuments.documentsFor(versionId)) d.title,
  ];

  Future<List<String>> linkedIds(String versionId) async => [
    for (final l in await data.planDocuments.linksFor(versionId)) l.documentId,
  ];

  /// Saves version 1 with one practice and A.pdf then B.pdf attached
  /// through the import (copies in the fake store), then deletes B.pdf's
  /// document row only, as a restore from elsewhere could leave it. Returns
  /// the version and the two documents as stored after that.
  Future<(PlanVersion, Document, Document)> planWithDeletedB() async {
    final draft = (await service.openDraft(property.id))!;
    await data.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(
        startYear: Value(2026),
        activities: Value([Activity.habitatControl]),
      ),
    );
    await data.plans.addPractice(
      draft.id,
      PracticeFields(
        activity: Activity.habitatControl,
        description: 'Brush management',
        unit: PracticeUnit.acres,
      ),
    );
    await service.attachFiles(draft.id, [
      pickedFile('A.pdf'),
      pickedFile('B.pdf'),
    ]);
    final version = await data.plans.activateDraft(draft.id);
    final [a, b] = await data.planDocuments.documentsFor(version.id);
    data.stamps.advance(const Duration(hours: 1));
    await data.documents.softDelete(b.id);
    data.stamps.advance(const Duration(hours: 1));
    final deletedB = (await data.planDocuments.documentsFor(version.id))[1];
    return (version, a, deletedB);
  }

  group('S03-31 AC1: link takes a deleted document', () {
    late PlanVersion draft;

    setUp(() async {
      draft = await data.plans.getOrCreateDraft(property.id);
    });

    test('S03-31 AC1: a deleted document of the property is linked like a '
        'live one, at the end in the order given, and its row is not '
        'written', () async {
      final a = await documentRow('A.pdf');
      final b = await documentRow('B.pdf');
      final c = await documentRow('C.pdf');
      await data.planDocuments.link(draft.id, [a.id]);
      await data.documents.softDelete(b.id);
      final before = await rawRow('documents', b.id);
      expect(before['deleted_at'], isNotNull);
      data.stamps.advance(const Duration(hours: 1));

      final links = await data.planDocuments.link(draft.id, [c.id, b.id]);

      expect([for (final l in links) l.documentId], [a.id, c.id, b.id]);
      expect([for (final l in links) l.position], [1, 2, 3]);
      expect(await rawRow('documents', b.id), before);
    });

    test('S03-31 AC1: still refused with an ArgumentError, writing '
        'nothing: no documents row, another property\'s document (deleted '
        'or not), one already linked, one listed twice', () async {
      final other = await data.property('Other Ranch');
      final a = await documentRow('A.pdf');
      final deleted = await documentRow('Deleted.pdf');
      await data.documents.softDelete(deleted.id);
      final foreign = await documentRow('Foreign.pdf', propertyId: other.id);
      final foreignDeleted = await documentRow(
        'Foreign gone.pdf',
        propertyId: other.id,
      );
      await data.documents.softDelete(foreignDeleted.id);
      await data.planDocuments.link(draft.id, [a.id]);
      final links = await rawRows('plan_documents');
      final documents = await rawRows('documents');

      for (final ids in [
        [deleted.id, 'no-such-document'],
        [deleted.id, foreign.id],
        [deleted.id, foreignDeleted.id],
        [deleted.id, a.id],
        [deleted.id, deleted.id],
      ]) {
        await expectLater(
          data.planDocuments.link(draft.id, ids),
          throwsArgumentError,
          reason: '$ids',
        );
        await expectLater(
          data.planDocuments.replaceLinks(draft.id, [a.id, ...ids]),
          throwsArgumentError,
          reason: 'replaceLinks $ids',
        );
      }
      expect(await rawRows('plan_documents'), links);
      expect(await rawRows('documents'), documents);
    });

    test(
      'S03-31 AC1: replaceLinks links a deleted document, as link does',
      () async {
        final a = await documentRow('A.pdf');
        final b = await documentRow('B.pdf');
        await data.documents.softDelete(b.id);
        final before = await rawRow('documents', b.id);
        await data.planDocuments.link(draft.id, [a.id]);

        final removed = await data.planDocuments.replaceLinks(draft.id, [
          b.id,
          a.id,
        ]);

        expect(removed, isEmpty);
        expect(await linkedIds(draft.id), [b.id, a.id]);
        expect(await rawRow('documents', b.id), before);
      },
    );
  });

  group('S03-31 AC2: documentsFor keeps a deleted document', () {
    test('S03-31 AC2: documentsFor and watchDocumentsFor return A.pdf and '
        'B.pdf in link order, B.pdf with its deletedAt set; linksFor is '
        'unchanged', () async {
      final (version, a, b) = await planWithDeletedB();
      final documents = await data.planDocuments.documentsFor(version.id);
      expect([for (final d in documents) d.id], [a.id, b.id]);
      expect(documents[0].deletedAt, isNull);
      expect(documents[1].deletedAt, isNotNull);
      expect(await titles(version.id), ['A.pdf', 'B.pdf (deleted)']);

      final watched = await data.planDocuments
          .watchDocumentsFor(version.id)
          .first;
      expect(watched, documents);

      final links = await data.planDocuments.linksFor(version.id);
      expect([for (final l in links) l.documentId], [a.id, b.id]);
      expect([for (final l in links) l.position], [1, 2]);
    });

    test('S03-31 AC2: a deleted link is still left out, whatever its '
        'document', () async {
      final draft = await data.plans.getOrCreateDraft(property.id);
      final a = await documentRow('A.pdf');
      final b = await documentRow('B.pdf');
      final c = await documentRow('C.pdf');
      await data.planDocuments.link(draft.id, [a.id, b.id, c.id]);
      await data.documents.softDelete(b.id);
      await data.planDocuments.unlink(draft.id, b.id);
      await data.planDocuments.unlink(draft.id, c.id);

      expect(await titles(draft.id), ['A.pdf']);
      expect(
        await data.planDocuments.watchDocumentsFor(draft.id).first,
        hasLength(1),
      );
    });

    test('S03-31 AC2: watchDocumentsFor emits again when a linked '
        'document is deleted, keeping it', () async {
      final draft = await data.plans.getOrCreateDraft(property.id);
      final a = await documentRow('A.pdf');
      final b = await documentRow('B.pdf');
      await data.planDocuments.link(draft.id, [a.id, b.id]);
      final emitted = <List<String>>[];
      final subscription = data.planDocuments
          .watchDocumentsFor(draft.id)
          .listen((docs) => emitted.add([for (final d in docs) d.title]));
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      await data.documents.softDelete(b.id);
      await pumpEventQueue();
      expect(emitted.last, ['A.pdf', 'B.pdf (deleted)']);
    });
  });

  group('S03-31 AC3: "Edit plan" with a deleted file', () {
    test('S03-31 AC3: Edit plan starts, and the draft links A.pdf and '
        'B.pdf in that order', () async {
      final (version, a, b) = await planWithDeletedB();
      final draft = (await service.openEditDraft(property.id))!;
      expect(await linkedIds(draft.id), [a.id, b.id]);
      expect(await titles(draft.id), ['A.pdf', 'B.pdf (deleted)']);
      expect(await linkedIds(version.id), [a.id, b.id]);
    });

    test('S03-31 AC3: saving in place leaves the version linking both, '
        'and B.pdf\'s row and copy as they were', () async {
      final (version, a, b) = await planWithDeletedB();
      final bRow = await rawRow('documents', b.id);
      final draft = (await service.openEditDraft(property.id))!;
      final result = await service.saveEdit(draft.id);
      expect(result.inPlace, isTrue);
      expect(result.version.id, version.id);
      expect(result.releasedFiles, isEmpty);
      expect(await linkedIds(version.id), [a.id, b.id]);
      expect(await rawRow('documents', b.id), bRow);
      expect(store.files.keys, contains(b.fileKey!.relativePath));
      expect(store.deleted, isEmpty);
    });

    test('S03-31 AC3: "Save as version" gives the new version both, in '
        'order', () async {
      final (version, a, b) = await planWithDeletedB();
      final practice = (await data.plans.getPractices(version.id)).single;
      await data.entries.add(
        EntryFields(
          propertyId: property.id,
          practiceKey: practice.practiceKey,
          activity: Activity.habitatControl,
          startDate: DateTime.utc(2026, 3, 1),
          amount: 5,
          unit: PracticeUnit.acres,
        ),
      );
      final draft = (await service.openEditDraft(property.id))!;
      final result = await service.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 7, 1),
        changeNote: 'New targets',
      );
      expect(result.inPlace, isFalse);
      expect(await linkedIds(result.version.id), [a.id, b.id]);
      expect(await linkedIds(version.id), [a.id, b.id]);
      expect(store.deleted, isEmpty);
    });

    test('S03-31 AC3: discarding the edit leaves the links and both '
        'documents as they were, deletes no copy, and counts no file as '
        'attached during the edit', () async {
      final (version, _, _) = await planWithDeletedB();
      final draft = (await service.openEditDraft(property.id))!;
      final documents = await rawRows('documents');
      final baseLinks = await data.planDocuments.linksFor(version.id);

      expect(
        attachedDuringEdit(
          [
            for (final d in await data.planDocuments.documentsFor(draft.id))
              d.id,
          ],
          [
            for (final d in await data.planDocuments.documentsFor(version.id))
              d.id,
          ],
        ),
        0,
      );

      await service.discardEdit(draft.id);
      expect(await data.planDocuments.linksFor(version.id), baseLinks);
      expect(await rawRows('documents'), documents);
      expect(store.deleted, isEmpty);
    });
  });

  group('S03-31 AC4: the sweep keeps a linked deleted file', () {
    FileSweep sweep() => FileSweep(
      store: store,
      documents: data.documents,
      planDocuments: data.planDocuments,
      clock: data.stamps.clock,
    );

    test('S03-31 AC4: the copy is kept while a version or draft that '
        'isn\'t deleted links it; after the last link goes, the next sweep '
        'deletes it', () async {
      final (version, a, b) = await planWithDeletedB();
      final bPath = b.fileKey!.relativePath;
      final aPath = a.fileKey!.relativePath;
      data.stamps.advance(const Duration(days: 3));

      expect(await sweep().run(), isEmpty);
      expect(store.files.keys, containsAll([aPath, bPath]));

      // An edit draft links it too; removing it there leaves the version's
      // link, so it is still kept.
      final draft = (await service.openEditDraft(property.id))!;
      await service.removeFile(draft.id, b.id);
      expect(await sweep().run(), isEmpty);
      expect(store.files.keys, contains(bPath));

      // Saving the edit unlinks it from the version: nothing links it now.
      await service.saveEdit(draft.id);
      expect(await linkedIds(version.id), [a.id]);
      expect(store.files.keys, contains(bPath), reason: 'not at once');
      expect(await sweep().run(), [bPath]);
      expect(store.files.keys, [aPath]);
    });

    test(
      'S03-31 AC4: showing and moving B.pdf never deletes its copy',
      () async {
        await planWithDeletedB();
        final draft = (await service.openEditDraft(property.id))!;
        final b = (await data.planDocuments.documentsFor(draft.id))[1];
        await data.planDocuments.watchDocumentsFor(draft.id).first;
        await service.moveFile(draft.id, b.id, 1);
        await service.moveFile(draft.id, b.id, 2);
        expect(store.deleted, isEmpty);
        expect(store.files.keys, contains(b.fileKey!.relativePath));
      },
    );
  });

  group('S03-31 AC7: File options on a deleted file', () {
    late PlanVersion draft;
    late Document a;
    late Document b;

    setUp(() async {
      await planWithDeletedB();
      draft = (await service.openEditDraft(property.id))!;
      [a, b] = await data.planDocuments.documentsFor(draft.id);
    });

    test('S03-31 AC7: Move up and Move down move it like any file', () async {
      await service.moveFile(draft.id, b.id, 1);
      expect(await linkedIds(draft.id), [b.id, a.id]);
      await service.moveFile(draft.id, b.id, 2);
      expect(await linkedIds(draft.id), [a.id, b.id]);
    });

    test('S03-31 AC7: Remove unlinks it; its row stays as it was, not '
        'stamped again, and its copy isn\'t deleted at once', () async {
      final before = await rawRow('documents', b.id);
      data.stamps.advance(const Duration(hours: 1));
      await service.removeFile(draft.id, b.id);
      expect(await linkedIds(draft.id), [a.id]);
      expect(await rawRow('documents', b.id), before);
      expect(store.deleted, isEmpty);
      expect(await data.planDocuments.release(b.id), isNull);
    });

    test('S03-31 AC7: Remove all unlinks both; B.pdf\'s row stays as it '
        'was and no copy is deleted, since the saved version still links '
        'them', () async {
      final before = await rawRow('documents', b.id);
      data.stamps.advance(const Duration(hours: 1));
      await service.removeAllFiles(draft.id);
      expect(await linkedIds(draft.id), isEmpty);
      expect(await rawRow('documents', b.id), before);
      expect(store.deleted, isEmpty);
    });

    test('S03-31 AC7: Replace puts the new file in its place and removes '
        'B.pdf as Remove does', () async {
      final before = await rawRow('documents', b.id);
      data.stamps.advance(const Duration(hours: 1));
      final c = await service.replaceFile(draft.id, b.id, pickedFile('C.pdf'));
      expect(await linkedIds(draft.id), [a.id, c.id]);
      expect(await rawRow('documents', b.id), before);
      expect(store.deleted, isEmpty);
    });

    test('S03-31 AC7: the limits count B.pdf as one of the files, with its '
        'size', () async {
      // A.pdf and B.pdf are 2.4 MB each: 4.8 MB attached. A 296 MB file
      // fits only if B.pdf weren't counted.
      await expectLater(
        service.attachFiles(draft.id, [
          for (var i = 0; i < 6; i++) pickedFile('Big $i.pdf', size: 49400000),
        ]),
        throwsA(isA<AttachmentLimitExceeded>()),
      );
      // Without B.pdf, the same pick fits.
      await service.removeFile(draft.id, b.id);
      await service.attachFiles(draft.id, [
        for (var i = 0; i < 6; i++) pickedFile('Big $i.pdf', size: 49400000),
      ]);
      expect(await linkedIds(draft.id), hasLength(7));
    });

    test('S03-31 AC7: the file count limit counts B.pdf', () async {
      await expectLater(
        service.attachFiles(draft.id, [
          for (var i = 0; i < 99; i++) pickedFile('P$i.jpg', size: 1000),
        ]),
        throwsA(isA<AttachmentLimitExceeded>()),
      );
      await service.attachFiles(draft.id, [
        for (var i = 0; i < 98; i++) pickedFile('P$i.jpg', size: 1000),
      ]);
      expect(await linkedIds(draft.id), hasLength(100));
    });
  });
}
