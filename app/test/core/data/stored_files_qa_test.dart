// QA, Sprint 3 round 1: S03-23 (one file store with checked paths).
//
// The start-up sweep deletes the owner's files, so these tests check that
// it never deletes a file a row still names, including the files v0.1.0
// and v0.2.0 wrote, and probe the edges the story implies: symlinks, files
// the sweep can't delete, files younger than a day, a plan file released
// by an edit, ids that aren't UUIDs and path tricks in an extension.
import 'dart:io';
import 'dart:math';

import 'package:characters/characters.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart';
import 'package:wildlife_plan_tracker/core/data/document_files.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';

import 'data_test_helpers.dart';

// ---------------------------------------------------------------------------
// How v0.1.0 and v0.2.0 chose a copy's path, copied verbatim from the tags
// (`git show v0.1.0:app/lib/core/domain/plan_document.dart`,
// `git show d00d48e:app/lib/core/domain/plan_document.dart` and the two
// `plan_import_service.dart`s), so the comparison doesn't depend on today's
// code. Both stored the copy at `documents/<propertyId>/<documentId>.<ext>`
// (`LocalDocumentStore.save`, unchanged from its first commit to v0.2.0).
// ---------------------------------------------------------------------------

/// v0.1.0 (S01-8): the picker's name was stored as given; PDF and DOCX only.
const _v1Extensions = ['pdf', 'docx'];
const _v1MimeTypes = {
  'pdf': 'application/pdf',
  'docx':
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
};

String? _v1Extension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot <= 0 || dot == fileName.length - 1) return null;
  final extension = fileName.substring(dot + 1).toLowerCase();
  return _v1Extensions.contains(extension) ? extension : null;
}

/// v0.2.0 (S02-10, S02-11): the name was cleaned, then typed by its
/// extension among 13.
const _v2Types = <(List<String>, String)>[
  (['pdf'], 'application/pdf'),
  (['doc'], 'application/msword'),
  (
    ['docx'],
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  ),
  (['odt'], 'application/vnd.oasis.opendocument.text'),
  (['rtf'], 'application/rtf'),
  (['txt'], 'text/plain'),
  (['jpg', 'jpeg'], 'image/jpeg'),
  (['png'], 'image/png'),
  (['heic'], 'image/heic'),
  (['heif'], 'image/heif'),
  (['tif', 'tiff'], 'image/tiff'),
];

final _v2ByExtension = {
  for (final type in _v2Types)
    for (final extension in type.$1) extension: type.$2,
};

String? _v2Extension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot <= 0 || dot == fileName.length - 1) return null;
  final extension = fileName.substring(dot + 1).toLowerCase();
  return _v2ByExtension.containsKey(extension) ? extension : null;
}

String _v2FileName(String pickedName) {
  final segments = pickedName.split(RegExp(r'[/\\]'));
  final cleaned = segments.last
      .replaceAll(RegExp(r'[\x00-\x1f\x7f-\x9f]'), '')
      .replaceAll(RegExp(r'[\u200e\u200f\u202a-\u202e\u2066-\u2069]'), '')
      .trim();
  if (cleaned.isEmpty) return 'Unnamed file';
  final characters = cleaned.characters;
  if (characters.length <= 255) return cleaned;
  final dot = cleaned.lastIndexOf('.');
  final tail = dot > 0 && cleaned.length - dot <= 6
      ? cleaned.substring(dot)
      : '';
  final head = characters.take(255 - tail.characters.length - 1).toString();
  return '$head…$tail';
}

/// The row v0.1.0 wrote for [picked], or null when it refused the file.
Document? _v1Row(String propertyId, String id, String picked) {
  final extension = _v1Extension(picked);
  if (extension == null) return null;
  return _row(
    id: id,
    propertyId: propertyId,
    fileName: picked,
    mimeType: _v1MimeTypes[extension]!,
    localPath: 'documents/$propertyId/$id.$extension',
  );
}

/// The row v0.2.0 wrote for [picked], or null when it refused the file.
Document? _v2Row(String propertyId, String id, String picked) {
  final name = _v2FileName(picked);
  final extension = _v2Extension(name);
  if (extension == null) return null;
  return _row(
    id: id,
    propertyId: propertyId,
    fileName: name,
    mimeType: _v2ByExtension[extension]!,
    localPath: 'documents/$propertyId/$id.$extension',
  );
}

Document _row({
  required String id,
  required String propertyId,
  required String fileName,
  required String? mimeType,
  required String localPath,
  DocumentKind kind = DocumentKind.planSource,
  DateTime? deletedAt,
}) {
  final at = DateTime.utc(2025, 6, 1);
  return Document(
    id: id,
    createdAt: at,
    createdBy: 'local:u',
    updatedAt: at,
    updatedBy: 'local:u',
    deletedAt: deletedAt,
    propertyId: propertyId,
    kind: kind,
    fileName: fileName,
    localPath: localPath,
    mimeType: mimeType,
  );
}

/// Picker names covering the cases the brief lists: an extension in the
/// name, upper and mixed case, no extension, two or more dots, HEIC/HEIF,
/// TIFF/TIF, folders in the name, padding, control and bidi characters,
/// and names long enough to be shortened.
final _names = [
  'Plan 2024.pdf',
  'Plan 2024.PDF',
  'plan.Pdf',
  'WMP final.docx',
  'WMP final.DOCX',
  'Plan.DocX',
  'my.plan.v2.Pdf',
  'a.b.c.d.docx',
  'Plan v1.2 (signed) .PDF',
  'Plan..pdf',
  'Plan.pdf.pdf',
  'Plan.exe.pdf',
  'Plan.pdf.exe',
  'Plan',
  'Plan.',
  '.pdf',
  '..pdf',
  'Plan.doc',
  'Plan.ODT',
  'Plan.rtf',
  'Notes.Txt',
  'IMG_0002.jpg',
  'Page.JPEG',
  'Page 3.png',
  'IMG_0001.HEIC',
  'IMG_0001.heic',
  'IMG_0003.heif',
  'IMG_0003.HEIF',
  'Scan 3.TIFF',
  'Scan 3.tiff',
  'Scan 4.tif',
  'Scan 4.TIF',
  'Scan.tar.gz',
  'C:\\Users\\Owner\\Plan.PDF',
  'content/raw/Plan.docx',
  'dir.v2/Plan',
  'dir.pdf/Plan',
  '  Plan.pdf  ',
  'Plan.pdf\u0000',
  'Plan\u202Efdp.exe',
  'Plan\u202E.pdf',
  '\u200EPlan.HEIC',
  'Пла́н угодий.PDF',
  '🦌 Ranch plan.pdf',
  'İSTANBUL.PDF',
  '${'a' * 300}.pdf',
  '${'a' * 300}.DOCX',
  '${'a' * 300}.jpeg',
  '${'a.' * 200}tiff',
  '${'🦌' * 300}.heif',
  'x.${'p' * 10}',
];

/// Random names from an alphabet with dots, separators, spaces and every
/// extension in random case, so the comparison isn't only over names
/// chosen by hand.
List<String> _randomNames(int count, int seed) {
  final random = Random(seed);
  const alphabet = 'aZ9 ._-/\\()';
  final extensions = [..._v2ByExtension.keys, 'exe', 'gz', 'bin', ''];
  String casing(String s) => String.fromCharCodes([
    for (final c in s.codeUnits)
      random.nextBool()
          ? String.fromCharCode(c).toUpperCase().codeUnitAt(0)
          : c,
  ]);
  return [
    for (var i = 0; i < count; i++)
      '${String.fromCharCodes([for (var j = 0; j < random.nextInt(12); j++) alphabet.codeUnitAt(random.nextInt(alphabet.length))])}${random.nextBool() ? '.' : ''}'
          '${casing(extensions[random.nextInt(extensions.length)])}',
  ];
}

const _property = '3f2a1b0c-9d8e-4f7a-8b6c-5d4e3f2a1b0c';
const _propertyUpper = '3F2A1B0C-9D8E-4F7A-8B6C-5D4E3F2A1B0C';

void main() {
  group('QA S03-23 AC2: the paths v0.1.0 and v0.2.0 wrote', () {
    test('QA S03-23 AC2: for every name v0.1.0 or v0.2.0 accepted, Document.fileKey builds the stored local_path, by those versions\' own rules', () {
      final names = [..._names, ..._randomNames(3000, 23)];
      var v1Rows = 0;
      var v2Rows = 0;
      final mismatches = <String>[];
      for (final (i, name) in names.indexed) {
        final id =
            '00000000-0000-4000-8000-${i.toRadixString(16).padLeft(12, '0')}';
        for (final (version, row) in [
          ('v0.1.0', _v1Row(_property, id, name)),
          ('v0.2.0', _v2Row(_property, id, name)),
        ]) {
          if (row == null) continue;
          version == 'v0.1.0' ? v1Rows++ : v2Rows++;
          final path = row.fileKey?.relativePath;
          if (path != row.localPath) {
            mismatches.add(
              '$version ${row.fileName}: $path != ${row.localPath}',
            );
          }
        }
      }
      expect(mismatches, isEmpty);
      // The comparison covered rows of both versions and every extension.
      expect(v1Rows, greaterThan(20));
      expect(v2Rows, greaterThan(200));
    });

    test('QA S03-23 AC2: every one of S02-10 AC1\'s 13 extensions, in lower, upper and mixed case, maps to its lowercase path', () {
      for (final extension in _v2ByExtension.keys) {
        for (final written in [
          extension,
          extension.toUpperCase(),
          '${extension[0].toUpperCase()}${extension.substring(1)}',
        ]) {
          final row = _v2Row(_property, newId(), 'File.$written')!;
          expect(row.fileKey!.relativePath, row.localPath, reason: written);
          expect(row.fileKey!.extension, extension);
        }
      }
    });

    test('QA S03-23 AC3: every extension the store saves for a document row\'s kind is named back by Document.fileKey, so the sweep never takes a file the app saved (guard for S03-18\'s own list)', () {
      for (final (rowKind, fileKind) in [
        (DocumentKind.planSource, FileKind.planFile),
        (DocumentKind.receipt, FileKind.document),
        (DocumentKind.letter, FileKind.document),
        (DocumentKind.other, FileKind.document),
      ]) {
        for (final extension in fileKind.extensions) {
          final id = newId();
          final saved = FileKey(
            kind: fileKind,
            propertyId: _property,
            rowId: id,
            extension: extension,
          );
          final row = _row(
            id: id,
            propertyId: _property,
            fileName: 'Saved.$extension',
            mimeType: null,
            localPath: saved.relativePath,
            kind: rowKind,
          );
          expect(row.fileKey, saved, reason: '${rowKind.name} .$extension');
        }
      }
    });

    test('QA S03-23 AC2: a row\'s kind doesn\'t move its file: receipts, letters and other documents build the same documents/ path', () {
      for (final kind in DocumentKind.values) {
        final id = newId();
        final row = _row(
          id: id,
          propertyId: _property,
          fileName: 'Scan.TIF',
          mimeType: 'image/tiff',
          localPath: 'documents/$_property/$id.tif',
          kind: kind,
        );
        expect(row.fileKey!.relativePath, row.localPath, reason: kind.name);
      }
    });

    test('QA S03-23 AC2: ids are used as stored, so an upper-case UUID keeps its case in the path', () {
      final id = newId().toUpperCase();
      final row = _row(
        id: id,
        propertyId: _propertyUpper,
        fileName: 'Plan.pdf',
        mimeType: 'application/pdf',
        localPath: 'documents/$_propertyUpper/$id.pdf',
      );
      expect(row.fileKey!.relativePath, row.localPath);
    });

    test('QA S03-23 AC2: with no extension in the name, the MIME type decides (TIFF is "tif", JPEG "jpg"), and an unknown type names no file', () {
      String? pathFor(String name, String? mime) => _row(
        id: '00000000-0000-4000-8000-000000000001',
        propertyId: _property,
        fileName: name,
        mimeType: mime,
        localPath: 'unused',
      ).fileKey?.extension;
      expect(pathFor('Scan', 'image/tiff'), 'tif');
      expect(pathFor('Photo', 'image/jpeg'), 'jpg');
      expect(pathFor('Photo', 'image/heif'), 'heif');
      expect(pathFor('Plan', 'application/pdf'), 'pdf');
      expect(pathFor('Plan.', 'application/pdf'), 'pdf');
      expect(pathFor('.pdf', 'application/pdf'), 'pdf');
      expect(pathFor('Plan', 'application/octet-stream'), isNull);
      expect(pathFor('Plan', null), isNull);
      expect(pathFor('Plan.pages', 'application/pdf'), 'pdf');
      // The name wins over the MIME type, as at save.
      expect(pathFor('Plan.docx', 'application/pdf'), 'docx');
    });
  });

  group('QA S03-23 AC1 AC4: path tricks', () {
    test('QA S03-23 AC4: path tricks in a stored name\'s extension never reach the path: the extension is one of the list or nothing', () {
      for (final name in [
        'Plan.pdf/../../shared_prefs/x',
        'Plan.pdf/..',
        'Plan.../pdf',
        'Plan.pdf%2F..%2Fx',
        'Plan.pdf\u0000.xml',
        'Plan.pdf\n',
        'Plan.p\u0000df',
        'Plan./etc/passwd',
        'Plan.\\..\\x.pdf',
      ]) {
        final key = _row(
          id: newId(),
          propertyId: _property,
          fileName: name,
          mimeType: null,
          localPath: 'unused',
        ).fileKey;
        if (key != null) {
          expect(
            FileKind.planFile.extensions,
            contains(key.extension),
            reason: name,
          );
          expect(
            key.relativePath,
            matches(RegExp(r'^documents/[0-9a-f-]{36}/[0-9a-f-]{36}\.[a-z]+$')),
            reason: name,
          );
        }
      }
    });

    test('QA S03-23 AC1: FileKey refuses extensions with dots, separators, NULs, padding or upper case, and ids with a trailing newline or padding', () {
      final id = newId();
      for (final extension in [
        '../pdf',
        'pdf/..',
        '.pdf',
        'pdf.',
        'pdf\u0000',
        ' pdf',
        'pdf\n',
        'PDF',
        'Pdf',
        '',
        'pdf/x',
        'jpg\\..',
      ]) {
        expect(
          () => FileKey(
            kind: FileKind.planFile,
            propertyId: _property,
            rowId: id,
            extension: extension,
          ),
          throwsArgumentError,
          reason: extension,
        );
      }
      for (final bad in [
        '$id\n',
        '\n$id',
        ' $id',
        '$id ',
        '$id/..',
        '{$id}',
        id.replaceAll('-', ''),
        '${id.substring(0, 35)}g',
      ]) {
        expect(isUuid(bad), isFalse, reason: bad);
        expect(
          () => FileKey(
            kind: FileKind.document,
            propertyId: bad,
            rowId: id,
            extension: 'pdf',
          ),
          throwsArgumentError,
        );
      }
    });

    test('QA S03-23 AC4: a row whose property id isn\'t a UUID names no file, even with a valid row id', () {
      final row = _row(
        id: newId(),
        propertyId: '../..',
        fileName: 'Plan.pdf',
        mimeType: 'application/pdf',
        localPath: '../../x.pdf',
      );
      expect(row.fileKey, isNull);
    });
  });

  group('QA S03-23 AC2: no read of local_path', () {
    test('QA S03-23 AC2: every mention of localPath or local_path in lib/ is one of the known writes or the column itself (catches pattern and map reads the developer\'s scan misses)', () {
      // The places that may name the column: the table, the repository's
      // add() parameter and its write, and PlanImportService's write.
      final allowed = <String, List<RegExp>>{
        'lib/core/data/tables/documents.dart': [
          RegExp(r'TextColumn get localPath => text\(\)\(\);'),
        ],
        'lib/core/data/repositories/document_repository.dart': [
          RegExp(r'^required String localPath,$'),
          RegExp(r'^localPath: localPath,$'),
          // S03-21 writes through RowWriter with a companion (added at the
          // merge of S03-21 and S03-23); still a write.
          RegExp(r'^localPath: Value\(localPath\),$'),
          // S03-18's addAttached writes the path for older versions (added
          // at the merge of S03-18, 2026-12-02); still a write, never read.
          RegExp(r"^localPath: Value\(key\?\.relativePath \?\? ''\),$"),
        ],
        'lib/core/data/plan_import_service.dart': [
          RegExp(r'^localPath: copy\.key\.relativePath,$'),
        ],
        // S03-21's table registry names every column (added at the merge of
        // S03-21 and S03-23). Naming the column isn't a read.
        'lib/core/data/write/table_registry.dart': [
          RegExp(r"^'local_path': ColumnRole\.derived,$"),
        ],
      };
      final offenders = <String>[];
      final mention = RegExp(r'localPath|local_path|LocalPath');
      for (final file in Directory('lib').listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        final path = p.posix.joinAll(p.split(file.path));
        if (path.endsWith('.g.dart') || path.endsWith('database.steps.dart')) {
          continue;
        }
        for (final (i, line) in file.readAsLinesSync().indexed) {
          final code = line.trim();
          if (code.startsWith('//')) continue;
          if (!mention.hasMatch(code)) continue;
          final ok = (allowed[path] ?? const []).any((r) => r.hasMatch(code));
          if (!ok) offenders.add('$path:${i + 1}: $code');
        }
      }
      expect(offenders, isEmpty);
    });
  });

  group('QA S03-23 AC3: the sweep on real files', () {
    late TestData data;
    late Directory root;
    late Directory outside;
    late LocalFileStore store;
    late FileSweep sweep;
    final now = DateTime.utc(2026, 11, 30, 12);
    final ancient = DateTime.utc(2025, 1, 10);
    final old = now.subtract(const Duration(days: 2));

    setUp(() async {
      data = TestData();
      root = await Directory.systemTemp.createTemp('qa_sweep_root');
      outside = await Directory.systemTemp.createTemp('qa_sweep_out');
      store = LocalFileStore(() async => root);
      sweep = FileSweep(
        store: store,
        documents: data.documents,
        planDocuments: data.planDocuments,
        clock: () => now,
      );
    });
    tearDown(() async {
      await data.close();
      if (root.existsSync()) await root.delete(recursive: true);
      if (outside.existsSync()) await outside.delete(recursive: true);
    });

    File onDisk(String relativePath) =>
        File(p.joinAll([root.path, ...p.posix.split(relativePath)]));

    File put(String relativePath, DateTime modified) {
      final file = onDisk(relativePath)
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(relativePath);
      file.setLastModifiedSync(modified);
      return file;
    }

    Future<Document> insert(Document row) async {
      await data.db.into(data.db.documents).insert(row);
      return row;
    }

    // Renamed on 2026-12-05 by S04-35 AC1 (sprint 3 observation 238): the
    // name adds the documents deleted more than 30 days ago, which the
    // sweep has also deleted since S03-18.
    test('QA S03-23 AC3: a database as v0.1.0 and v0.2.0 left it, with every file at its stored local_path and a year old: the sweep deletes only the released plan file and the old stray, never a file a row names, and documents deleted more than 30 days ago', () async {
      final property = await data.property();
      final second = await data.property('Second Ranch');
      final active = await data.activePlan(property.id);
      final draft = await data.plans.getOrCreateDraft(second.id);
      final named = <File>[];

      Future<Document> add(
        Document? row, {
        List<String> linkTo = const [],
        bool deleted = false,
      }) async {
        final stored = await insert(row!);
        for (final version in linkTo) {
          await data.planDocuments.link(version, [stored.id]);
        }
        if (deleted) {
          // Soft-deleted after it was linked, as S01-8 and S02-5 did.
          await data.db.customStatement(
            "UPDATE documents SET deleted_at = '2025-07-01T00:00:00.000Z' "
            'WHERE id = ?',
            [stored.id],
          );
        }
        // The copy where that version put it: the row's stored path.
        put(stored.localPath, ancient);
        return stored;
      }

      // v0.1.0 rows: the plan's document, live and linked (as the v1 to
      // v2 migration links it).
      named.add(
        onDisk(
          (await add(
            _v1Row(property.id, newId(), 'Plan 2024.PDF'),
            linkTo: [active.id],
          )).localPath,
        ),
      );
      named.add(
        onDisk(
          (await add(
            _v1Row(property.id, newId(), 'my.plan.v2.Docx'),
            linkTo: [active.id],
          )).localPath,
        ),
      );
      // v0.2.0 rows of every type, linked by active versions and a draft.
      for (final name in [
        'Plan.doc',
        'Plan.ODT',
        'Plan.rtf',
        'Notes.Txt',
        'IMG.jpg',
        'Page.JPEG',
        'Page.png',
        'IMG.HEIC',
        'IMG.heif',
        'Scan.TIFF',
        'Scan.tif',
        '${'a' * 300}.pdf',
        'C:\\x\\Plan.DOCX',
      ]) {
        named.add(
          onDisk(
            (await add(
              _v2Row(property.id, newId(), name),
              linkTo: [active.id],
            )).localPath,
          ),
        );
      }
      named.add(
        onDisk(
          (await add(
            _v2Row(second.id, newId(), 'Draft page.png'),
            linkTo: [draft.id],
          )).localPath,
        ),
      );
      // A live row no version links (left behind by a crash): kept.
      named.add(
        onDisk(
          (await add(_v2Row(property.id, newId(), 'Orphan row.pdf'))).localPath,
        ),
      );
      // A deleted plan file that a live version still links: kept.
      named.add(
        onDisk(
          (await add(
            _v2Row(property.id, newId(), 'Odd.pdf'),
            linkTo: [active.id],
            deleted: true,
          )).localPath,
        ),
      );
      // Deleted receipts, letters and other documents keep their files for
      // 30 days (Q63). Updated at the merge with S03-18 (2026-12-02): its
      // AC12 adds that rule to this sweep, as S03-23 AC3 says it would, so
      // these, deleted on 2025-07-01, are now swept.
      final expired = <String>[];
      for (final kind in [
        DocumentKind.receipt,
        DocumentKind.letter,
        DocumentKind.other,
      ]) {
        final id = newId();
        expired.add(
          (await add(
            _row(
              id: id,
              propertyId: property.id,
              fileName: 'Receipt.jpg',
              mimeType: 'image/jpeg',
              localPath: 'documents/${property.id}/$id.jpg',
              kind: kind,
            ),
            deleted: true,
          )).localPath,
        );
      }
      // A plan file v0.1.0 replaced (S01-8 AC10), whose copy's delete
      // failed: deleted and linked by nothing, so the sweep takes it.
      final released = await add(
        _v1Row(property.id, newId(), 'Old plan.pdf'),
        deleted: true,
      );
      final stray = put('documents/${property.id}/${newId()}.pdf', old);
      final young = put(
        'documents/${property.id}/${newId()}.pdf',
        now.subtract(const Duration(hours: 23, minutes: 59)),
      );
      final database = put('wildlife_plan_tracker.sqlite', ancient);

      final deleted = await sweep.run();

      expect(
        deleted,
        unorderedEquals([
          released.localPath,
          p.posix.joinAll(p.split(p.relative(stray.path, from: root.path))),
          ...expired,
        ]),
      );
      for (final file in named) {
        expect(file.existsSync(), isTrue, reason: file.path);
      }
      expect(young.existsSync(), isTrue);
      expect(database.existsSync(), isTrue);
      // A second start deletes nothing more.
      expect(await sweep.run(), isEmpty);
    });

    test('QA S03-23 AC3: the grace period\'s edges: 23:59:59 and exactly 24 h are kept, 24 h and 1 s is deleted, and a time in the future is kept', () async {
      final propertyId = newId();
      String at(Duration age) {
        final path = 'documents/$propertyId/${newId()}.pdf';
        put(path, now.subtract(age));
        return path;
      }

      final keptPaths = [
        at(const Duration(hours: 23, minutes: 59, seconds: 59)),
        at(const Duration(days: 1)),
        at(const Duration(days: -400)),
      ];
      final gone = at(const Duration(days: 1, seconds: 1));
      expect(await sweep.run(), [gone]);
      for (final path in keptPaths) {
        expect(onDisk(path).existsSync(), isTrue, reason: path);
      }
    });

    test('QA S03-23 AC3: a plan file released by an edit whose after-commit delete failed is deleted at the next start, and the plan\'s other files stay', () async {
      final failing = _FailingDeletes(store);
      final service = PlanImportService(
        db: data.db,
        plans: data.plans,
        properties: data.properties,
        documents: data.documents,
        planDocuments: data.planDocuments,
        store: failing,
      );
      final property = await data.property();
      final draft = (await service.openDraft(property.id))!;
      final files = await service.attachFiles(draft.id, [
        _picked('Plan 2024.PDF'),
        _picked('IMG_0001.HEIC'),
      ]);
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
      await data.plans.activateDraft(draft.id);
      final edit = await data.plans.startEdit(property.id);
      await service.removeFile(edit.id, files.first.id);
      final result = await service.saveEdit(edit.id);
      expect(result.releasedFiles.map((d) => d.id), [files.first.id]);
      expect(failing.failed, [files.first.fileKey]);
      // The copies are brand new: the grace period doesn't protect a
      // released file, and doesn't matter to a named one.
      expect(await store.exists(files.first.fileKey!), isTrue);

      final deleted = await sweep.run();

      expect(deleted, [files.first.fileKey!.relativePath]);
      expect(await store.exists(files.first.fileKey!), isFalse);
      expect(await store.exists(files.last.fileKey!), isTrue);
    });

    test('QA S03-23 AC3: a file the sweep can\'t delete is skipped and the others are still swept', () async {
      final propertyId = newId();
      final first = 'documents/$propertyId/${newId()}.pdf';
      final second = 'documents/$propertyId/${newId()}.pdf';
      final third = 'photos/$propertyId/${newId()}.jpg';
      for (final path in [first, second, third]) {
        put(path, old);
      }
      var calls = 0;
      // The first file the sweep picks vanishes before its delete (as if
      // another process removed it, or it couldn't be deleted): delete
      // throws, and the sweep carries on.
      final deleted = await store.sweep((file) {
        if (calls++ == 0) onDisk(file.relativePath).deleteSync();
        return true;
      });
      expect(calls, 3);
      expect(deleted, hasLength(2));
      for (final path in [first, second, third]) {
        expect(onDisk(path).existsSync(), isFalse);
      }
    });

    test('QA S03-23 AC3: a folder the sweep can\'t list is left alone, and the other folder is still swept', () async {
      // documents is a file, not a folder: listing it fails.
      put('documents', old);
      final photo = put('photos/${newId()}/${newId()}.jpg', old);
      final deleted = await sweep.run();
      expect(deleted, hasLength(1));
      expect(photo.existsSync(), isFalse);
      expect(onDisk('documents').existsSync(), isTrue);
    });

    test('QA S03-23 AC3: a link to a folder outside, inside documents/, is never followed: the files it points to stay, and so does the link', () async {
      final target = File(p.join(outside.path, 'outside.pdf'))
        ..writeAsStringSync('keep');
      target.setLastModifiedSync(ancient);
      final dirLink = Link(p.join(root.path, 'documents', newId()))
        ..createSync(outside.path, recursive: true);
      final fileLink = Link(p.join(root.path, 'photos', newId(), 'a.jpg'))
        ..createSync(target.path, recursive: true);
      expect(await sweep.run(), isEmpty);
      expect(target.existsSync(), isTrue);
      expect(dirLink.existsSync(), isTrue);
      expect(fileLink.existsSync(), isTrue);
    });

    test('QA S03-23 AC3 D03-1: when documents/ or photos/ is itself a link (to a folder outside, or back to the app folder), the sweep deletes nothing through it', () async {
      final target = File(p.join(outside.path, 'outside.pdf'))
        ..writeAsStringSync('keep');
      target.setLastModifiedSync(ancient);
      final database = put('wildlife_plan_tracker.sqlite', ancient);
      final deviceId = put('device_id', ancient);
      Link(p.join(root.path, 'documents')).createSync(outside.path);
      Link(p.join(root.path, 'photos')).createSync(root.path);

      final deleted = await sweep.run();

      // D03-1: Directory.list(followLinks: false) still lists the folder
      // it is given when that folder is a link, so both files go.
      expect(
        [
          if (!target.existsSync()) 'outside.pdf (outside the app folder)',
          if (!database.existsSync()) 'the database',
          if (!deviceId.existsSync()) 'the device id file',
        ],
        isEmpty,
        reason: 'deleted: $deleted',
      );
    });

    test('QA S03-23 AC3: a row whose ids aren\'t UUIDs names no file; a file at its stored path outside documents/ is untouched', () async {
      final property = await data.property();
      await insert(
        _row(
          id: 'not-a-uuid',
          propertyId: property.id,
          fileName: 'Plan.pdf',
          mimeType: 'application/pdf',
          localPath: 'wildlife_plan_tracker.sqlite',
        ),
      );
      final database = put('wildlife_plan_tracker.sqlite', ancient);
      expect(await sweep.run(), isEmpty);
      expect(database.existsSync(), isTrue);
    });

    test('QA S03-23 AC3: the sweep reads the rows before it lists the files, so a copy saved during the sweep is young and kept', () async {
      final property = await data.property();
      final service = PlanImportService(
        db: data.db,
        plans: data.plans,
        properties: data.properties,
        documents: data.documents,
        planDocuments: data.planDocuments,
        store: store,
      );
      final draft = (await service.openDraft(property.id))!;
      final rule = await sweep.rule();
      // Saved after the rows were read: no row in [rule] names it.
      final added = await service.attachFiles(draft.id, [_picked('New.pdf')]);
      final deleted = await store.sweep(
        (f) => rule.removes(f.relativePath, f.modified),
      );
      expect(deleted, isEmpty);
      expect(await store.exists(added.single.fileKey!), isTrue);
    });

    test('QA S03-23 AC4: opening a v0.2.0 row whose local_path was rewritten to a trick opens its own built path, which exists', () async {
      final property = await data.property();
      final row = _v2Row(property.id, newId(), 'Scan 3.TIFF')!;
      put(row.localPath, ancient);
      final tricked = await insert(
        row.copyWith(localPath: '../shared_prefs/x.xml'),
      );
      final file = await documentFile(store, tricked);
      expect(file!.path, onDisk(row.localPath).path);
      expect(file.existsSync(), isTrue);
    });
  });
}

PickedFile _picked(String name) => PickedFile(
  name: name,
  sizeBytes: 3,
  openRead: () => Stream.value([1, 2, 3]),
);

/// A store whose deletes fail, as if the file were in use: the copy stays.
class _FailingDeletes implements FileStore {
  _FailingDeletes(this._inner);

  final FileStore _inner;
  final failed = <FileKey>[];

  @override
  Future<int> save(FileKey key, PickedFile file) => _inner.save(key, file);

  @override
  Future<File> open(FileKey key) => _inner.open(key);

  @override
  Future<bool> exists(FileKey key) => _inner.exists(key);

  @override
  Future<void> delete(FileKey key) async {
    failed.add(key);
    throw const FileSystemException('in use');
  }

  @override
  Future<List<String>> sweep(bool Function(StoredFileEntry file) removes) =>
      _inner.sweep(removes);

  // S03-7 added `sha256Of` to FileStore (AC13).
  @override
  Future<String?> sha256Of(FileKey key) => _inner.sha256Of(key);
}
