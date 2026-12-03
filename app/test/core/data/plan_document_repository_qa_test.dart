// QA tests for S02-5 AC11 (PlanDocumentRepository) and AC12 (the Sprint 1
// import flow on plan_documents).
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';

import '../../support/test_app.dart'
    show AttachDocument, FakeFileStore, pickedFile;
import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late Property property;
  late PlanVersion draft;

  setUp(() async {
    data = TestData();
    property = await data.property();
    draft = await data.plans.getOrCreateDraft(property.id);
  });
  tearDown(() => data.close());

  Future<Document> file(String name, {String? propertyId}) =>
      data.documents.add(
        propertyId: propertyId ?? property.id,
        kind: DocumentKind.planSource,
        fileName: name,
        localPath: 'documents/${propertyId ?? property.id}/$name',
      );

  Future<List<String>> names(String versionId) async => [
    for (final d in await data.planDocuments.documentsFor(versionId))
      d.fileName,
  ];

  Future<List<int>> positions(String versionId) async => [
    for (final l in await data.planDocuments.linksFor(versionId)) l.position,
  ];

  /// Every link row of [versionId], deleted or not, as raw SQL sees it.
  Future<List<Map<String, Object?>>> rawLinks(String versionId) async => [
    for (final row
        in await data.db
            .customSelect(
              'SELECT * FROM plan_documents WHERE plan_version_id = ? '
              'ORDER BY created_at, id',
              variables: [Variable(versionId)],
            )
            .get())
      Map.of(row.data),
  ];

  /// Makes the next write matching [when] fail, to see that a call that
  /// fails partway leaves nothing half done.
  Future<void> failWrites(String event, String when) => data.db.customStatement(
    'CREATE TRIGGER qa_fail_links BEFORE $event ON plan_documents '
    "WHEN $when BEGIN SELECT RAISE(ABORT, 'QA: refused'); END",
  );

  test('QA S02-5 AC11: link appends after the last live file, also after unlinks, and several at once keep their order', () async {
    final files = [
      for (final n in ['a.pdf', 'b.jpg', 'c.docx', 'd.png', 'e.heic'])
        await file(n),
    ];
    await data.planDocuments.link(draft.id, [files[0].id]);
    await data.planDocuments.link(draft.id, [files[1].id, files[2].id]);
    await data.planDocuments.unlink(draft.id, files[0].id);
    expect(await positions(draft.id), [1, 2]);

    final result = await data.planDocuments.link(draft.id, [
      files[3].id,
      files[4].id,
    ]);
    expect([for (final l in result) l.position], [1, 2, 3, 4]);
    expect(await names(draft.id), ['b.jpg', 'c.docx', 'd.png', 'e.heic']);
    // A document unlinked earlier can be linked again, at the end.
    await data.planDocuments.link(draft.id, [files[0].id]);
    expect(await names(draft.id), [
      'b.jpg',
      'c.docx',
      'd.png',
      'e.heic',
      'a.pdf',
    ]);
    expect(await positions(draft.id), [1, 2, 3, 4, 5]);
    // An empty list changes nothing.
    await data.planDocuments.link(draft.id, []);
    expect(await positions(draft.id), [1, 2, 3, 4, 5]);
  });

  test('QA S02-5 AC11: unlink of the first, middle and last file, and move to the first, last and same place, keep 1 to n', () async {
    final files = [for (var i = 1; i <= 5; i++) await file('f$i.pdf')];
    await data.planDocuments.link(draft.id, [for (final f in files) f.id]);

    await data.planDocuments.unlink(draft.id, files[0].id);
    await data.planDocuments.unlink(draft.id, files[4].id);
    await data.planDocuments.unlink(draft.id, files[2].id);
    expect(await names(draft.id), ['f2.pdf', 'f4.pdf']);
    expect(await positions(draft.id), [1, 2]);

    await data.planDocuments.move(draft.id, files[3].id, 1);
    expect(await names(draft.id), ['f4.pdf', 'f2.pdf']);
    await data.planDocuments.move(draft.id, files[3].id, 2);
    expect(await names(draft.id), ['f2.pdf', 'f4.pdf']);

    // Moving to its own place writes nothing.
    final before = await rawLinks(draft.id);
    data.stamps.advance(const Duration(minutes: 5));
    await data.planDocuments.move(draft.id, files[1].id, 1);
    expect(await rawLinks(draft.id), before);

    // Not linked (unlinked earlier) or out of range: refused.
    await expectLater(
      data.planDocuments.move(draft.id, files[0].id, 1),
      throwsArgumentError,
    );
    await expectLater(
      data.planDocuments.move(draft.id, files[1].id, 3),
      throwsArgumentError,
    );
  });

  test('QA S02-5 AC11: 100 files (IMP-1\'s limit per version) keep 1 to 100, and the last moves to the first place', () async {
    final ids = [for (var i = 1; i <= 100; i++) (await file('page $i.jpg')).id];
    await data.planDocuments.link(draft.id, ids);
    await data.planDocuments.move(draft.id, ids.last, 1);
    expect(await positions(draft.id), [for (var i = 1; i <= 100; i++) i]);
    final ordered = await names(draft.id);
    expect(ordered.first, 'page 100.jpg');
    expect(ordered[1], 'page 1.jpg');
    expect(ordered.last, 'page 99.jpg');
  });

  test(
    'QA S02-5 AC11: a move that fails partway leaves every position as it was',
    () async {
      final files = [for (var i = 1; i <= 4; i++) await file('f$i.pdf')];
      await data.planDocuments.link(draft.id, [for (final f in files) f.id]);
      final before = await rawLinks(draft.id);
      // The renumbering writes several rows; the one getting position 4 fails.
      await failWrites('UPDATE', 'NEW.position = 4');

      await expectLater(
        data.planDocuments.move(draft.id, files[0].id, 4),
        throwsA(isA<SqliteException>()),
      );
      expect(await rawLinks(draft.id), before);
    },
  );

  test('QA S02-5 AC11: an unlink that fails while closing the gap leaves the file linked', () async {
    final files = [for (var i = 1; i <= 3; i++) await file('f$i.pdf')];
    await data.planDocuments.link(draft.id, [for (final f in files) f.id]);
    final before = await rawLinks(draft.id);
    await failWrites('UPDATE', 'NEW.position = 1 AND OLD.position = 2');

    await expectLater(
      data.planDocuments.unlink(draft.id, files[0].id),
      throwsA(isA<SqliteException>()),
    );
    expect(await rawLinks(draft.id), before);
    expect(await names(draft.id), ['f1.pdf', 'f2.pdf', 'f3.pdf']);
  });

  test(
    'QA S02-5 AC11: a link of several files that fails on the second adds none',
    () async {
      final a = await file('a.pdf');
      final b = await file('b.pdf');
      final c = await file('c.pdf');
      await data.planDocuments.link(draft.id, [a.id]);
      await failWrites('INSERT', 'NEW.position = 3');

      await expectLater(
        data.planDocuments.link(draft.id, [b.id, c.id]),
        throwsA(isA<SqliteException>()),
      );
      expect(await names(draft.id), ['a.pdf']);
      expect(await data.rawCount('plan_documents'), 1);
    },
  );

  // Changed by S03-31 AC1 (Q110): a deleted document of the version's
  // property is linked like a live one; a deleted version is still refused.
  test(
    'QA S02-5 AC11, S03-31 AC1: link refuses a deleted version, and links a deleted document',
    () async {
      final a = await file('a.pdf');
      final deleted = await file('deleted.pdf');
      await data.documents.softDelete(deleted.id);
      await data.planDocuments.link(draft.id, [deleted.id]);
      expect(await data.rawCount('plan_documents'), 1);
      await data.plans.discardDraft(draft.id);
      await expectLater(
        data.planDocuments.link(draft.id, [a.id]),
        throwsStateError,
      );
      expect(await data.rawCount('plan_documents'), 1);
    },
  );

  test('QA S02-5 AC11: releaseIfUnlinked keeps a document a live draft or a superseded version links, and ignores missing ids', () async {
    final other = await data.property('Second');
    final plan = await data.activePlan(other.id);
    final shared = await file('shared.pdf', propertyId: other.id);
    await data.planDocuments.link(plan.id, [shared.id]);
    // The plan is superseded (a later version took over); its link still
    // keeps the file.
    await data.db.customStatement(
      "UPDATE plan_versions SET status = 'superseded' WHERE id = ?",
      [plan.id],
    );
    expect(await data.planDocuments.releaseIfUnlinked(shared.id), isNull);

    final next = await data.plans.getOrCreateDraft(other.id);
    await data.planDocuments.link(next.id, [shared.id]);
    await data.planDocuments.unlink(plan.id, shared.id);
    // Only the live draft links it now.
    expect(await data.planDocuments.releaseIfUnlinked(shared.id), isNull);
    expect(await data.documents.getById(shared.id), isNotNull);

    expect(
      await data.planDocuments.releaseIfUnlinked('no-such-document'),
      isNull,
    );
    expect(await data.rawCount('documents', 'deleted_at IS NOT NULL'), 0);
  });

  // Changed by S03-31 AC2 (Q110): a file whose document is deleted stays
  // in the list, with its deletedAt set.
  test('QA S02-5 AC11, S03-31 AC2: watchDocumentsFor emits when a file\'s document is deleted, keeping it, and emits for unlink', () async {
    final a = await file('a.pdf');
    final b = await file('b.jpg');
    await data.planDocuments.link(draft.id, [a.id, b.id]);
    final emitted = <List<String>>[];
    final subscription = data.planDocuments
        .watchDocumentsFor(draft.id)
        .listen((docs) => emitted.add([for (final d in docs) d.fileName]));
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    final before = emitted.length;
    await data.documents.softDelete(a.id);
    await pumpEventQueue();
    expect(emitted.length, greaterThan(before));
    expect(emitted.last, ['a.pdf', 'b.jpg']);
    expect(
      [
        for (final d in await data.planDocuments.documentsFor(draft.id))
          d.deletedAt != null,
      ],
      [true, false],
    );
    await data.planDocuments.unlink(draft.id, b.id);
    await pumpEventQueue();
    expect(emitted.last, ['a.pdf']);
    await data.planDocuments.unlink(draft.id, a.id);
    await pumpEventQueue();
    expect(emitted.last, isEmpty);
  });

  group('QA S02-5 AC12: the Sprint 1 import flow on plan_documents', () {
    late FakeFileStore store;
    late PlanImportService service;

    setUp(() {
      store = FakeFileStore();
      service = PlanImportService(
        db: data.db,
        plans: data.plans,
        properties: data.properties,
        documents: data.documents,
        planDocuments: data.planDocuments,
        store: store,
      );
    });

    test('QA S02-5 AC12: attach, then replace twice: one live link at position 1, the old links deleted, the old copies deleted', () async {
      final first = await service.attachDocument(
        draft.id,
        pickedFile('Plan 2024.PDF'),
      );
      // S02-10 AC6: each "Replace" replaces one file of the list.
      data.stamps.advance(const Duration(minutes: 1));
      final second = await service.replaceFile(
        draft.id,
        first.id,
        pickedFile('Plan 2025.docx'),
      );
      data.stamps.advance(const Duration(minutes: 1));
      final third = await service.replaceFile(
        draft.id,
        second.id,
        pickedFile('Plan 2026.pdf'),
      );

      final live = await data.planDocuments.linksFor(draft.id);
      expect(
        [for (final l in live) (l.documentId, l.position)],
        [(third.id, 1)],
      );
      final all = await rawLinks(draft.id);
      expect(all, hasLength(3));
      expect(
        [for (final l in all) (l['document_id'], l['deleted_at'] != null)],
        [(first.id, true), (second.id, true), (third.id, false)],
      );
      expect(store.deleted, [first.localPath, second.localPath]);
      expect(store.files.keys, [third.localPath]);
      expect(await data.rawCount('documents', 'deleted_at IS NULL'), 1);
    });

    test('QA S02-5 AC12: replacing a file that a saved version also links keeps that file and its copy', () async {
      final shared = await service.attachDocument(
        draft.id,
        pickedFile('Plan.pdf'),
      );
      // A saved version links the same document (as an "Edit plan" draft
      // will, S02-12).
      final saved = await data.activePlan((await data.property('Other')).id);
      await data.db.customStatement(
        'UPDATE plan_versions SET property_id = ? WHERE id = ?',
        [property.id, saved.id],
      );
      await data.planDocuments.link(saved.id, [shared.id]);

      final replacement = await service.replaceFile(
        draft.id,
        shared.id,
        pickedFile('Plan v2.pdf'),
      );

      expect(await data.documents.getById(shared.id), isNotNull);
      expect(store.deleted, isEmpty);
      expect(
        store.files.keys,
        containsAll([shared.localPath, replacement.localPath]),
      );
      expect(
        [for (final d in await data.planDocuments.documentsFor(saved.id)) d.id],
        [shared.id],
      );
      expect(
        [for (final d in await data.planDocuments.documentsFor(draft.id)) d.id],
        [replacement.id],
      );
    });

    test('QA S02-5 AC12: discarding the draft deletes its links, its file and the copy, and a new draft starts with no file', () async {
      final attached = await service.attachDocument(
        draft.id,
        pickedFile('Plan.pdf'),
      );
      await service.discardDraft(draft.id);

      expect(await data.planDocuments.linksFor(draft.id), isEmpty);
      expect(await data.rawCount('plan_documents', 'deleted_at IS NULL'), 0);
      expect(await data.documents.getById(attached.id), isNull);
      expect(store.deleted, [attached.localPath]);
      final fresh = (await service.openDraft(property.id))!;
      expect(fresh.id, isNot(draft.id));
      expect(await data.planDocuments.documentsFor(fresh.id), isEmpty);
    });

    test('QA S02-5 AC12: a file that can\'t be linked rolls back the whole attach and deletes the new copy', () async {
      final kept = await service.attachDocument(
        draft.id,
        pickedFile('Plan.pdf'),
      );
      await failWrites('INSERT', '1');

      await expectLater(
        service.attachDocument(draft.id, pickedFile('Other.pdf')),
        throwsA(isA<SqliteException>()),
      );
      expect(
        [for (final d in await data.planDocuments.documentsFor(draft.id)) d.id],
        [kept.id],
      );
      expect(store.files.keys, [kept.localPath]);
      expect(store.deleted, hasLength(1));
      expect(await data.rawCount('documents'), 1);
    });
  });
}
