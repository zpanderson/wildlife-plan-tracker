import 'package:drift/drift.dart';

import '../../domain/reminder_rule.dart';
import '../../domain/reminders/chore_form.dart';
import '../../domain/text_input.dart';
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

  /// Throws an [ArgumentError] unless these fields make a valid reminder
  /// (S02-5 AC9; NFR-15, D11). [ReminderRepository] calls it before it
  /// writes.
  ///
  /// With [changed] (an update, S03-31 AC9: the columns whose value
  /// differs from the stored row, `RowWriter.changedColumns`), only the
  /// rules that read a changed column run ([ruleColumns]); with none, every
  /// rule runs.
  void validate({Set<String>? changed}) {
    bool runs(List<String> columns) =>
        changed == null || columns.any(changed.contains);
    if (runs(ruleColumns.subject) &&
        (practiceKey == null || practiceKey!.trim().isEmpty) &&
        (title == null || title!.trim().isEmpty)) {
      throw ArgumentError('A reminder needs a practice key or a title');
    }
    // The editor's Name rule (S03-4 AC8), run here too (D11).
    final name = title;
    if (runs(ruleColumns.subject) && name != null) {
      final tooLong = maxLengthError(name, maxChoreNameLength);
      if (tooLong != null) throw ArgumentError.value(name, 'title', tooLong);
    }
    if (runs(ruleColumns.time) &&
        (timeOfDay < 0 || timeOfDay > lastMinuteOfDay)) {
      throw RangeError.range(timeOfDay, 0, lastMinuteOfDay, 'timeOfDay');
    }
    if (!runs(ruleColumns.rule)) return;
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

  /// The `reminders` columns each group of [validate]'s rules reads (S03-31
  /// AC9): what it is for, its time, and its rule (the kind with its
  /// weekdays or day of the month).
  static const ruleColumns = (
    subject: ['practice_key', 'title'],
    time: ['time_of_day'],
    rule: ['rule_kind', 'weekdays', 'day_of_month'],
  );
}

/// Chore reminders (SCH-6, SCH-8). Used from Sprint 3.
class ReminderRepository extends StampedRepository {
  ReminderRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  /// Stores a new reminder and returns it. Throws an [ArgumentError] for
  /// invalid [fields] before anything is written.
  Future<Reminder> add(ReminderFields fields) async {
    fields.validate();
    final s = await stamp();
    return writer.insert(
      db.reminders,
      _values(
        fields,
        ownerId: fields.ownerId ?? s.by,
      ).copyWith(propertyId: Value(fields.propertyId)),
      s,
    );
  }

  /// Replaces the fields of reminder [id] and returns it. Its property
  /// can't change, and a null `ownerId` keeps the owner.
  ///
  /// Only the rules that read a field whose value differs from the stored
  /// row run (S03-31 AC9, [ReminderFields.validate]).
  ///
  /// Throws an [ArgumentError] when a changed field is invalid or [fields]
  /// names another property, and a [StateError] when there is no such
  /// reminder; nothing is written then.
  Future<Reminder> update(String id, ReminderFields fields) async {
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
      final values = _values(fields, ownerId: fields.ownerId ?? row.ownerId);
      final changed = await writer.changedColumns(db.reminders, id, values);
      fields.validate(changed: changed!);
      final updated = await writer.update(db.reminders, id, values, s);
      return updated!;
    });
  }

  /// Marks reminder [id] deleted. The row stays, for sync.
  Future<void> softDelete(String id) async {
    final s = await stamp();
    await writer.softDelete(db.reminders, id, s);
  }

  /// The columns [fields] sets, with the owner [ownerId]. Weekdays are
  /// stored in order.
  static RemindersCompanion _values(
    ReminderFields fields, {
    required String ownerId,
  }) => RemindersCompanion(
    ownerId: Value(ownerId),
    practiceKey: Value(fields.practiceKey),
    title: Value(fields.title),
    ruleKind: Value(fields.ruleKind),
    weekdays: Value([...fields.weekdays]..sort()),
    dayOfMonth: Value(fields.dayOfMonth),
    timeOfDay: Value(fields.timeOfDay),
    enabled: Value(fields.enabled),
  );

  SimpleSelectStatement<$RemindersTable, Reminder> _live(String id) =>
      db.select(db.reminders)
        ..where((r) => r.id.equals(id) & r.deletedAt.isNull());

  /// [ownerId]'s reminders for the property that aren't deleted, oldest
  /// `createdAt` first.
  Stream<List<Reminder>> watchForProperty(String propertyId, String ownerId) =>
      _forProperty(propertyId, ownerId).watch();

  /// [watchForProperty]'s rows, read once (S03-5's reminder sync).
  Future<List<Reminder>> getForProperty(String propertyId, String ownerId) =>
      _forProperty(propertyId, ownerId).get();

  SimpleSelectStatement<$RemindersTable, Reminder> _forProperty(
    String propertyId,
    String ownerId,
  ) => db.select(db.reminders)
    ..where(
      (r) =>
          r.propertyId.equals(propertyId) &
          r.ownerId.equals(ownerId) &
          r.deletedAt.isNull(),
    )
    ..orderBy([
      (r) => OrderingTerm.asc(r.createdAt),
      (r) => OrderingTerm.asc(r.id),
    ]);
}
