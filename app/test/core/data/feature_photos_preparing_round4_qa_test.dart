// QA round 4 (v0.4.0), S04-26 AC4, AC5 and the count's life cycle:
// `end()` called many times, a save that fails with any error, features
// of two properties counted apart, a feature deleted while its photos are
// being prepared, the change stream, and the count kept in memory only
// (nothing written to the database, so nothing reaches a backup; D6).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';

import 'photo_test_helpers.dart';

/// A [PhotoRepository] whose `addAll` fails with [error].
class _FailingPhotos extends PhotoRepository {
  _FailingPhotos(super.db, this.error)
    : super(
        clock: () => DateTime.utc(2026, 12, 4),
        currentUserId: () async => 'local:qa',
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

/// Every table's row count, by name.
Future<Map<String, int>> _rowCounts(PhotoData data) async {
  final tables = await data.db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%' ORDER BY name",
      )
      .get();
  return {
    for (final table in tables)
      table.read<String>('name'):
          (await data.db
                  .customSelect(
                    'SELECT COUNT(*) AS n FROM "${table.read<String>('name')}"',
                  )
                  .getSingle())
              .read<int>('n'),
  };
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

  test(
    'QA S04-26 AC5: end() called three times counts once and announces '
    'one change; a second pick on the same feature keeps its count',
    () async {
      final changes = <String>[];
      final subscription = features.photosPreparingChanged.listen(changes.add);
      addTearDown(subscription.cancel);
      final first = features.startPreparing('feeder-4', 2);
      final second = features.startPreparing('feeder-4', 3);
      first
        ..end()
        ..end()
        ..end();
      await pumpEventQueue();
      expect(first.isEnded, isTrue);
      expect(second.isEnded, isFalse);
      expect(features.photosPreparing('feeder-4'), 3);
      expect(changes, ['feeder-4', 'feeder-4', 'feeder-4']);
      second.end();
      second.end();
      await pumpEventQueue();
      expect(features.photosPreparing('feeder-4'), 0);
      expect(features.featuresPreparingPhotos, isEmpty);
      expect(changes, hasLength(4));
    },
  );

  test(
    'QA S04-26 AC5: a pick of 0 counts nothing and announces nothing',
    () async {
      final changes = <String>[];
      final subscription = features.photosPreparingChanged.listen(changes.add);
      addTearDown(subscription.cancel);
      final none = features.startPreparing('feeder-4', 0);
      expect(features.featuresPreparingPhotos, isEmpty);
      none.end();
      await pumpEventQueue();
      expect(changes, isEmpty);
    },
  );

  for (final (name, error) in [
    ('an exception', Exception('disk full')),
    ('a StateError', StateError('database closed')),
    ('an Error the sheet rethrows', UnsupportedError('broken')),
  ]) {
    test('QA S04-26 AC5: a save failing with $name still ends the '
        'preparation, and the error reaches the caller', () async {
      final failing = FeatureService(
        db: data.db,
        features: data.features,
        photos: _FailingPhotos(data.db, error),
      );
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      final preparation = failing.startPreparing(feature, 2);
      await expectLater(
        failing.addPhotos(feature, [
          prepared(propertyId),
          prepared(propertyId),
        ], preparation: preparation),
        throwsA(same(error)),
      );
      expect(preparation.isEnded, isTrue);
      expect(failing.photosPreparing(feature), 0);
    });
  }

  test('QA S04-26 AC4: counted by feature id: features on two properties '
      'are counted apart, and ending one never touches the other', () async {
    final home = await data.property('Home Ranch');
    final river = await data.property('River Tract');
    final homeFeeder = await data.feature(home, 'Feeder 4');
    final riverFeeder = await data.feature(river, 'Feeder 4');
    final a = features.startPreparing(homeFeeder, 2);
    features.startPreparing(riverFeeder, 5);
    expect(features.photosPreparing(homeFeeder), 2);
    expect(features.photosPreparing(riverFeeder), 5);
    expect(features.featuresPreparingPhotos.toSet(), {homeFeeder, riverFeeder});
    await features.addPhotos(homeFeeder, [
      prepared(home),
      prepared(home),
    ], preparation: a);
    expect(features.photosPreparing(homeFeeder), 0);
    expect(features.photosPreparing(riverFeeder), 5);
    expect(features.featuresPreparingPhotos, [riverFeeder]);
  });

  // Changed on 2026-12-04 by S04-36 (AC5, v0.4.0 observation 15): the
  // photos were stored as live rows on the deleted feature; they are now
  // stored with the feature's own `deleted_at` (AC1).
  test('QA S04-26 AC5: a feature deleted while its photos are being '
      'prepared: deleting doesn\'t touch the count; the save ends it '
      '(since S04-36 the photos are stored with the feature\'s '
      '`deleted_at`: observation 15)', () async {
    final propertyId = await data.property();
    final feature = await data.feature(propertyId);
    final preparation = features.startPreparing(feature, 2);
    final deletedAt = await features.softDelete(feature);
    expect(deletedAt, isNotNull);
    expect(features.photosPreparing(feature), 2);
    final stored = await features.addPhotos(feature, [
      prepared(propertyId),
      prepared(propertyId),
    ], preparation: preparation);
    expect(features.photosPreparing(feature), 0);
    expect(stored, hasLength(2));
    final rows = await data.allOn(featureId: feature);
    expect(rows.where((row) => row.deletedAt == null), isEmpty);
    expect(rows.map((row) => row.deletedAt), everyElement(deletedAt));
  });

  test('QA S04-26 (D6): the count is in memory only: starting and ending '
      'preparations writes no row to any table, so a backup never carries '
      'it', () async {
    final propertyId = await data.property();
    final feature = await data.feature(propertyId);
    final before = await _rowCounts(data);
    final preparations = [
      features.startPreparing(feature, 4),
      features.startPreparing('feeder-elsewhere', 1),
    ];
    final during = await _rowCounts(data);
    for (final preparation in preparations) {
      preparation.end();
    }
    final after = await _rowCounts(data);
    expect(during, before);
    expect(after, before);
  });

  test('QA S04-26 (D6): a new FeatureService (a restart, or the database '
      'reopened by a restore) starts with nothing counted', () {
    features.startPreparing('feeder-4', 3);
    final restarted = FeatureService(
      db: data.db,
      features: data.features,
      photos: data.photos,
    );
    expect(restarted.photosPreparing('feeder-4'), 0);
    expect(restarted.featuresPreparingPhotos, isEmpty);
  });
}
