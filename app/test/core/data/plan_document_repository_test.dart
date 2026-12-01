// S02-5 AC11: the attached files of plan versions.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';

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

  Future<Document> file(String name, String mimeType) => data.documents.add(
    propertyId: property.id,
    kind: DocumentKind.planSource,
    fileName: name,
    localPath: 'documents/${property.id}/$name',
    mimeType: mimeType,
  );

  Future<List<String>> names(String versionId) async => [
    for (final d in await data.planDocuments.documentsFor(versionId))
      d.fileName,
  ];

  Future<List<int>> positions(String versionId) async => [
    for (final l in await data.planDocuments.linksFor(versionId)) l.position,
  ];

  test('S02-5 AC11: documents and page photos link in one list, in order, and move reorders them', () async {
    final pdf = await file('Plan.pdf', 'application/pdf');
    final jpeg = await file('Page 2.jpg', 'image/jpeg');
    final docx = await file(
      'Amendment.docx',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    );

    await data.planDocuments.link(draft.id, [pdf.id]);
    await data.planDocuments.link(draft.id, [jpeg.id, docx.id]);

    expect(await names(draft.id), ['Plan.pdf', 'Page 2.jpg', 'Amendment.docx']);
    expect(await positions(draft.id), [1, 2, 3]);

    await data.planDocuments.move(draft.id, docx.id, 1);
    expect(await names(draft.id), ['Amendment.docx', 'Plan.pdf', 'Page 2.jpg']);
    expect(await positions(draft.id), [1, 2, 3]);

    await data.planDocuments.move(draft.id, docx.id, 3);
    expect(await names(draft.id), ['Plan.pdf', 'Page 2.jpg', 'Amendment.docx']);
    await expectLater(
      data.planDocuments.move(draft.id, docx.id, 4),
      throwsArgumentError,
    );
    await expectLater(
      data.planDocuments.move(draft.id, docx.id, 0),
      throwsArgumentError,
    );
  });

  // Changed by S03-31 AC2 (Q110): a live link to a deleted document is
  // listed, with its deletedAt set; a deleted link is still left out.
  test('S02-5 AC11, S03-31 AC2: unlink closes the gap; deleted links are left out and a deleted document stays listed', () async {
    final a = await file('a.pdf', 'application/pdf');
    final b = await file('b.jpg', 'image/jpeg');
    final c = await file('c.png', 'image/png');
    await data.planDocuments.link(draft.id, [a.id, b.id, c.id]);

    await data.planDocuments.unlink(draft.id, b.id);
    expect(await names(draft.id), ['a.pdf', 'c.png']);
    expect(await positions(draft.id), [1, 2]);

    await data.documents.softDelete(c.id);
    expect(await names(draft.id), ['a.pdf', 'c.png']);
    expect(
      (await data.planDocuments.documentsFor(draft.id)).last.deletedAt,
      isNotNull,
    );

    // Unlinking something that isn't linked changes nothing.
    await data.planDocuments.unlink(draft.id, b.id);
    expect(await positions(draft.id), [1, 2]);

    await data.planDocuments.link(draft.id, [b.id]);
    expect(await positions(draft.id), [1, 2, 3]);
  });

  test(
    'S02-5 AC11: watchDocumentsFor emits the list again when it changes',
    () async {
      final a = await file('a.pdf', 'application/pdf');
      final b = await file('b.jpg', 'image/jpeg');
      final emitted = <List<String>>[];
      final subscription = data.planDocuments
          .watchDocumentsFor(draft.id)
          .listen((docs) => emitted.add([for (final d in docs) d.fileName]));
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      await data.planDocuments.link(draft.id, [a.id, b.id]);
      await pumpEventQueue();
      await data.planDocuments.move(draft.id, b.id, 1);
      await pumpEventQueue();
      expect(emitted.first, isEmpty);
      expect(emitted.last, ['b.jpg', 'a.pdf']);
    },
  );

  test('S02-5 AC11: link refuses a missing, foreign or already linked document, and writes nothing', () async {
    final a = await file('a.pdf', 'application/pdf');
    await data.planDocuments.link(draft.id, [a.id]);
    final other = await data.property('Other');
    final foreign = await data.documents.add(
      propertyId: other.id,
      kind: DocumentKind.planSource,
      fileName: 'foreign.pdf',
      localPath: 'documents/foreign.pdf',
    );
    final b = await file('b.pdf', 'application/pdf');
    for (final ids in [
      ['missing'],
      [foreign.id],
      [a.id],
      [b.id, b.id],
    ]) {
      await expectLater(
        data.planDocuments.link(draft.id, ids),
        throwsArgumentError,
        reason: '$ids',
      );
    }
    expect(await names(draft.id), ['a.pdf']);
    expect(await data.rawCount('plan_documents'), 1);
  });

  test('S02-5 AC11: two versions can link the same document', () async {
    final a = await file('a.pdf', 'application/pdf');
    await data.planDocuments.link(draft.id, [a.id]);
    final plan = await data.activePlan((await data.property('Second')).id);
    final shared = await data.documents.add(
      propertyId: plan.propertyId,
      kind: DocumentKind.planSource,
      fileName: 'shared.pdf',
      localPath: 'documents/shared.pdf',
    );
    final next = await data.plans.getOrCreateDraft(plan.propertyId);
    await data.planDocuments.link(plan.id, [shared.id]);
    await data.planDocuments.link(next.id, [shared.id]);
    expect(await names(plan.id), ['shared.pdf']);
    expect(await names(next.id), ['shared.pdf']);
  });

  test('S02-5 AC11: releaseIfUnlinked deletes a document only when no live version links it, and returns its path', () async {
    final plan = await data.activePlan((await data.property('Second')).id);
    final next = await data.plans.getOrCreateDraft(plan.propertyId);
    final shared = await data.documents.add(
      propertyId: plan.propertyId,
      kind: DocumentKind.planSource,
      fileName: 'shared.pdf',
      localPath: 'documents/shared.pdf',
    );
    await data.planDocuments.link(plan.id, [shared.id]);
    await data.planDocuments.link(next.id, [shared.id]);

    await data.planDocuments.unlink(next.id, shared.id);
    expect(await data.planDocuments.releaseIfUnlinked(shared.id), isNull);
    expect(await data.documents.getById(shared.id), isNotNull);

    await data.planDocuments.unlink(plan.id, shared.id);
    expect(
      await data.planDocuments.releaseIfUnlinked(shared.id),
      'documents/shared.pdf',
    );
    expect(await data.documents.getById(shared.id), isNull);
    expect(await data.rawCount('documents', 'deleted_at IS NOT NULL'), 1);
    // Already released: nothing more.
    expect(await data.planDocuments.releaseIfUnlinked(shared.id), isNull);
  });

  test(
    'S02-5 AC11: a link from a deleted draft doesn\'t keep a document',
    () async {
      final a = await file('a.pdf', 'application/pdf');
      await data.planDocuments.link(draft.id, [a.id]);
      expect(await data.planDocuments.releaseIfUnlinked(a.id), isNull);
      await data.plans.discardDraft(draft.id);
      expect(await data.planDocuments.releaseIfUnlinked(a.id), a.localPath);
    },
  );

  test(
    'S02-5 AC11: link, unlink and move each run in one transaction',
    () async {
      final a = await file('a.pdf', 'application/pdf');
      final b = await file('b.pdf', 'application/pdf');
      await data.planDocuments.link(draft.id, [a.id, b.id]);
      await expectLater(
        data.db.transaction(() async {
          await data.planDocuments.move(draft.id, b.id, 1);
          await data.planDocuments.unlink(draft.id, a.id);
          throw StateError('undo');
        }),
        throwsStateError,
      );
      expect(await names(draft.id), ['a.pdf', 'b.pdf']);
      expect(await positions(draft.id), [1, 2]);
    },
  );
}
