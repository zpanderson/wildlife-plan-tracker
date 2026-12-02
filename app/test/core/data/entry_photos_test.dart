// S03-16 AC3, AC4, AC13 and S03-17 AC2, AC5: saving, editing, deleting and
// restoring an entry or a feature with its photos, in one transaction.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';

import 'photo_test_helpers.dart';

void main() {
  late PhotoData data;
  late EntryService entries;
  late FeatureService features;
  late String propertyId;

  EntryFields fields({String description = 'Filled the feeders'}) =>
      EntryFields(
        propertyId: propertyId,
        activity: Activity.supplementalFood,
        startDate: DateTime.utc(2026, 3, 14),
        endDate: DateTime.utc(2026, 3, 14),
        description: description,
      );

  setUp(() async {
    data = PhotoData();
    entries = EntryService(
      db: data.db,
      entries: data.data.entries,
      entryFeatures: EntryFeatureRepository(
        data.db,
        clock: data.data.stamps.clock,
        currentUserId: data.data.stamps.currentUserId,
      ),
      photos: data.photos,
    );
    features = FeatureService(
      db: data.db,
      features: data.features,
      photos: data.photos,
    );
    propertyId = await data.property();
  });
  tearDown(() => data.close());

  /// Every `changes` row (LOG-9's history), of any table.
  Future<int> changesFor(String _) async =>
      (await data.db.select(data.db.changes).get()).length;

  group('S03-16 AC3: the entry and its photos in one transaction', () {
    test('S03-16 AC3: a new entry is stored with its photos, captions and settings', () async {
      final a = prepared(propertyId, fileName: 'a.jpg');
      final b = prepared(
        propertyId,
        fileName: 'b.jpg',
        origin: PhotoOrigin.gallery,
      );
      final entry = await entries.add(
        fields(),
        photoChanges: PhotoChanges(
          added: [a, b],
          captions: {a.id: '  Dawn '},
          includeInReport: {b.id: false},
        ),
      );
      final rows = await data.allOn(entryId: entry.id);
      expect(rows.map((r) => r.id), [a.id, b.id]);
      expect(rows.first.caption, 'Dawn');
      expect(rows.first.includeInReport, isTrue);
      expect(rows.last.includeInReport, isFalse);
      expect((await data.stateOf(a.id))!.uploadState, 'queued');
    });

    test('S03-16 AC3: when the photos fail, nothing is written', () async {
      final other = await data.property('Other Ranch');
      await expectLater(
        entries.add(
          fields(),
          photoChanges: PhotoChanges(added: [prepared(other)]),
        ),
        throwsArgumentError,
      );
      expect(await data.db.select(data.db.logEntries).get(), isEmpty);
      expect(await data.db.select(data.db.photos).get(), isEmpty);
      expect(await data.db.select(data.db.fileStates).get(), isEmpty);
    });

    test(
      "S03-16 AC3: when the entry fails, its photos aren't written either",
      () async {
        await expectLater(
          entries.add(
            EntryFields(
              propertyId: propertyId,
              activity: Activity.supplementalFood,
              startDate: DateTime.utc(2027, 3, 14),
              description: 'In the future',
            ),
            photoChanges: PhotoChanges(added: [prepared(propertyId)]),
          ),
          throwsArgumentError,
        );
        expect(await data.db.select(data.db.photos).get(), isEmpty);
      },
    );
  });

  group('S03-16 AC4: only photos change', () {
    test('S03-16 AC4: the entry keeps its updatedAt and gets no changes rows; the photo rows are stamped; it counts as a change', () async {
      final saved = prepared(propertyId);
      final entry = await entries.add(
        fields(),
        photoChanges: PhotoChanges(added: [saved]),
      );
      final before = await changesFor(entry.id);
      data.data.stamps.advance(const Duration(days: 30));
      final added = prepared(propertyId, fileName: 'new.jpg');
      final result = await entries.update(
        entry.id,
        fields(),
        featureIds: const [],
        photoChanges: PhotoChanges(
          added: [added],
          captions: {saved.id: 'Feeder full'},
          includeInReport: {saved.id: false},
        ),
      );
      expect(result.changed, isTrue);
      expect(result.entry.updatedAt, entry.updatedAt);
      expect(await changesFor(entry.id), before);
      final rows = await data.allOn(entryId: entry.id);
      expect(rows.first.caption, 'Feeder full');
      expect(rows.first.includeInReport, isFalse);
      expect(rows.first.updatedAt, data.data.stamps.stamp.at);
      expect(rows.last.id, added.id);
      expect(rows.last.position, 2);
    });

    test(
      'S03-16 AC4: with no change at all, nothing changed (S02-14 AC5)',
      () async {
        final entry = await entries.add(fields());
        final result = await entries.update(
          entry.id,
          fields(),
          featureIds: const [],
        );
        expect(result.changed, isFalse);
      },
    );

    test(
      'S03-16 AC4: deleting a saved photo on the form renumbers the others',
      () async {
        final photos = [for (var i = 0; i < 3; i++) prepared(propertyId)];
        final entry = await entries.add(
          fields(),
          photoChanges: PhotoChanges(added: photos),
        );
        await entries.update(
          entry.id,
          fields(),
          featureIds: const [],
          photoChanges: PhotoChanges(deleted: {photos[0].id}),
        );
        final live = await data.photos.watchForEntry(entry.id).first;
        expect(live.map((r) => r.position), [1, 2]);
      },
    );
  });

  group('S03-16 AC13: deleting an entry with its photos', () {
    test('S03-16 AC13: the entry and its photos are soft-deleted with the same deletedAt; files stay', () async {
      final entry = await entries.add(
        fields(),
        photoChanges: PhotoChanges(
          added: [prepared(propertyId), prepared(propertyId)],
        ),
      );
      data.data.stamps.advance(const Duration(hours: 1));
      final deletion = (await entries.softDelete(entry.id))!;
      final row = await (data.db.select(
        data.db.logEntries,
      )..where((e) => e.id.equals(entry.id))).getSingle();
      expect(row.deletedAt, deletion.deletedAt);
      final photos = await data.allOn(entryId: entry.id);
      expect(photos.map((p) => p.deletedAt).toSet(), {deletion.deletedAt});
      for (final photo in photos) {
        expect((await data.stateOf(photo.id))!.hasOriginal, isTrue);
      }
    });

    test('S03-16 AC13: "Undo" brings the entry and the photos deleted with it back, not one deleted before', () async {
      final photos = [prepared(propertyId), prepared(propertyId)];
      final entry = await entries.add(
        fields(),
        photoChanges: PhotoChanges(added: photos),
      );
      data.data.stamps.advance(const Duration(minutes: 1));
      await data.photos.softDelete([photos.first.id]);
      data.data.stamps.advance(const Duration(minutes: 1));
      final deletion = (await entries.softDelete(entry.id))!;
      data.data.stamps.advance(const Duration(minutes: 1));
      expect(await entries.restore(deletion), isTrue);
      final live = await data.photos.watchForEntry(entry.id).first;
      expect(live.map((p) => p.id), [photos.last.id]);
      expect(await data.data.entries.getEntry(entry.id), isNotNull);
    });

    test(
      'S03-16 AC13: deleting an entry that is already deleted does nothing',
      () async {
        final entry = await entries.add(fields());
        await entries.softDelete(entry.id);
        expect(await entries.softDelete(entry.id), isNull);
      },
    );
  });

  group('S03-17 AC2 and AC5: a feature with its photos', () {
    test('S03-17 AC2: photos are saved to the feature after the others, with "Include in report" off (Q68)', () async {
      final feature = await data.feature(propertyId);
      await features.addPhotos(feature, [prepared(propertyId)]);
      final rows = await features.addPhotos(feature, [prepared(propertyId)]);
      expect(rows.single.position, 2);
      expect(rows.single.includeInReport, isFalse);
    });

    test('S03-17 AC5: the feature and its photos are soft-deleted with the same deletedAt; files stay; linked entries keep their own photos', () async {
      final feature = await data.feature(propertyId);
      await features.addPhotos(feature, [
        prepared(propertyId),
        prepared(propertyId),
      ]);
      final entry = await entries.add(
        fields(),
        featureIds: [feature],
        photoChanges: PhotoChanges(added: [prepared(propertyId)]),
      );
      data.data.stamps.advance(const Duration(hours: 1));
      final deletedAt = (await features.softDelete(feature))!;
      final row = await data.features.getFeature(feature);
      expect(row!.deletedAt, deletedAt);
      final photos = await data.allOn(featureId: feature);
      expect(photos.map((p) => p.deletedAt).toSet(), {deletedAt});
      for (final photo in photos) {
        expect((await data.stateOf(photo.id))!.hasOriginal, isTrue);
      }
      expect(await data.photos.watchForEntry(entry.id).first, hasLength(1));
      expect(await features.softDelete(feature), isNull);
    });
  });
}
