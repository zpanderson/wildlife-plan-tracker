// QA round 9 (v0.4.0) for S04-36: photos saved after their feature is
// deleted go with it. Probes the developer's readings (what "numbered after
// every photo deleted with it" counts, the limit, how the row is written),
// a delete racing several saves, a restore afterwards, a backup and restore
// of a database holding such rows, and that entries are unchanged.
import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/write_refusal_matchers.dart';
import 'backup_support.dart';
import 'photo_test_helpers.dart';

/// Keeps every change it is told of.
class _Sink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}

void main() {
  late PhotoData data;
  late FeatureService features;

  setUp(() {
    data = PhotoData();
    features = FeatureService(
      db: data.db,
      features: data.features,
      photos: data.photos,
    );
  });
  tearDown(() => data.close());

  /// Feature [featureId]'s photos that show (not deleted), by position.
  Future<List<Photo>> shown(String featureId) =>
      data.photos.watchForFeature(featureId).first;

  /// Clears the feature's own `deleted_at`, as a restore would (there is no
  /// feature restore in the app yet), and brings back the photos deleted
  /// with it (D3).
  Future<void> restoreFeature(String featureId, DateTime deletedAt) async {
    await data.features.writer.update(
      data.db.mapFeatures,
      featureId,
      const MapFeaturesCompanion(deletedAt: Value(null)),
      data.data.stamps.stamp,
    );
    await data.photos.restoreDeletedWith(
      featureId: featureId,
      deletedAt: deletedAt,
    );
  }

  group('QA S04-36 AC1: what the new photos are numbered after', () {
    test('QA S04-36 AC1 (reading 1): live rows the old behavior wrote on the '
        'deleted feature are counted: the new photos come after them and '
        'after those deleted with it, and share no position with any '
        'photo that shows once restored', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      await data.photos.addAll([
        for (var i = 0; i < 3; i++) prepared(propertyId),
      ], featureId: feature);
      data.data.stamps.advance(const Duration(minutes: 1));
      final deletedAt = (await features.softDelete(feature))!;
      data.data.stamps.advance(const Duration(minutes: 1));
      // Before S04-36: two rows stored live on the deleted feature, as
      // `addAll` on its own still does (positions 1 and 2 again).
      final old = await data.photos.addAll([
        prepared(propertyId),
        prepared(propertyId),
      ], featureId: feature);
      expect([for (final row in old) row.position], [1, 2]);
      expect([for (final row in old) row.deletedAt], [null, null]);
      data.data.stamps.advance(const Duration(minutes: 1));

      final stored = await features.addPhotos(feature, [
        prepared(propertyId),
        prepared(propertyId),
      ]);

      expect([for (final row in stored) row.position], [4, 5]);
      expect([for (final row in stored) row.deletedAt], [deletedAt, deletedAt]);
      await restoreFeature(feature, deletedAt);
      final after = await shown(feature);
      expect(after, hasLength(7));
      final others = {
        for (final row in after)
          if (!stored.any((s) => s.id == row.id)) row.position,
      };
      expect(others.intersection({4, 5}), isEmpty);
    });

    test('QA S04-36 AC1: a photo deleted earlier on its own stays deleted '
        'when the feature is restored; the new ones show after the others, '
        '1 to 5 with no gap', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      final saved = await data.photos.addAll([
        for (var i = 0; i < 4; i++) prepared(propertyId),
      ], featureId: feature);
      data.data.stamps.advance(const Duration(minutes: 1));
      await data.photos.softDelete([saved[1].id]);
      data.data.stamps.advance(const Duration(minutes: 1));
      final deletedAt = (await features.softDelete(feature))!;
      data.data.stamps.advance(const Duration(minutes: 1));
      final picked = [
        prepared(propertyId, fileName: 'B.jpg'),
        prepared(propertyId, fileName: 'A.jpg'),
      ];

      await features.addPhotos(feature, picked);
      await restoreFeature(feature, deletedAt);

      final after = await shown(feature);
      expect(
        [for (final row in after) row.id],
        [saved[0].id, saved[2].id, saved[3].id, picked[0].id, picked[1].id],
      );
      expect([for (final row in after) row.position], [1, 2, 3, 4, 5]);
      final earlier = (await data.allOn(featureId: feature))
          .singleWhere((row) => row.id == saved[1].id);
      expect(earlier.deletedAt, isNotNull);
      expect(earlier.deletedAt, isNot(deletedAt));
    });

    test(
      'QA S04-36 AC1: a feature deleted, restored and deleted again: the '
      'photos go with the second delete, numbered after its photos',
      () async {
        final propertyId = await data.property();
        final feature = await data.feature(propertyId);
        await data.photos.addAll([
          for (var i = 0; i < 3; i++) prepared(propertyId),
        ], featureId: feature);
        data.data.stamps.advance(const Duration(minutes: 1));
        final first = (await features.softDelete(feature))!;
        data.data.stamps.advance(const Duration(minutes: 1));
        await restoreFeature(feature, first);
        data.data.stamps.advance(const Duration(minutes: 1));
        final second = (await features.softDelete(feature))!;
        data.data.stamps.advance(const Duration(minutes: 1));

        final stored = await features.addPhotos(feature, [
          prepared(propertyId),
        ]);

        expect(second, isNot(first));
        expect(stored.single.deletedAt, second);
        expect(stored.single.position, 4);
        final rows = await data.allOn(featureId: feature);
        expect(rows.map((row) => row.deletedAt).toSet(), {second});
      },
    );

    test("QA S04-36 AC1: `deleted_at` is the feature's to the millisecond; "
        "the rows' `created_at` and `updated_at` are the save's time; the "
        'feature row is not written', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      data.data.stamps.now = DateTime.utc(2026, 12, 31, 23, 59, 59, 987);
      final deletedAt = (await features.softDelete(feature))!;
      final featureBefore = await data.features.getFeature(feature);
      // The save lands in the new year.
      data.data.stamps.now = DateTime.utc(2027, 1, 1, 0, 0, 2, 5);

      final stored = await features.addPhotos(feature, [prepared(propertyId)]);

      final row = (await data.allOn(featureId: feature)).single;
      expect(row.deletedAt, deletedAt);
      expect(
        row.deletedAt!.millisecondsSinceEpoch,
        DateTime.utc(2026, 12, 31, 23, 59, 59, 987).millisecondsSinceEpoch,
      );
      expect(row.createdAt, DateTime.utc(2027, 1, 1, 0, 0, 2, 5));
      expect(row.updatedAt, row.createdAt);
      expect(stored.single.deletedAt, deletedAt);
      final featureAfter = await data.features.getFeature(feature);
      expect(featureAfter!.row.updatedAt, featureBefore!.row.updatedAt);
      expect(featureAfter.deletedAt, deletedAt);
    });

    test(
      "QA S04-36 AC1: a feature that doesn't exist is refused as before "
      '("No such target"), writing nothing, and the count goes to 0',
      () async {
        final propertyId = await data.property();
        final missing = newId();
        final preparation = features.startPreparing(missing, 1);

        await expectLater(
          features.addPhotos(missing, [
            prepared(propertyId),
          ], preparation: preparation),
          throwsA(
            isA<ArgumentError>().having(
              (e) => e.message,
              'message',
              'No such target',
            ),
          ),
        );
        expect(features.photosPreparing(missing), 0);
        expect(await data.data.rawCount('photos'), 0);
      },
    );

    test('QA S04-36 AC4: photos stored deleted take no place in the '
        "property's photo storage (count, bytes, upload queue)", () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      await data.photos.addAll([
        for (var i = 0; i < 3; i++) prepared(propertyId),
      ], featureId: feature);
      expect((await data.photos.watchPhotoStorage(propertyId).first).count, 3);
      await features.softDelete(feature);

      await features.addPhotos(feature, [
        prepared(propertyId),
        prepared(propertyId),
      ]);

      final storage = await data.photos.watchPhotoStorage(propertyId).first;
      expect(storage.count, 0);
      expect(storage.bytes, 0);
      expect(storage.queued, 0);
    });
  });

  group('QA S04-36 AC1 (reading 2): the 20-photo limit', () {
    test('QA S04-36 AC1: it counts the photos deleted with the feature and '
        'the live rows on it, which all show after a restore', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      await data.photos.addAll([
        for (var i = 0; i < 15; i++) prepared(propertyId),
      ], featureId: feature);
      await features.softDelete(feature);
      // Old live rows on the deleted feature.
      await data.photos.addAll([
        for (var i = 0; i < 3; i++) prepared(propertyId),
      ], featureId: feature);

      // S05-21 AC2 (2026-12-06, D45): the limit refuses with a
      // WriteRefused whose reason is limit, no longer an ArgumentError.
      await expectLater(
        features.addPhotos(feature, [
          for (var i = 0; i < 3; i++) prepared(propertyId),
        ]),
        throwsRefused(WriteRefusalReason.limit),
      );
      expect(await data.allOn(featureId: feature), hasLength(18));

      final stored = await features.addPhotos(feature, [
        prepared(propertyId),
        prepared(propertyId),
      ]);
      expect([for (final row in stored) row.position], [16, 17]);
      expect(await data.allOn(featureId: feature), hasLength(20));
    });

    test('QA S04-36 AC1: a photo deleted earlier on its own takes no room: '
        '19 deleted with the feature take 1 more, not 2', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      final saved = await data.photos.addAll([
        for (var i = 0; i < maxPhotosPerTarget; i++) prepared(propertyId),
      ], featureId: feature);
      data.data.stamps.advance(const Duration(minutes: 1));
      await data.photos.softDelete([saved.first.id]);
      data.data.stamps.advance(const Duration(minutes: 1));
      final deletedAt = (await features.softDelete(feature))!;

      // S05-21 AC2 (2026-12-06, D45): the limit refuses with a
      // WriteRefused whose reason is limit, no longer an ArgumentError.
      await expectLater(
        features.addPhotos(feature, [
          prepared(propertyId),
          prepared(propertyId),
        ]),
        throwsRefused(WriteRefusalReason.limit),
      );
      final stored = await features.addPhotos(feature, [prepared(propertyId)]);

      expect(stored.single.position, maxPhotosPerTarget);
      await restoreFeature(feature, deletedAt);
      expect(await shown(feature), hasLength(maxPhotosPerTarget));
    });
  });

  group('QA S04-36 AC1: a delete racing saves', () {
    for (final deleteFirst in [true, false]) {
      test('QA S04-36 AC1: three saves of 2 and a delete started together '
          '(${deleteFirst ? 'the delete first' : 'the delete after the '
                    'first save'}): every photo ends with the feature\'s '
          '`deleted_at`, positions 1 to 7, none twice', () async {
        final propertyId = await data.property();
        final feature = await data.feature(propertyId);
        await data.photos.addAll([prepared(propertyId)], featureId: feature);
        data.data.stamps.advance(const Duration(minutes: 1));
        final preparations = [
          for (var i = 0; i < 3; i++) features.startPreparing(feature, 2),
        ];
        Future<List<Photo>> save(int i) => features.addPhotos(feature, [
          prepared(propertyId),
          prepared(propertyId),
        ], preparation: preparations[i]);

        final Future<DateTime?> delete;
        final saves = <Future<List<Photo>>>[];
        if (deleteFirst) {
          delete = features.softDelete(feature);
          saves.add(save(0));
        } else {
          saves.add(save(0));
          delete = features.softDelete(feature);
        }
        saves
          ..add(save(1))
          ..add(save(2));
        final deletedAt = await delete;
        await Future.wait(saves);

        expect(deletedAt, isNotNull);
        final rows = await data.allOn(featureId: feature);
        expect(rows, hasLength(7));
        expect(rows.map((row) => row.deletedAt).toSet(), {deletedAt});
        expect(rows.map((row) => row.position), [1, 2, 3, 4, 5, 6, 7]);
        expect(features.photosPreparing(feature), 0);
        expect(await shown(feature), isEmpty);
      });
    }

    test('QA S04-36 AC1: a save refused by the limit while a delete runs '
        'writes nothing, and the delete still takes every photo', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      await data.photos.addAll([
        for (var i = 0; i < 19; i++) prepared(propertyId),
      ], featureId: feature);
      final delete = features.softDelete(feature);
      final save = features.addPhotos(feature, [
        prepared(propertyId),
        prepared(propertyId),
      ]);

      final deletedAt = await delete;
      // S05-21 AC2 (2026-12-06, D45): the limit refuses with a
      // WriteRefused whose reason is limit, no longer an ArgumentError.
      await expectLater(save, throwsRefused(WriteRefusalReason.limit));

      final rows = await data.allOn(featureId: feature);
      expect(rows, hasLength(19));
      expect(rows.map((row) => row.deletedAt).toSet(), {deletedAt});
    });
  });

  group('QA S04-36 (D3, reading 4): how the rows reach the change sink', () {
    test('QA S04-36: each row reaches the sink as an insert (not deleted), '
        "then a delete setting the feature's `deleted_at`, both stamped with "
        'the save\'s time, in order', () async {
      final sink = _Sink();
      final photos = PhotoRepository(
        data.db,
        clock: data.data.stamps.clock,
        currentUserId: data.data.stamps.currentUserId,
        changeSink: sink,
      );
      final service = FeatureService(
        db: data.db,
        features: data.features,
        photos: photos,
      );
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      final deletedAt = (await service.softDelete(feature))!;
      data.data.stamps.advance(const Duration(minutes: 1));
      final saveTime = data.data.stamps.stamp.at;
      sink.changes.clear();
      final picked = [prepared(propertyId), prepared(propertyId)];

      await service.addPhotos(feature, picked);

      expect(
        [
          for (final change in sink.changes)
            (change.rowId, change.kind, change.stamp.at),
        ],
        [
          (picked[0].id, RowChangeKind.insert, saveTime),
          (picked[0].id, RowChangeKind.delete, saveTime),
          (picked[1].id, RowChangeKind.insert, saveTime),
          (picked[1].id, RowChangeKind.delete, saveTime),
        ],
      );
      final insert = sink.changes.first;
      expect(insert.after['deleted_at'], isNull);
      expect(insert.after['map_feature_id'], feature);
      expect(insert.propertyId, propertyId);
      final delete = sink.changes[1];
      expect(delete.before, {'deleted_at': null});
      expect(delete.after, {'deleted_at': deletedAt});
      expect(delete.propertyId, propertyId);
    });

    test('QA S04-36: photos keep no history, so the save adds no `changes` '
        'row and leaves `changes.seq` as it was', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      await features.softDelete(feature);
      Future<String?> seq() async =>
          (await (data.db.select(data.db.localSettings)
                    ..where((s) => s.key.equals(SettingKeys.changesSeq)))
                  .getSingleOrNull())
              ?.value;
      final changesBefore = await data.data.rawCount('changes');
      final seqBefore = await seq();

      await features.addPhotos(feature, [prepared(propertyId)]);

      expect(await data.data.rawCount('changes'), changesBefore);
      expect(await seq(), seqBefore);
    });
  });

  group('QA S04-36 AC2: entries are unchanged (S03-15 AC8)', () {
    test('QA S04-36 AC2: an entry deleted while its form saves: '
        '`applyChanges` still writes the new photos live, numbered from the '
        'photos that show', () async {
      final propertyId = await data.property();
      final entry = await data.entry(propertyId);
      await data.photos.addAll([
        prepared(propertyId),
        prepared(propertyId),
      ], entryId: entry);
      data.data.stamps.advance(const Duration(minutes: 1));
      final deletion = (await data.data.entries.softDelete(entry))!;
      await data.photos.softDeleteForEntry(entry, deletion.deletedAt);
      data.data.stamps.advance(const Duration(minutes: 1));
      final photo = prepared(propertyId);

      await data.photos.applyChanges(
        PhotoChanges(added: [photo]),
        entryId: entry,
      );

      final row = (await data.allOn(entryId: entry))
          .singleWhere((row) => row.id == photo.id);
      expect(row.deletedAt, isNull);
      expect(row.position, 1);
      expect(row.includeInReport, isTrue);
    });

    test('QA S04-36 AC2: `addAll` on a deleted entry writes live rows, as '
        'before', () async {
      final propertyId = await data.property();
      final entry = await data.entry(propertyId);
      await data.photos.addAll([prepared(propertyId)], entryId: entry);
      final deletion = (await data.data.entries.softDelete(entry))!;
      await data.photos.softDeleteForEntry(entry, deletion.deletedAt);

      final stored = await data.photos.addAll([
        prepared(propertyId),
      ], entryId: entry);

      expect(stored.single.deletedAt, isNull);
      expect(stored.single.position, 1);
    });
  });

  group('QA S04-36: a backup and restore of such rows', () {
    late Directory tmp;
    late BackupApp source;
    late BackupApp target;

    setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('qa_s04_36_');
      source = BackupApp(Directory(p.join(tmp.path, 'source')));
      target = BackupApp(Directory(p.join(tmp.path, 'target')));
    });
    tearDown(() async {
      await source.close();
      await target.close();
      await tmp.delete(recursive: true);
    });

    test('QA S04-36: photos stored deleted with their feature come through '
        'a backup and restore as they were, and restoring them there '
        'brings all 5 back, 1 to 5', () async {
      final on = PhotoData(source.db);
      final service = FeatureService(
        db: source.db,
        features: on.features,
        photos: on.photos,
      );
      final propertyId = await on.property();
      final feature = await on.feature(propertyId);
      await on.photos.addAll([
        for (var i = 0; i < 3; i++) prepared(propertyId),
      ], featureId: feature);
      on.data.stamps.advance(const Duration(minutes: 1));
      final deletedAt = (await service.softDelete(feature))!;
      on.data.stamps.advance(const Duration(minutes: 1));
      await service.addPhotos(feature, [
        prepared(propertyId),
        prepared(propertyId),
      ]);
      final rows = await source.rows();
      final backup = await source.service().export(
        localDate: DateTime(2026, 12, 31),
      );

      final restoring = target.service();
      await restoring.restore(await restoring.prepareRestore(backup));

      expect((await target.rows())['photos'], rows['photos']);
      final there = PhotoData(target.db);
      final photos = await there.allOn(featureId: feature);
      expect(photos, hasLength(5));
      expect(photos.map((row) => row.deletedAt).toSet(), {deletedAt});
      expect(await there.photos.watchForFeature(feature).first, isEmpty);
      await there.photos.restoreDeletedWith(
        featureId: feature,
        deletedAt: deletedAt,
      );
      final shownThere = await there.photos.watchForFeature(feature).first;
      expect([for (final row in shownThere) row.position], [1, 2, 3, 4, 5]);
    });
  });
}
