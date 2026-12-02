// QA round 13b, S03-18 AC12 with observations 230 and 231: probes beyond
// the developer's tests. A receipt at exactly 30 days, a property letter
// (no entry) past 30 days, an unknown-type letter on the property, and a
// second sweep that writes nothing more.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late Directory root;
  late FileSweep sweep;
  late Property property;
  late String entryId;
  final now = DateTime.utc(2027, 3, 1, 12);
  final old = DateTime.utc(2026, 1, 1);

  setUp(() async {
    data = TestData();
    data.stamps.now = DateTime.utc(2026, 12, 31, 12);
    root = await Directory.systemTemp.createTemp('qa13b_sweep_documents');
    sweep = FileSweep(
      store: LocalFileStore(() async => root),
      documents: data.documents,
      planDocuments: data.planDocuments,
      clock: () => now,
    );
    property = await data.property();
    entryId = (await data.entries.add(
      EntryFields(
        propertyId: property.id,
        activity: Activity.supplementalFood,
        startDate: DateTime.utc(2026, 3, 14),
        description: 'Filled the feeders',
      ),
    )).id;
  });
  tearDown(() async {
    await data.close();
    await root.delete(recursive: true);
  });

  File put(String relativePath) {
    final file = File(p.joinAll([root.path, ...p.posix.split(relativePath)]))
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(relativePath);
    file.setLastModifiedSync(old);
    return file;
  }

  Future<Document> attach({
    required String name,
    required String mimeType,
    required DocumentKind kind,
    String? entry,
  }) async => (await data.documents.addAttached(
    [
      PreparedDocument(
        id: newId(),
        propertyId: property.id,
        kind: kind,
        fileName: name,
        mimeType: mimeType,
        sizeBytes: 1200,
        contentHash: 'f' * 64,
      ),
    ],
    propertyId: property.id,
    entryId: entry,
  )).single;

  Future<void> deletedAt(Document row, DateTime at) => data.db.customStatement(
    'UPDATE documents SET deleted_at = ? WHERE id = ?',
    [at.toIso8601String(), row.id],
  );

  Future<FileState> stateOf(String id) => (data.db.select(
    data.db.fileStates,
  )..where((f) => f.fileId.equals(id))).getSingle();

  test('QA S03-18 AC12 (observation 230): a receipt deleted exactly 30 days '
      'ago keeps its file and its file_states row as it was; at 30 days and '
      '1 second both follow', () async {
    final row = await attach(
      name: 'Feed store.pdf',
      mimeType: 'application/pdf',
      kind: DocumentKind.receipt,
      entry: entryId,
    );
    final file = put(row.fileKey!.relativePath);
    await deletedAt(row, now.subtract(const Duration(days: 30)));
    expect(await sweep.run(), isEmpty);
    expect(file.existsSync(), isTrue);
    final kept = await stateOf(row.id);
    expect(kept.hasOriginal, isTrue);
    expect(kept.uploadState, 'queued');

    await deletedAt(row, now.subtract(const Duration(days: 30, seconds: 1)));
    expect(await sweep.run(), [row.fileKey!.relativePath]);
    final gone = await stateOf(row.id);
    expect(gone.hasOriginal, isFalse);
    expect(gone.uploadState, isNull);
  });

  test('QA S03-18 AC12 (observation 230): a property letter (on no entry) '
      'deleted 31 days ago: its file goes and its row says no original, '
      'nothing queued; a second sweep deletes and writes nothing', () async {
    final row = await attach(
      name: 'Appraisal district.pdf',
      mimeType: 'application/pdf',
      kind: DocumentKind.letter,
    );
    put(row.fileKey!.relativePath);
    await deletedAt(row, now.subtract(const Duration(days: 31)));
    expect(await sweep.run(), [row.fileKey!.relativePath]);
    final first = await stateOf(row.id);
    expect(first.hasOriginal, isFalse);
    expect(first.uploadState, isNull);

    expect(await sweep.run(), isEmpty);
    final second = await stateOf(row.id);
    expect(second.updatedAt, first.updatedAt);
  });

  test('QA S03-18 AC12 (observation 231): a live property letter of a type '
      "this version doesn't know keeps its file, however old, and its "
      'file_states row keeps has_original', () async {
    final row = await attach(
      name: 'Survey.dwg',
      mimeType: 'application/acad',
      kind: DocumentKind.letter,
    );
    expect(row.fileKey, isNull, reason: 'a type this version lacks');
    final file = put('${documentStem(row.propertyId, row.id)}.dwg');
    expect(await sweep.run(), isEmpty);
    expect(file.existsSync(), isTrue);
    expect((await stateOf(row.id)).hasOriginal, isTrue);
  });
}
