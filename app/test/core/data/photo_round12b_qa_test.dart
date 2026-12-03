// QA round 12b, S03-15 re-check: D03-150 through PhotoIntake with the real
// size reader (orientations 1 to 8, HEIF with only EXIF's size, a header
// that disagrees with EXIF), and observation 196's sweep (an original of a
// type this version doesn't know).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/exif_values.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/image_size_reader.dart';

import '../../support/photo_fakes.dart';
import '../platform/exif_size_round12b_qa_test.dart' show withOrientation;
import 'photo_intake_round11a_qa_test.dart' show heifBytes;
import 'photo_test_helpers.dart';

const _propertyId = '6f1c2d3e-4b5a-4c6d-8e7f-9a0b1c2d3e4f';

void main() {
  group('QA S03-15 AC5 (D03-150): PhotoIntake with the real size reader', () {
    late Directory root;
    late Directory pickedDir;
    late PickedFolder picked;
    late FakeExifReader exif;
    late FakeDisplayCopyMaker maker;
    late PhotoIntake intake;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('qa12b_intake_store');
      pickedDir = await Directory.systemTemp.createTemp('qa12b_intake_picked');
      picked = PickedFolder(pickedDir);
      exif = FakeExifReader();
      maker = FakeDisplayCopyMaker();
      intake = PhotoIntake(
        store: LocalFileStore(() async => root),
        exif: exif,
        sizes: const EngineImageSizeReader(),
        displayCopies: maker,
        gallery: FakeGallerySaver(),
        location: FakePhotoLocation(),
        clock: () => DateTime.utc(2026, 3, 14, 20, 42, 7),
      );
    });
    tearDown(() async {
      await root.delete(recursive: true);
      await pickedDir.delete(recursive: true);
    });

    const target = PhotoIntakeTarget(
      kind: PhotoTarget.entry,
      propertyId: _propertyId,
    );

    test('QA S03-15 AC5 (D03-150): for orientations 1 to 8, the row keeps '
        'the stored 40 × 30 and the orientation, and the copy asked for is '
        'upright', () async {
      for (var orientation = 1; orientation <= 8; orientation++) {
        exif.values = ExifValues(orientation: orientation);
        final result = await intake.prepare(
          [picked.photo('o$orientation.jpg', withOrientation(orientation))],
          target,
          origin: PhotoOrigin.gallery,
        );
        final photo = result.photos.single;
        expect(photo.size, PixelSize(40, 30), reason: 'o$orientation');
        expect(photo.orientation, orientation);
        expect(
          maker.requests.last.size,
          orientationSwapsSides(orientation)
              ? PixelSize(30, 40)
              : PixelSize(40, 30),
          reason: 'copy of o$orientation',
        );
        expect(
          maker.requests.last.size,
          displayCopySize(40, 30, orientation),
          reason: "S03-14 AC10's size for o$orientation",
        );
      }
    });

    test('QA S03-15 AC5 (D03-150): when EXIF gives no orientation but the '
        'file has Orientation 8, the copy is still upright (from the '
        "engine's size), and the row says orientation 1", () async {
      final result = await intake.prepare(
        [picked.photo('o8.jpg', withOrientation(8))],
        target,
        origin: PhotoOrigin.gallery,
      );
      expect(result.photos.single.orientation, 1);
      expect(result.photos.single.size, PixelSize(40, 30));
      expect(maker.requests.single.size, PixelSize(30, 40));
    });

    test("QA S03-15 AC5 (D03-150): the header's size wins over EXIF's "
        'PixelXDimension when they disagree', () async {
      exif.values = const ExifValues(
        orientation: 6,
        pixelWidth: 4032,
        pixelHeight: 3024,
      );
      final result = await intake.prepare(
        [picked.photo('o6.jpg', withOrientation(6))],
        target,
        origin: PhotoOrigin.gallery,
      );
      expect(result.photos.single.size, PixelSize(40, 30));
      expect(maker.requests.single.size, PixelSize(30, 40));
    });

    test('QA S03-15 AC5, AC6 (D03-150): a HEIF, whose size only EXIF gives, '
        'keeps EXIF\'s stored 4032 × 3024 and asks for an upright '
        '1536 × 2048 copy with Orientation 6', () async {
      exif.values = const ExifValues(
        orientation: 6,
        pixelWidth: 4032,
        pixelHeight: 3024,
      );
      final result = await intake.prepare(
        [picked.photo('IMG_0001.HEIC', heifBytes())],
        target,
        origin: PhotoOrigin.gallery,
      );
      final photo = result.photos.single;
      expect(photo.type, PhotoType.heif);
      expect(photo.size, PixelSize(4032, 3024));
      expect(maker.requests.single.size, PixelSize(1536, 2048));
    });

    test('QA S03-15 AC6 (D03-150): a HEIF with no size anywhere is kept '
        'with no display copy, and no copy is asked for', () async {
      final result = await intake.prepare(
        [picked.photo('IMG_0002.HEIC', heifBytes())],
        target,
        origin: PhotoOrigin.gallery,
      );
      final photo = result.photos.single;
      expect(photo.size, isNull);
      expect(photo.hasDisplay, isFalse);
      expect(maker.requests, isEmpty);
      expect(
        File(p.join(root.path, 'photos', _propertyId, '${photo.id}.heif'))
            .existsSync(),
        isTrue,
      );
    });
  });

  group('QA S03-15 AC10 (observation 196): the sweep and an original of a '
      "type this version doesn't know", () {
    late PhotoData data;
    late Directory root;
    late FileSweep sweep;
    late String propertyId;
    late String entryId;
    final now = DateTime.utc(2027, 3, 1, 12);
    final longAgo = DateTime.utc(2026, 1, 1);

    setUp(() async {
      data = PhotoData();
      root = await Directory.systemTemp.createTemp('qa12b_sweep');
      sweep = FileSweep(
        store: LocalFileStore(() async => root),
        documents: data.data.documents,
        planDocuments: data.data.planDocuments,
        clock: () => now,
      );
      propertyId = await data.property();
      entryId = await data.entry(propertyId);
    });
    tearDown(() async {
      await data.close();
      await root.delete(recursive: true);
    });

    File onDisk(String relativePath) =>
        File(p.joinAll([root.path, ...p.posix.split(relativePath)]));

    void put(String relativePath, {int bytes = 10, DateTime? modified}) {
      onDisk(relativePath)
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(List.filled(bytes, 7))
        ..setLastModifiedSync(modified ?? longAgo);
    }

    /// A photo row of [mimeType], as a newer version could leave it.
    Future<Photo> newer(String mimeType) async {
      final row = (await data.photos.addAll([
        prepared(propertyId, displaySizeBytes: 400),
      ], entryId: entryId)).single;
      await data.db.customStatement('PRAGMA ignore_check_constraints = ON');
      await data.db.customStatement(
        'UPDATE photos SET mime_type = ? WHERE id = ?',
        [mimeType, row.id],
      );
      await data.db.customStatement('PRAGMA ignore_check_constraints = OFF');
      return row;
    }

    Future<void> deleteAt(DateTime at) =>
        data.photos.softDeleteForEntry(entryId, at);

    test('QA observation 196: the original and display copy of an unknown '
        'type are kept with a live row; has_original and has_display stay '
        'true, and the display size is measured', () async {
      final row = await newer('image/avif');
      put('photos/$propertyId/${row.id}.avif', bytes: 3000);
      put('photos/$propertyId/display/${row.id}.jpg', bytes: 512);
      expect(await sweep.run(), isEmpty);
      final state = (await data.stateOf(row.id))!;
      expect(state.hasOriginal, isTrue);
      expect(state.hasDisplay, isTrue);
      expect(state.displaySizeBytes, 512);
      expect(state.uploadState, 'queued');
    });

    test('QA observation 196: deleted 29 days and exactly 30 days ago, '
        'its file stays; 30 days and 1 second ago, both files go and the '
        'row and file_states stay', () async {
      final row = await newer('image/avif');
      final original = 'photos/$propertyId/${row.id}.avif';
      final display = 'photos/$propertyId/display/${row.id}.jpg';
      put(original, bytes: 3000);
      put(display, bytes: 512);
      await deleteAt(now.subtract(const Duration(days: 30)));
      expect(await sweep.run(), isEmpty);
      expect(onDisk(original).existsSync(), isTrue);

      await data.db.customStatement(
        'UPDATE photos SET deleted_at = ? WHERE id = ?',
        [
          now.subtract(const Duration(days: 30, seconds: 1)).toIso8601String(),
          row.id,
        ],
      );
      expect(await sweep.run(), unorderedEquals([original, display]));
      final state = (await data.stateOf(row.id))!;
      expect(state.hasOriginal, isFalse);
      expect(state.hasDisplay, isFalse);
      expect(state.uploadState, isNull, reason: 'nothing left to upload');
      expect(await data.allOn(entryId: entryId), hasLength(1));
    });

    test("QA observation 196: the stem is the photo's own property folder: "
        "the same id under another property's folder, or under documents/, "
        'is a stray, swept after a day', () async {
      final row = await newer('image/avif');
      final otherProperty = newId();
      final elsewhere = [
        'photos/$otherProperty/${row.id}.avif',
        'documents/$propertyId/${row.id}.avif',
        'photos/$propertyId/display/${row.id}.avif',
      ];
      for (final path in elsewhere) {
        put(path);
      }
      put('photos/$propertyId/${row.id}.avif', bytes: 3000);
      expect(await sweep.run(), unorderedEquals(elsewhere));
      expect((await data.stateOf(row.id))!.hasOriginal, isTrue);
    });

    test('QA observation 196: a known type with its original missing but '
        'its display copy there: has_original false, nothing queued, the '
        'display copy kept', () async {
      final row = (await data.photos.addAll([
        prepared(propertyId, displaySizeBytes: 400),
      ], entryId: entryId)).single;
      put(row.displayKey!.relativePath, bytes: 777);
      expect(await sweep.run(), isEmpty);
      final state = (await data.stateOf(row.id))!;
      expect(state.hasOriginal, isFalse);
      expect(state.hasDisplay, isTrue);
      expect(state.displaySizeBytes, 777);
      expect(state.uploadState, isNull);
    });

    test('QA observation 196: a row whose ids aren\'t UUIDs names nothing: '
        'it has no stem, so the stem rule keeps nothing for it', () async {
      expect(photoOriginalStem('not-a-uuid', newId()), isNull);
      expect(photoOriginalStem(propertyId, '../x'), isNull);
    });
  });
}
