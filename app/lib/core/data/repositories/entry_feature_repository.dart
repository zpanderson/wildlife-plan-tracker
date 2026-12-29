import 'package:drift/drift.dart';

import '../../domain/details/last_time.dart';
import '../../domain/ids.dart';
import '../../domain/write_refusal.dart';
import '../database.dart';
import 'map_feature_repository.dart';
import 'stamped_repository.dart';

/// The links between log entries and the map features they name (MAP-5,
/// O9; S03-7 AC5 and AC8; M1, D19).
class EntryFeatureRepository extends StampedRepository {
  EntryFeatureRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  /// The id of the link between entry [entryId] and feature [featureId]:
  /// [derivedId] of `entry_features`, the entry id, then the feature id
  /// (D1, D19), so linking, unlinking and linking again use one row.
  static String linkId(String entryId, String featureId) =>
      derivedId(['entry_features', entryId, featureId]);

  /// Makes entry [entryId]'s live links exactly [featureIds] (S03-7 AC5):
  /// missing links are added, or restored by clearing `deleted_at` on the
  /// same row, and other live links are soft-deleted, with one stamp. An
  /// empty list unlinks everything. A deleted feature is linked like a live
  /// one (O18, Q110), and screens show it with " (deleted)".
  ///
  /// A link's nest box check goes with it (S17-1, D78): unlinking deletes it
  /// with the link's `deleted_at`, and linking again brings back the one
  /// deleted with the link (D3), not one removed earlier.
  ///
  /// Each link, unlink and relink is kept in `changes` (the registry turns
  /// history on), and the entry itself isn't stamped. It runs inside the
  /// caller's transaction when there is one, so the entry form saves an
  /// entry and its links together.
  ///
  /// Throws an [ArgumentError], writing nothing, when there is no entry
  /// [entryId], or a feature is missing or belongs to another property.
  Future<void> setFeatures(String entryId, Iterable<String> featureIds) async {
    final wanted = featureIds.toSet();
    final s = await stamp();
    await db.transaction(() async {
      final entry = await (db.select(
        db.logEntries,
      )..where((e) => e.id.equals(entryId))).getSingleOrNull();
      if (entry == null) {
        throw ArgumentError.value(entryId, 'entryId', 'No such entry');
      }
      final features = await (db.select(
        db.mapFeatures,
      )..where((f) => f.id.isIn(wanted))).get();
      final found = {for (final f in features) f.id: f};
      for (final id in wanted) {
        final feature = found[id];
        if (feature == null) {
          throw ArgumentError.value(id, 'featureIds', 'No such map feature');
        }
        if (feature.propertyId != entry.propertyId) {
          throw ArgumentError.value(
            id,
            'featureIds',
            "The map feature isn't on the entry's property",
          );
        }
      }
      final links = await (db.select(
        db.entryFeatures,
      )..where((l) => l.logEntryId.equals(entryId))).get();
      final byFeature = {for (final l in links) l.mapFeatureId: l};
      for (final link in links) {
        if (link.deletedAt == null && !wanted.contains(link.mapFeatureId)) {
          await writer.softDelete(db.entryFeatures, link.id, s);
          await _deleteCheck(link.id, s);
        }
      }
      for (final featureId in wanted) {
        final link = byFeature[featureId];
        if (link == null) {
          await writer.insert(
            db.entryFeatures,
            EntryFeaturesCompanion(
              id: Value(linkId(entryId, featureId)),
              propertyId: Value(entry.propertyId),
              logEntryId: Value(entryId),
              mapFeatureId: Value(featureId),
            ),
            s,
          );
        } else if (link.deletedAt != null) {
          await _restore(link, s);
        }
      }
    });
  }

  /// Links entry [entryId] to feature [featureId], as [setFeatures] does,
  /// and leaves its other links alone; returns the live link. A link that
  /// is there already is not written.
  ///
  /// Refused with [WriteRefused], writing nothing: `gone` without a live
  /// entry or without the feature on its property.
  Future<EntryFeature> link(String entryId, String featureId) async {
    final s = await stamp();
    return db.transaction(() async {
      final entry =
          await (db.select(db.logEntries)
                ..where((e) => e.id.equals(entryId) & e.deletedAt.isNull()))
              .getSingleOrNull();
      if (entry == null) {
        throw WriteRefused(WriteRefusalReason.gone, 'no live entry $entryId');
      }
      final feature =
          await (db.select(db.mapFeatures)..where(
                (f) =>
                    f.id.equals(featureId) &
                    f.propertyId.equals(entry.propertyId),
              ))
              .getSingleOrNull();
      if (feature == null) {
        throw WriteRefused(WriteRefusalReason.gone, 'no feature $featureId');
      }
      final id = linkId(entryId, featureId);
      final stored = await (db.select(
        db.entryFeatures,
      )..where((l) => l.id.equals(id))).getSingleOrNull();
      if (stored == null) {
        return writer.insert(
          db.entryFeatures,
          EntryFeaturesCompanion(
            id: Value(id),
            propertyId: Value(entry.propertyId),
            logEntryId: Value(entryId),
            mapFeatureId: Value(featureId),
          ),
          s,
        );
      }
      return stored.deletedAt == null ? stored : _restore(stored, s);
    });
  }

  /// Brings the deleted [link] back, with the nest box check deleted with
  /// it.
  Future<EntryFeature> _restore(EntryFeature link, Stamp s) async {
    final checkId = nestBoxCheckId(link.id);
    final check = await (db.select(
      db.nestBoxChecks,
    )..where((c) => c.id.equals(checkId))).getSingleOrNull();
    final row = await writer.update(
      db.entryFeatures,
      link.id,
      const EntryFeaturesCompanion(deletedAt: Value(null)),
      s,
    );
    if (check?.deletedAt case final at?
        when at.isAtSameMomentAs(link.deletedAt!)) {
      await writer.update(
        db.nestBoxChecks,
        checkId,
        const NestBoxChecksCompanion(deletedAt: Value(null)),
        s,
      );
    }
    return row!;
  }

  /// Deletes link [linkId]'s live nest box check, if it has one, with the
  /// link's stamp [s].
  Future<void> _deleteCheck(String linkId, Stamp s) =>
      writer.softDelete(db.nestBoxChecks, nestBoxCheckId(linkId), s);

  /// The ids of the features entry [entryId] is linked to, live links
  /// only, in the order they were linked.
  Future<List<String>> featureIdsFor(String entryId) async {
    final links =
        await (db.select(db.entryFeatures)
              ..where(
                (l) => l.logEntryId.equals(entryId) & l.deletedAt.isNull(),
              )
              ..orderBy([
                (l) => OrderingTerm.asc(l.createdAt),
                (l) => OrderingTerm.asc(l.id),
              ]))
            .get();
    return [for (final link in links) link.mapFeatureId];
  }

  /// The features entry [entryId] is linked to by live links, deleted
  /// features included (they show as "Feeder 4 (deleted)", Q110), in the
  /// order they were linked (S03-10 AC8, AC9), each with its live
  /// placements (S05-1 AC8). Emitted again when a link, one of the features
  /// or one of their placements changes.
  Stream<List<StoredMapFeature>> watchFeaturesForEntry(String entryId) {
    final query =
        db.select(db.entryFeatures).join([
            innerJoin(
              db.mapFeatures,
              db.mapFeatures.id.equalsExp(db.entryFeatures.mapFeatureId),
            ),
            livePlacementsJoin(db),
          ])
          ..where(
            db.entryFeatures.logEntryId.equals(entryId) &
                db.entryFeatures.deletedAt.isNull(),
          )
          ..orderBy([
            OrderingTerm.asc(db.entryFeatures.createdAt),
            OrderingTerm.asc(db.entryFeatures.id),
            ...livePlacementsOrder(db),
          ]);
    return query.watch().map((rows) => storedFeatures(db, rows));
  }

  /// Property [propertyId]'s live entries of practice [practiceKey] that
  /// name a map feature (S12-2), in no order; emitted again when an entry
  /// or a link changes.
  Stream<List<PlacedWork>> watchPlacedWork(
    String propertyId,
    String practiceKey,
  ) {
    final l = db.entryFeatures;
    final e = db.logEntries;
    final query =
        db.select(l).join([innerJoin(e, e.id.equalsExp(l.logEntryId))])..where(
          e.propertyId.equals(propertyId) &
              e.practiceKey.equals(practiceKey) &
              e.deletedAt.isNull() &
              l.deletedAt.isNull(),
        );
    return query.watch().map((rows) {
      final entries = <String, LogEntry>{};
      final places = <String, Set<String>>{};
      for (final row in rows) {
        final entry = row.readTable(e);
        entries[entry.id] = entry;
        (places[entry.id] ??= {}).add(row.readTable(l).mapFeatureId);
      }
      return [
        for (final entry in entries.values)
          PlacedWork(
            entryId: entry.id,
            date: entry.startDate,
            createdAt: entry.createdAt,
            featureIds: places[entry.id]!,
          ),
      ];
    });
  }

  /// The entries linked to feature [featureId] by live links, leaving out
  /// deleted entries: latest start date first, then latest `created_at`,
  /// then id (S03-10 AC2). Emitted again when an entry or a link changes.
  Stream<List<LogEntry>> watchEntriesForFeature(String featureId) {
    final query =
        db.select(db.logEntries).join([
            innerJoin(
              db.entryFeatures,
              db.entryFeatures.logEntryId.equalsExp(db.logEntries.id),
            ),
          ])
          ..where(
            db.entryFeatures.mapFeatureId.equals(featureId) &
                db.entryFeatures.deletedAt.isNull() &
                db.logEntries.deletedAt.isNull(),
          )
          ..orderBy([
            OrderingTerm.desc(db.logEntries.startDate),
            OrderingTerm.desc(db.logEntries.createdAt),
            OrderingTerm.desc(db.logEntries.id),
          ]);
    return query.watch().map(
      (rows) => [for (final row in rows) row.readTable(db.logEntries)],
    );
  }

  /// For each feature of property [propertyId], the years of the entries
  /// linked to it, by start date (S03-7 AC8, MAP-9's year filter). Deleted
  /// links and deleted entries are left out; an entry linked to two
  /// features gives its year to both. Emitted again when an entry or a link
  /// changes.
  Stream<Map<String, Set<int>>> watchEntryYearsByFeature(String propertyId) =>
      db
          .customSelect(
            'SELECT l.map_feature_id AS feature_id, '
            'CAST(substr(e.start_date, 1, 4) AS INTEGER) AS year '
            'FROM entry_features l '
            'JOIN log_entries e ON e.id = l.log_entry_id '
            'WHERE l.property_id = ? AND l.deleted_at IS NULL '
            'AND e.deleted_at IS NULL',
            variables: [Variable<String>(propertyId)],
            readsFrom: {db.entryFeatures, db.logEntries},
          )
          .watch()
          .map((rows) {
            final years = <String, Set<int>>{};
            for (final row in rows) {
              years
                  .putIfAbsent(row.read<String>('feature_id'), () => {})
                  .add(row.read<int>('year'));
            }
            return years;
          });
}
