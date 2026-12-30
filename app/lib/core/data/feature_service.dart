import 'dart:async';

import '../domain/photos/prepared_photo.dart';
import 'database.dart';
import 'place_writes.dart' show ShownDates;
import 'repositories/feature_fact_repository.dart';
import 'repositories/feature_practice_repository.dart';
import 'repositories/map_feature_repository.dart';
import 'repositories/photo_repository.dart';
import 'repositories/route_visibility_repository.dart';

/// Writes that take a map feature and what it is used for, its own facts,
/// its photos and a route's visible acres together (S03-17, S07-4 AC8,
/// S15-5, S17-2; D10: a service owns a write across repositories).
class FeatureService {
  /// [measurements], [uses] and [facts] default to repositories on [db]
  /// that stamp as [features] does and report to the same change sink.
  FeatureService({
    required this.db,
    required this.features,
    required this.photos,
    RouteVisibilityRepository? measurements,
    FeaturePracticeRepository? uses,
    FeatureFactRepository? facts,
  }) : facts =
           facts ??
           FeatureFactRepository(
             db,
             clock: features.clock,
             currentUserId: features.currentUserId,
             changeSink: features.changeSink,
           ),
       uses =
           uses ??
           FeaturePracticeRepository(
             db,
             clock: features.clock,
             currentUserId: features.currentUserId,
             changeSink: features.changeSink,
           ),
       measurements =
           measurements ??
           RouteVisibilityRepository(
             db,
             clock: features.clock,
             currentUserId: features.currentUserId,
             changeSink: features.changeSink,
           );

  final AppDatabase db;
  final MapFeatureRepository features;
  final PhotoRepository photos;
  final RouteVisibilityRepository measurements;
  final FeaturePracticeRepository uses;
  final FeatureFactRepository facts;

  /// "Add" saved: `MapFeatureRepository.addPlaced`, with the new place used
  /// for the practices [usedFor] (S15-5) and with the facts [facts] by key
  /// (S17-2, D109), in one transaction. Throws as they do, writing nothing.
  Future<StoredMapFeature> add(
    String propertyId,
    MapFeatureFields fields, {
    DateTime? since,
    DateTime? takenDown,
    Set<String> usedFor = const {},
    Map<String, String?> facts = const {},
  }) => db.transaction(() async {
    final added = await features.addPlaced(
      propertyId,
      fields,
      since: since,
      takenDown: takenDown,
    );
    if (usedFor.isNotEmpty) {
      await uses.setPractices(propertyId, added.id, usedFor);
    }
    await _setFacts(added.id, facts);
    return added;
  });

  Future<void> _setFacts(String featureId, Map<String, String?> facts) async {
    for (final MapEntry(:key, :value) in facts.entries) {
      await this.facts.set(featureId, key, value);
    }
  }

  /// Marks feature [featureId] deleted with its live placements (S05-1 AC6,
  /// `MapFeatureRepository.softDelete`), its photos and a route's visible
  /// acres (S07-4 AC8, D38), all with the same `deleted_at`, in one
  /// transaction (S03-17 AC5, Q63, D3). Their files stay (S03-15 AC10);
  /// its links to entries stay, and entries keep their own photos. Returns
  /// the delete's time, for [restore], or null when it was already deleted
  /// or doesn't exist.
  Future<DateTime?> softDelete(String featureId) => db.transaction(() async {
    final before = await features.getFeature(featureId);
    if (before == null || before.deletedAt != null) return null;
    await features.softDelete(featureId);
    final deletedAt = (await features.getFeature(featureId))?.deletedAt;
    if (deletedAt != null) {
      await photos.softDeleteForFeature(featureId, deletedAt);
      await measurements.softDeleteForFeature(featureId, deletedAt);
    }
    return deletedAt;
  });

  /// Undoes the delete at [deletedAt] of feature [featureId] (D3): the
  /// feature, and the placements, photos and visible acres deleted with
  /// it, come back, exactly those that share its `deleted_at` (S07-4 AC8).
  /// Returns false, writing nothing, when the feature isn't deleted by
  /// that delete any more. No screen offers it yet (LOG-10's restore).
  Future<bool> restore(String featureId, DateTime deletedAt) =>
      db.transaction(() async {
        final restored = await features.restore(featureId, deletedAt);
        if (restored) {
          await photos.restoreDeletedWith(
            featureId: featureId,
            deletedAt: deletedAt,
          );
          await measurements.restoreDeletedWith(featureId, deletedAt);
        }
        return restored;
      });

  /// "Edit" saved (S03-10 AC4, S05-5 AC4): feature [featureId]'s
  /// [fields], and, with [firstPlace], "On the property since" (D35): the
  /// first place, as the form was shown it (D40), from [since] (null: from
  /// the beginning), through S05-9's `setDate`, with the rows it replaced.
  /// In one transaction: a refused date (a date in the future, the place's
  /// dates changed, the feature gone) writes nothing, fields included, and
  /// throws as `MapFeatureRepository.update` and `PlaceWrites.setDate` do.
  /// With [usedFor], it is then used for exactly those practices (S15-5).
  /// [facts] are the facts the form changed, by key (S17-2, D41); any other
  /// stays as it is.
  Future<StoredMapFeature> update(
    String featureId,
    MapFeatureFields fields, {
    ShownDates? firstPlace,
    DateTime? since,
    Set<String>? usedFor,
    Map<String, String?> facts = const {},
  }) => db.transaction(() async {
    final updated = await features.update(featureId, fields);
    if (usedFor != null) {
      await uses.setPractices(updated.propertyId, featureId, usedFor);
    }
    await _setFacts(featureId, facts);
    if (firstPlace == null) return updated;
    await features.places.setDate(featureId, firstPlace, since);
    return (await features.getFeature(featureId))!;
  });

  /// Stores [prepared] on feature [featureId], after its other photos
  /// (S03-17 AC2). "Include in report" is off for a feature's photos (Q68).
  ///
  /// When the feature was deleted meanwhile, they are kept and stored with
  /// its `deleted_at`, numbered after the photos deleted with it, so they
  /// go and come back with them (S04-36, O18, D3). The feature is read in
  /// the write's transaction, so a delete commits before or after it,
  /// never between. The rows returned then have their `deletedAt` set.
  ///
  /// [preparation], the pick they came from, ends once they are stored or
  /// refused, so they stop counting as being prepared (S04-26 AC5).
  Future<List<Photo>> addPhotos(
    String featureId,
    List<PreparedPhoto> prepared, {
    PhotoPreparation? preparation,
  }) async {
    try {
      return await db.transaction(() async {
        final feature = await features.getFeature(featureId);
        return photos.addAll(
          prepared,
          featureId: featureId,
          deletedAt: feature?.deletedAt,
        );
      });
    } finally {
      preparation?.end();
    }
  }

  /// How many photos are being prepared for each feature, by feature id:
  /// picked on its sheet and not yet saved, refused or discarded (S04-26
  /// AC4, AC5). Kept here rather than in the sheet, which may be closed and
  /// opened again meanwhile, so they always count toward the limit
  /// (D03-172). Only this phone's, for this run of the app; never stored.
  final _preparing = <String, int>{};
  final _preparingChanged = StreamController<String>.broadcast();

  /// The photos being prepared for feature [featureId].
  int photosPreparing(String featureId) => _preparing[featureId] ?? 0;

  /// The ids of the features with photos being prepared.
  Iterable<String> get featuresPreparingPhotos => _preparing.keys;

  /// The id of each feature whose count of photos being prepared changes,
  /// as it changes.
  Stream<String> get photosPreparingChanged => _preparingChanged.stream;

  /// Counts [count] photos picked for feature [featureId] as being prepared,
  /// until the returned preparation ends. End it whatever happens: saved,
  /// refused, failed or discarded (S04-26 AC5).
  PhotoPreparation startPreparing(String featureId, int count) {
    final preparation = PhotoPreparation._(
      this,
      featureId,
      count < 0 ? 0 : count,
    );
    _change(featureId, preparation.count);
    return preparation;
  }

  void _change(String featureId, int by) {
    if (by == 0) return;
    final count = photosPreparing(featureId) + by;
    if (count > 0) {
      _preparing[featureId] = count;
    } else {
      _preparing.remove(featureId);
    }
    _preparingChanged.add(featureId);
  }
}

/// Photos picked for a feature and being prepared (S04-26 AC4, AC5), from
/// [FeatureService.startPreparing]. They count toward the feature's limit
/// until [end] is called; calling it again does nothing.
final class PhotoPreparation {
  PhotoPreparation._(this._service, this.featureId, this.count);

  final FeatureService _service;
  final String featureId;
  final int count;
  var _ended = false;

  /// Whether [end] was called.
  bool get isEnded => _ended;

  /// Stops counting these photos: they were saved, refused, failed or
  /// discarded.
  void end() {
    if (_ended) return;
    _ended = true;
    _service._change(featureId, -count);
  }
}
