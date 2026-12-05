// S03-7 AC13: a file's content hash, set when a plan file is saved and
// filled for documents saved before schema 3 by a pass after the database
// opens (D12, F7).
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/content_hash_backfill.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';
import 'package:wildlife_plan_tracker/start_up.dart';

import '../../support/test_app.dart' show FakeFileStore, TestApp;
import 'data_test_helpers.dart';

PickedFile _picked(String name, List<int> bytes) => PickedFile(
  name: name,
  sizeBytes: bytes.length,
  openRead: () => Stream.value(bytes),
);

/// A store whose hashing fails for the files in [failing].
class _FailingHashes extends FakeFileStore {
  _FailingHashes(this.failing);

  final Set<String> failing;

  @override
  Future<String?> sha256Of(FileKey key) async {
    if (failing.contains(key.rowId)) {
      throw const FileSystemException('unreadable');
    }
    return super.sha256Of(key);
  }
}

void main() {
  late TestData data;
  late Directory dir;
  late LocalFileStore store;
  late String propertyId;

  setUp(() async {
    data = TestData();
    dir = await Directory.systemTemp.createTemp('content_hash_test');
    store = LocalFileStore(() async => dir);
    propertyId = (await data.property()).id;
  });
  tearDown(() async {
    await data.close();
    await dir.delete(recursive: true);
  });

  /// A document row saved as v0.2.0 saved it: no content hash.
  Future<Document> oldDocument(
    String name, {
    List<int>? bytes,
    DocumentKind kind = DocumentKind.planSource,
  }) async {
    final document = await data.documents.add(
      id: newId(),
      propertyId: propertyId,
      kind: kind,
      fileName: name,
      localPath: 'unused',
      mimeType: 'application/pdf',
    );
    if (bytes != null) {
      await store.save(document.fileKey!, _picked(name, bytes));
    }
    return document;
  }

  test('S03-7 AC13: a plan file saved after the upgrade has its SHA-256 in '
      'lowercase hex as content_hash', () async {
    final service = PlanImportService(
      db: data.db,
      plans: data.plans,
      properties: data.properties,
      documents: data.documents,
      planDocuments: data.planDocuments,
      store: store,
    );
    final draft = (await service.openDraft(propertyId))!;
    final bytes = utf8.encode('%PDF-1.7 the plan');
    final added = await service.attachFiles(draft.id, [
      _picked('Plan 2026.pdf', bytes),
    ]);
    final expected = sha256.convert(bytes).toString();
    expect(expected, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(added.single.contentHash, expected);
    expect(
      (await data.documents.getById(added.single.id))!.contentHash,
      expected,
    );
    expect(await store.sha256Of(added.single.fileKey!), expected);
  });

  test('S03-7 AC13: the pass fills each live document\'s missing hash from '
      'its file, skips a missing file without stopping, and leaves deleted '
      'documents, the stamps and the history alone', () async {
    final a = await oldDocument('A.pdf', bytes: [1, 2, 3]);
    final missing = await oldDocument('Missing.pdf');
    final b = await oldDocument('B.pdf', bytes: [4, 5, 6]);
    final deleted = await oldDocument('Deleted.pdf', bytes: [7]);
    await data.documents.softDelete(deleted.id);
    final receipt = await oldDocument(
      'Receipt.pdf',
      bytes: [8, 9],
      kind: DocumentKind.receipt,
    );
    data.stamps.advance(const Duration(days: 1));

    final backfill = ContentHashBackfill(
      store: store,
      documents: data.documents,
    );
    final filled = await backfill.run();
    expect(filled, unorderedEquals([a.id, b.id, receipt.id]));

    Future<Document> row(String id) async =>
        (await (data.db.select(
          data.db.documents,
        )..where((d) => d.id.equals(id))).getSingle());
    expect((await row(a.id)).contentHash, sha256.convert([1, 2, 3]).toString());
    expect((await row(b.id)).contentHash, sha256.convert([4, 5, 6]).toString());
    expect(
      (await row(receipt.id)).contentHash,
      sha256.convert([8, 9]).toString(),
    );
    expect((await row(missing.id)).contentHash, isNull);
    expect((await row(deleted.id)).contentHash, isNull);
    // Not an edit: the rows aren't stamped, and nothing is recorded.
    expect((await row(a.id)).updatedAt, a.updatedAt);
    expect(await data.rawCount('changes'), 0);

    // Run again: nothing more to fill; the missing file is still skipped.
    expect(await backfill.run(), isEmpty);
  });

  test('S03-7 AC13: a file that can\'t be read is skipped and the pass goes '
      'on', () async {
    final fake = _FailingHashes({});
    final documents = DocumentRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    );
    final first = await documents.add(
      id: newId(),
      propertyId: propertyId,
      kind: DocumentKind.planSource,
      fileName: 'First.pdf',
      localPath: 'unused',
      mimeType: 'application/pdf',
    );
    final second = await documents.add(
      id: newId(),
      propertyId: propertyId,
      kind: DocumentKind.planSource,
      fileName: 'Second.pdf',
      localPath: 'unused',
      mimeType: 'application/pdf',
    );
    for (final d in [first, second]) {
      fake.files[d.fileKey!.relativePath] = 10;
    }
    fake.failing.add(first.id);

    final filled = await ContentHashBackfill(
      store: fake,
      documents: documents,
    ).run();
    expect(filled, [second.id]);
    expect((await documents.getById(first.id))!.contentHash, isNull);
  });

  test('S03-7 AC13: a hash is set once: filling it again with another value '
      'is refused, with the same value changes nothing', () async {
    final a = await oldDocument('A.pdf', bytes: [1]);
    final hash = sha256.convert([1]).toString();
    await data.documents.fillContentHash(a.id, hash);
    await data.documents.fillContentHash(a.id, hash);
    await expectLater(
      data.documents.fillContentHash(a.id, sha256.convert([2]).toString()),
      throwsStateError,
    );
    expect((await data.documents.getById(a.id))!.contentHash, hash);
  });

  test('S03-7 AC13: the pass runs in the start-up tasks after the first '
      'frame, not in the migration', () async {
    final app = TestApp();
    final property = await app.addProperty('Home Ranch');
    final documents = DocumentRepository(
      app.db,
      clock: app.clock,
      currentUserId: () async => 'user-1',
    );
    final old = await documents.add(
      id: newId(),
      propertyId: property.id,
      kind: DocumentKind.planSource,
      fileName: 'Plan.pdf',
      localPath: 'unused',
      mimeType: 'application/pdf',
    );
    app.store.files[old.fileKey!.relativePath] = 10;
    final container = ProviderContainer(overrides: app.overrides);
    addTearDown(container.dispose);

    await runStartUpTasks(container);

    expect(
      (await documents.getById(old.id))!.contentHash,
      await app.store.sha256Of(old.fileKey!),
    );
  });
}
