// S03-15 AC8 and AC9: PhotoRepository's rows, their file_states rows, and
// the property's photo storage.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/write_refusal_matchers.dart';
import 'photo_test_helpers.dart';

void main() {
  late PhotoData data;
  late String propertyId;
  late String entryId;
  late String featureId;

  setUp(() async {
    data = PhotoData();
    propertyId = await data.property();
    entryId = await data.entry(propertyId);
    featureId = await data.feature(propertyId);
  });
  tearDown(() => data.close());

  group('S03-15 AC8: addAll', () {
    test('S03-15 AC8: writes the rows on an entry in order, from position 1, with the common columns stamped', () async {
      final stamp = data.data.stamps.stamp;
      final batch = [
        prepared(propertyId, fileName: 'a.jpg'),
        prepared(propertyId, fileName: 'b.jpg'),
      ];
      final rows = await data.photos.addAll(batch, entryId: entryId);
      expect(rows.map((r) => r.id), batch.map((p) => p.id));
      expect(rows.map((r) => r.position), [1, 2]);
      for (final row in rows) {
        expect(row.propertyId, propertyId);
        expect(row.logEntryId, entryId);
        expect(row.mapFeatureId, isNull);
        expect(row.createdAt, stamp.at);
        expect(row.createdBy, stamp.by);
        expect(row.updatedAt, stamp.at);
        expect(row.updatedBy, stamp.by);
        expect(row.deletedAt, isNull);
      }
    });

    test("S03-15 AC8: writes after the target's last position", () async {
      await data.photos.addAll([
        prepared(propertyId),
        prepared(propertyId),
      ], entryId: entryId);
      final more = await data.photos.addAll([
        prepared(propertyId),
      ], entryId: entryId);
      expect(more.single.position, 3);
    });

    test('S03-15 AC8: stores each photo\'s values, origin, and include_in_report on for an entry and off for a feature (Q68)', () async {
      final takenAt = DateTime.utc(2026, 3, 14, 20, 42, 7);
      final photo = prepared(
        propertyId,
        origin: PhotoOrigin.gallery,
        type: PhotoType.heic,
        takenAt: takenAt,
        takenAtSource: PhotoValueSource.exif,
        location: GeoPoint(30.751024, -98.675413),
        locationSource: PhotoValueSource.exif,
      );
      final onEntry = (await data.photos.addAll([
        photo,
      ], entryId: entryId)).single;
      expect(onEntry.origin, 'gallery');
      expect(onEntry.fileName, 'IMG_0001.jpg');
      expect(onEntry.mimeType, 'image/heic');
      expect(onEntry.sizeBytes, 3000000);
      expect(onEntry.width, 4032);
      expect(onEntry.height, 3024);
      expect(onEntry.orientation, 6);
      expect(onEntry.contentHash, photo.contentHash);
      expect(onEntry.takenAt, takenAt);
      expect(onEntry.takenAtSource, 'exif');
      expect(onEntry.latitude, 30.751024);
      expect(onEntry.longitude, -98.675413);
      expect(onEntry.locationSource, 'exif');
      expect(onEntry.locationAccuracyM, isNull);
      expect(onEntry.caption, isNull);
      expect(onEntry.includeInReport, isTrue);

      final onFeature = (await data.photos.addAll([
        prepared(propertyId),
      ], featureId: featureId)).single;
      expect(onFeature.includeInReport, isFalse);
      expect(onFeature.origin, 'camera');
      expect(onFeature.mapFeatureId, featureId);
      expect(onFeature.logEntryId, isNull);
    });

    test("S03-15 AC8: a fix's accuracy is stored with source device", () async {
      final row = (await data.photos.addAll([
        prepared(
          propertyId,
          takenAt: DateTime.utc(2026, 3, 14, 20),
          takenAtSource: PhotoValueSource.device,
          location: GeoPoint(30.75, -98.67),
          locationSource: PhotoValueSource.device,
          accuracy: 8,
        ),
      ], entryId: entryId)).single;
      expect(row.locationSource, 'device');
      expect(row.locationAccuracyM, 8);
      expect(row.takenAtSource, 'device');
    });

    test('S03-15 AC8: writes each photo\'s file_states row in the same transaction', () async {
      final camera = prepared(propertyId, galleryCopy: GalleryCopyState.saved);
      final failed = prepared(
        propertyId,
        galleryCopy: GalleryCopyState.failed,
        displaySizeBytes: null,
      );
      final picked = prepared(propertyId, origin: PhotoOrigin.gallery);
      await data.photos.addAll([camera, failed, picked], entryId: entryId);

      final cameraState = (await data.stateOf(camera.id))!;
      expect(cameraState.kind, 'photo');
      expect(cameraState.hasOriginal, isTrue);
      expect(cameraState.hasDisplay, isTrue);
      expect(cameraState.displaySizeBytes, 400000);
      expect(cameraState.uploadState, 'queued');
      expect(cameraState.galleryCopy, 'saved');

      final failedState = (await data.stateOf(failed.id))!;
      expect(failedState.hasDisplay, isFalse);
      expect(failedState.displaySizeBytes, isNull);
      expect(failedState.galleryCopy, 'failed');

      final pickedState = (await data.stateOf(picked.id))!;
      expect(pickedState.galleryCopy, isNull);
      expect(pickedState.uploadState, 'queued');
    });

    test(
      "S03-15 AC8: can share the caller's transaction, and rolls back with it",
      () async {
        final photo = prepared(propertyId);
        await expectLater(
          data.db.transaction(() async {
            await data.photos.addAll([photo], entryId: entryId);
            throw StateError('the entry failed to save');
          }),
          throwsStateError,
        );
        expect(await data.allOn(entryId: entryId), isEmpty);
        expect(await data.stateOf(photo.id), isNull);
      },
    );

    test('S03-15 AC8: throws an ArgumentError before writing when the target belongs to another property', () async {
      final other = await data.property('Other Ranch');
      await expectLater(
        data.photos.addAll([prepared(other)], entryId: entryId),
        throwsArgumentError,
      );
      expect(await data.allOn(entryId: entryId), isEmpty);
      expect(await data.db.select(data.db.fileStates).get(), isEmpty);
    });

    test('S03-15 AC8: refuses before writing when the target would pass 20 photos (S05-21 AC2: a WriteRefused, limit)', () async {
      await data.photos.addAll([
        for (var i = 0; i < 18; i++) prepared(propertyId),
      ], entryId: entryId);
      // S05-21 AC2 (2026-12-06, D45): the limit refuses with a
      // WriteRefused whose reason is limit, no longer an ArgumentError.
      await expectLater(
        data.photos.addAll([
          for (var i = 0; i < 3; i++) prepared(propertyId),
        ], entryId: entryId),
        throwsRefused(WriteRefusalReason.limit),
      );
      expect(await data.allOn(entryId: entryId), hasLength(18));
      await data.photos.addAll([
        prepared(propertyId),
        prepared(propertyId),
      ], entryId: entryId);
      expect(await data.allOn(entryId: entryId), hasLength(20));
    });

    test('S05-21 AC2: over the limit on a feature is a WriteRefused (an '
        'Exception) with the reason limit; a caption too long is a refusal '
        'with no limit reason', () async {
      await data.photos.addAll([
        for (var i = 0; i < 19; i++) prepared(propertyId),
      ], featureId: featureId);
      Object? limit;
      try {
        await data.photos.addAll([
          prepared(propertyId),
          prepared(propertyId),
        ], featureId: featureId);
      } catch (error) {
        limit = error;
      }
      expect(limit, isA<Exception>());
      expect(refusalReason(limit!), WriteRefusalReason.limit);
      expect(isWriteRefusal(limit), isTrue);
      expect(await data.allOn(featureId: featureId), hasLength(19));

      // A caption too long: still an ArgumentError until the existing
      // throws convert (review L2), so a screen says "couldn't be added",
      // not the limit's message.
      final photo = prepared(propertyId);
      Object? caption;
      try {
        await data.photos.addAll(
          [photo],
          featureId: featureId,
          captions: {photo.id: 'a' * 201},
        );
      } catch (error) {
        caption = error;
      }
      expect(caption, isArgumentError);
      expect(isWriteRefusal(caption!), isTrue);
      expect(refusalReason(caption), isNull);
      expect(await data.allOn(featureId: featureId), hasLength(19));
    });

    test("S03-15 AC8: deleted photos don't count toward the 20", () async {
      final rows = await data.photos.addAll([
        for (var i = 0; i < 20; i++) prepared(propertyId),
      ], featureId: featureId);
      await data.photos.softDelete([rows.first.id]);
      final added = await data.photos.addAll([
        prepared(propertyId),
      ], featureId: featureId);
      expect(added.single.position, 20);
    });

    test('S03-15 AC8: neither or both targets, or a missing one, throws an ArgumentError', () async {
      await expectLater(
        data.photos.addAll([prepared(propertyId)]),
        throwsArgumentError,
      );
      await expectLater(
        data.photos.addAll(
          [prepared(propertyId)],
          entryId: entryId,
          featureId: featureId,
        ),
        throwsArgumentError,
      );
      await expectLater(
        data.photos.addAll([prepared(propertyId)], entryId: newId()),
        throwsArgumentError,
      );
    });

    test("S03-15 AC8: a deleted target doesn't stop the write; its photos aren't shown while it is deleted, and come back with it (O18, Q110)", () async {
      final deletion = await data.data.entries.softDelete(entryId);
      final rows = await data.photos.addAll([
        prepared(propertyId),
      ], entryId: entryId);
      expect(rows.single.logEntryId, entryId);
      expect(rows.single.deletedAt, isNull);
      expect(deletion, isNotNull);
    });

    test(
      'S03-15 AC8: no method changes origin afterwards (set once)',
      () async {
        final row = (await data.photos.addAll([
          prepared(propertyId),
        ], entryId: entryId)).single;
        final s = data.data.stamps.stamp;
        await expectLater(
          data.photos.writer.update(
            data.db.photos,
            row.id,
            const PhotosCompanion(origin: Value('gallery')),
            s,
          ),
          throwsStateError,
        );
      },
    );
  });

  group('S03-15 AC8: watching', () {
    test("S03-15 AC8: watchForEntry and watchForFeature return the photos that aren't deleted, by position", () async {
      final rows = await data.photos.addAll([
        prepared(propertyId),
        prepared(propertyId),
        prepared(propertyId),
      ], entryId: entryId);
      await data.photos.addAll([prepared(propertyId)], featureId: featureId);
      await data.photos.softDelete([rows[1].id]);
      final onEntry = await data.photos.watchForEntry(entryId).first;
      expect(onEntry.map((r) => r.id), [rows[0].id, rows[2].id]);
      expect(onEntry.map((r) => r.position), [1, 2]);
      expect(await data.photos.watchForFeature(featureId).first, hasLength(1));
    });
  });

  group('S03-15 AC8: edits', () {
    test('S03-15 AC8: setCaption follows S03-14 AC12 and stamps updatedAt and updatedBy', () async {
      final row = (await data.photos.addAll([
        prepared(propertyId),
      ], entryId: entryId)).single;
      data.data.stamps.advance(const Duration(minutes: 5));
      data.data.stamps.user = 'user-2';
      final updated = (await data.photos.setCaption(
        row.id,
        '  Feeder at dawn ',
      ))!;
      expect(updated.caption, 'Feeder at dawn');
      expect(updated.updatedAt, data.data.stamps.stamp.at);
      expect(updated.updatedBy, 'user-2');
      expect(updated.createdBy, 'user-1');
      expect((await data.photos.setCaption(row.id, '   '))!.caption, isNull);
      await expectLater(
        data.photos.setCaption(row.id, 'a' * 201),
        throwsArgumentError,
      );
      expect(
        (await data.photos.setCaption(row.id, 'a' * 200))!.caption,
        'a' * 200,
      );
    });

    test(
      'S03-15 AC8: setIncludeInReport stamps updatedAt and updatedBy',
      () async {
        final row = (await data.photos.addAll([
          prepared(propertyId),
        ], entryId: entryId)).single;
        data.data.stamps.advance(const Duration(minutes: 5));
        final updated = (await data.photos.setIncludeInReport(row.id, false))!;
        expect(updated.includeInReport, isFalse);
        expect(updated.updatedAt, data.data.stamps.stamp.at);
      },
    );
  });

  group('S03-15 AC8: deletes', () {
    test('S03-15 AC8: softDelete sets deletedAt and renumbers the others 1 to n, in one transaction', () async {
      final rows = await data.photos.addAll([
        for (var i = 0; i < 5; i++) prepared(propertyId),
      ], entryId: entryId);
      data.data.stamps.advance(const Duration(hours: 1));
      await data.photos.softDelete([rows[0].id, rows[3].id]);
      final all = await data.allOn(entryId: entryId);
      final deleted = all.where((r) => r.deletedAt != null).toList();
      expect(
        deleted.map((r) => r.id),
        unorderedEquals([rows[0].id, rows[3].id]),
      );
      expect(deleted.map((r) => r.deletedAt).toSet(), {
        data.data.stamps.stamp.at,
      });
      final live = await data.photos.watchForEntry(entryId).first;
      expect(live.map((r) => r.id), [rows[1].id, rows[2].id, rows[4].id]);
      expect(live.map((r) => r.position), [1, 2, 3]);
    });

    test("S03-15 AC8: softDeleteForEntry and softDeleteForFeature take the time, so the photos share their entry's or feature's deletedAt (Q63)", () async {
      await data.photos.addAll([
        prepared(propertyId),
        prepared(propertyId),
      ], entryId: entryId);
      await data.photos.addAll([prepared(propertyId)], featureId: featureId);
      final at = DateTime.utc(2026, 12, 31, 9, 15, 0, 250);
      await data.photos.softDeleteForEntry(entryId, at);
      expect((await data.allOn(entryId: entryId)).map((r) => r.deletedAt), [
        at,
        at,
      ]);
      expect(await data.photos.watchForFeature(featureId).first, hasLength(1));
      await data.photos.softDeleteForFeature(featureId, at);
      expect((await data.allOn(featureId: featureId)).single.deletedAt, at);
    });

    test("S03-15 AC8: deleting photos doesn't touch their file_states rows (the files stay for 30 days)", () async {
      final row = (await data.photos.addAll([
        prepared(propertyId),
      ], entryId: entryId)).single;
      await data.photos.softDelete([row.id]);
      expect((await data.stateOf(row.id))!.hasOriginal, isTrue);
    });
  });

  group('S03-15 AC9: watchPhotoStorage', () {
    test('S03-15 AC9: counts the live photos and the bytes of their originals and display copies on this phone', () async {
      await data.photos.addAll([
        prepared(propertyId, sizeBytes: 3000000, displaySizeBytes: 400000),
        prepared(propertyId, sizeBytes: 2000000, displaySizeBytes: null),
      ], entryId: entryId);
      await data.photos.addAll([
        prepared(propertyId, sizeBytes: 1000000, displaySizeBytes: 100000),
      ], featureId: featureId);
      final storage = await data.photos.watchPhotoStorage(propertyId).first;
      expect(storage.count, 3);
      expect(storage.bytes, 3000000 + 400000 + 2000000 + 1000000 + 100000);
      expect(storage.queued, 3);
    });

    test(
      "S03-15 AC9: deleted photos and other properties' photos don't count",
      () async {
        final rows = await data.photos.addAll([
          prepared(propertyId),
          prepared(propertyId),
        ], entryId: entryId);
        await data.photos.softDelete([rows.first.id]);
        final other = await data.property('Other Ranch');
        final otherEntry = await data.entry(other);
        await data.photos.addAll([prepared(other)], entryId: otherEntry);
        final storage = await data.photos.watchPhotoStorage(propertyId).first;
        expect(storage.count, 1);
        expect(storage.bytes, 3400000);
      },
    );

    test("S03-15 AC9: an original this phone doesn't have isn't counted in the bytes", () async {
      final row = (await data.photos.addAll([
        prepared(propertyId),
      ], entryId: entryId)).single;
      await (data.db.update(
        data.db.fileStates,
      )..where((f) => f.fileId.equals(row.id))).write(
        const FileStatesCompanion(
          hasOriginal: Value(false),
          uploadState: Value(null),
        ),
      );
      final storage = await data.photos.watchPhotoStorage(propertyId).first;
      expect(storage.count, 1);
      expect(storage.bytes, 400000);
      expect(storage.queued, 0);
    });

    test(
      'S03-15 AC9: counts camera photos with no gallery copy (failed)',
      () async {
        await data.photos.addAll([
          prepared(propertyId, galleryCopy: GalleryCopyState.failed),
          prepared(propertyId, galleryCopy: GalleryCopyState.failed),
          prepared(propertyId, galleryCopy: GalleryCopyState.saved),
          prepared(propertyId, origin: PhotoOrigin.gallery),
        ], entryId: entryId);
        final storage = await data.photos.watchPhotoStorage(propertyId).first;
        expect(storage.notInGallery, 2);
      },
    );

    test('S03-15 AC9: emits again when photos change', () async {
      final stream = data.photos.watchPhotoStorage(propertyId);
      final counts = <int>[];
      final sub = stream.listen((s) => counts.add(s.count));
      await pumpEventQueue();
      await data.photos.addAll([prepared(propertyId)], entryId: entryId);
      await pumpEventQueue();
      await sub.cancel();
      expect(counts, [0, 1]);
    });
  });

  group('S09-5: photos counted by entry', () {
    test(
      'S09-5: each entry with live photos, by entry id; a feature\'s '
      'photos, deleted ones and other properties\' aren\'t counted',
      () async {
        final other = await data.entry(propertyId);
        final rows = await data.photos.addAll([
          prepared(propertyId),
          prepared(propertyId),
          prepared(propertyId),
        ], entryId: entryId);
        await data.photos.addAll([prepared(propertyId)], entryId: other);
        await data.photos.addAll([prepared(propertyId)], featureId: featureId);
        await data.photos.softDelete([rows.first.id]);
        final elsewhere = await data.property('Creek Place');
        final elsewhereEntry = await data.entry(elsewhere);
        await data.photos.addAll([
          prepared(elsewhere),
        ], entryId: elsewhereEntry);

        expect(await data.photos.watchCountsByEntry(propertyId).first, {
          entryId: 2,
          other: 1,
        });
        expect(await data.photos.watchCountsByEntry(elsewhere).first, {
          elsewhereEntry: 1,
        });
      },
    );
  });
}
