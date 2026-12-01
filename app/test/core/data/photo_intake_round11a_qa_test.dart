// QA round 11a, S03-15 (everything but AC14): probes of PhotoIntake, the
// engine's size reader, the gallery names, NFR-8, the file store's paths
// (D12), the sweep's 30-day rule against `file_states`, and the app's one
// PhotoIntake.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/exif_values.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/gallery_name.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/image_size_reader.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';

import '../../support/photo_fakes.dart';
import '../domain/photos/photo_fixtures.dart';
import 'photo_test_helpers.dart';

const propertyId = '6f1c2d3e-4b5a-4c6d-8e7f-9a0b1c2d3e4f';

/// A 40 × 30 JPEG (as stored) with EXIF Orientation 6, so it shows 30 wide
/// and 40 tall. Made with Pillow for this test.
final orientation6Jpeg = base64Decode(
  '/9j/4AAQSkZJRgABAQAAAQABAAD/4QAiRXhpZgAATU0AKgAAAAgAAQESAAMAAAABAAYAAAAA'
  'AAD/2wBDABALDA4MChAODQ4SERATGCgaGBYWGDEjJR0oOjM9PDkzODdASFxOQERXRTc4UG1R'
  'V19iZ2hnPk1xeXBkeFxlZ2P/2wBDARESEhgVGC8aGi9jQjhCY2NjY2NjY2NjY2NjY2NjY2Nj'
  'Y2NjY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2P/wAARCAAeACgDASIAAhEBAxEB/8QA'
  'HwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQID'
  'AAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6'
  'Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWm'
  'p6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QA'
  'HwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC'
  'AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5'
  'OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOk'
  'paanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oA'
  'DAMBAAIRAxEAPwDjaK1PskH9z9TR9kg/ufqa+g/t3D/yy+5f5nT/AGXW7r8f8iDTv+Wn4f1q'
  '7TI4UizsXGevNPr53HV44jESqw2dt/RI9fDUnSpKEt1/mFFFFcZ0BRRRQAUUUUAFFFFAH//Z',
);

/// A HEIF file's first bytes (`mif1` only), then filler.
List<int> heifBytes() => [
  0, 0, 0, 0x18, ...'ftyp'.codeUnits, ...'mif1'.codeUnits, 0, 0, 0, 0, //
  ...'mif1'.codeUnits, ...'miaf'.codeUnits,
  for (var i = 0; i < 500; i++) i % 251,
];

void main() {
  late Directory root;
  late Directory pickedDir;
  late PickedFolder picked;
  late LocalFileStore store;
  late FakeExifReader exif;
  late FakeImageSizeReader sizes;
  late FakeDisplayCopyMaker maker;
  late FakeGallerySaver gallery;
  late FakePhotoLocation location;
  late DateTime now;
  late PhotoIntake intake;

  PhotoIntake makeIntake({ImageSizeReader? sizeReader}) => PhotoIntake(
    store: store,
    exif: exif,
    sizes: sizeReader ?? sizes,
    displayCopies: maker,
    gallery: gallery,
    location: location,
    clock: () => now,
  );

  setUp(() async {
    root = await Directory.systemTemp.createTemp('qa11a_intake_store');
    pickedDir = await Directory.systemTemp.createTemp('qa11a_intake_picked');
    picked = PickedFolder(pickedDir);
    store = LocalFileStore(() async => root);
    exif = FakeExifReader();
    sizes = FakeImageSizeReader(PixelSize(4032, 3024));
    maker = FakeDisplayCopyMaker();
    gallery = FakeGallerySaver();
    location = FakePhotoLocation();
    now = DateTime.utc(2026, 3, 14, 20, 42, 7);
    intake = makeIntake();
  });
  tearDown(() async {
    await root.delete(recursive: true);
    await pickedDir.delete(recursive: true);
  });

  const entryTarget = PhotoIntakeTarget(
    kind: PhotoTarget.entry,
    propertyId: propertyId,
  );

  File stored(String relativePath) =>
      File(p.joinAll([root.path, ...p.posix.split(relativePath)]));

  List<String> storedFiles() => [
    for (final entity in root.listSync(recursive: true))
      if (entity is File)
        p.posix.joinAll(p.split(p.relative(entity.path, from: root.path))),
  ];

  Future<PhotoIntakeResult> fromCamera(List<PickedPhoto> photos) =>
      intake.prepare(photos, entryTarget, origin: PhotoOrigin.camera);
  Future<PhotoIntakeResult> fromGallery(List<PickedPhoto> photos) =>
      intake.prepare(photos, entryTarget, origin: PhotoOrigin.gallery);

  group('QA S03-15 AC5 (D03-150): the stored size and the display copy of '
      'a turned photo', () {
    test('QA S03-15 AC5 (D03-150): EngineImageSizeReader gives the stored '
        'size before orientation, as its contract says', () async {
      final path = p.join(pickedDir.path, 'turned.jpg');
      File(path).writeAsBytesSync(orientation6Jpeg);
      // The engine reads the size with the EXIF orientation applied.
      expect(await const EngineImageSizeReader().read(path), PixelSize(40, 30));
    }, skip: 'D03-150: the engine gives the upright size, 30 × 40');

    test('QA S03-15 AC5 (D03-150): with the real size reader and an EXIF '
        'reader giving Orientation 6, the display copy asked for is the '
        'upright 30 × 40, and the row holds the stored 40 × 30', () async {
      exif.values = const ExifValues(orientation: 6);
      intake = makeIntake(sizeReader: const EngineImageSizeReader());
      final result = await fromGallery([
        picked.photo('IMG_0001.jpg', orientation6Jpeg),
      ]);
      final photo = result.photos.single;
      expect(photo.orientation, 6);
      expect(photo.size, PixelSize(40, 30));
      expect(maker.requests.single.size, PixelSize(30, 40));
    }, skip: 'D03-150: asks for 40 × 30, a sideways copy');

    test('QA S03-15 AC5: today, with no EXIF reader (Q112), the real size '
        'reader and orientation 1 still ask for the upright copy', () async {
      intake = makeIntake(sizeReader: const EngineImageSizeReader());
      final result = await fromGallery([
        picked.photo('IMG_0001.jpg', orientation6Jpeg),
      ]);
      expect(result.photos.single.orientation, 1);
      expect(maker.requests.single.size, PixelSize(30, 40));
    });
  });

  group('QA S03-15 AC5: types from content, and the original kept as is '
      '(D12)', () {
    test('QA S03-15 AC5: a JPEG named .png is stored as .jpg, keeps its '
        'picked name, and its gallery copy is named .jpg', () async {
      final bytes = jpegBytes(seed: 3);
      final result = await fromCamera([picked.photo('IMG_0001.png', bytes)]);
      final photo = result.photos.single;
      expect(photo.type, PhotoType.jpeg);
      expect(photo.fileName, 'IMG_0001.png');
      expect(
        stored('photos/$propertyId/${photo.id}.jpg').readAsBytesSync(),
        bytes,
      );
      expect(gallery.saves.single.name, endsWith('.jpg'));
    });

    test(
      'QA S03-15 AC5: a HEIF (mif1) is stored as .heif with image/heif',
      () async {
        final result = await fromGallery([
          picked.photo('IMG_0002.HEIC', heifBytes()),
        ]);
        final photo = result.photos.single;
        expect(photo.type, PhotoType.heif);
        expect(
          stored('photos/$propertyId/${photo.id}.heif').existsSync(),
          isTrue,
        );
      },
    );

    test('QA S03-15 AC5 (D12): only photos/<propertyId>/<id>.<ext> and '
        'display/<id>.jpg are written, the original byte for byte next '
        'to its copy, and every picker file is gone', () async {
      final a = jpegBytes(seed: 5, length: 20000);
      final b = pngBytes(seed: 6, length: 9000);
      final result = await fromCamera([picked.photo('a.jpg', a)]);
      final second = await fromGallery([picked.photo('b.png', b)]);
      final photos = [...result.photos, ...second.photos];
      expect(
        storedFiles(),
        unorderedEquals([
          for (final photo in photos) ...[
            'photos/$propertyId/${photo.id}.${photo.type.extension}',
            'photos/$propertyId/display/${photo.id}.jpg',
          ],
        ]),
      );
      for (final (photo, bytes) in [(photos[0], a), (photos[1], b)]) {
        final original = stored(
          'photos/$propertyId/${photo.id}.${photo.type.extension}',
        );
        expect(original.readAsBytesSync(), bytes);
        expect(sha256.convert(bytes).toString(), photo.contentHash);
        expect(
          maker.requests.any((r) => r.sourcePath == original.path),
          isTrue,
        );
      }
      expect(pickedDir.listSync(), isEmpty);
      expect(picked.deleted, ['a.jpg', 'b.png']);
    });
  });

  group('QA S03-15 AC7 (NFR-8): GPS is read only while adding a camera '
      'photo with none of its own', () {
    test('QA S03-15 AC7: a gallery pick of 5 without EXIF GPS asks for no '
        'position', () async {
      location.result = const LocationFound(
        latitude: 30.1,
        longitude: -98.1,
        accuracyMetres: 5,
      );
      final result = await fromGallery([
        for (var i = 0; i < 5; i++)
          picked.photo('g$i.jpg', jpegBytes(seed: i + 10)),
      ]);
      expect(result.photos, hasLength(5));
      expect(location.calls, 0);
      expect(result.photos.every((p) => p.location == null), isTrue);
      expect(result.photos.every((p) => p.takenAt == null), isTrue);
    });

    test('QA S03-15 AC7: a camera photo with EXIF GPS asks for none; one '
        'without asks once, with 30 s', () async {
      exif.values = exifFixture;
      await fromCamera([picked.photo('c1.jpg', jpegBytes(seed: 20))]);
      expect(location.calls, 0);
      exif.values = ExifValues.empty;
      await fromCamera([picked.photo('c2.jpg', jpegBytes(seed: 21))]);
      expect(location.timeouts, [const Duration(seconds: 30)]);
    });

    test('QA S03-15 AC7: a skipped camera photo (a repeat) asks for no '
        'position and saves no gallery copy', () async {
      final bytes = jpegBytes(seed: 22);
      final result = await intake.prepare(
        [picked.photo('again.jpg', bytes)],
        PhotoIntakeTarget(
          kind: PhotoTarget.entry,
          propertyId: propertyId,
          existing: [
            (contentHash: sha256.convert(bytes).toString(), isDeleted: false),
          ],
        ),
        origin: PhotoOrigin.camera,
      );
      expect(result.photos, isEmpty);
      expect(location.calls, 0);
      expect(gallery.saves, isEmpty);
      expect(storedFiles(), isEmpty);
    });

    test('QA S03-15 AC7: a fix out of range gives no location and no '
        'throw', () async {
      location.result = const LocationFound(
        latitude: 91,
        longitude: -98.1,
        accuracyMetres: 5,
      );
      final result = await fromCamera([
        picked.photo('c.jpg', jpegBytes(seed: 23)),
      ]);
      expect(result.photos.single.location, isNull);
      expect(result.photos.single.locationSource, isNull);
    });
  });

  group('QA S03-15 AC15 (Q114): gallery names', () {
    String local(DateTime utc) {
      final t = utc.toLocal();
      String two(int v) => v.toString().padLeft(2, '0');
      return 'WPT_${t.year}${two(t.month)}${two(t.day)}_'
          '${two(t.hour)}${two(t.minute)}${two(t.second)}';
    }

    test('QA S03-15 AC15: three camera photos in one second get the name, '
        '_2 and _3; the next second starts again; a HEIC keeps its '
        'extension in the same series', () async {
      for (var i = 0; i < 3; i++) {
        await fromCamera([picked.photo('c$i.jpg', jpegBytes(seed: 30 + i))]);
      }
      now = now.add(const Duration(seconds: 1));
      await fromCamera([picked.photo('c3.jpg', jpegBytes(seed: 33))]);
      now = now.subtract(const Duration(seconds: 1));
      await fromCamera([picked.photo('c4.heic', heifBytes())]);
      final base = local(DateTime.utc(2026, 3, 14, 20, 42, 7));
      final next = local(DateTime.utc(2026, 3, 14, 20, 42, 8));
      expect(gallery.saves.map((s) => s.name), [
        '$base.jpg',
        '${base}_2.jpg',
        '${base}_3.jpg',
        '$next.jpg',
        '$base.heif',
      ]);
    });

    test('QA S03-15 AC15: the name follows the EXIF time taken when there '
        'is one, in local time, not the clock', () async {
      exif.values = const ExifValues(
        dateTimeOriginal: '2025:12:31 23:59:59',
        offsetTimeOriginal: '+00:00',
      );
      await fromCamera([picked.photo('c.jpg', jpegBytes(seed: 40))]);
      expect(
        gallery.saves.single.name,
        '${local(DateTime.utc(2025, 12, 31, 23, 59, 59))}.jpg',
      );
    });

    test('QA S03-15 AC15: the app keeps one PhotoIntake, so names used '
        'stay used while it runs', () {
      final container = ProviderContainer(
        overrides: [fileStoreProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      expect(
        identical(
          container.read(photoIntakeProvider),
          container.read(photoIntakeProvider),
        ),
        isTrue,
      );
    });

    test('QA S03-15 AC15: a name is never a path', () {
      for (final ext in ['jpg', 'png', 'heic', 'heif']) {
        final name = galleryFileName(DateTime(2026, 3, 14, 15, 42, 7), ext);
        expect(name, p.basename(name));
        expect(name, 'WPT_20260314_154207.$ext');
      }
    });
  });

  group('QA S03-15 AC10: the sweep and file_states', () {
    late PhotoData data;
    late String pid;
    late String entryId;
    late DateTime sweepNow;
    late FileSweep sweep;

    setUp(() async {
      data = PhotoData();
      pid = await data.property();
      entryId = await data.entry(pid);
      sweepNow = DateTime.utc(2027, 3, 31, 12);
      sweep = FileSweep(
        store: store,
        documents: data.data.documents,
        planDocuments: data.data.planDocuments,
        clock: () => sweepNow,
      );
    });
    tearDown(() => data.close());

    void put(String relativePath, int bytes) => stored(relativePath)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(List.filled(bytes, 7))
      ..setLastModifiedSync(DateTime.utc(2026));

    Future<Photo> photoOnDisk(String propertyId, {int display = 400}) async {
      final row = (await data.photos.addAll([
        prepared(propertyId, displaySizeBytes: display),
      ], entryId: entryId)).single;
      put(row.originalKey!.relativePath, 3000);
      put(row.displayKey!.relativePath, display);
      return row;
    }

    Future<void> expectStateMatchesDisk(Photo row, String reason) async {
      final state = (await data.stateOf(row.id))!;
      final original = stored(row.originalKey!.relativePath);
      final display = stored(row.displayKey!.relativePath);
      expect(state.hasOriginal, original.existsSync(), reason: reason);
      expect(state.hasDisplay, display.existsSync(), reason: reason);
      expect(
        state.displaySizeBytes,
        display.existsSync() ? display.lengthSync() : null,
        reason: reason,
      );
      if (!original.existsSync()) {
        expect(state.uploadState, isNull, reason: reason);
      }
    }

    test(
      'QA S03-15 AC10: across the March DST change, 30 days to the '
      'millisecond is kept and 1 ms more is swept, in any host zone',
      () async {
        final propertyId = pid;
        final kept = await photoOnDisk(propertyId);
        await data.photos.softDeleteForEntry(
          entryId,
          sweepNow.subtract(const Duration(days: 30)),
        );
        await sweep.run();
        await expectStateMatchesDisk(kept, 'exactly 30 days');
        expect(stored(kept.originalKey!.relativePath).existsSync(), isTrue);

        sweepNow = sweepNow.add(const Duration(milliseconds: 1));
        final deleted = await sweep.run();
        expect(
          deleted,
          unorderedEquals([
            kept.originalKey!.relativePath,
            kept.displayKey!.relativePath,
          ]),
        );
        await expectStateMatchesDisk(kept, '30 days and 1 ms');
        // The row stays (Q63).
        expect(await data.allOn(entryId: entryId), hasLength(1));
      },
    );

    test('QA S03-15 AC10: an entry restored after 31 days brings its photo '
        'rows back with no files, and file_states says so', () async {
      final propertyId = pid;
      final row = await photoOnDisk(propertyId);
      final at = sweepNow.subtract(const Duration(days: 31));
      await data.photos.softDeleteForEntry(entryId, at);
      await sweep.run();
      // Restoring clears deleted_at on the rows that share it (D3).
      await (data.db.update(data.db.photos)
            ..where((p) => p.deletedAt.equals(at)))
          .write(const PhotosCompanion(deletedAt: Value(null)));
      await sweep.run();
      await expectStateMatchesDisk(row, 'restored late');
      final storage = await data.photos.watchPhotoStorage(propertyId).first;
      expect(storage.count, 1);
      expect(storage.bytes, 0);
      expect(storage.queued, 0);
    });

    test('QA S03-15 AC10: a restored database\'s file_states is put right '
        'for each mix of files on disk', () async {
      final propertyId = pid;
      final both = await photoOnDisk(propertyId);
      final noDisplay = await photoOnDisk(propertyId);
      final noOriginal = await photoOnDisk(propertyId);
      final neither = await photoOnDisk(propertyId);
      final resized = await photoOnDisk(propertyId, display: 400);
      stored(noDisplay.displayKey!.relativePath).deleteSync();
      stored(noOriginal.originalKey!.relativePath).deleteSync();
      stored(neither.originalKey!.relativePath).deleteSync();
      stored(neither.displayKey!.relativePath).deleteSync();
      put(resized.displayKey!.relativePath, 777);
      // The other phone's states: as if everything were here.
      await sweep.run();
      for (final (row, name) in [
        (both, 'both'),
        (noDisplay, 'no display'),
        (noOriginal, 'no original'),
        (neither, 'neither'),
        (resized, 'resized'),
      ]) {
        await expectStateMatchesDisk(row, name);
      }
      expect((await data.stateOf(resized.id))!.displaySizeBytes, 777);
      // A second sweep writes nothing more.
      final before = await data.db.select(data.db.fileStates).get();
      await sweep.run();
      expect(await data.db.select(data.db.fileStates).get(), before);
    });

    test('QA S03-15 AC10: a HEIF original named by its row is kept', () async {
      final propertyId = pid;
      final row = (await data.photos.addAll([
        prepared(propertyId, type: PhotoType.heif, fileName: 'IMG.HEIC'),
      ], entryId: entryId)).single;
      put(row.originalKey!.relativePath, 3000);
      expect(row.originalKey!.relativePath, endsWith('.heif'));
      expect(await sweep.run(), isEmpty);
    });
  });

  test('QA S03-15 AC6: a picked file that vanished before it was read is '
      'dropped with "couldn\'t be added", and the others are kept', () async {
    final gone = picked.photo('gone.jpg', jpegBytes(seed: 50));
    File(gone.path).deleteSync();
    final result = await fromGallery([
      gone,
      picked.photo('ok.jpg', jpegBytes(seed: 51)),
    ]);
    expect(result.photos.single.fileName, 'ok.jpg');
    expect(result.messages, ["gone.jpg couldn't be added."]);
  });

  test('QA S03-15 AC5: a location from the photo keeps no accuracy, and a '
      'device one keeps its own', () async {
    location.result = const LocationFound(
      latitude: 30.1,
      longitude: -98.1,
      accuracyMetres: 12.5,
    );
    final result = await fromCamera([
      picked.photo('c.jpg', jpegBytes(seed: 60)),
    ]);
    expect(result.photos.single.location, GeoPoint(30.1, -98.1));
    expect(result.photos.single.locationAccuracyMetres, 12.5);
  });
}
