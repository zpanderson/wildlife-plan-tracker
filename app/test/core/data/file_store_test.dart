// The one file store (S03-23 AC1), and S01-8's copy and delete on it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';

const propertyId = '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d';
const documentId = '6f1d2c3b-4a59-4e6f-8a7b-9c0d1e2f3a4b';
const otherId = '9a8b7c6d-5e4f-4a3b-9c2d-1e0f9a8b7c6d';

FileKey planFile(String extension, {String rowId = documentId}) => FileKey(
  kind: FileKind.planFile,
  propertyId: propertyId,
  rowId: rowId,
  extension: extension,
);

void main() {
  late Directory root;
  late LocalFileStore store;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('file_store_test');
    store = LocalFileStore(() async => root);
  });
  tearDown(() => root.delete(recursive: true));

  PickedFile picked(List<int> bytes) => PickedFile(
    name: 'Plan 2024.PDF',
    sizeBytes: bytes.length,
    openRead: () =>
        Stream.fromIterable([bytes.sublist(0, 2), bytes.sublist(2)]),
  );

  File onDisk(String relativePath) =>
      File(p.joinAll([root.path, ...p.posix.split(relativePath)]));

  test('S01-8 AC7: a picked file is copied to documents/<propertyId>/<documentId>.<ext>', () async {
    final key = planFile('pdf');
    final size = await store.save(key, picked([1, 2, 3, 4, 5]));

    expect(key.relativePath, 'documents/$propertyId/$documentId.pdf');
    expect(size, 5);
    final copy = File(
      p.join(root.path, 'documents', propertyId, '$documentId.pdf'),
    );
    expect(copy.readAsBytesSync(), [1, 2, 3, 4, 5]);
    expect((await store.open(key)).path, copy.path);
    expect(await store.exists(key), isTrue);
  });

  test(
    'S01-8 AC10: delete removes the copy and ignores a missing one',
    () async {
      final key = planFile('docx');
      await store.save(key, picked([1, 2, 3]));
      final copy = await store.open(key);
      expect(copy.existsSync(), isTrue);

      await store.delete(key);
      expect(copy.existsSync(), isFalse);
      expect(await store.exists(key), isFalse);
      await store.delete(key);
    },
  );

  test('a failed read leaves no partial copy', () async {
    final failing = PickedFile(
      name: 'Plan.pdf',
      openRead: () =>
          Stream<List<int>>.error(const FileSystemException('gone')),
    );
    await expectLater(
      store.save(planFile('pdf', rowId: otherId), failing),
      throwsA(isA<FileSystemException>()),
    );
    expect(onDisk('documents/$propertyId/$otherId.pdf').existsSync(), isFalse);
  });

  group('S03-23 AC1', () {
    test('S03-23 AC1: each kind builds its own path from the property id, row id and extension', () {
      FileKey key(FileKind kind, String extension) => FileKey(
        kind: kind,
        propertyId: propertyId,
        rowId: documentId,
        extension: extension,
      );
      expect(
        key(FileKind.planFile, 'tiff').relativePath,
        'documents/$propertyId/$documentId.tiff',
      );
      expect(
        key(FileKind.document, 'pdf').relativePath,
        'documents/$propertyId/$documentId.pdf',
      );
      expect(
        key(FileKind.photoOriginal, 'heic').relativePath,
        'photos/$propertyId/$documentId.heic',
      );
      expect(
        key(FileKind.photoDisplay, 'jpg').relativePath,
        'photos/$propertyId/display/$documentId.jpg',
      );
    });

    test('S03-23 AC1: plan files and documents take S02-10 AC1\'s 13 extensions; photos their own', () {
      const plan = [
        'pdf', 'doc', 'docx', 'odt', 'rtf', 'txt', //
        'jpg', 'jpeg', 'png', 'heic', 'heif', 'tif', 'tiff',
      ];
      expect(FileKind.planFile.extensions, unorderedEquals(plan));
      expect(FileKind.document.extensions, unorderedEquals(plan));
      expect(
        FileKind.photoOriginal.extensions,
        unorderedEquals(['jpg', 'jpeg', 'png', 'heic', 'heif']),
      );
      expect(FileKind.photoDisplay.extensions, ['jpg']);
    });

    const badIds = [
      '',
      'property-1',
      '../shared_prefs',
      '..',
      '/data/data/x',
      'wildlife_plan_tracker.sqlite',
      '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d/..',
      '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0',
      '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0dd',
      '0b7c6a52_3f1e_4d2a_9c8b_5e4f3a2b1c0d',
      '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0g',
      ' 0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d',
      '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d\n',
    ];

    for (final bad in badIds) {
      test(
        'S03-23 AC1: a property id ${_show(bad)} throws an ArgumentError, and nothing is touched',
        () async {
          expect(
            () => FileKey(
              kind: FileKind.planFile,
              propertyId: bad,
              rowId: documentId,
              extension: 'pdf',
            ),
            throwsArgumentError,
          );
        },
      );
      test('S03-23 AC1: a row id ${_show(bad)} throws an ArgumentError', () {
        for (final kind in FileKind.values) {
          expect(
            () => FileKey(
              kind: kind,
              propertyId: propertyId,
              rowId: bad,
              extension: 'jpg',
            ),
            throwsArgumentError,
          );
        }
      });
    }

    test(
      'S03-23 AC1: extensions outside the kind\'s list throw an ArgumentError',
      () {
        final refused = {
          FileKind.planFile: [
            '', 'PDF', '.pdf', 'exe', 'sqlite', 'xml', 'pdf/../x', 'p df', //
            'pdf\u0000', 'webp',
          ],
          FileKind.document: ['', 'Pdf', 'apk', 'sqlite-journal'],
          FileKind.photoOriginal: ['', 'JPG', 'pdf', 'tiff', 'gif'],
          FileKind.photoDisplay: ['', 'jpeg', 'png', 'heic', 'JPG'],
        };
        for (final MapEntry(key: kind, value: extensions) in refused.entries) {
          for (final extension in extensions) {
            expect(
              () => FileKey(
                kind: kind,
                propertyId: propertyId,
                rowId: documentId,
                extension: extension,
              ),
              throwsArgumentError,
              reason: '${kind.name} .$extension',
            );
          }
        }
      },
    );

    test('S03-23 AC1: a UUID of any version, in either case, is accepted', () {
      for (final id in [
        '6f1d2c3b-4a59-1e6f-8a7b-9c0d1e2f3a4b', // v1
        '6f1d2c3b-4a59-5e6f-8a7b-9c0d1e2f3a4b', // v5, S03-25's done marks
        '6F1D2C3B-4A59-4E6F-8A7B-9C0D1E2F3A4B',
      ]) {
        expect(
          FileKey(
            kind: FileKind.photoOriginal,
            propertyId: propertyId,
            rowId: id,
            extension: 'jpg',
          ).relativePath,
          'photos/$propertyId/$id.jpg',
        );
      }
    });

    test('S03-23 AC1: no method of FileStore takes a path', () {
      final source = File('lib/core/platform/file_store.dart')
          .readAsStringSync();
      final start = source.indexOf('abstract interface class FileStore {');
      final end = source.indexOf('\n}', start);
      expect(start, isNonNegative);
      final declarations = RegExp(
        r'^  Future<[^\n]*?> (\w+)\(([^;]*?)\);',
        multiLine: true,
        dotAll: true,
      ).allMatches(source.substring(start, end));
      final methods = {for (final m in declarations) m.group(1)!: m.group(2)!};
      expect(
        methods.keys,
        // S03-7 AC13 adds sha256Of, which takes a FileKey too.
        unorderedEquals([
          'save',
          'open',
          'exists',
          'delete',
          'sha256Of',
          'sweep',
        ]),
      );
      for (final MapEntry(key: name, value: parameters) in methods.entries) {
        expect(parameters, isNot(contains('String')), reason: name);
        expect(
          parameters,
          isNot(matches(RegExp(r'\b(File|Directory|Uri)\b'))),
          reason: name,
        );
      }
      expect(methods['save'], 'FileKey key, PickedFile file');
      expect(methods['open'], 'FileKey key');
      expect(methods['exists'], 'FileKey key');
      expect(methods['delete'], 'FileKey key');
    });

    test('S03-23 AC1: sweep sees only regular files under documents/ and photos/, as paths under the app folder', () async {
      for (final path in [
        'wildlife_plan_tracker.sqlite',
        'device_id',
        'shared_prefs/x.xml',
        'documents/$propertyId/$documentId.pdf',
        'photos/$propertyId/display/$documentId.jpg',
      ]) {
        onDisk(path)
          ..parent.createSync(recursive: true)
          ..writeAsStringSync(path);
      }
      final outside = await Directory.systemTemp.createTemp('outside');
      addTearDown(() => outside.delete(recursive: true));
      final target = File(p.join(outside.path, 'keep.txt'))
        ..writeAsStringSync('keep');
      Link(p.join(root.path, 'documents', propertyId, 'link.pdf'))
          .createSync(target.path);
      Link(p.join(root.path, 'photos', 'outside')).createSync(outside.path);

      final seen = <String>[];
      final deleted = await store.sweep((file) {
        seen.add(file.relativePath);
        expect(file.modified.isUtc, isTrue);
        return true;
      });

      expect(
        seen,
        unorderedEquals([
          'documents/$propertyId/$documentId.pdf',
          'photos/$propertyId/display/$documentId.jpg',
        ]),
      );
      expect(deleted, unorderedEquals(seen));
      expect(onDisk('wildlife_plan_tracker.sqlite').existsSync(), isTrue);
      expect(onDisk('device_id').existsSync(), isTrue);
      expect(onDisk('shared_prefs/x.xml').existsSync(), isTrue);
      expect(target.existsSync(), isTrue);
      expect(
        Link(p.join(root.path, 'documents', propertyId, 'link.pdf'))
            .existsSync(),
        isTrue,
      );
    });

    test('S03-23 AC1: sweep with no store folders yet does nothing', () async {
      expect(await store.sweep((_) => true), isEmpty);
    });
  });

  group('D03-1', () {
    late Directory outside;

    setUp(() async {
      outside = await Directory.systemTemp.createTemp('file_store_outside');
    });
    tearDown(() => outside.delete(recursive: true));

    File putOutside(String name) =>
        File(p.join(outside.path, name))..writeAsStringSync(name);

    test('S03-23 AC3 D03-1: a photos/ folder that is a link to a folder outside is skipped whole: nothing in it is offered or deleted, and the link stays', () async {
      final target = putOutside('$documentId.jpg');
      final photos = Link(p.join(root.path, 'photos'))
        ..createSync(outside.path);
      final real = onDisk('documents/$propertyId/$documentId.pdf')
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('x');

      final seen = <String>[];
      final deleted = await store.sweep((file) {
        seen.add(file.relativePath);
        return true;
      });

      expect(seen, ['documents/$propertyId/$documentId.pdf']);
      expect(deleted, seen);
      expect(real.existsSync(), isFalse);
      expect(target.existsSync(), isTrue);
      expect(photos.existsSync(), isTrue);
    });

    test('S03-23 AC3 D03-1: a file whose folder is swapped for a link after the listing is not deleted through it', () async {
      final target = putOutside('$documentId.pdf');
      final listed = onDisk('documents/$propertyId/$documentId.pdf')
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('x');
      final moved = p.join(outside.path, 'moved');

      final deleted = await store.sweep((file) {
        // Between the listing and the delete, the property's folder is
        // moved away and a link to the outside folder takes its place.
        listed.parent.renameSync(moved);
        Link(listed.parent.path).createSync(outside.path);
        return true;
      });

      expect(deleted, isEmpty);
      expect(target.existsSync(), isTrue);
      expect(File(p.join(moved, '$documentId.pdf')).existsSync(), isTrue);
    });

    test('S03-23 AC3 D03-1: an app folder reached through a link is still swept, with paths under the app folder', () async {
      final viaLink = Link(p.join(outside.path, 'app'))
        ..createSync(root.path);
      final linkedStore = LocalFileStore(() async => Directory(viaLink.path));
      final copy = onDisk('documents/$propertyId/$documentId.pdf')
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('x');

      expect(await linkedStore.sweep((_) => true), [
        'documents/$propertyId/$documentId.pdf',
      ]);
      expect(copy.existsSync(), isFalse);
    });
  });
}

String _show(String id) => '"${id.replaceAll('\n', r'\n')}"';
