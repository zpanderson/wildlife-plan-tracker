// S06-12 AC5, AC6: the report's copies (core/data/report_photo_copies.dart):
// made with the copy maker from each photo's display copy (or its original
// without one), 1,280 px at quality 75 for the appendix and 320 px for an
// entry's thumbnails, and 1,280 px for a document that is an image, in a
// folder of the cache folder that is deleted after the build; the
// originals and display copies only read. Design 6.7, 6.8.
//
// S06-23: "Stop" is read before each picture (photos, thumbnails, image
// documents); once it is set no other copy starts, and an unstopped build's
// copies are as before.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/report_photo_copies.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/platform/display_copy_maker.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';

import '../../support/report_copy_fakes.dart';
import '../../support/report_fixtures.dart';

const propertyId = '00000000-0000-4000-8000-000000000001';

/// A UUID ending in [n].
String uuid(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

void main() {
  late Directory root;
  late Directory store;
  late Directory cache;
  late HeaderJpegCopyMaker maker;
  late ReportPhotoCopies copies;

  setUp(() {
    root = Directory.systemTemp.createTempSync('report_copies_test');
    store = Directory('${root.path}/store')..createSync();
    cache = Directory('${root.path}/cache')..createSync();
    maker = HeaderJpegCopyMaker();
    copies = ReportPhotoCopies(
      store: LocalFileStore(() async => store),
      copyMaker: maker,
      sizes: HeaderSizeReader(),
      cacheFolder: () async => cache,
    );
  });
  tearDown(() => root.deleteSync(recursive: true));

  /// Writes [bytes] at [key]'s place in the store, and returns the file.
  File put(FileKind kind, String id, String extension, Uint8List bytes) {
    final key = FileKey(
      kind: kind,
      propertyId: propertyId,
      rowId: id,
      extension: extension,
    );
    return File('${store.path}/${key.relativePath}')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(bytes);
  }

  ReportPhoto photo(
    int n, {
    String entryId = 'e1',
    String? mime,
    bool onPhone = true,
  }) => ReportPhoto(
    id: uuid(n),
    entryId: entryId,
    position: n,
    origin: PhotoOrigin.camera,
    mimeType: mime ?? 'image/jpeg',
    includeInReport: true,
    addedOn: DateTime.utc(2026, 2, 3),
    isOnPhone: onPhone,
  );

  final brush = planPractice('brush', Activity.habitatControl);

  test('S06-12 AC5: copies of 1,280 px at quality 75 and thumbnails of 320 '
      'px are made from the display copies with the copy maker, in a folder '
      'of the cache folder, and deleted after the build; the originals and '
      'display copies are untouched', () async {
    final display1 = put(
      FileKind.photoDisplay,
      uuid(1),
      'jpg',
      headerJpeg(2048, 1536),
    );
    final original1 = put(
      FileKind.photoOriginal,
      uuid(1),
      'jpg',
      headerJpeg(4032, 3024),
    );
    final display2 = put(
      FileKind.photoDisplay,
      uuid(2),
      'jpg',
      headerJpeg(1536, 2048, seed: 2),
    );
    final kept = {
      for (final f in [display1, original1, display2])
        f.path: (f.readAsBytesSync(), f.lastModifiedSync()),
    };
    final report = reportOf(
      practices: [brush],
      entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
      photos: [photo(1), photo(2)],
    );
    final made = await copies.make(report, propertyId: propertyId);

    expect(made.folder.parent.path, '${cache.path}/report_copies');
    expect(made.folder.existsSync(), isTrue);
    expect(maker.requests, hasLength(4));
    for (final request in maker.requests) {
      expect(request.quality, 75);
      expect([display1.path, display2.path], contains(request.sourcePath));
      expect(request.targetPath, startsWith('${made.folder.path}/'));
    }
    final images = made.images;
    expect(images.photos.keys, [uuid(1), uuid(2)]);
    expect(images.thumbnails.keys.toSet(), {uuid(1), uuid(2)});
    expect(
      (images.photos[uuid(1)]!.width, images.photos[uuid(1)]!.height),
      (1280, 960),
    );
    expect(
      (images.photos[uuid(2)]!.width, images.photos[uuid(2)]!.height),
      (960, 1280),
    );
    expect(
      (images.thumbnails[uuid(1)]!.width, images.thumbnails[uuid(1)]!.height),
      (320, 240),
    );
    for (final copy in images.all) {
      expect(File(copy.path).lengthSync(), copy.bytes);
      expect(File(copy.path).parent.path, made.folder.path);
    }
    expect(images.totalBytes, greaterThan(0));

    await made.delete();
    expect(made.folder.existsSync(), isFalse);
    expect(Directory('${cache.path}/report_copies').existsSync(), isTrue);
    for (final MapEntry(key: path, value: (bytes, modified)) in kept.entries) {
      expect(File(path).readAsBytesSync(), bytes, reason: path);
      expect(File(path).lastModifiedSync(), modified, reason: path);
    }
  });

  test('S06-12 AC5: without a display copy the original is used; a photo '
      'not on this phone, or one the copy maker can\'t read, has no copy and '
      'leaves no file', () async {
    final original = put(
      FileKind.photoOriginal,
      uuid(1),
      'png',
      headerJpeg(3000, 2000),
    );
    final failing = put(
      FileKind.photoDisplay,
      uuid(2),
      'jpg',
      headerJpeg(800, 600),
    );
    maker.failing.add(failing.path);
    final report = reportOf(
      practices: [brush],
      entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
      photos: [
        photo(1, mime: 'image/png'),
        photo(2),
        photo(3, onPhone: false),
        // On the phone by its row, but no file is there.
        photo(4),
      ],
    );
    final made = await copies.make(report, propertyId: propertyId);
    expect(made.images.photos.keys, [uuid(1)]);
    expect(made.images.thumbnails.keys, [uuid(1)]);
    expect(maker.requests.map((r) => r.sourcePath).toSet(), {
      original.path,
      failing.path,
    });
    final photo1 = made.images.photos[uuid(1)]!;
    expect((photo1.width, photo1.height), (1280, 853));
    // An 800 px display copy is never enlarged.
    expect(
      maker.requests
          .where((r) => r.sourcePath == failing.path)
          .map((r) => r.size)
          .toList(),
      [PixelSize(800, 600), PixelSize(320, 240)],
    );
    expect(made.folder.listSync(), hasLength(2));
    await made.delete();
  });

  test('S06-12 AC6: a document that is an image gets a 1,280 px copy; a PDF '
      'or a Word file gets none', () async {
    final scan = put(FileKind.document, uuid(7), 'jpg', headerJpeg(2550, 3300));
    put(
      FileKind.document,
      uuid(8),
      'pdf',
      Uint8List.fromList('%PDF-1.4'.codeUnits),
    );
    final report = reportOf(
      practices: [brush],
      entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
      documents: [
        for (final (n, name) in [(7, 'scan.jpg'), (8, 'receipt.pdf')])
          ReportDocument(
            id: uuid(n),
            entryId: 'e1',
            kind: DocumentKind.receipt,
            fileName: name,
            addedOn: DateTime.utc(2026, 3, 5),
            isOnPhone: true,
          ),
      ],
    );
    final made = await copies.make(report, propertyId: propertyId);
    expect(made.images.documents.keys, [uuid(7)]);
    final copy = made.images.documents[uuid(7)]!;
    expect((copy.width, copy.height), (989, 1280));
    expect(maker.requests.single.sourcePath, scan.path);
    expect(maker.requests.single.quality, 75);
    expect(made.images.photos, isEmpty);
    await made.delete();
    expect(scan.existsSync(), isTrue);
  });
  group('S06-23: "Stop" between photo copies', () {
    /// [n] photos with display copies in the store, each shown by entry e1.
    List<ReportPhoto> photosInStore(int n) {
      final photos = [for (var i = 1; i <= n; i++) photo(i)];
      for (final x in photos) {
        put(
          FileKind.photoDisplay,
          x.id,
          'jpg',
          headerJpeg(2048, 1536, payload: 64, seed: x.position),
        );
      }
      return photos;
    }

    /// [n] image documents in the store, numbered from 101.
    List<ReportDocument> documentsInStore(int n) {
      final documents = [
        for (var i = 101; i <= 100 + n; i++)
          ReportDocument(
            id: uuid(i),
            entryId: 'e1',
            kind: DocumentKind.receipt,
            fileName: 'scan$i.jpg',
            addedOn: DateTime.utc(2026, 3, 5),
            isOnPhone: true,
          ),
      ];
      for (final d in documents) {
        put(
          FileKind.document,
          d.id,
          'jpg',
          headerJpeg(2550, 3300, payload: 64),
        );
      }
      return documents;
    }

    ReportPhotoCopies withMaker(DisplayCopyMaker maker) => ReportPhotoCopies(
      store: LocalFileStore(() async => store),
      copyMaker: maker,
      sizes: HeaderSizeReader(),
      cacheFolder: () async => cache,
    );

    test('S06-23 AC1: 60 photos, "Stop" after the third copy has started: '
        'no copy is started after the one in progress, which ends; the '
        'copies made so far are returned and their folder is deleted with '
        'them', () async {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        photos: photosInStore(60),
      );
      final held = HeldCopyMaker(holdAt: 3);
      var stopped = false;
      var ended = false;
      final making = withMaker(held)
          .make(report, propertyId: propertyId, stopped: () => stopped)
          .whenComplete(() => ended = true);
      await held.holding;
      stopped = true;
      // The copy in progress isn't cut short: make waits for it.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(ended, isFalse);
      held.release();
      final made = await making;

      expect(held.started.map(p.basename), [
        for (final n in [1, 2, 3]) 'photo_${uuid(n)}.jpg',
      ]);
      expect(made.images.photos.keys, [uuid(1), uuid(2), uuid(3)]);
      expect(made.images.thumbnails, isEmpty);
      expect(made.images.documents, isEmpty);
      expect(made.folder.listSync(), hasLength(3));
      await made.delete();
      expect(made.folder.existsSync(), isFalse);
    });

    test('S06-23 AC1: "Stop" is read before each picture: photos, '
        'thumbnails and image documents alike', () async {
      final photos = photosInStore(2);
      final documents = documentsInStore(2);
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        photos: photos,
        documents: documents,
      );
      final order = [
        for (final x in photos) 'photo_${x.id}.jpg',
        for (final x in photos) 'thumbnail_${x.id}.jpg',
        for (final d in documents) 'document_${d.id}.jpg',
      ];
      for (var k = 1; k <= order.length; k++) {
        final held = HeldCopyMaker(holdAt: k);
        var stopped = false;
        final making = withMaker(held)
            .make(report, propertyId: propertyId, stopped: () => stopped);
        await held.holding;
        stopped = true;
        held.release();
        final made = await making;
        expect(
          held.started.map(p.basename),
          order.take(k),
          reason: 'stopped during copy $k',
        );
        expect(made.images.all, hasLength(k), reason: 'copy $k');
        await made.delete();
      }
    });

    test('S06-23 AC1: "Stop" before the first picture: no copy is '
        'started', () async {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        photos: photosInStore(2),
        documents: documentsInStore(1),
      );
      final made = await copies.make(
        report,
        propertyId: propertyId,
        stopped: () => true,
      );
      expect(maker.requests, isEmpty);
      expect(made.images.all, isEmpty);
      await made.delete();
      expect(made.folder.existsSync(), isFalse);
    });

    test('S06-23 AC2: a build that isn\'t stopped makes the same files as '
        'before, in the same order (S06-12 AC5, AC6)', () async {
      final photos = photosInStore(3);
      final documents = documentsInStore(2);
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        photos: photos,
        documents: documents,
      );
      final before = await copies.make(report, propertyId: propertyId);
      final beforeRequests = [...maker.requests];
      maker.requests.clear();
      var checks = 0;
      final after = await copies.make(
        report,
        propertyId: propertyId,
        stopped: () {
          checks++;
          return false;
        },
      );

      // One check before each of the 8 pictures.
      expect(checks, 8);
      List<Object> described(
        List<
          ({String sourcePath, String targetPath, PixelSize size, int quality})
        >
        requests,
      ) => [
        for (final r in requests)
          (r.sourcePath, p.basename(r.targetPath), r.size, r.quality),
      ];
      expect(described(maker.requests), described(beforeRequests));
      expect(maker.requests.map((r) => p.basename(r.targetPath)), [
        for (final x in photos) 'photo_${x.id}.jpg',
        for (final x in photos) 'thumbnail_${x.id}.jpg',
        for (final d in documents) 'document_${d.id}.jpg',
      ]);
      List<Object> files(ReportCopies made) => [
        for (final (kind, copies) in [
          ('photos', made.images.photos),
          ('thumbnails', made.images.thumbnails),
          ('documents', made.images.documents),
        ])
          for (final MapEntry(:key, :value) in copies.entries)
            (
              kind,
              key,
              p.basename(value.path),
              value.width,
              value.height,
              value.bytes,
              base64Encode(File(value.path).readAsBytesSync()),
            ),
      ];
      expect(files(after), files(before));
      await before.delete();
      await after.delete();
    });
  });
}
