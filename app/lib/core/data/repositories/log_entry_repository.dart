import 'package:drift/drift.dart';

import '../../domain/activity.dart';
import '../../domain/plan_rules.dart';
import '../../domain/practice_unit.dart';
import '../converters.dart';
import '../database.dart';
import '../mappers.dart';
import 'stamped_repository.dart';

/// The fields of a new log entry (LOG-2 subset).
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

/// Log entries: adding work and reading a year's entries.
class LogEntryRepository extends StampedRepository {
  LogEntryRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
  });

  /// Stores a new entry and returns it. Its `plan_version_id` is the
  /// property's version in effect on the start date, or null (PLN-9).
  Future<LogEntry> add(EntryFields fields) async {
    final s = await stamp();
    return db.transaction(() async {
      final versions =
          await (db.select(db.planVersions)..where(
                (v) =>
                    v.propertyId.equals(fields.propertyId) &
                    v.status.equalsValue(PlanVersionStatus.draft).not() &
                    v.deletedAt.isNull(),
              ))
              .get();
      final inEffect = versionInEffectOn([
        for (final v in versions) v.toInfo(),
      ], fields.startDate);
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
              planVersionId: Value(inEffect?.id),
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

  /// Marks entry [id] deleted. The row stays, for sync.
  Future<void> softDelete(String id) async {
    final s = await stamp();
    await (db.update(
      db.logEntries,
    )..where((e) => e.id.equals(id) & e.deletedAt.isNull())).write(
      LogEntriesCompanion(
        updatedAt: Value(s.at),
        updatedBy: Value(s.by),
        deletedAt: Value(s.at),
      ),
    );
  }
}
