import 'package:drift/drift.dart';

import '../../domain/reminder_rule.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// The fields of a chore reminder (SCH-6). Checked by
/// [ReminderRepository] before anything is written.
final class ReminderFields {
  ReminderFields({
    required this.propertyId,
    required this.ruleKind,
    required this.timeOfDay,
    this.ownerId,
    this.practiceKey,
    this.title,
    List<int> weekdays = const [],
    this.dayOfMonth,
    this.enabled = true,
  }) : weekdays = List.unmodifiable(weekdays);

  final String propertyId;

  /// The user who gets it; the current user when null (SCH-8, Q33).
  final String? ownerId;

  /// The planned practice it is for, and/or a title of its own.
  final String? practiceKey;
  final String? title;
  final ReminderRuleKind ruleKind;

  /// ISO weekdays (1 = Monday … 7 = Sunday), for weekly reminders.
  final List<int> weekdays;

  /// 1–31, for monthly reminders.
  final int? dayOfMonth;

  /// Minutes after midnight, 0–1439.
  final int timeOfDay;
  final bool enabled;

  /// Throws an [ArgumentError] unless these fields make a valid reminder.
  void check() {
    if ((practiceKey == null || practiceKey!.trim().isEmpty) &&
        (title == null || title!.trim().isEmpty)) {
      throw ArgumentError('A reminder needs a practice key or a title');
    }
    if (timeOfDay < 0 || timeOfDay > lastMinuteOfDay) {
      throw RangeError.range(timeOfDay, 0, lastMinuteOfDay, 'timeOfDay');
    }
    switch (ruleKind) {
      case ReminderRuleKind.weekly:
        if (weekdays.isEmpty) {
          throw ArgumentError.value(weekdays, 'weekdays', 'none chosen');
        }
        for (final day in weekdays) {
          if (day < DateTime.monday || day > DateTime.sunday) {
            throw RangeError.range(day, 1, 7, 'weekdays');
          }
        }
        if (weekdays.toSet().length != weekdays.length) {
          throw ArgumentError.value(weekdays, 'weekdays', 'repeats a day');
        }
        if (dayOfMonth != null) {
          throw ArgumentError.value(dayOfMonth, 'dayOfMonth', 'monthly only');
        }
      case ReminderRuleKind.monthly:
        final day = dayOfMonth;
        if (day == null || day < 1 || day > 31) {
          throw RangeError.range(day ?? 0, 1, 31, 'dayOfMonth');
        }
        if (weekdays.isNotEmpty) {
          throw ArgumentError.value(weekdays, 'weekdays', 'weekly only');
        }
    }
  }
}

/// Chore reminders (SCH-6, SCH-8). Used from Sprint 3.
class ReminderRepository extends StampedRepository {
  ReminderRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
  });

  /// Stores a new reminder and returns it. Throws an [ArgumentError] for
  /// invalid [fields] before anything is written.
  Future<Reminder> add(ReminderFields fields) async {
    fields.check();
    final s = await stamp();
    return db
        .into(db.reminders)
        .insertReturning(
          RemindersCompanion.insert(
            id: newId(),
            createdAt: s.at,
            createdBy: s.by,
            updatedAt: s.at,
            updatedBy: s.by,
            propertyId: fields.propertyId,
            ownerId: fields.ownerId ?? s.by,
            practiceKey: Value(fields.practiceKey),
            title: Value(fields.title),
            ruleKind: fields.ruleKind,
            weekdays: Value([...fields.weekdays]..sort()),
            dayOfMonth: Value(fields.dayOfMonth),
            timeOfDay: fields.timeOfDay,
            enabled: Value(fields.enabled),
          ),
        );
  }

  /// Replaces the fields of reminder [id] and returns it. Its property
  /// can't change, and a null `ownerId` keeps the owner.
  ///
  /// Throws an [ArgumentError] for invalid [fields] or another property, and
  /// a [StateError] when there is no such reminder; nothing is written then.
  Future<Reminder> update(String id, ReminderFields fields) async {
    fields.check();
    final s = await stamp();
    return db.transaction(() async {
      final row = await _live(id).getSingleOrNull();
      if (row == null) throw StateError('No reminder $id');
      if (row.propertyId != fields.propertyId) {
        throw ArgumentError.value(
          fields.propertyId,
          'fields.propertyId',
          "is not the reminder's property",
        );
      }
      final rows =
          await (db.update(
            db.reminders,
          )..where((r) => r.id.equals(id))).writeReturning(
            RemindersCompanion(
              updatedAt: Value(s.at),
              updatedBy: Value(s.by),
              ownerId: Value(fields.ownerId ?? row.ownerId),
              practiceKey: Value(fields.practiceKey),
              title: Value(fields.title),
              ruleKind: Value(fields.ruleKind),
              weekdays: Value([...fields.weekdays]..sort()),
              dayOfMonth: Value(fields.dayOfMonth),
              timeOfDay: Value(fields.timeOfDay),
              enabled: Value(fields.enabled),
            ),
          );
      return rows.single;
    });
  }

  /// Marks reminder [id] deleted. The row stays, for sync.
  Future<void> softDelete(String id) async {
    final s = await stamp();
    await (db.update(
      db.reminders,
    )..where((r) => r.id.equals(id) & r.deletedAt.isNull())).write(
      RemindersCompanion(
        updatedAt: Value(s.at),
        updatedBy: Value(s.by),
        deletedAt: Value(s.at),
      ),
    );
  }

  SimpleSelectStatement<$RemindersTable, Reminder> _live(String id) =>
      db.select(db.reminders)
        ..where((r) => r.id.equals(id) & r.deletedAt.isNull());

  /// [ownerId]'s reminders for the property that aren't deleted, oldest
  /// `createdAt` first.
  Stream<List<Reminder>> watchForProperty(String propertyId, String ownerId) =>
      (db.select(db.reminders)
            ..where(
              (r) =>
                  r.propertyId.equals(propertyId) &
                  r.ownerId.equals(ownerId) &
                  r.deletedAt.isNull(),
            )
            ..orderBy([
              (r) => OrderingTerm.asc(r.createdAt),
              (r) => OrderingTerm.asc(r.id),
            ]))
          .watch();
}
