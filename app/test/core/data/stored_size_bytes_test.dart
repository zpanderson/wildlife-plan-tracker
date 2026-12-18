// S07-17: tolerant reads of `documents.size_bytes` (D16, D17; v0.6.0
// observation 35). The column has no CHECK and INTEGER affinity, so a
// restored backup or, later, another writer can leave text, a fraction, a
// negative or a blob there. Every read of `documents` maps the column
// through one tolerant reader (readStoredSizeBytes, through the column's
// StoredSizeBytesType and StoredSizeBytesConverter), so such a value reads
// as an unknown size and the rest of the row is read as before.
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/content_hash_backfill.dart';
import 'package:wildlife_plan_tracker/core/data/converters.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';

import 'data_test_helpers.dart';

/// The values AC1 and AC2 write with raw SQL, with what SQLite keeps:
/// INTEGER affinity leaves each of them as written.
final _strayValues = <(String, Object, String)>[
  ('abc', 'abc', 'text'),
  ('an empty string', '', 'text'),
  ('1.5', 1.5, 'real'),
  ('-1', -1, 'integer'),
  ('a blob', Uint8List.fromList([1, 2, 3]), 'blob'),
];

PickedFile _picked(String name, List<int> bytes) => PickedFile(
  name: name,
  sizeBytes: bytes.length,
  openRead: () => Stream.value(bytes),
);

void main() {
  late TestData data;
  late Property property;

  setUp(() async {
    data = TestData();
    property = await data.property();
  });
  tearDown(() => data.close());

  /// Writes [stored] to document [id]'s `size_bytes` below the app, as a
  /// hand-edited backup or another writer could, and tells drift's watched
  /// queries the table changed.
  Future<void> storeSize(String id, Object? stored) async {
    await data.db.customStatement(
      'UPDATE documents SET size_bytes = ? WHERE id = ?',
      [stored, id],
    );
    data.db.markTablesUpdated([data.db.documents]);
  }

  /// Document [id]'s `size_bytes` as SQLite holds it, and its type.
  Future<(Object?, String)> storedSize(String id) async {
    final row = await data.db
        .customSelect(
          'SELECT size_bytes AS v, typeof(size_bytes) AS t FROM documents '
          'WHERE id = ?',
          variables: [Variable<String>(id)],
        )
        .getSingle();
    return (row.data['v'], row.data['t']! as String);
  }

  /// A plan file with no content hash, linked to a draft version: read by
  /// all five of AC1's methods.
  Future<(Document, PlanVersion)> planFile() async {
    final draft = await data.plans.getOrCreateDraft(property.id);
    final document = await data.documents.add(
      id: newId(),
      propertyId: property.id,
      kind: DocumentKind.planSource,
      fileName: 'Plan 2024.PDF',
      localPath: 'unused',
      mimeType: 'application/pdf',
      sizeBytes: 1200,
    );
    await data.planDocuments.link(draft.id, [document.id]);
    return (document, draft);
  }

  group('S07-17 AC1: a stray size_bytes reads as unknown through every '
      'read of documents', () {
    for (final (label, stored, type) in _strayValues) {
      test('S07-17 AC1: size_bytes $label: getById, watchForProperty, '
          'withoutContentHash, allIncludingDeleted and documentsFor read '
          'the row, its size null and the rest intact', () async {
        final (written, draft) = await planFile();
        final expected = written.copyWith(sizeBytes: const Value(null));
        await storeSize(written.id, stored);
        expect((await storedSize(written.id)).$2, type);

        expect(await data.documents.getById(written.id), expected);
        expect(await data.documents.watchForProperty(property.id).first, [
          expected,
        ]);
        expect(await data.documents.withoutContentHash(), [expected]);
        expect(await data.documents.allIncludingDeleted(), [expected]);
        expect(await data.planDocuments.documentsFor(draft.id), [expected]);

        // The others that read the row: watched by id and by version.
        expect(await data.documents.watchById(written.id).first, expected);
        expect(await data.planDocuments.watchDocumentsFor(draft.id).first, [
          expected,
        ]);

        // Read, never rewritten (D16).
        final (after, afterType) = await storedSize(written.id);
        expect(afterType, type);
        expect(after, stored);
      });
    }

    test('S07-17 AC1: a receipt with a stray size_bytes lists on its entry '
        'with an unknown size, and changing its kind keeps the stored value '
        'as it was', () async {
      final entry = await data.entries.add(
        EntryFields(
          propertyId: property.id,
          activity: Activity.supplementalFood,
          startDate: DateTime.utc(2026, 3, 14),
          description: 'Filled the feeders',
        ),
      );
      for (final (label, stored, type) in _strayValues) {
        final receipt = (await data.documents.addAttached(
          [
            PreparedDocument(
              id: newId(),
              propertyId: property.id,
              kind: DocumentKind.receipt,
              fileName: 'Feed store $label.pdf',
              mimeType: 'application/pdf',
              sizeBytes: 1200,
              contentHash: 'e' * 64,
            ),
          ],
          propertyId: property.id,
          entryId: entry.id,
        )).single;
        await storeSize(receipt.id, stored);

        final items = await data.documents.watchItemsForEntry(entry.id).first;
        final item = items.singleWhere((i) => i.id == receipt.id);
        expect(item.sizeBytes, isNull, reason: label);
        expect(item.fileName, 'Feed store $label.pdf', reason: label);
        expect(
          (await data.documents.watchForEntry(entry.id).first)
              .singleWhere((d) => d.id == receipt.id)
              .sizeBytes,
          isNull,
          reason: label,
        );

        // The write path reads the row back: it doesn't fail, and the
        // value it didn't change stays as stored.
        final changed = await data.documents.setKind(
          receipt.id,
          DocumentKind.letter,
        );
        expect(changed?.kind, DocumentKind.letter, reason: label);
        expect(changed?.sizeBytes, isNull, reason: label);
        final (after, afterType) = await storedSize(receipt.id);
        expect(afterType, type, reason: label);
        expect(after, stored, reason: label);
      }
    });
  });

  group('S07-17 AC2: the start-up passes complete over a stray '
      'size_bytes', () {
    late Directory root;
    late LocalFileStore store;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('stored_size_bytes');
      store = LocalFileStore(() async => root);
    });
    tearDown(() => root.delete(recursive: true));

    /// A plan file saved with no content hash, its file in the store and
    /// [stored] in its `size_bytes`.
    Future<Document> strayFile(String name, Object stored) async {
      final document = await data.documents.add(
        id: newId(),
        propertyId: property.id,
        kind: DocumentKind.planSource,
        fileName: name,
        localPath: 'unused',
        mimeType: 'application/pdf',
      );
      await store.save(document.fileKey!, _picked(name, name.codeUnits));
      await storeSize(document.id, stored);
      return document;
    }

    test('S07-17 AC2: ContentHashBackfill.run completes and fills every '
        'document whose size_bytes is abc, empty, 1.5, -1 or a blob', () async {
      final documents = [
        for (final (label, stored, _) in _strayValues)
          await strayFile('Plan $label.pdf', stored),
      ];
      final filled = await ContentHashBackfill(
        store: store,
        documents: data.documents,
      ).run();
      expect(filled, unorderedEquals([for (final d in documents) d.id]));
      expect(await data.documents.withoutContentHash(), isEmpty);
      for (final (i, (label, stored, type)) in _strayValues.indexed) {
        final row = await data.documents.getById(documents[i].id);
        expect(row?.contentHash, hasLength(64), reason: label);
        expect(row?.sizeBytes, isNull, reason: label);
        final (after, afterType) = await storedSize(documents[i].id);
        expect(afterType, type, reason: label);
        expect(after, stored, reason: label);
      }
    });

    test('S07-17 AC2: FileSweep.run completes over documents whose '
        'size_bytes is abc, empty, 1.5, -1 or a blob, keeps their files and '
        'deletes an orphan', () async {
      final documents = [
        for (final (label, stored, _) in _strayValues)
          await strayFile('Plan $label.pdf', stored),
      ];
      // A file no row names, older than a day: the sweep's to delete.
      final orphanKey = (await data.documents.add(
        id: newId(),
        propertyId: property.id,
        kind: DocumentKind.planSource,
        fileName: 'Orphan.pdf',
        localPath: 'unused',
        mimeType: 'application/pdf',
      )).fileKey!;
      await store.save(orphanKey, _picked('Orphan.pdf', [1, 2, 3]));
      await data.db.customStatement('DELETE FROM documents WHERE id = ?', [
        orphanKey.rowId,
      ]);
      final orphan = File(
        p.joinAll([root.path, ...p.posix.split(orphanKey.relativePath)]),
      )..setLastModifiedSync(DateTime.utc(2026, 1, 1));

      final deleted = await FileSweep(
        store: store,
        documents: data.documents,
        planDocuments: data.planDocuments,
        clock: () => DateTime.utc(2027, 3, 1, 12),
      ).run();
      expect(deleted, [orphanKey.relativePath]);
      expect(orphan.existsSync(), isFalse);
      for (final document in documents) {
        expect(await store.exists(document.fileKey!), isTrue);
      }
    });
  });

  group('S07-17 AC3: one tolerant reader for size_bytes', () {
    test('S06-25 AC3: readStoredSizeBytes reads only a whole number of zero or '
        'more, and never throws', () {
      expect(readStoredSizeBytes(0), 0);
      expect(readStoredSizeBytes(14000000), 14000000);
      expect(readStoredSizeBytes(8000000.0), 8000000);
      expect(readStoredSizeBytes(0.0), 0);
      for (final stored in <Object?>[
        null,
        -1,
        -0.5,
        1.5,
        double.nan,
        double.infinity,
        1e300,
        'abc',
        '8000000',
        Uint8List(0),
        BigInt.one,
      ]) {
        expect(readStoredSizeBytes(stored), isNull, reason: 'stored $stored');
      }
    });

    test('S07-17 AC3: the column reads through StoredSizeBytesType and '
        'StoredSizeBytesConverter, and is still INTEGER in SQL', () async {
      final column = data.db.documents.sizeBytes;
      expect(column.type, isA<StoredSizeBytesType>());
      expect(column.converter, isA<StoredSizeBytesConverter>());
      final info = await data.db
          .customSelect(
            "SELECT type FROM pragma_table_info('documents') "
            "WHERE name = 'size_bytes'",
          )
          .getSingle();
      expect(info.data['type'], 'INTEGER');
    });

    test('S07-17 AC3: StoredSizeBytesType and StoredSizeBytesConverter read '
        'what readStoredSizeBytes reads, and null for anything else', () {
      const type = StoredSizeBytesType();
      const converter = StoredSizeBytesConverter();
      int? read(Object stored) => converter.fromSql(type.read(stored));
      for (final stored in <Object>[
        0,
        1,
        14000000,
        8000000.0,
        -1,
        -2,
        1.5,
        double.nan,
        'abc',
        '',
        '8000000',
        Uint8List.fromList([1, 2]),
      ]) {
        expect(read(stored), readStoredSizeBytes(stored), reason: '$stored');
      }
      expect(converter.fromSql(null), isNull);
      expect(converter.toSql(1200), 1200);
      expect(converter.toSql(null), isNull);
    });

    test('S07-17 AC3: a whole number of zero or more reads as itself through '
        'every read of documents', () async {
      final (written, draft) = await planFile();
      for (final stored in <Object>[
        0,
        1,
        14000000,
        9007199254740993,
        9223372036854775807,
        // Text SQLite turns into an INTEGER (its affinity).
        '8000000',
      ]) {
        await storeSize(written.id, stored);
        final bytes = stored is String ? int.parse(stored) : stored as int;
        final expected = written.copyWith(sizeBytes: Value(bytes));
        expect(await data.documents.getById(written.id), expected);
        expect(await data.documents.watchForProperty(property.id).first, [
          expected,
        ]);
        expect(await data.documents.withoutContentHash(), [expected]);
        expect(await data.documents.allIncludingDeleted(), [expected]);
        expect(await data.planDocuments.documentsFor(draft.id), [expected]);
      }
    });

    test('S07-17 AC3: no file under lib/ reads size_bytes around the '
        'reader: readStoredSizeBytes is declared and called only in '
        'converters.dart, and nothing reads the column bare or as a raw '
        'value', () {
      final declared = RegExp(r'^int\? readStoredSizeBytes\(', multiLine: true);
      final bareRead = RegExp(r'\.read\(\s*[\w.]*sizeBytes\s*\)');
      final declarations = <String>[];
      final callers = <String>[];
      final bypasses = <String>[];
      for (final file in Directory('lib').listSync(recursive: true)) {
        if (file is! File ||
            !file.path.endsWith('.dart') ||
            file.path.endsWith('.g.dart') ||
            file.path.endsWith('database.steps.dart')) {
          continue;
        }
        final path = file.path.replaceAll(r'\', '/');
        final source = file.readAsStringSync();
        if (declared.hasMatch(source)) declarations.add(path);
        if (source.contains('readStoredSizeBytes(')) callers.add(path);
        if (bareRead.hasMatch(source) ||
            source.contains('rawSqlValue') ||
            RegExp(r'sizeBytes\s*\.\s*dartCast').hasMatch(source)) {
          bypasses.add(path);
        }
      }
      expect(declarations, ['lib/core/data/converters.dart']);
      expect(callers, ['lib/core/data/converters.dart']);
      expect(bypasses, isEmpty);
    });
  });
}
