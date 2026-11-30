import 'package:drift/drift.dart';

import '../../domain/activity.dart';
import '../../domain/plan_rules.dart';
import '../../domain/practice_unit.dart';
import '../converters.dart';
import '../database.dart';
import '../mappers.dart';
import 'change_recorder.dart';
import 'stamped_repository.dart';

/// The fields of a log entry (LOG-2 subset), for adding or updating one.
final class EntryFields {
  EntryFields({
    required this.propertyId,
    required this.activity,
    required this.startDate,
    DateTime? endDate,
    this.practiceKey,
    this.amount,
    this.unit,
    this.description,
    this.hours,
    this.costCents,
    this.performedBy,
    this.notes,
  }) : endDate = endDate ?? startDate;

  final String propertyId;

  /// The planned practice's key; null for unplanned work.
  final String? practiceKey;
  final Activity activity;

  /// Date-only values (`DateTime.utc(y, m, d)`), in one calendar year (Q4).
  final DateTime startDate;
  final DateTime endDate;
  final double? amount;
  final PracticeUnit? unit;

  /// "What was done", for unplanned work.
  final String? description;
  final double? hours;
  final int? costCents;
  final String? performedBy;
  final String? notes;
}

/// Which delete [LogEntryRepository.softDelete] made, for undoing it with
/// [LogEntryRepository.restore] (D3).
final class EntryDeletion {
  const EntryDeletion({required this.entryId, required this.deletedAt});

  final String entryId;

  /// The delete's timestamp, set as the entry's `deleted_at`.
  final DateTime deletedAt;
}

/// The `changes` table name of log entries.
const logEntriesTable = 'log_entries';

/// Log entries: adding, editing and deleting work, and reading a year's
/// entries. Edits and deletes are recorded in `changes` (LOG-9).
class LogEntryRepository extends StampedRepository {
  LogEntryRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
  });

  /// The id of the property's saved version in effect on [date], or null
  /// (PLN-9).
  Future<String?> _versionIdOn(String propertyId, DateTime date) async {
    final versions =
        await (db.select(db.planVersions)..where(
              (v) =>
                  v.propertyId.equals(propertyId) &
                  v.status.equalsValue(PlanVersionStatus.draft).not() &
                  v.deletedAt.isNull(),
            ))
            .get();
    return versionInEffectOn([for (final v in versions) v.toInfo()], date)?.id;
  }

  /// Stores a new entry and returns it. Its `plan_version_id` is the
  /// property's version in effect on the start date, or null (PLN-9).
  /// Creating writes no `changes` rows: `created_*` records it.
  Future<LogEntry> add(EntryFields fields) async {
    final s = await stamp();
    return db.transaction(() async {
      final versionId = await _versionIdOn(fields.propertyId, fields.startDate);
      return db
          .into(db.logEntries)
          .insertReturning(
            LogEntriesCompanion.insert(
              id: newId(),
              createdAt: s.at,
              createdBy: s.by,
              updatedAt: s.at,
              updatedBy: s.by,
              propertyId: fields.propertyId,
              practiceKey: Value(fields.practiceKey),
              activity: fields.activity,
              planVersionId: Value(versionId),
              startDate: fields.startDate,
              endDate: fields.endDate,
              amount: Value(fields.amount),
              unit: Value(fields.unit),
              description: Value(fields.description),
              hours: Value(fields.hours),
              costCents: Value(fields.costCents),
              performedBy: Value(fields.performedBy),
              notes: Value(fields.notes),
            ),
          );
    });
  }

  /// The property's entries that start in [year], newest start date first,
  /// then newest `createdAt` first. Emits again whenever they change. Uses
  /// the (`property_id`, `start_date`) index (NFR-3).
  Stream<List<LogEntry>> watchForYear(String propertyId, int year) =>
      _forYear(propertyId, year).watch();

  /// The property's entries that start in [year], in [watchForYear] order.
  Future<List<LogEntry>> getForYear(String propertyId, int year) =>
      _forYear(propertyId, year).get();

  SimpleSelectStatement<$LogEntriesTable, LogEntry> _forYear(
    String propertyId,
    int year,
  ) => db.select(db.logEntries)
    ..where(
      (e) =>
          e.propertyId.equals(propertyId) &
          e.startDate.isBetweenValues(
            DateOnlyConverter.format(DateTime.utc(year)),
            DateOnlyConverter.format(DateTime.utc(year, 12, 31)),
          ) &
          e.deletedAt.isNull(),
    )
    ..orderBy([
      (e) => OrderingTerm.desc(e.startDate),
      (e) => OrderingTerm.desc(e.createdAt),
      (e) => OrderingTerm.desc(e.id),
    ]);

  /// The keys of the practices the property has entries for, by their
  /// newest entry's `createdAt`, newest first (S01-11 AC2's "Recent").
  /// Unplanned and deleted entries are left out. Emits again whenever the
  /// entries change.
  Stream<List<String>> watchRecentPracticeKeys(String propertyId) =>
      _recentPracticeKeys(propertyId).watch();

  /// The keys of [watchRecentPracticeKeys], read once.
  Future<List<String>> getRecentPracticeKeys(String propertyId) =>
      _recentPracticeKeys(propertyId).get();

  Selectable<String> _recentPracticeKeys(String propertyId) {
    final e = db.logEntries;
    // Timestamps are stored as text of one shape (see `stampTime`), so the
    // text maximum is the newest.
    final newest = e.createdAt.max();
    final query = db.selectOnly(e)
      ..addColumns([e.practiceKey, newest])
      ..where(
        e.propertyId.equals(propertyId) &
            e.practiceKey.isNotNull() &
            e.deletedAt.isNull(),
      )
      ..groupBy([e.practiceKey])
      ..orderBy([OrderingTerm.desc(newest), OrderingTerm.asc(e.practiceKey)]);
    return query.map((row) => row.read(e.practiceKey)!);
  }

  SimpleSelectStatement<$LogEntriesTable, LogEntry> _live(String id) =>
      db.select(db.logEntries)
        ..where((e) => e.id.equals(id) & e.deletedAt.isNull());

  /// The entry [id], or null when there is none or it is deleted.
  Future<LogEntry?> getEntry(String id) => _live(id).getSingleOrNull();

  /// The entry [id], emitted again whenever it changes; null once deleted.
  Stream<LogEntry?> watchEntry(String id) => _live(id).watchSingleOrNull();

  /// The values of [entry]'s editable columns, by column name, as the
  /// `changes` table compares and stores them.
  static Map<String, Object?> _values({
    required String? practiceKey,
    required Activity activity,
    required String? planVersionId,
    required DateTime startDate,
    required DateTime endDate,
    required double? amount,
    required PracticeUnit? unit,
    required String? description,
    required double? hours,
    required int? costCents,
    required String? performedBy,
    required String? notes,
  }) => {
    'practice_key': practiceKey,
    'activity': activity,
    'plan_version_id': planVersionId,
    'start_date': DateOnlyConverter.format(startDate),
    'end_date': DateOnlyConverter.format(endDate),
    'amount': amount,
    'unit': unit,
    'description': description,
    'hours': hours,
    'cost_cents': costCents,
    'performed_by': performedBy,
    'notes': notes,
  };

  /// Replaces the fields of entry [id] and returns it (LOG-9). Each field
  /// the user changed gets a `changes` row, written in the same
  /// transaction, and the row is stamped. When nothing differs, nothing is
  /// written.
  ///
  /// Its `plan_version_id` is worked out again from the start date (PLN-9).
  /// It is derived (D7, S02-12 AC17), so it gets no `changes` row and
  /// doesn't count as a change: when only it differs, it is corrected
  /// without stamping the row.
  ///
  /// Throws an [ArgumentError] when [fields] names another property, and a
  /// [StateError] when there is no such entry or it is deleted.
  Future<LogEntry> update(String id, EntryFields fields) async {
    final s = await stamp();
    return db.transaction(() async {
      final row = await getEntry(id);
      if (row == null) throw StateError('No entry $id');
      if (row.propertyId != fields.propertyId) {
        throw ArgumentError.value(
          fields.propertyId,
          'fields.propertyId',
          "is not the entry's property",
        );
      }
      final versionId = await _versionIdOn(fields.propertyId, fields.startDate);
      final changed = changedFields(
        _values(
          practiceKey: row.practiceKey,
          activity: row.activity,
          planVersionId: row.planVersionId,
          startDate: row.startDate,
          endDate: row.endDate,
          amount: row.amount,
          unit: row.unit,
          description: row.description,
          hours: row.hours,
          costCents: row.costCents,
          performedBy: row.performedBy,
          notes: row.notes,
        ),
        _values(
          practiceKey: fields.practiceKey,
          activity: fields.activity,
          planVersionId: versionId,
          startDate: fields.startDate,
          endDate: fields.endDate,
          amount: fields.amount,
          unit: fields.unit,
          description: fields.description,
          hours: fields.hours,
          costCents: fields.costCents,
          performedBy: fields.performedBy,
          notes: fields.notes,
        ),
      );
      // Derived (D7): written, but never recorded or stamped on its own.
      changed.remove('plan_version_id');
      if (changed.isEmpty) {
        if (versionId == row.planVersionId) return row;
        final corrected =
            await (db.update(
              db.logEntries,
            )..where((e) => e.id.equals(id))).writeReturning(
              LogEntriesCompanion(planVersionId: Value(versionId)),
            );
        return corrected.single;
      }
      final rows =
          await (db.update(
            db.logEntries,
          )..where((e) => e.id.equals(id))).writeReturning(
            LogEntriesCompanion(
              updatedAt: Value(s.at),
              updatedBy: Value(s.by),
              practiceKey: Value(fields.practiceKey),
              activity: Value(fields.activity),
              planVersionId: Value(versionId),
              startDate: Value(fields.startDate),
              endDate: Value(fields.endDate),
              amount: Value(fields.amount),
              unit: Value(fields.unit),
              description: Value(fields.description),
              hours: Value(fields.hours),
              costCents: Value(fields.costCents),
              performedBy: Value(fields.performedBy),
              notes: Value(fields.notes),
            ),
          );
      await ChangeRecorder(db)
          .record(table: logEntriesTable, rowId: id, fields: changed, stamp: s);
      return rows.single;
    });
  }

  /// Marks entry [id] deleted, and records it in `changes` (field
  /// `deleted_at`). The row stays, for sync. An entry that is already
  /// deleted, or doesn't exist, is left alone, and null is returned.
  ///
  /// Returns which delete it made, so [restore] can undo that one (D3).
  Future<EntryDeletion?> softDelete(String id) async {
    final s = await stamp();
    return db.transaction(() async {
      final row = await getEntry(id);
      if (row == null) return null;
      await (db.update(db.logEntries)..where((e) => e.id.equals(id))).write(
        LogEntriesCompanion(
          updatedAt: Value(s.at),
          updatedBy: Value(s.by),
          deletedAt: Value(s.at),
        ),
      );
      await ChangeRecorder(db).record(
        table: logEntriesTable,
        rowId: id,
        fields: {'deleted_at': (before: null, after: s.at)},
        stamp: s,
      );
      return EntryDeletion(entryId: id, deletedAt: s.at);
    });
  }

  /// Undoes [deletion] (S02-14, "Undo" after "Entry deleted"): clears
  /// `deleted_at` on the entry that still has the delete's timestamp (D3).
  ///
  /// A restore is the user's own action, so it is stamped like an edit:
  /// `updatedAt` is now and `updatedBy` the current user. It never moves
  /// `updatedAt` back, so a merge that compares it (D2, D5) lets the
  /// restore win over the delete on another phone. It is recorded in
  /// `changes` (field `deleted_at`, back to SQL NULL), beside the delete.
  ///
  /// Returns false, writing nothing, when the entry isn't deleted by that
  /// delete any more (already restored, or deleted again since).
  Future<bool> restore(EntryDeletion deletion) async {
    final s = await stamp();
    return db.transaction(() async {
      final row =
          await (db.select(db.logEntries)..where(
                (e) =>
                    e.id.equals(deletion.entryId) &
                    e.deletedAt.equals(deletion.deletedAt),
              ))
              .getSingleOrNull();
      if (row == null) return false;
      // A version saved while it was deleted may have moved its date to
      // another version (PLN-9): worked out again in the same update.
      // Derived (D7), so it is neither recorded nor stamped on its own.
      final versionId = await _versionIdOn(row.propertyId, row.startDate);
      await (db.update(
        db.logEntries,
      )..where((e) => e.id.equals(deletion.entryId))).write(
        LogEntriesCompanion(
          updatedAt: Value(s.at),
          updatedBy: Value(s.by),
          deletedAt: const Value(null),
          planVersionId: Value(versionId),
        ),
      );
      await ChangeRecorder(db).record(
        table: logEntriesTable,
        rowId: deletion.entryId,
        fields: {'deleted_at': (before: deletion.deletedAt, after: null)},
        stamp: s,
      );
      return true;
    });
  }

  /// Points each of the property's entries at the version in effect on its
  /// start date (PLN-9), after the versions' effective dates changed
  /// (S02-12 AC8), in one transaction. `plan_version_id` is derived (D7):
  /// nobody edited the entries, so they aren't stamped and no `changes` rows
  /// are written (O7). Only entries whose version differs are written, so a
  /// second run changes nothing. Deleted entries are left alone. Returns how
  /// many entries moved.
  Future<int> reassignEntryVersions(String propertyId) =>
      db.transaction(() async {
        final versions =
            await (db.select(db.planVersions)..where(
                  (v) =>
                      v.propertyId.equals(propertyId) &
                      v.status.equalsValue(PlanVersionStatus.draft).not() &
                      v.deletedAt.isNull(),
                ))
                .get();
        final infos = [for (final v in versions) v.toInfo()];
        final entries =
            await (db.select(db.logEntries)..where(
                  (e) => e.propertyId.equals(propertyId) & e.deletedAt.isNull(),
                ))
                .get();
        var moved = 0;
        for (final entry in entries) {
          final versionId = versionInEffectOn(infos, entry.startDate)?.id;
          if (versionId == entry.planVersionId) continue;
          await (db.update(db.logEntries)..where((e) => e.id.equals(entry.id)))
              .write(LogEntriesCompanion(planVersionId: Value(versionId)));
          moved++;
        }
        return moved;
      });
}
