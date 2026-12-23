import 'package:drift/drift.dart';

import '../../domain/activity.dart';
import '../../domain/details/entry_marks.dart';
import '../../domain/entry_validation.dart';
import '../../domain/map/logged_site.dart' show LoggedFix;
import '../../domain/number_input.dart';
import '../../domain/plan_rules.dart';
import '../../domain/practice_unit.dart';
import '../converters.dart';
import '../database.dart';
import '../mappers.dart';
import '../year_work.dart';
import 'map_feature_repository.dart';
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

  /// [entry]'s fields as stored, with [amount] in place of its own.
  EntryFields.of(LogEntry entry, {required this.amount})
    : propertyId = entry.propertyId,
      practiceKey = entry.practiceKey,
      activity = entry.activity,
      startDate = entry.startDate,
      endDate = entry.endDate,
      unit = entry.unit,
      description = entry.description,
      hours = entry.hours,
      costCents = entry.costCents,
      performedBy = entry.performedBy,
      notes = entry.notes;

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

  /// Runs the blocking rules of S02-7's table for an entry (NFR-15, D11):
  /// the dates (not after [today], a local calendar date; an end not before
  /// the start and in the same year), the amount, hours and cost, the text
  /// lengths, and for unplanned work "What was done" and a unit with an
  /// amount. Advice, such as a practice outside the plan's years, is never
  /// checked here.
  ///
  /// With [changed] (an update, S03-31 AC9: the columns whose value
  /// differs from the stored row, `RowWriter.changedColumns`), only the
  /// rules that read a changed column run ([ruleColumns]); the start and
  /// end date are one group. With none, every rule runs.
  ///
  /// Throws an [ArgumentError] naming the first failure, with the form's
  /// message.
  void validate({required DateTime today, Set<String>? changed}) {
    final result = validateEntry(
      EntryInput(
        startDate: startDate,
        endDate: endDate,
        isUnplanned: practiceKey == null,
        unit: unit,
        amount: numberText(amount),
        hours: numberText(hours),
        cost: costText(costCents),
        performedBy: performedBy ?? '',
        notes: notes ?? '',
        whatWasDone: description ?? '',
      ),
      today: today,
    );
    for (final MapEntry(key: field, value: message) in result.errors.entries) {
      if (changed != null && !ruleColumns[field]!.any(changed.contains)) {
        continue;
      }
      throw ArgumentError.value(_valueOf(field), field.name, message);
    }
  }

  /// The `log_entries` columns each field's rules read (S03-31 AC9). The
  /// dates are one group; "What was done" and the unit are required only
  /// for unplanned work, so they read the practice key too.
  static const ruleColumns = {
    EntryField.startDate: ['start_date', 'end_date'],
    EntryField.endDate: ['start_date', 'end_date'],
    EntryField.amount: ['amount'],
    EntryField.unit: ['amount', 'unit', 'practice_key'],
    EntryField.hours: ['hours'],
    EntryField.cost: ['cost_cents'],
    EntryField.performedBy: ['performed_by'],
    EntryField.whatWasDone: ['description', 'practice_key'],
    EntryField.notes: ['notes'],
  };

  Object? _valueOf(EntryField field) => switch (field) {
    EntryField.startDate => startDate,
    EntryField.endDate => endDate,
    EntryField.amount => amount,
    EntryField.unit => unit,
    EntryField.hours => hours,
    EntryField.cost => costCents,
    EntryField.performedBy => performedBy,
    EntryField.whatWasDone => description,
    EntryField.notes => notes,
  };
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
    super.changeSink,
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
  ///
  /// Throws an [ArgumentError] when [fields] breaks a blocking rule
  /// ([EntryFields.validate], today being the clock's local date); nothing
  /// is written then.
  Future<LogEntry> add(EntryFields fields) => addLogged(fields, null);

  /// [add], storing where the phone was when the entry was saved: the
  /// three `logged_…` columns together, as the phone reported them
  /// ([loggedPosition]; none when null) (S03-19 AC2, AC5; set once, M10).
  /// Only adding writes them: [update] and [EntryFields] can't.
  Future<LogEntry> addLogged(
    EntryFields fields,
    LoggedFix? loggedPosition,
  ) async {
    fields.validate(today: today());
    final s = await stamp();
    return db.transaction(() async {
      final versionId = await _versionIdOn(fields.propertyId, fields.startDate);
      return writer.insert(
        db.logEntries,
        _fieldValues(fields).copyWith(
          propertyId: Value(fields.propertyId),
          planVersionId: Value(versionId),
          loggedLatitude: Value(loggedPosition?.latitude),
          loggedLongitude: Value(loggedPosition?.longitude),
          loggedAccuracyM: Value(loggedPosition?.accuracyMeters),
        ),
        s,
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

  /// [watchForYear] with the places of the entries whose amount is their
  /// places (S13-1). Emits again whenever an entry, what it says of its
  /// amount, its places or where they are on the map changes.
  Stream<YearWork> watchYearWork(String propertyId, int year) =>
      _yearWork(propertyId, year).watch().asyncMap(_readYearWork);

  /// [watchYearWork], read once.
  Future<YearWork> getYearWork(String propertyId, int year) async =>
      _readYearWork(await _yearWork(propertyId, year).get());

  /// The year's entries, each with its places' ids when it is marked. The
  /// features are joined only so that a change to them is noticed:
  /// [_readYearWork] reads each once, however many entries name it.
  JoinedSelectStatement<HasResultSet, dynamic> _yearWork(
    String propertyId,
    int year,
  ) {
    final mark = db.entryDetails;
    final link = db.entryFeatures;
    return _forYear(propertyId, year).join([
      leftOuterJoin(
        mark,
        mark.logEntryId.equalsExp(db.logEntries.id) &
            mark.detailKey.equals(amountFromKey) &
            mark.value.equals(amountFromPlaces) &
            mark.deletedAt.isNull(),
      ),
      leftOuterJoin(
        link,
        link.logEntryId.equalsExp(mark.logEntryId) & link.deletedAt.isNull(),
      ),
      leftOuterJoin(
        db.mapFeatures,
        db.mapFeatures.id.equalsExp(link.mapFeatureId),
        useColumns: false,
      ),
      leftOuterJoin(
        db.mapFeaturePlacements,
        db.mapFeaturePlacements.mapFeatureId.equalsExp(db.mapFeatures.id),
        useColumns: false,
      ),
    ]);
  }

  Future<YearWork> _readYearWork(List<TypedResult> rows) async {
    final entries = <String, LogEntry>{};
    final placeIds = <String, Set<String>>{};
    for (final row in rows) {
      final entry = row.readTable(db.logEntries);
      entries.putIfAbsent(entry.id, () => entry);
      if (row.readTableOrNull(db.entryDetails) == null) continue;
      final ids = placeIds[entry.id] ??= {};
      final link = row.readTableOrNull(db.entryFeatures);
      if (link != null) ids.add(link.mapFeatureId);
    }
    final wanted = {for (final ids in placeIds.values) ...ids};
    final features = wanted.isEmpty
        ? const <StoredMapFeature>[]
        : storedFeatures(
            db,
            await (db.select(db.mapFeatures).join([livePlacementsJoin(db)])
                  ..where(db.mapFeatures.id.isIn(wanted))
                  ..orderBy(livePlacementsOrder(db)))
                .get(),
          );
    final byId = {for (final feature in features) feature.id: feature};
    return (
      entries: entries.values.toList(),
      places: {
        for (final MapEntry(key: id, value: ids) in placeIds.entries)
          id: [for (final placeId in ids) ?byId[placeId]],
      },
    );
  }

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

  /// The editable columns of [fields], for an insert or an update. The
  /// property and the plan version are set by the caller.
  static LogEntriesCompanion _fieldValues(EntryFields fields) =>
      LogEntriesCompanion(
        practiceKey: Value(fields.practiceKey),
        activity: Value(fields.activity),
        startDate: Value(fields.startDate),
        endDate: Value(fields.endDate),
        amount: Value(fields.amount),
        unit: Value(fields.unit),
        description: Value(fields.description),
        hours: Value(fields.hours),
        costCents: Value(fields.costCents),
        performedBy: Value(fields.performedBy),
        notes: Value(fields.notes),
      );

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
  /// Only the blocking rules that read a field whose value differs from the
  /// stored row run (S03-31 AC9, [EntryFields.validate]), so a stored value
  /// that breaks a rule, such as a start date after today, never stops a
  /// change to another field.
  ///
  /// Throws an [ArgumentError] when a changed field breaks a blocking rule
  /// or [fields] names another property, and a [StateError] when there is
  /// no such entry or it is deleted. Nothing is written then.
  Future<LogEntry> update(String id, EntryFields fields) async {
    final localToday = today();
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
      final values = _fieldValues(fields);
      final changed = await writer.changedColumns(db.logEntries, id, values);
      fields.validate(today: localToday, changed: changed!);
      final versionId = await _versionIdOn(fields.propertyId, fields.startDate);
      final updated = await writer.update(
        db.logEntries,
        id,
        values.copyWith(planVersionId: Value(versionId)),
        s,
      );
      return updated!;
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
      final deleted = await writer.softDelete(db.logEntries, id, s);
      return deleted == null
          ? null
          : EntryDeletion(entryId: id, deletedAt: s.at);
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
      await writer.update(
        db.logEntries,
        deletion.entryId,
        LogEntriesCompanion(
          deletedAt: const Value(null),
          planVersionId: Value(versionId),
        ),
        s,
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
          await writer.setDerived(
            db.logEntries,
            entry.id,
            LogEntriesCompanion(planVersionId: Value(versionId)),
          );
          moved++;
        }
        return moved;
      });
}
