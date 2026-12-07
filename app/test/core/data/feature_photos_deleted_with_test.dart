// S04-36: photos saved after their feature is deleted go with it, stored
// with the feature's own `deleted_at` (D3), numbered after the photos
// deleted with it, and back with them when they are restored.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/write_refusal_matchers.dart';
import 'photo_test_helpers.dart';

/// Keeps every change it is told of.
class _Sink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}

/// A [PhotoRepository] whose `addAll` fails with [error].
class _FailingPhotos extends PhotoRepository {
  _FailingPhotos(PhotoData data, this.error)
    : super(
        data.db,
        clock: data.data.stamps.clock,
        currentUserId: data.data.stamps.currentUserId,
      );

  final Object error;

  @override
  Future<List<Photo>> addAll(
    List<PreparedPhoto> prepared, {
    String? entryId,
    String? featureId,
    Map<String, String?> captions = const {},
    Map<String, bool> includeInReport = const {},
    DateTime? deletedAt,
  }) async => throw error;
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
  Future<List<String>> shown(String featureId) async => [
    for (final row in await data.photos.watchForFeature(featureId).first)
      row.id,
  ];

  group('S04-36 AC1: a feature deleted before its photos are saved', () {
    test('S04-36 AC1: the 2 are stored with the feature\'s `deleted_at`, '
        'numbered 4 and 5 after the 3 deleted with it, and nothing is '
        'refused', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      final saved = await data.photos.addAll([
        for (var i = 0; i < 3; i++) prepared(propertyId),
      ], featureId: feature);
      final preparation = features.startPreparing(feature, 2);
      data.data.stamps.advance(const Duration(minutes: 1));
      final deletedAt = await features.softDelete(feature);
      expect(deletedAt, isNotNull);
      data.data.stamps.advance(const Duration(minutes: 1));

      final picked = [prepared(propertyId), prepared(propertyId)];
      final stored = await features.addPhotos(
        feature,
        picked,
        preparation: preparation,
      );

      expect(
        [for (final row in stored) row.id],
        [for (final photo in picked) photo.id],
      );
      expect([for (final row in stored) row.deletedAt], [deletedAt, deletedAt]);
      expect([for (final row in stored) row.position], [4, 5]);
      final rows = await data.allOn(featureId: feature);
      expect(rows, hasLength(5));
      expect(rows.map((row) => row.deletedAt).toSet(), {deletedAt});
      expect(rows.map((row) => row.position).toSet(), hasLength(5));
      expect(rows.map((row) => row.id).take(3), [
        for (final row in saved) row.id,
      ]);
      expect(await shown(feature), isEmpty);
      expect(features.photosPreparing(feature), 0);
      // Each has its `file_states` row, as any saved photo does.
      for (final photo in picked) {
        expect(await data.stateOf(photo.id), isNotNull);
      }
    });

    test('S04-36 AC1: numbered after every photo deleted with it, not after '
        'the photos that show (none) or one deleted earlier', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      final saved = await data.photos.addAll([
        for (var i = 0; i < 4; i++) prepared(propertyId),
      ], featureId: feature);
      data.data.stamps.advance(const Duration(minutes: 1));
      // The last one is deleted on its own first: it doesn't come back.
      await data.photos.softDelete([saved.last.id]);
      data.data.stamps.advance(const Duration(minutes: 1));
      final deletedAt = await features.softDelete(feature);
      data.data.stamps.advance(const Duration(minutes: 1));

      final stored = await features.addPhotos(feature, [
        prepared(propertyId),
        prepared(propertyId),
      ]);

      expect([for (final row in stored) row.position], [4, 5]);
      final deletedWith = [
        for (final row in await data.allOn(featureId: feature))
          if (row.deletedAt == deletedAt) row.position,
      ];
      expect(deletedWith, [1, 2, 3, 4, 5]);
    });

    test('S04-36 AC1: a deleted feature with no photos takes them as 1 and '
        '2', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      final deletedAt = await features.softDelete(feature);

      final stored = await features.addPhotos(feature, [
        prepared(propertyId),
        prepared(propertyId),
      ]);

      expect([for (final row in stored) row.position], [1, 2]);
      expect([for (final row in stored) row.deletedAt], [deletedAt, deletedAt]);
    });

    test('S04-36 AC1: restoring the photos deleted at that time brings them '
        'back with the others, after them in pick order', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      final saved = await data.photos.addAll([
        for (var i = 0; i < 3; i++) prepared(propertyId),
      ], featureId: feature);
      data.data.stamps.advance(const Duration(minutes: 1));
      final deletedAt = await features.softDelete(feature);
      data.data.stamps.advance(const Duration(minutes: 1));
      final picked = [
        prepared(propertyId, fileName: 'B.jpg'),
        prepared(propertyId, fileName: 'A.jpg'),
      ];
      await features.addPhotos(feature, picked);

      await data.photos.restoreDeletedWith(
        featureId: feature,
        deletedAt: deletedAt!,
      );

      expect(await shown(feature), [
        for (final row in saved) row.id,
        for (final photo in picked) photo.id,
      ]);
      expect(
        [for (final row in await data.allOn(featureId: feature)) row.position],
        [1, 2, 3, 4, 5],
      );
    });

    test('S04-36 AC1: stored in one transaction: when one of the photos '
        "can't be written, none is", () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      await data.photos.addAll([prepared(propertyId)], featureId: feature);
      await features.softDelete(feature);
      final first = prepared(propertyId);
      // The same id twice: the second insert fails.
      final again = prepared(propertyId, id: first.id);
      final preparation = features.startPreparing(feature, 2);

      await expectLater(
        features.addPhotos(feature, [first, again], preparation: preparation),
        throwsA(anything),
      );

      expect(await data.allOn(featureId: feature), hasLength(1));
      expect(await data.stateOf(first.id), isNull);
      expect(features.photosPreparing(feature), 0);
    });

    test('S04-36 AC1: the rows are recorded as inserts, as any insert is, '
        "then marked deleted at the feature's time", () async {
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
      data.data.stamps.advance(const Duration(minutes: 1));
      final deletedAt = await service.softDelete(feature);
      data.data.stamps.advance(const Duration(minutes: 1));
      final photo = prepared(propertyId);

      await service.addPhotos(feature, [photo]);

      final changes = [
        for (final change in sink.changes)
          if (change.rowId == photo.id) change,
      ];
      expect(changes.first.kind, RowChangeKind.insert);
      expect(changes.first.after['map_feature_id'], feature);
      expect(changes.last.after['deleted_at'], deletedAt);
      final row = (await data.allOn(featureId: feature)).single;
      expect(row.updatedAt, isNot(lessThan(row.createdAt)));
    });

    for (final deleteFirst in [true, false]) {
      test('S04-36 AC1: a delete and the save at once '
          '(${deleteFirst ? 'delete' : 'save'} first): either way the photos '
          "end with the feature's `deleted_at`", () async {
        final propertyId = await data.property();
        final feature = await data.feature(propertyId);
        await data.photos.addAll([prepared(propertyId)], featureId: feature);
        data.data.stamps.advance(const Duration(minutes: 1));
        final picked = [prepared(propertyId), prepared(propertyId)];
        final delete = deleteFirst ? features.softDelete(feature) : null;
        final save = features.addPhotos(feature, picked);
        final deletedAt = await (delete ?? features.softDelete(feature));
        await save;

        expect(deletedAt, isNotNull);
        final rows = await data.allOn(featureId: feature);
        expect(rows, hasLength(3));
        expect(rows.map((row) => row.deletedAt).toSet(), {deletedAt});
        expect(rows.map((row) => row.position), [1, 2, 3]);
      });
    }
  });

  group('S04-36 AC2: live features and addAll on its own', () {
    test('S04-36 AC2: a live feature: FeatureService.addPhotos stores live '
        'photos after the others, as before', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      await data.photos.addAll([
        prepared(propertyId),
        prepared(propertyId),
      ], featureId: feature);

      final stored = await features.addPhotos(feature, [prepared(propertyId)]);

      expect(stored.single.deletedAt, isNull);
      expect(stored.single.position, 3);
      expect(await shown(feature), hasLength(3));
    });

    test('S04-36 AC2: PhotoRepository.addAll on its own still writes to a '
        'deleted feature as given, live, numbered from the photos that show '
        '(S03-15 AC8)', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      await data.photos.addAll([prepared(propertyId)], featureId: feature);
      await features.softDelete(feature);

      final stored = await data.photos.addAll([
        prepared(propertyId),
      ], featureId: feature);

      expect(stored.single.deletedAt, isNull);
      expect(stored.single.position, 1);
      expect(await shown(feature), [stored.single.id]);
    });
  });

  group('S04-36 AC5: a save that fails, or a refusal, behaves as before', () {
    test('S04-36 AC5: a deleted feature whose restore would show more than '
        '20 refuses them as the limit, writing nothing', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      await data.photos.addAll([
        for (var i = 0; i < maxPhotosPerTarget - 1; i++) prepared(propertyId),
      ], featureId: feature);
      await features.softDelete(feature);
      final preparation = features.startPreparing(feature, 2);

      // S05-21 AC2 (2026-12-06, D45): the limit refuses with a
      // WriteRefused whose reason is limit, no longer an ArgumentError.
      await expectLater(
        features.addPhotos(feature, [
          prepared(propertyId),
          prepared(propertyId),
        ], preparation: preparation),
        throwsRefused(WriteRefusalReason.limit),
      );

      expect(await data.allOn(featureId: feature), hasLength(19));
      expect(features.photosPreparing(feature), 0);
    });

    test('S04-36 AC5: a save that fails for a deleted feature throws as '
        'before, and the count still goes to 0', () async {
      final failing = FeatureService(
        db: data.db,
        features: data.features,
        photos: _FailingPhotos(data, StateError('disk full')),
      );
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      await failing.softDelete(feature);
      final preparation = failing.startPreparing(feature, 1);

      await expectLater(
        failing.addPhotos(feature, [
          prepared(propertyId),
        ], preparation: preparation),
        throwsA(isA<StateError>()),
      );

      expect(failing.photosPreparing(feature), 0);
      expect(await data.allOn(featureId: feature), isEmpty);
    });
  });
}
