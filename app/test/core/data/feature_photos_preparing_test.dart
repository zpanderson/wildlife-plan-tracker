// S04-26 AC4 and AC5: the photos being prepared for each feature are
// counted by feature id in FeatureService, and every ending takes them off
// the count, so it never leaks.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/write_refusal_matchers.dart';
import 'photo_test_helpers.dart';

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

  group('S04-26 AC4: counted by feature id', () {
    test('S04-26 AC4: a feature with none being prepared counts 0', () {
      expect(features.photosPreparing('feeder-4'), 0);
      expect(features.featuresPreparingPhotos, isEmpty);
    });

    test('S04-26 AC4: picks add up per feature, and other features are '
        'counted apart', () {
      features.startPreparing('feeder-4', 2);
      features.startPreparing('feeder-4', 3);
      features.startPreparing('blind-1', 1);
      expect(features.photosPreparing('feeder-4'), 5);
      expect(features.photosPreparing('blind-1'), 1);
      expect(features.photosPreparing('tank-2'), 0);
    });

    test('S04-26 AC4: each change is announced with its feature id', () async {
      final changed = <String>[];
      final subscription = features.photosPreparingChanged.listen(changed.add);
      addTearDown(subscription.cancel);
      final preparation = features.startPreparing('feeder-4', 2);
      features.startPreparing('blind-1', 1);
      preparation.end();
      // Nothing to count, nothing to announce.
      features.startPreparing('tank-2', 0).end();
      await pumpEventQueue();
      expect(changed, ['feeder-4', 'blind-1', 'feeder-4']);
    });
  });

  group('S04-26 AC5: preparation ending never leaks', () {
    test('S04-26 AC5: ending takes the pick off its feature\'s count, and '
        'the feature off the list at 0', () {
      final first = features.startPreparing('feeder-4', 2);
      final second = features.startPreparing('feeder-4', 1);
      first.end();
      expect(first.isEnded, isTrue);
      expect(features.photosPreparing('feeder-4'), 1);
      second.end();
      expect(features.photosPreparing('feeder-4'), 0);
      expect(features.featuresPreparingPhotos, isEmpty);
    });

    test('S04-26 AC5: ending twice counts once, so a pick ended by its save '
        'and again by its caller never takes off another pick\'s photos', () {
      final first = features.startPreparing('feeder-4', 2);
      final second = features.startPreparing('feeder-4', 2);
      first.end();
      first.end();
      expect(features.photosPreparing('feeder-4'), 2);
      second.end();
      expect(features.photosPreparing('feeder-4'), 0);
    });

    test('S04-26 AC5: saved: the photos are stored, then the count goes '
        'down', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      final preparation = features.startPreparing(feature, 2);
      final saving = features.addPhotos(feature, [
        prepared(propertyId),
        prepared(propertyId),
      ], preparation: preparation);
      // Counted until stored.
      expect(features.photosPreparing(feature), 2);
      await saving;
      expect(await data.allOn(featureId: feature), hasLength(2));
      expect(preparation.isEnded, isTrue);
      expect(features.photosPreparing(feature), 0);
    });

    test('S04-26 AC5: refused (the feature filled meanwhile) or failed: the '
        'save throws and the count still goes down', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      await features.addPhotos(feature, [
        for (var i = 0; i < 19; i++) prepared(propertyId),
      ]);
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

      // Failed: the feature is gone, so nothing can be stored.
      final gone = features.startPreparing('no-such-feature', 1);
      await expectLater(
        features.addPhotos('no-such-feature', [
          prepared(propertyId),
        ], preparation: gone),
        throwsArgumentError,
      );
      expect(features.photosPreparing('no-such-feature'), 0);
    });

    test('S04-26 AC5: nothing prepared (every photo failed or was '
        'discarded): the count goes down too', () async {
      final propertyId = await data.property();
      final feature = await data.feature(propertyId);
      final preparation = features.startPreparing(feature, 3);
      expect(
        await features.addPhotos(feature, [], preparation: preparation),
        isEmpty,
      );
      expect(features.photosPreparing(feature), 0);
    });

    test('S04-26 AC5: a negative count is counted as none', () {
      features.startPreparing('feeder-4', -3).end();
      expect(features.photosPreparing('feeder-4'), 0);
      expect(features.featuresPreparingPhotos, isEmpty);
    });

    test('S04-26 AC5: many picks started and ended in any order leave '
        'nothing counted', () async {
      final preparations = [
        for (var i = 0; i < 12; i++)
          features.startPreparing(i.isEven ? 'feeder-4' : 'blind-1', i % 3),
      ];
      for (final preparation in preparations.reversed) {
        scheduleMicrotask(preparation.end);
      }
      await pumpEventQueue();
      expect(features.featuresPreparingPhotos, isEmpty);
    });
  });
}
