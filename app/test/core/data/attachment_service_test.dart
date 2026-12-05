// S03-18 AC2, AC4, AC10: AttachmentService copies files and receipt
// photos into the file store, on real files.
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/domain/attachments.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/gallery_saver.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';

import '../../support/photo_fakes.dart';

const propertyId = '6f1c2d3e-4b5a-4c6d-8e7f-9a0b1c2d3e4f';

void main() {
  late Directory root;
  late Directory pickedDir;
  late PickedFolder picked;
  late FakeGallerySaver gallery;
  late AttachmentService service;
  final now = DateTime.utc(2026, 3, 14, 20, 42, 7);

  setUp(() async {
    root = await Directory.systemTemp.createTemp('attach_store');
    pickedDir = await Directory.systemTemp.createTemp('attach_picked');
    picked = PickedFolder(pickedDir);
    gallery = FakeGallerySaver();
    service = AttachmentService(
      store: LocalFileStore(() async => root),
      gallery: gallery,
      clock: () => now,
    );
  });
  tearDown(() async {
    await root.delete(recursive: true);
    await pickedDir.delete(recursive: true);
  });

  File stored(String relativePath) =>
      File(p.joinAll([root.path, ...p.posix.split(relativePath)]));

  List<String> storedFiles() => [
    for (final entity in root.listSync(recursive: true))
      if (entity is File)
        p.posix.joinAll(p.split(p.relative(entity.path, from: root.path))),
  ];

  PickedFile fileOf(String name, List<int> bytes) => PickedFile(
    name: name,
    sizeBytes: bytes.length,
    openRead: () => Stream.value(bytes),
  );

  Future<AttachOutcome> files(
    List<PickedFile> picks, {
    int existing = 0,
    AttachmentTarget target = AttachmentTarget.entry,
    DocumentKind kind = DocumentKind.receipt,
  }) => service.attachFiles(
    picks,
    propertyId: propertyId,
    existing: existing,
    target: target,
    kind: kind,
  );

  group('S03-18 AC2: files', () {
    test('S03-18 AC2: a file is kept as picked at documents/<propertyId>/<id>.<ext>, with its type, size and hash', () async {
      final bytes = '%PDF-1.7 receipt'.codeUnits;
      final outcome = await files([fileOf('Feed store.PDF', bytes)]);
      expect(outcome.message, isNull);
      final document = outcome.documents.single;
      expect(document.fileName, 'Feed store.PDF');
      expect(document.mimeType, 'application/pdf');
      expect(document.kind, DocumentKind.receipt);
      expect(document.sizeBytes, bytes.length);
      expect(document.contentHash, sha256.convert(bytes).toString());
      final path = 'documents/$propertyId/${document.id}.pdf';
      expect(stored(path).readAsBytesSync(), bytes);
      expect(storedFiles(), [path]);
      expect(gallery.saves, isEmpty);
    });

    test('S03-18 AC4: a pick with a file over 50 MB, of an unknown type, or past the limit attaches nothing', () async {
      final big = PickedFile(
        name: 'Contract.pdf',
        sizeBytes: 50000001,
        openRead: () => Stream.value([1]),
      );
      expect(
        (await files([
          fileOf('a.pdf', [1]),
          big,
        ])).message,
        "Contract.pdf is larger than 50 MB, so it can't be attached.",
      );
      expect(
        (await files([
          fileOf('Invoice.xlsx', [1]),
        ])).message,
        startsWith("Invoice.xlsx can't be attached."),
      );
      expect(
        (await files([
          fileOf('a.pdf', [1]),
        ], existing: 10)).message,
        'An entry can have up to 10 receipts and documents.',
      );
      expect(
        (await files(
          [
            fileOf('a.pdf', [1]),
          ],
          existing: 100,
          target: AttachmentTarget.property,
        )).message,
        'A property can have up to 100 documents.',
      );
      expect(root.listSync(recursive: true).whereType<File>(), isEmpty);
    });

    test(
      'S03-18 AC4: a copy that turns out larger than 50 MB is removed',
      () async {
        final lying = PickedFile(
          name: 'Scan.tif',
          sizeBytes: 10,
          openRead: () => Stream.value(List.filled(50000001, 0)),
        );
        final outcome = await files([lying]);
        expect(
          outcome.message,
          "Scan.tif is larger than 50 MB, so it can't be attached.",
        );
        expect(root.listSync(recursive: true).whereType<File>(), isEmpty);
      },
    );
  });

  group('S03-18 AC2: receipt photos', () {
    Future<AttachOutcome> photo(
      String name,
      List<int> bytes, {
      PhotoOrigin origin = PhotoOrigin.camera,
    }) => service.attachPhoto(
      picked.photo(name, bytes),
      origin: origin,
      propertyId: propertyId,
      existing: 0,
      target: AttachmentTarget.entry,
      kind: DocumentKind.receipt,
    );

    test('S03-18 AC2: a camera photo is named after the local time, kept as is, saved to the gallery under that name, with no metadata read', () async {
      final bytes = jpegBytes();
      final outcome = await photo('IMG_0001.jpg', bytes);
      final document = outcome.documents.single;
      final local = now.toLocal();
      expect(document.fileName, receiptPhotoName(local, 'jpg'));
      expect(document.mimeType, 'image/jpeg');
      expect(document.galleryCopy, GalleryCopyState.saved);
      final path = 'documents/$propertyId/${document.id}.jpg';
      expect(stored(path).readAsBytesSync(), bytes);
      expect(gallery.saves.single.name, document.fileName);
      expect(gallery.saves.single.bytes, bytes);
      expect(picked.deleted, ['IMG_0001.jpg']);
    });

    test('S03-18 AC2: a gallery photo keeps its name, its type from its content, and goes to no gallery', () async {
      final outcome = await photo(
        'IMG_0002.jpg',
        pngBytes(),
        origin: PhotoOrigin.gallery,
      );
      final document = outcome.documents.single;
      expect(document.fileName, 'IMG_0002.jpg');
      expect(document.mimeType, 'image/png');
      expect(document.galleryCopy, isNull);
      expect(gallery.saves, isEmpty);
      // Stored under the extension Document.fileKey works out from its name.
      expect(
        stored('documents/$propertyId/${document.id}.jpg').existsSync(),
        isTrue,
      );
    });

    test(
      "S03-18 AC2: S03-15 AC16's states apply to a camera receipt",
      () async {
        gallery.result = GallerySaveResult.refused;
        final refused = await photo('a.jpg', jpegBytes());
        expect(refused.galleryRefused, isTrue);
        expect(refused.documents.single.galleryCopy, GalleryCopyState.failed);
        gallery.result = GallerySaveResult.failed;
        final failed = await photo('b.jpg', jpegBytes(seed: 2));
        expect(failed.galleryFailed, isTrue);
      },
    );

    test(
      'S03-18 AC4: a picked file that isn\'t a photo gives the type message',
      () async {
        final outcome = await photo(
          'IMG.gif',
          gifBytes(),
          origin: PhotoOrigin.gallery,
        );
        expect(outcome.documents, isEmpty);
        expect(outcome.message, startsWith("IMG.gif can't be attached."));
      },
    );
  });

  test('S03-18 AC8: discard deletes the app\'s copies', () async {
    final outcome = await files([
      fileOf('a.pdf', [1, 2, 3]),
    ]);
    await service.discard(outcome.documents);
    expect(root.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  test('S03-18: the store key is a document key', () {
    expect(FileKind.document.extensions, contains('pdf'));
  });
}
