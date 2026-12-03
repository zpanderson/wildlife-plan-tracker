// S03-18 AC12 with observations 230 and 231: the start-up sweep keeps a
// document's file at its row's own path whatever its type, and brings each
// receipt's and document's file_states row in line with the files it keeps.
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

/// A type this version doesn't know (observation 231).
const _xlsx =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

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
    root = await Directory.systemTemp.createTemp('file_sweep_documents');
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

  File onDisk(String relativePath) =>
      File(p.joinAll([root.path, ...p.posix.split(relativePath)]));

  File put(String relativePath) {
    final file = onDisk(relativePath)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(relativePath);
    file.setLastModifiedSync(old);
    return file;
  }

  /// A receipt on the entry, with its `file_states` row (S03-18 AC2).
  Future<Document> receipt({
    String name = 'Feed store.pdf',
    String mimeType = 'application/pdf',
  }) async => (await data.documents.addAttached(
    [
      PreparedDocument(
        id: newId(),
        propertyId: property.id,
        kind: DocumentKind.receipt,
        fileName: name,
        mimeType: mimeType,
        sizeBytes: 1200,
        contentHash: 'e' * 64,
      ),
    ],
    propertyId: property.id,
    entryId: entryId,
  )).single;

  Future<void> deletedDaysAgo(Document row, int days) =>
      data.db.customStatement(
        'UPDATE documents SET deleted_at = ? WHERE id = ?',
        [now.subtract(Duration(days: days)).toIso8601String(), row.id],
      );

  Future<FileState> stateOf(String id) => (data.db.select(
    data.db.fileStates,
  )..where((f) => f.fileId.equals(id))).getSingle();

  String stem(Document row) => documentStem(row.propertyId, row.id)!;

  group('S03-18 AC12 (observation 231): a document of a type this version '
      "doesn't know", () {
    test(
      'S03-18 AC12 (observation 231): a live receipt of an unknown type '
      'keeps its file at documents/<propertyId>/<id>.<ext>, however old',
      () async {
        final row = await receipt(name: 'Budget.xlsx', mimeType: _xlsx);
        expect(row.fileKey, isNull, reason: 'a type this version lacks');
        final file = put('${stem(row)}.xlsx');

        expect(await sweep.run(), isEmpty);
        expect(file.existsSync(), isTrue);
      },
    );

    test('S03-18 AC12 (observation 231): an unknown-type receipt deleted 30 '
        'days ago keeps its file; 31 days ago, it goes', () async {
      final row = await receipt(name: 'Budget.xlsx', mimeType: _xlsx);
      final file = put('${stem(row)}.xlsx');
      await deletedDaysAgo(row, 30);
      expect(await sweep.run(), isEmpty);
      await deletedDaysAgo(row, 31);
      expect(await sweep.run(), ['${stem(row)}.xlsx']);
      expect(file.existsSync(), isFalse);
    });

    test('S03-18 AC12 (observation 231): a plan file of an unknown type keeps '
        'S02-5\'s rule: kept while linked, deleted once released', () async {
      final draft = await data.plans.getOrCreateDraft(property.id);
      final plan = await data.documents.add(
        id: newId(),
        propertyId: property.id,
        kind: DocumentKind.planSource,
        fileName: 'Plan.pages',
        localPath: 'unused',
        mimeType: 'application/vnd.apple.pages',
      );
      expect(plan.fileKey, isNull);
      final file = put('${stem(plan)}.pages');
      await data.planDocuments.link(draft.id, [plan.id]);
      expect(await sweep.run(), isEmpty);

      await data.planDocuments.unlink(draft.id, plan.id);
      await data.documents.softDelete(plan.id);
      expect(await sweep.run(), ['${stem(plan)}.pages']);
      expect(file.existsSync(), isFalse);
    });

    test("S03-18 AC12 (observation 231): only the row's own stem is kept: the "
        "same id in another property's folder, or under photos/, and another "
        'id are strays', () async {
      final row = await receipt(name: 'Budget.xlsx', mimeType: _xlsx);
      final own = put('${stem(row)}.xlsx');
      final strays = [
        'documents/${newId()}/${row.id}.xlsx',
        'photos/${property.id}/${row.id}.xlsx',
        'documents/${property.id}/${newId()}.xlsx',
      ];
      strays.forEach(put);

      expect(await sweep.run(), unorderedEquals(strays));
      expect(own.existsSync(), isTrue);
    });
  });

  group("S03-18 AC12 (observation 230): documents' file_states rows", () {
    test("S03-18 AC12 (observation 230): after the sweep deletes a receipt's "
        'file, its row says no original and nothing queued; a live one with '
        'its file stays as it was', () async {
      final gone = await receipt();
      final kept = await receipt(name: 'Fuel.pdf');
      put(gone.fileKey!.relativePath);
      put(kept.fileKey!.relativePath);
      await deletedDaysAgo(gone, 31);

      expect(await sweep.run(), [gone.fileKey!.relativePath]);

      final goneState = await stateOf(gone.id);
      expect(goneState.hasOriginal, isFalse);
      expect(goneState.uploadState, isNull);
      expect(goneState.updatedAt, now);
      final keptState = await stateOf(kept.id);
      expect(keptState.hasOriginal, isTrue);
      expect(keptState.uploadState, 'queued');
      expect(keptState.updatedAt, isNot(now), reason: 'nothing to write');
    });

    test('S03-18 AC12 (observation 230): a restored database naming a file '
        "this phone doesn't have: the row says no original and nothing "
        'queued; an upload already made stays recorded', () async {
      final missing = await receipt();
      final uploaded = await receipt(name: 'Fuel.pdf');
      await data.db.customStatement(
        "UPDATE file_states SET upload_state = 'uploaded' WHERE file_id = ?",
        [uploaded.id],
      );

      expect(await sweep.run(), isEmpty);

      final missingState = await stateOf(missing.id);
      expect(missingState.hasOriginal, isFalse);
      expect(missingState.uploadState, isNull);
      final uploadedState = await stateOf(uploaded.id);
      expect(uploadedState.hasOriginal, isFalse);
      expect(uploadedState.uploadState, 'uploaded');
      expect(uploadedState.hasDisplay, isFalse);
      expect(uploadedState.displaySizeBytes, isNull);
    });

    test('S03-18 AC12 (observations 230, 231): an unknown-type receipt whose '
        'file is there keeps has_original and its queued upload', () async {
      final row = await receipt(name: 'Budget.xlsx', mimeType: _xlsx);
      put('${stem(row)}.xlsx');
      await data.db.customStatement(
        'UPDATE file_states SET has_original = 0 WHERE file_id = ?',
        [row.id],
      );

      expect(await sweep.run(), isEmpty);

      final state = await stateOf(row.id);
      expect(state.hasOriginal, isTrue);
      expect(state.uploadState, 'queued');
    });
  });
}
