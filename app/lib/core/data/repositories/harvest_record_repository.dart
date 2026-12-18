import 'package:drift/drift.dart';

import '../../domain/census/census_records.dart';
import '../../domain/census/harvest.dart' show LastHarvest;
import '../../domain/ids.dart';
import '../../domain/write_refusal.dart';
import '../census_fields.dart';
import '../census_mappers.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// Harvest records (S07-4; D57; census design 6.2 and 6.4): what a harvest
/// has beyond its entry, one row per entry, with the id derived from the
/// entry's (`harvestRecordId`). Every write runs the record's blocking
/// rules again (D11) and refuses with [WriteRefused] (D45), writing
/// nothing. Every change of a shared field is kept in `changes` (LOG-9).
class HarvestRecordRepository extends StampedRepository {
  HarvestRecordRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  Future<HarvestRecord?> _row(String id) => (db.select(
    db.harvestRecords,
  )..where((h) => h.id.equals(id))).getSingleOrNull();

  SimpleSelectStatement<$HarvestRecordsTable, HarvestRecord> _liveFor(
    String entryId,
  ) =>
      db.select(db.harvestRecords)
        ..where((h) => h.logEntryId.equals(entryId) & h.deletedAt.isNull());

  /// Harvest record [id], deleted or not, or null.
  Future<HarvestInfo?> getRecord(String id) async => (await _row(id))?.toInfo();

  /// Entry [entryId]'s live harvest record, or null.
  Future<HarvestInfo?> recordFor(String entryId) async =>
      (await _liveFor(entryId).get()).firstOrNull?.toInfo();

  /// [recordFor], emitted again whenever the entry's records change.
  Stream<HarvestInfo?> watchRecordFor(String entryId) =>
      _liveFor(entryId).watch().map((rows) => rows.firstOrNull?.toInfo());

  /// Property [propertyId]'s last harvest record (S07-11 AC2, AC3): the
  /// live record of a live entry made last (by its `created_at`, then its
  /// entry id), with its species and its entry's hunter; null with none.
  /// Emitted again when a record or an entry changes.
  Stream<LastHarvest?> watchLastHarvest(String propertyId) {
    final h = db.harvestRecords;
    final e = db.logEntries;
    final query =
        db.select(h).join([
            innerJoin(e, e.id.equalsExp(h.logEntryId) & e.deletedAt.isNull()),
          ])
          ..where(h.propertyId.equals(propertyId) & h.deletedAt.isNull())
          ..orderBy([OrderingTerm.desc(h.createdAt), OrderingTerm.desc(e.id)])
          ..limit(1);
    return query.watch().map((rows) {
      if (rows.isEmpty) return null;
      final row = rows.single;
      return (
        speciesKey: row.readTable(h).speciesKey,
        hunter: row.readTable(e).performedBy,
      );
    });
  }

  /// Writes entry [entryId]'s harvest record from [fields] (AC1, AC2),
  /// with the id derived from the entry's and the entry's `property_id`,
  /// and returns it. The entry is live, its activity is `census` and it
  /// has no survey ([entryForDetail]).
  ///
  /// When a row with that id already exists (another phone's), it is read
  /// and updated, never doubled: the fields [fields] sets are written over
  /// it (as an edit from empty values, D41), with its other measures kept,
  /// and a deleted one is brought back.
  ///
  /// Throws [WriteRefused]: `gone` without a live entry, `invalid` for a
  /// field out of shape or an entry that can't take a harvest record.
  Future<HarvestInfo> addForEntry(String entryId, HarvestFields fields) async {
    final s = await stamp();
    return db.transaction(() async {
      final entry = await entryForDetail(db, entryId, forSurvey: false);
      refuseInvalid(fields.errors());
      final id = harvestRecordId(entryId);
      final existing = await _row(id);
      if (existing == null) {
        final row = await writer.insert(
          db.harvestRecords,
          fields.values.copyWith(
            id: Value(id),
            propertyId: Value(entry.propertyId),
            logEntryId: Value(entryId),
          ),
          s,
        );
        return row.toInfo();
      }
      final empty = HarvestFields(speciesKey: existing.speciesKey);
      var changes = _changes(existing, empty, fields);
      if (existing.deletedAt != null) {
        changes = changes.copyWith(deletedAt: const Value(null));
      }
      return (await writer.update(db.harvestRecords, id, changes, s))!.toInfo();
    });
  }

  /// Saves harvest record [id]'s form (AC3, D41): only the fields whose
  /// value [now] changed from [opened] are written, the age and the weight
  /// each with its kind (design 6.2's merge groups), and the measures as
  /// the stored object with the changed keys set or removed (never a
  /// rebuilt one). Only the changed fields' blocking rules run. Returns
  /// the row as stored afterwards.
  ///
  /// Throws [WriteRefused] `gone` when the record is deleted or missing,
  /// `invalid` for a changed field out of shape. Nothing is written then.
  Future<HarvestInfo> update(
    String id, {
    required HarvestFields opened,
    required HarvestFields now,
  }) async {
    final s = await stamp();
    return db.transaction(() async {
      final row = await _row(id);
      if (row == null || row.deletedAt != null) {
        throw WriteRefused(WriteRefusalReason.gone, 'no live record $id');
      }
      final changes = _changes(row, opened, now);
      if (changes.toColumns(false).isEmpty) return row.toInfo();
      return (await writer.update(db.harvestRecords, id, changes, s))!.toInfo();
    });
  }

  /// The columns [now] changed from [opened], with the measures applied to
  /// [row]'s stored object; refuses a changed field out of shape. The
  /// rules run before the measures are encoded, so a measure that isn't a
  /// finite number is refused as `invalid` (S07-4 AC11, D07-2).
  HarvestRecordsCompanion _changes(
    HarvestRecord row,
    HarvestFields opened,
    HarvestFields now,
  ) {
    var changes = now.changesFrom(opened);
    final measures = now.measuresChangedFrom(opened);
    refuseInvalid(
      now.errors(),
      columns: {
        ...changes.toColumns(false).keys,
        if (measures.isNotEmpty) 'measurements',
      },
    );
    if (measures.isNotEmpty) {
      changes = changes.copyWith(
        measurements: Value(applyMeasureChanges(row.measurements, measures)),
      );
    }
    return changes;
  }

  /// Marks entry [entryId]'s live harvest record deleted at [at], the
  /// entry's own `deleted_at` (AC6, D3).
  Future<void> softDeleteForEntry(String entryId, DateTime at) async {
    final s = (at: at, by: (await stamp()).by);
    await db.transaction(() async {
      for (final row in await _liveFor(entryId).get()) {
        await writer.softDelete(db.harvestRecords, row.id, s);
      }
    });
  }

  /// Undoes the delete at [deletedAt] for entry [entryId] (AC6, D3):
  /// clears `deleted_at` on its harvest record when it has exactly that
  /// time.
  Future<void> restoreDeletedWith(String entryId, DateTime deletedAt) async {
    final s = await stamp();
    await db.transaction(() async {
      final rows =
          await (db.select(db.harvestRecords)..where(
                (h) =>
                    h.logEntryId.equals(entryId) &
                    h.deletedAt.equals(stampTime(deletedAt)),
              ))
              .get();
      for (final row in rows) {
        await writer.update(
          db.harvestRecords,
          row.id,
          const HarvestRecordsCompanion(deletedAt: Value(null)),
          s,
        );
      }
    });
  }
}
