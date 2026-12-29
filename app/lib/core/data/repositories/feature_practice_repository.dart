import 'package:drift/drift.dart';

import '../../domain/ids.dart';
import '../../domain/map/place_uses.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// What the map's places are used for (S15-4; D102, D103): the rows of
/// `feature_practices`, each a place and a practice's stable key.
///
/// The rows are map data. No plan version owns them, so writing them never
/// makes one, and they say the same whichever version is shown.
class FeaturePracticeRepository extends StampedRepository {
  FeaturePracticeRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  /// Property [propertyId]'s places and what they are used for; emitted
  /// again when a use or a place changes. One taken off, and a deleted
  /// place, are only in [PlaceUses.everChosenFor].
  Stream<PlaceUses> watchForProperty(String propertyId) =>
      _uses(propertyId).watch().map(PlaceUses.stored);

  /// [watchForProperty], read once.
  Future<PlaceUses> getForProperty(String propertyId) async =>
      PlaceUses.stored(await _uses(propertyId).get());

  Selectable<StoredPlaceUse> _uses(String propertyId) {
    final u = db.featurePractices;
    final f = db.mapFeatures;
    final query = db.select(u).join([
      innerJoin(f, f.id.equalsExp(u.mapFeatureId)),
    ])..where(u.propertyId.equals(propertyId));
    return query.map((row) {
      final use = row.readTable(u);
      return (
        featureId: use.mapFeatureId,
        practiceKey: use.practiceKey,
        sinceYear: use.createdAt.toLocal().year,
        untilYear: use.deletedAt?.toLocal().year,
        deleted: row.readTable(f).deletedAt != null,
      );
    });
  }

  /// Makes the places of practice [practiceKey] on property [propertyId]
  /// exactly [featureIds], in one transaction (the caller's when there is
  /// one). A place taken off and put back is one row (D19). A deleted
  /// place, which no list shows, keeps its use for when it is restored.
  ///
  /// Throws an [ArgumentError], writing nothing, when a new place is
  /// missing, deleted or another property's, or the property has no such
  /// practice.
  Future<void> setPlaces(
    String propertyId,
    String practiceKey,
    Iterable<String> featureIds,
  ) => _set(
    propertyId,
    where: (u) => u.practiceKey.equals(practiceKey),
    wanted: {
      for (final id in featureIds) (featureId: id, practiceKey: practiceKey),
    },
  );

  /// Makes the practices place [featureId] is used for exactly
  /// [practiceKeys], as [setPlaces] does. A practice it already has is kept
  /// whether or not a plan still has it.
  Future<void> setPractices(
    String propertyId,
    String featureId,
    Iterable<String> practiceKeys,
  ) => _set(
    propertyId,
    where: (u) => u.mapFeatureId.equals(featureId),
    wanted: {
      for (final key in practiceKeys) (featureId: featureId, practiceKey: key),
    },
  );

  Future<void> _set(
    String propertyId, {
    required Expression<bool> Function($FeaturePracticesTable) where,
    required Set<({String featureId, String practiceKey})> wanted,
  }) async {
    final s = await stamp();
    await db.transaction(() async {
      final u = db.featurePractices;
      final rows = {
        for (final row in await (db.select(
          u,
        )..where((_) => u.propertyId.equals(propertyId) & where(u))).get())
          (featureId: row.mapFeatureId, practiceKey: row.practiceKey): row,
      };
      final livePlaces = await _livePlaces(propertyId);
      final added = {
        for (final use in wanted)
          if (rows[use] case final row
              when row == null || row.deletedAt != null)
            use,
      };
      if (added.isNotEmpty) {
        final practices = await _practices(propertyId);
        for (final (:featureId, :practiceKey) in added) {
          if (!livePlaces.contains(featureId)) {
            throw ArgumentError.value(featureId, 'featureId', 'No such place');
          }
          if (!practices.contains(practiceKey)) {
            throw ArgumentError.value(
              practiceKey,
              'practiceKey',
              'No such practice',
            );
          }
        }
      }
      for (final MapEntry(key: use, value: row) in rows.entries) {
        if (row.deletedAt == null &&
            !wanted.contains(use) &&
            livePlaces.contains(use.featureId)) {
          await writer.softDelete(u, row.id, s);
        }
      }
      for (final use in added) {
        final row = rows[use];
        if (row == null) {
          await writer.insert(
            u,
            FeaturePracticesCompanion(
              id: Value(featurePracticeId(use.featureId, use.practiceKey)),
              propertyId: Value(propertyId),
              mapFeatureId: Value(use.featureId),
              practiceKey: Value(use.practiceKey),
            ),
            s,
          );
        } else {
          await writer.update(
            u,
            row.id,
            const FeaturePracticesCompanion(deletedAt: Value(null)),
            s,
          );
        }
      }
    });
  }

  /// Deletes property [propertyId]'s uses whose practice no live plan row
  /// has, in a saved version or a draft (D103), stamped [s]. Places stay on
  /// the map. Called in the transaction that ended a practice, after its
  /// rows were deleted.
  Future<void> removeWithoutPractice(String propertyId, Stamp s) async {
    final u = db.featurePractices;
    final live =
        await (db.select(u)..where(
              (_) => u.propertyId.equals(propertyId) & u.deletedAt.isNull(),
            ))
            .get();
    if (live.isEmpty) return;
    final practices = await _practices(propertyId);
    for (final row in live) {
      if (practices.contains(row.practiceKey)) continue;
      await writer.softDelete(u, row.id, s);
    }
  }

  Future<Set<String>> _livePlaces(String propertyId) async {
    final f = db.mapFeatures;
    final query = db.selectOnly(f)
      ..addColumns([f.id])
      ..where(f.propertyId.equals(propertyId) & f.deletedAt.isNull());
    return {for (final row in await query.get()) row.read(f.id)!};
  }

  /// The keys of every practice a live plan row of the property has: its
  /// saved versions' and its drafts'.
  Future<Set<String>> _practices(String propertyId) async {
    final p = db.plannedPractices;
    final v = db.planVersions;
    final query = db.selectOnly(p, distinct: true)
      ..addColumns([p.practiceKey])
      ..join([innerJoin(v, v.id.equalsExp(p.planVersionId))])
      ..where(
        v.propertyId.equals(propertyId) &
            v.deletedAt.isNull() &
            p.deletedAt.isNull(),
      );
    return {for (final row in await query.get()) row.read(p.practiceKey)!};
  }
}
