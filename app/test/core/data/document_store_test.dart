import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/document_store.dart';
import 'package:wildlife_plan_tracker/core/data/plan_file_picker.dart';

void main() {
  late Directory root;
  late LocalDocumentStore store;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('document_store_test');
    store = LocalDocumentStore(() async => root);
  });
  tearDown(() => root.delete(recursive: true));

  PickedFile picked(List<int> bytes) => PickedFile(
    name: 'Plan 2024.PDF',
    sizeBytes: bytes.length,
    openRead: () =>
        Stream.fromIterable([bytes.sublist(0, 2), bytes.sublist(2)]),
  );

  test('S01-8 AC7: a picked file is copied to documents/<propertyId>/<documentId>.<ext>', () async {
    final stored = await store.save(
      file: picked([1, 2, 3, 4, 5]),
      propertyId: 'property-1',
      documentId: 'doc-1',
      extension: 'pdf',
    );

    expect(stored.localPath, 'documents/property-1/doc-1.pdf');
    expect(stored.sizeBytes, 5);
    final copy = File(
      p.join(root.path, 'documents', 'property-1', 'doc-1.pdf'),
    );
    expect(copy.readAsBytesSync(), [1, 2, 3, 4, 5]);
    expect(await store.absolutePath(stored.localPath), copy.path);
  });

  test(
    'S01-8 AC10: delete removes the copy and ignores a missing one',
    () async {
      final stored = await store.save(
        file: picked([1, 2, 3]),
        propertyId: 'property-1',
        documentId: 'doc-1',
        extension: 'docx',
      );
      final copy = File(await store.absolutePath(stored.localPath));
      expect(copy.existsSync(), isTrue);

      await store.delete(stored.localPath);
      expect(copy.existsSync(), isFalse);
      await store.delete(stored.localPath);
    },
  );

  test('a failed read leaves no partial copy', () async {
    final failing = PickedFile(
      name: 'Plan.pdf',
      openRead: () =>
          Stream<List<int>>.error(const FileSystemException('gone')),
    );
    await expectLater(
      store.save(
        file: failing,
        propertyId: 'property-1',
        documentId: 'doc-2',
        extension: 'pdf',
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(
      File(p.join(root.path, 'documents', 'property-1', 'doc-2.pdf'))
          .existsSync(),
      isFalse,
    );
  });
}
