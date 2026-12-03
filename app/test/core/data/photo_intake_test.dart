// S03-15 AC5 to AC7, AC15 and AC16: PhotoIntake.prepare with fake
// adapters, a real file store in a temporary folder, and a fixed clock.
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/exif_values.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/gallery_name.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/gallery_saver.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';

import '../../support/photo_fakes.dart';
import '../domain/photos/photo_fixtures.dart';

const propertyId = '6f1c2d3e-4b5a-4c6d-8e7f-9a0b1c2d3e4f';

/// Whether the host is on US Central time (S03-5 AC7's guard).
final bool central = Platform.environment['TZ'] == 'America/Chicago';

/// Whether the host's zone is UTC.
final bool utcHost = DateTime(2026, 3, 14, 12).timeZoneOffset == Duration.zero;

/// A [FileStore] whose save fails, after writing part of the copy, for the
/// picked names in [failing].
class FailingSaveStore implements FileStore {
  FailingSaveStore(this.inner, this.root);

  final LocalFileStore inner;
  final Directory root;
  final failing = <String>{};

  @override
  Future<int> save(FileKey key, PickedFile file) async {
    if (failing.contains(file.name)) {
      File(p.join(root.path, key.relativePath))
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync([1, 2, 3]);
      throw const FileSystemException('No space left on device');
    }
    return inner.save(key, file);
  }

  @override
  Future<File> open(FileKey key) => inner.open(key);
  @override
  Future<bool> exists(FileKey key) => inner.exists(key);
  @override
  Future<void> delete(FileKey key) => inner.delete(key);
  @override
  Future<String?> sha256Of(FileKey key) => inner.sha256Of(key);
  @override
  Future<List<String>> sweep(bool Function(StoredFileEntry file) removes) =>
      inner.sweep(removes);
}

void main() {
  late Directory root;
  late Directory pickedDir;
  late PickedFolder picked;
  late FailingSaveStore store;
  late FakeExifReader exif;
  late FakeImageSizeReader sizes;
  late FakeDisplayCopyMaker maker;
  late FakeGallerySaver gallery;
  late FakePhotoLocation location;
  late List<DateTime> clockCalls;
  late DateTime now;
  late PhotoIntake intake;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('photo_intake_store');
    pickedDir = await Directory.systemTemp.createTemp('photo_intake_picked');
    picked = PickedFolder(pickedDir);
    store = FailingSaveStore(LocalFileStore(() async => root), root);
    exif = FakeExifReader();
    sizes = FakeImageSizeReader(PixelSize(4032, 3024));
    maker = FakeDisplayCopyMaker();
    gallery = FakeGallerySaver();
    location = FakePhotoLocation();
    now = DateTime.utc(2026, 3, 14, 20, 42, 7);
    clockCalls = [];
    intake = PhotoIntake(
      store: store,
      exif: exif,
      sizes: sizes,
      displayCopies: maker,
      gallery: gallery,
      location: location,
      clock: () {
        // Each read moves the clock on a minute, so a test can tell which
        // read gave a value.
        final t = now.add(Duration(minutes: clockCalls.length));
        clockCalls.add(t);
        return t;
      },
    );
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

  List<String> storedFiles() => root.existsSync()
      ? [
          for (final entity in root.listSync(recursive: true))
            if (entity is File)
              p.posix.joinAll(
                p.split(p.relative(entity.path, from: root.path)),
              ),
        ]
      : const [];

  String originalPath(PreparedPhoto photo) =>
      'photos/$propertyId/${photo.id}.${photo.type.extension}';
  String displayPath(PreparedPhoto photo) =>
      'photos/$propertyId/display/${photo.id}.jpg';

  Future<PhotoIntakeResult> fromGallery(
    List<PickedPhoto> photos, {
    PhotoIntakeTarget target = entryTarget,
  }) => intake.prepare(photos, target, origin: PhotoOrigin.gallery);

  Future<PhotoIntakeResult> fromCamera(
    List<PickedPhoto> photos, {
    PhotoIntakeTarget target = entryTarget,
  }) => intake.prepare(photos, target, origin: PhotoOrigin.camera);

  group('S03-15 AC5: preparing a photo', () {
    test('S03-15 AC5: the original is copied through FileStore to photos/<propertyId>/<photoId>.jpg, with the picked bytes and SHA-256', () async {
      final bytes = jpegBytes();
      final result = await fromGallery([picked.photo('IMG_0001.jpg', bytes)]);
      final photo = result.photos.single;
      final copy = stored(originalPath(photo));
      expect(copy.readAsBytesSync(), bytes);
      expect(photo.contentHash, sha256.convert(bytes).toString());
      expect(
        sha256.convert(copy.readAsBytesSync()).toString(),
        photo.contentHash,
      );
      expect(photo.sizeBytes, bytes.length);
      expect(photo.type, PhotoType.jpeg);
      expect(photo.fileName, 'IMG_0001.jpg');
      expect(photo.propertyId, propertyId);
      expect(result.messages, isEmpty);
    });

    test('S03-15 AC5: the type and extension come from the content (a PNG named .jpg is stored as .png)', () async {
      final result = await fromGallery([
        picked.photo('IMG_0001.jpg', pngBytes()),
      ]);
      final photo = result.photos.single;
      expect(photo.type, PhotoType.png);
      expect(stored('photos/$propertyId/${photo.id}.png').existsSync(), isTrue);
    });

    test(
      'S03-15 AC5: ExifReader reads the stored copy, and S03-14 maps it',
      () async {
        exif.values = exifFixture;
        final result = await fromGallery([
          picked.photo('IMG_0001.jpg', jpegBytes()),
        ]);
        final photo = result.photos.single;
        expect(exif.reads, [stored(originalPath(photo)).path]);
        expect(photo.takenAt, DateTime.utc(2026, 3, 14, 20, 42, 7));
        expect(photo.takenAtSource, PhotoValueSource.exif);
        expect(photo.location, GeoPoint(30.751024, -98.675413));
        expect(photo.locationSource, PhotoValueSource.exif);
        expect(photo.locationAccuracyMeters, isNull);
        expect(photo.orientation, 6);
      },
    );

    test('S03-15 AC5: with the host zone America/Chicago, a wall-clock 2026-03-14 15:42:07 gives 20:42:07Z', () async {
      exif.values = const ExifValues(dateTimeOriginal: '2026:03:14 15:42:07');
      final result = await fromGallery([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      expect(
        result.photos.single.takenAt,
        DateTime.utc(2026, 3, 14, 20, 42, 7),
      );
      expect(result.photos.single.takenAtSource, PhotoValueSource.exif);
    }, skip: central ? false : 'Runs only with TZ=America/Chicago');

    test(
      'S03-15 AC5: in UTC, a wall-clock 2026-03-14 15:42:07 gives 15:42:07Z',
      () async {
        exif.values = const ExifValues(dateTimeOriginal: '2026:03:14 15:42:07');
        final result = await fromGallery([
          picked.photo('IMG_0001.jpg', jpegBytes()),
        ]);
        expect(
          result.photos.single.takenAt,
          DateTime.utc(2026, 3, 14, 15, 42, 7),
        );
      },
      skip: utcHost ? false : 'Runs only in UTC',
    );

    test('S03-15 AC5: the size comes from ImageSizeReader, read from the stored copy', () async {
      sizes.size = PixelSize(4000, 1800);
      exif.values = const ExifValues(pixelWidth: 100, pixelHeight: 50);
      final result = await fromGallery([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      final photo = result.photos.single;
      expect(photo.size, PixelSize(4000, 1800));
      expect(sizes.reads, [stored(originalPath(photo)).path]);
    });

    test("S03-15 AC5: when ImageSizeReader can't read it, S03-14 AC6's EXIF size is used", () async {
      sizes.size = null;
      exif.values = const ExifValues(
        pixelWidth: 4032,
        pixelHeight: 3024,
        orientation: 6,
      );
      final result = await fromGallery([
        picked.photo('IMG_0001.heic', jpegBytes()),
      ]);
      final photo = result.photos.single;
      expect(photo.size, PixelSize(4032, 3024));
      expect(maker.requests.single.size, PixelSize(1536, 2048));
    });

    test("S03-15 AC5: DisplayCopyMaker is asked for S03-14 AC10's upright size at quality 85, at photos/<propertyId>/display/<photoId>.jpg", () async {
      exif.values = const ExifValues(orientation: 6);
      final result = await fromGallery([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      final photo = result.photos.single;
      final request = maker.requests.single;
      expect(request.sourcePath, stored(originalPath(photo)).path);
      expect(request.targetPath, stored(displayPath(photo)).path);
      expect(request.size, PixelSize(1536, 2048));
      expect(request.quality, 85);
      expect(photo.displaySizeBytes, maker.bytes);
      expect(photo.hasDisplay, isTrue);
      expect(stored(displayPath(photo)).lengthSync(), maker.bytes);
    });

    test('S03-15 AC5: the result is a PreparedPhoto with its origin: gallery for pickPhotos, camera for takePhoto', () async {
      final gallery = await fromGallery([
        picked.photo('a.jpg', jpegBytes(seed: 1)),
      ]);
      final camera = await fromCamera([
        picked.photo('b.jpg', jpegBytes(seed: 2)),
      ]);
      expect(gallery.photos.single.origin, PhotoOrigin.gallery);
      expect(camera.photos.single.origin, PhotoOrigin.camera);
      expect(gallery.photos.single.id, isNot(camera.photos.single.id));
      expect(gallery.photos.single.galleryCopy, isNull);
      expect(camera.photos.single.galleryCopy, GalleryCopyState.saved);
    });

    test("S03-15 AC5: image_picker's temporary files are deleted, accepted or skipped", () async {
      final first = picked.photo('IMG_0001.jpg', jpegBytes(seed: 1));
      final gif = picked.photo('IMG_0002.gif', gifBytes());
      await fromGallery([first, gif]);
      expect(picked.deleted, unorderedEquals(['IMG_0001.jpg', 'IMG_0002.gif']));
      expect(File(first.path).existsSync(), isFalse);
      expect(File(gif.path).existsSync(), isFalse);
    });

    test("S03-15 AC5: skipped photos give S03-14 AC9's message, and none of their files are kept", () async {
      final result = await fromGallery([
        picked.photo('IMG_0001.gif', gifBytes()),
        picked.photo('IMG_0002.jpg', jpegBytes()),
      ]);
      expect(result.photos.map((p) => p.fileName), ['IMG_0002.jpg']);
      expect(result.messages, [
        "IMG_0001.gif wasn't added. Choose JPEG, PNG or HEIC photos.",
      ]);
      final photo = result.photos.single;
      expect(
        storedFiles(),
        unorderedEquals([originalPath(photo), displayPath(photo)]),
      );
    });

    test('S03-15 AC5: a photo already on the target, or earlier in the pick, is skipped', () async {
      final bytes = jpegBytes(seed: 3);
      final result = await fromGallery(
        [
          picked.photo('IMG_0003.jpg', bytes),
          picked.photo('IMG_0004.jpg', bytes),
        ],
        target: PhotoIntakeTarget(
          kind: PhotoTarget.feature,
          propertyId: propertyId,
          existing: [
            (
              contentHash: sha256.convert(jpegBytes(seed: 9)).toString(),
              isDeleted: false,
            ),
          ],
        ),
      );
      expect(result.photos, hasLength(1));
      expect(result.messages, [
        "IMG_0004.jpg is already on this map feature, so it wasn't added again.",
      ]);
    });

    test(
      'S03-15 AC5: the limit counts the photos already on the target',
      () async {
        final result = await fromGallery(
          [
            for (var i = 0; i < 3; i++)
              picked.photo('IMG_$i.jpg', jpegBytes(seed: i + 1)),
          ],
          target: PhotoIntakeTarget(
            kind: PhotoTarget.entry,
            propertyId: propertyId,
            existing: [
              for (var i = 0; i < 18; i++)
                (contentHash: 'h$i', isDeleted: false),
            ],
          ),
        );
        expect(result.photos.map((p) => p.fileName), [
          'IMG_0.jpg',
          'IMG_1.jpg',
        ]);
        expect(result.messages, [
          "An entry can have up to 20 photos, so 1 wasn't added.",
        ]);
        expect(storedFiles(), hasLength(4));
      },
    );

    test('S03-15 AC5: the result holds no path', () async {
      final result = await fromGallery([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      final text = result.photos.single.toString();
      expect(text, isNot(contains('/')));
    });
  });

  group('D03-150: the stored size and the upright copy', () {
    test('D03-150: the row keeps the stored size, and the copy follows the upright size the reader gives, whatever EXIF says', () async {
      sizes
        ..size = PixelSize(4032, 3024)
        ..upright = PixelSize(3024, 4032);
      final result = await fromGallery([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      final photo = result.photos.single;
      expect(photo.size, PixelSize(4032, 3024));
      expect(photo.orientation, 1);
      expect(maker.requests.single.size, PixelSize(1536, 2048));
    });

    test('D03-150: with no upright size, the copy follows the stored size and the EXIF orientation', () async {
      sizes.size = PixelSize(4032, 3024);
      exif.values = const ExifValues(orientation: 6);
      await fromGallery([picked.photo('IMG_0001.jpg', jpegBytes())]);
      expect(maker.requests.single.size, PixelSize(1536, 2048));
    });
  });

  group('S03-15 AC6: when something fails', () {
    test("S03-15 AC6: the display copy can't be made: the photo is prepared with no display copy, and the original is kept", () async {
      maker.fails = true;
      final result = await fromGallery([
        picked.photo('IMG_0001.heic', jpegBytes()),
      ]);
      final photo = result.photos.single;
      expect(photo.displaySizeBytes, isNull);
      expect(photo.hasDisplay, isFalse);
      expect(storedFiles(), [originalPath(photo)]);
      expect(result.messages, isEmpty);
    });

    test('S03-15 AC6: neither ImageSizeReader nor EXIF gives a size: no display copy is asked for', () async {
      sizes.size = null;
      final result = await fromGallery([
        picked.photo('IMG_0001.heic', jpegBytes()),
      ]);
      final photo = result.photos.single;
      expect(maker.requests, isEmpty);
      expect(photo.size, isNull);
      expect(photo.displaySizeBytes, isNull);
      expect(storedFiles(), [originalPath(photo)]);
    });

    test("S03-15 AC6: copying the original fails: the photo is dropped with \"IMG_0001.jpg couldn't be added.\" and its partial files are deleted", () async {
      store.failing.add('IMG_0001.jpg');
      final result = await fromCamera([
        picked.photo('IMG_0001.jpg', jpegBytes(seed: 1)),
      ]);
      expect(result.photos, isEmpty);
      expect(result.messages, ["IMG_0001.jpg couldn't be added."]);
      expect(storedFiles(), isEmpty);
      expect(gallery.saves, isEmpty);
      expect(picked.deleted, ['IMG_0001.jpg']);
    });

    test(
      'S03-15 AC6: a failed copy leaves the other photos in the pick',
      () async {
        store.failing.add('IMG_0002.jpg');
        final result = await fromGallery([
          picked.photo('IMG_0001.jpg', jpegBytes(seed: 1)),
          picked.photo('IMG_0002.jpg', jpegBytes(seed: 2)),
          picked.photo('IMG_0003.jpg', jpegBytes(seed: 3)),
        ]);
        expect(result.photos.map((p) => p.fileName), [
          'IMG_0001.jpg',
          'IMG_0003.jpg',
        ]);
        expect(result.messages, ["IMG_0002.jpg couldn't be added."]);
      },
    );

    test("S03-15 AC6: a picked file that can't be read is dropped with the same message", () async {
      final gone = picked.photo('IMG_0009.jpg', jpegBytes());
      File(gone.path).deleteSync();
      final result = await fromGallery([gone]);
      expect(result.photos, isEmpty);
      expect(result.messages, ["IMG_0009.jpg couldn't be added."]);
    });
  });

  group('S03-15 AC7: date and position for camera photos', () {
    test(
      'S03-15 AC7: with EXIF GPS, no position is asked for (NFR-8)',
      () async {
        exif.values = exifFixture;
        final result = await fromCamera([
          picked.photo('IMG_0001.jpg', jpegBytes()),
        ]);
        expect(location.calls, 0);
        expect(result.photos.single.locationSource, PhotoValueSource.exif);
      },
    );

    test('S03-15 AC7: without it, the position is asked once with a 30-second timeout, and becomes the location with source device and its accuracy', () async {
      location.result = const LocationFound(
        latitude: 30.75,
        longitude: -98.67,
        accuracyMeters: 8,
      );
      final result = await fromCamera([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      final photo = result.photos.single;
      expect(location.timeouts, [const Duration(seconds: 30)]);
      expect(photo.location, GeoPoint(30.75, -98.67));
      expect(photo.locationSource, PhotoValueSource.device);
      expect(photo.locationAccuracyMeters, 8);
      expect(result.locationOff, isFalse);
    });

    for (final (name, outcome) in [
      ('permission denied', const LocationPermissionDenied()),
      ('permission denied for good', const LocationPermissionDeniedForever()),
      ('location off', const LocationOff()),
    ]) {
      test(
        'S03-15 AC7: $name gives no location, and the location-off message is due',
        () async {
          location.result = outcome;
          final result = await fromCamera([
            picked.photo('IMG_0001.jpg', jpegBytes()),
          ]);
          expect(result.photos.single.location, isNull);
          expect(result.photos.single.locationSource, isNull);
          expect(result.locationOff, isTrue);
        },
      );
    }

    test('S03-15 AC7: a timeout gives no location and no message', () async {
      location.result = const LocationTimedOut();
      final result = await fromCamera([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      expect(result.photos.single.location, isNull);
      expect(result.locationOff, isFalse);
      expect(result.messages, isEmpty);
    });

    test("S03-15 AC7: without an EXIF date, takenAt is the clock's time when the camera returned, with source device", () async {
      final result = await fromCamera([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      final photo = result.photos.single;
      expect(photo.takenAt, clockCalls.first);
      expect(photo.takenAt, now);
      expect(photo.takenAtSource, PhotoValueSource.device);
    });

    test(
      'S03-15 AC7: an EXIF date wins over the clock for a camera photo',
      () async {
        exif.values = exifFixture;
        final result = await fromCamera([
          picked.photo('IMG_0001.jpg', jpegBytes()),
        ]);
        expect(result.photos.single.takenAtSource, PhotoValueSource.exif);
      },
    );

    test('S03-15 AC7: a gallery photo never gets a position or date from the app (Q66)', () async {
      location.result = const LocationFound(
        latitude: 30.75,
        longitude: -98.67,
        accuracyMeters: 8,
      );
      final result = await fromGallery([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      final photo = result.photos.single;
      expect(location.calls, 0);
      expect(photo.location, isNull);
      expect(photo.takenAt, isNull);
      expect(photo.takenAtSource, isNull);
      expect(result.locationOff, isFalse);
    });
  });

  group('S03-15 AC15: saving camera photos to the gallery', () {
    String expectedName(DateTime utc, String extension) {
      final t = utc.toLocal();
      String two(int v) => v.toString().padLeft(2, '0');
      return 'WPT_${t.year}${two(t.month)}${two(t.day)}_'
          '${two(t.hour)}${two(t.minute)}${two(t.second)}.$extension';
    }

    test('S03-15 AC15: a camera photo is saved byte for byte, named after its local time taken, and marked saved', () async {
      final bytes = jpegBytes(seed: 5);
      final result = await fromCamera([picked.photo('IMG_0001.jpg', bytes)]);
      final photo = result.photos.single;
      final save = gallery.saves.single;
      expect(save.bytes, bytes);
      expect(save.path, stored(originalPath(photo)).path);
      expect(save.name, expectedName(photo.takenAt!, 'jpg'));
      expect(save.name, matches(RegExp(r'^WPT_\d{8}_\d{6}\.jpg$')));
      expect(photo.galleryCopy, GalleryCopyState.saved);
    });

    test("S03-15 AC15: the name uses S03-14 AC1's extension", () async {
      final result = await fromCamera([
        picked.photo('IMG_0001.jpg', pngBytes()),
      ]);
      expect(gallery.saves.single.name, endsWith('.png'));
      expect(result.photos.single.type, PhotoType.png);
    });

    test('S03-15 AC15: _2, _3 when the name is taken', () async {
      exif.values = const ExifValues(
        dateTimeOriginal: '2026:03:14 15:42:07',
        offsetTimeOriginal: '+00:00',
      );
      for (var i = 0; i < 3; i++) {
        await fromCamera([picked.photo('IMG_$i.jpg', jpegBytes(seed: i + 1))]);
      }
      final base = expectedName(
        DateTime.utc(2026, 3, 14, 15, 42, 7),
        'jpg',
      ).replaceAll('.jpg', '');
      expect(gallery.saves.map((s) => s.name), [
        '$base.jpg',
        '${base}_2.jpg',
        '${base}_3.jpg',
      ]);
    });

    test(
      'S03-15 AC15: galleryFileName gives WPT_20260314_154207.jpg, then _2, _3',
      () {
        final local = DateTime(2026, 3, 14, 15, 42, 7);
        expect(galleryFileName(local, 'jpg'), 'WPT_20260314_154207.jpg');
        expect(
          galleryFileName(local, 'jpg', taken: {'WPT_20260314_154207.jpg'}),
          'WPT_20260314_154207_2.jpg',
        );
        expect(
          galleryFileName(
            local,
            'heic',
            taken: {'WPT_20260314_154207.heic', 'WPT_20260314_154207_2.heic'},
          ),
          'WPT_20260314_154207_3.heic',
        );
        expect(
          galleryFileName(DateTime(2026, 1, 2, 3, 4, 5), 'png'),
          'WPT_20260102_030405.png',
        );
        expect(galleryAlbum, 'Wildlife Plan Tracker');
      },
    );

    test('S03-15 AC15: it is saved as soon as the camera returns, before any row is saved', () async {
      // The intake writes no row: the gallery copy exists once prepare
      // returns, whether or not the entry is ever saved.
      final result = await fromCamera([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      expect(gallery.saves, hasLength(1));
      expect(result.photos.single.galleryCopy, GalleryCopyState.saved);
    });

    test('S03-15 AC15: a photo picked from the gallery is never saved again, and its gallery copy is null', () async {
      final result = await fromGallery([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      expect(gallery.saves, isEmpty);
      expect(result.photos.single.galleryCopy, isNull);
    });
  });

  group('S03-15 AC16: when the gallery copy fails', () {
    test('S03-15 AC16: refused: the photo is attached, its gallery copy is failed, and the refused message is due', () async {
      gallery.result = GallerySaveResult.refused;
      final result = await fromCamera([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      expect(result.photos.single.galleryCopy, GalleryCopyState.failed);
      expect(result.galleryRefused, isTrue);
      expect(result.galleryFailed, isFalse);
    });

    test('S03-15 AC16: failed: the photo is attached, its gallery copy is failed, and the failed message is due', () async {
      gallery.result = GallerySaveResult.failed;
      final result = await fromCamera([
        picked.photo('IMG_0001.jpg', jpegBytes()),
      ]);
      expect(result.photos.single.galleryCopy, GalleryCopyState.failed);
      expect(result.galleryFailed, isTrue);
      expect(result.galleryRefused, isFalse);
      expect(storedFiles(), hasLength(2));
    });
  });
}
