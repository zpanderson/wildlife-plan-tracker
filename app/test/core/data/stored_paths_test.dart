// S03-23 AC2 and AC4: plan files on the one file store, with paths built
// from checked ids and never read from a row.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/platform/document_files.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';

import 'data_test_helpers.dart';

const _property = '3f2a1b0c-9d8e-4f7a-8b6c-5d4e3f2a1b0c';
const _pdf = 'application/pdf';
const _docx =
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

/// Rows as v0.1.0 (S01-8) and v0.2.0 (S02-10, S02-11) wrote them: the id,
/// the file name as stored, the MIME type and the stored `local_path`.
/// v0.1.0 kept the picker's name as given and took PDF and DOCX only;
/// v0.2.0 cleans the name (`planFileName`) and takes the 13 extensions of
/// S02-10 AC1. Both copied the file to `<documentId>.<extension>`, the
/// extension in lowercase.
const _fixture = <(String, String, String, String)>[
  // v0.1.0
  ('a0000000-0000-4000-8000-000000000001', 'Plan 2024.PDF', _pdf, 'pdf'),
  ('a0000000-0000-4000-8000-000000000002', 'WMP final.docx', _docx, 'docx'),
  ('a0000000-0000-4000-8000-000000000003', 'my.plan.v2.Pdf', _pdf, 'pdf'),
  ('a0000000-0000-4000-8000-000000000004', 'Plan.DOCX', _docx, 'docx'),
  // v0.2.0
  ('b0000000-0000-4000-8000-000000000001', 'Plan.pdf', _pdf, 'pdf'),
  (
    'b0000000-0000-4000-8000-000000000002',
    'Plan.doc',
    'application/msword',
    'doc',
  ),
  (
    'b0000000-0000-4000-8000-000000000003',
    'Plan.ODT',
    'application/vnd.oasis.opendocument.text',
    'odt',
  ),
  (
    'b0000000-0000-4000-8000-000000000004',
    'Plan.rtf',
    'application/rtf',
    'rtf',
  ),
  ('b0000000-0000-4000-8000-000000000005', 'Notes.Txt', 'text/plain', 'txt'),
  ('b0000000-0000-4000-8000-000000000006', 'IMG_0002.jpg', 'image/jpeg', 'jpg'),
  ('b0000000-0000-4000-8000-000000000007', 'Page.JPEG', 'image/jpeg', 'jpeg'),
  ('b0000000-0000-4000-8000-000000000008', 'Page 3.png', 'image/png', 'png'),
  (
    'b0000000-0000-4000-8000-000000000009',
    'IMG_0001.HEIC',
    'image/heic',
    'heic',
  ),
  (
    'b0000000-0000-4000-8000-00000000000a',
    'IMG_0003.heif',
    'image/heif',
    'heif',
  ),
  ('b0000000-0000-4000-8000-00000000000b', 'Scan 3.TIFF', 'image/tiff', 'tiff'),
  ('b0000000-0000-4000-8000-00000000000c', 'Scan 4.tif', 'image/tiff', 'tif'),
  // A name over 255 characters, shortened in the middle, keeps its
  // extension; a name with dots and spaces keeps its last one.
  (
    'b0000000-0000-4000-8000-00000000000d',
    'Wildlife management plan for the ranch, revised…final.pdf',
    _pdf,
    'pdf',
  ),
  (
    'b0000000-0000-4000-8000-00000000000e',
    'Plan v1.2 (signed) .PDF',
    _pdf,
    'pdf',
  ),
];

void main() {
  late TestData data;

  setUp(() async {
    data = TestData();
    await data.db.customStatement(
      'INSERT INTO properties (id, created_at, created_by, updated_at, '
      "updated_by, name) VALUES (?, '2025-06-01T00:00:00.000Z', 'local:u', "
      "'2025-06-01T00:00:00.000Z', 'local:u', 'Home Ranch')",
      [_property],
    );
  });
  tearDown(() => data.close());

  group('S03-23 AC2', () {
    test('S03-23 AC2: for every plan file saved before this story, the path FileStore builds equals the stored local_path, so no file moves', () async {
      for (final (id, name, mime, extension) in _fixture) {
        await data.db.customStatement(
          'INSERT INTO documents (id, created_at, created_by, updated_at, '
          'updated_by, property_id, kind, file_name, local_path, mime_type, '
          "size_bytes) VALUES (?, '2025-06-01T00:00:00.000Z', 'local:u', "
          "'2025-06-01T00:00:00.000Z', 'local:u', ?, 'planSource', ?, ?, ?, 1)",
          [id, _property, name, 'documents/$_property/$id.$extension', mime],
        );
      }
      final rows = await data.documents.allIncludingDeleted();
      expect(rows, hasLength(_fixture.length));
      for (final row in rows) {
        final key = row.fileKey;
        expect(key, isNotNull, reason: row.fileName);
        expect(key!.kind, FileKind.planFile);
        expect(key.relativePath, row.localPath, reason: row.fileName);
      }
    });

    test('S03-23 AC2: documents.local_path is still written, as the path the store builds', () async {
      final root = await Directory.systemTemp.createTemp('stored_paths');
      addTearDown(() => root.delete(recursive: true));
      final store = LocalFileStore(() async => root);
      final service = _service(data, store);
      final property = await data.property();
      final draft = (await service.openDraft(property.id))!;
      final files = await service.attachFiles(draft.id, [
        _picked('Plan 2024.PDF'),
        _picked('IMG_0001.HEIC'),
        _picked('Page.JPEG'),
      ]);
      for (final file in files) {
        expect(
          file.localPath,
          'documents/${property.id}/${file.id}.${p.extension(file.fileName).substring(1).toLowerCase()}',
        );
        expect(file.fileKey!.relativePath, file.localPath);
        expect(await store.exists(file.fileKey!), isTrue);
      }
    });

    test('S03-23 AC2: nothing in lib/ reads documents.local_path; it is only written', () {
      final offenders = <String>[];
      for (final file in Directory('lib').listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        if (file.path.endsWith('.g.dart') ||
            file.path.endsWith('database.steps.dart')) {
          continue;
        }
        final lines = file.readAsLinesSync();
        for (final (i, line) in lines.indexed) {
          final code = line.split('//').first;
          // S03-21's table registry names every column, this one included
          // (added at the merge of S03-21 and S03-23). Naming it isn't a read.
          if (file.path.endsWith('table_registry.dart') &&
              code.trim() == "'local_path': ColumnRole.derived,") {
            continue;
          }
          // A read is `.localPath` on a row, or the column in raw SQL.
          if (RegExp(r'\.localPath\b').hasMatch(code) ||
              code.contains('local_path')) {
            offenders.add('${file.path}:${i + 1}: ${line.trim()}');
          }
        }
      }
      expect(offenders, isEmpty);
    });
  });

  group('S03-23 AC4', () {
    late Directory root;
    late Directory elsewhere;
    late LocalFileStore store;
    late PlanImportService service;
    late Property property;
    late PlanVersion draft;
    late List<File> sentinels;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('stored_paths_root');
      elsewhere = await Directory.systemTemp.createTemp('stored_paths_out');
      store = LocalFileStore(() async => root);
      service = _service(data, store);
      property = await data.property();
      draft = (await service.openDraft(property.id))!;
      sentinels = [
        for (final path in [
          p.join(root.path, 'shared_prefs', 'x.xml'),
          p.join(root.path, 'wildlife_plan_tracker.sqlite'),
          p.join(elsewhere.path, 'absolute.pdf'),
        ])
          File(path)
            ..parent.createSync(recursive: true)
            ..writeAsStringSync('keep'),
      ];
    });
    tearDown(() async {
      await root.delete(recursive: true);
      await elsewhere.delete(recursive: true);
    });

    final hostile = [
      '../shared_prefs/x.xml',
      'wildlife_plan_tracker.sqlite',
      'absolute',
    ];

    /// A linked plan file whose row's local_path is [path] ('absolute' is
    /// the sentinel outside the app folder), with its own copy on disk.
    Future<(Document, File)> hostileRow(String path) async {
      final stored = path == 'absolute' ? sentinels[2].path : path;
      final row = await data.documents.add(
        id: newId(),
        propertyId: property.id,
        kind: DocumentKind.planSource,
        fileName: 'Plan.pdf',
        localPath: stored,
        mimeType: 'application/pdf',
      );
      await data.planDocuments.link(draft.id, [row.id]);
      final own =
          File(p.join(root.path, 'documents', property.id, '${row.id}.pdf'))
            ..parent.createSync(recursive: true)
            ..writeAsStringSync('own');
      return (row, own);
    }

    void expectSentinelsKept() {
      for (final file in sentinels) {
        expect(file.existsSync(), isTrue, reason: file.path);
        expect(file.readAsStringSync(), 'keep');
      }
    }

    for (final path in hostile) {
      test(
        'S03-23 AC4: opening a document whose local_path is "$path" opens its own documents/ path',
        () async {
          final (row, own) = await hostileRow(path);
          final file = await documentFile(store, row);
          expect(file!.path, own.path);
          expect(
            p.isWithin(p.join(root.path, 'documents', property.id), file.path),
            isTrue,
          );
          expectSentinelsKept();
        },
      );

      test(
        'S03-23 AC4: deleting a document whose local_path is "$path" deletes only its own copy',
        () async {
          final (row, own) = await hostileRow(path);
          await store.delete(row.fileKey!);
          expect(own.existsSync(), isFalse);
          expectSentinelsKept();
        },
      );

      test(
        'S03-23 AC4: releasing a document whose local_path is "$path" deletes only its own copy',
        () async {
          final (row, own) = await hostileRow(path);
          await service.removeFile(draft.id, row.id);
          expect(await data.documents.getById(row.id), isNull);
          expect(own.existsSync(), isFalse);
          expectSentinelsKept();
        },
      );
    }

    test('S03-23 AC4: discarding a draft, removing all files and saving an edit release only their own copies', () async {
      final owns = <File>[];
      for (final path in hostile) {
        owns.add((await hostileRow(path)).$2);
      }
      await service.removeAllFiles(draft.id);
      for (final own in owns) {
        expect(own.existsSync(), isFalse);
      }
      expectSentinelsKept();

      final (_, own) = await hostileRow('../shared_prefs/x.xml');
      await service.discardDraft(draft.id);
      expect(own.existsSync(), isFalse);
      expectSentinelsKept();
    });

    test('S03-23 AC4: a row whose ids aren\'t UUIDs names no file: opening finds nothing and releasing deletes nothing', () async {
      await data.db.customStatement(
        'INSERT INTO documents (id, created_at, created_by, updated_at, '
        'updated_by, property_id, kind, file_name, local_path, mime_type) '
        "VALUES ('../shared_prefs/x', '2026-01-01T00:00:00.000Z', 'u', "
        "'2026-01-01T00:00:00.000Z', 'u', ?, 'planSource', 'x.xml', "
        "'../shared_prefs/x.xml', 'application/pdf')",
        [property.id],
      );
      await data.planDocuments.link(draft.id, ['../shared_prefs/x']);
      final row = (await data.documents.getById('../shared_prefs/x'))!;
      expect(row.fileKey, isNull);
      expect(await documentFile(store, row), isNull);
      await service.removeFile(draft.id, row.id);
      expect(await data.documents.getById(row.id), isNull);
      expectSentinelsKept();
    });
  });
}

PlanImportService _service(TestData data, FileStore store) => PlanImportService(
  db: data.db,
  plans: data.plans,
  properties: data.properties,
  documents: data.documents,
  planDocuments: data.planDocuments,
  store: store,
);

PickedFile _picked(String name) => PickedFile(
  name: name,
  sizeBytes: 3,
  openRead: () => Stream.value([1, 2, 3]),
);
