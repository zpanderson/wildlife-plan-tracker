import 'dart:convert';

import 'package:drift/drift.dart';

import '../database.dart';
import 'stamped_repository.dart';

/// A field's value before and after a change, in the form [changeValue]
/// takes.
typedef FieldChange = ({Object? before, Object? after});

/// A value as the `changes` table keeps it: JSON text, or null for SQL
/// NULL (Q28).
///
/// - numbers as JSON numbers (`12.5`, `15.0`);
/// - strings as JSON strings; pass date-only values already formatted as
///   `YYYY-MM-DD`, so they are stored as `"2026-07-15"`;
/// - timestamps ([DateTime]) as ISO-8601 UTC strings with milliseconds;
/// - enums by name; lists as JSON lists.
String? changeValue(Object? value) => switch (value) {
  null => null,
  DateTime() => jsonEncode(stampTime(value).toIso8601String()),
  Enum() => jsonEncode(value.name),
  _ => jsonEncode(value),
};

/// The fields of [after] whose value differs from [before]'s, in
/// [after]'s order.
Map<String, FieldChange> changedFields(
  Map<String, Object?> before,
  Map<String, Object?> after,
) => {
  for (final MapEntry(:key, :value) in after.entries)
    if (before[key] != value) key: (before: before[key], after: value),
};

/// Writes the history of changes to rows (LOG-9, USR-6), shared by the
/// repositories. The table is append-only: this class only inserts, and no
/// code updates or deletes a `changes` row.
class ChangeRecorder {
  const ChangeRecorder(this.db);

  final AppDatabase db;

  /// Adds one `changes` row per entry of [fields] for row [rowId] of
  /// [table], stamped with [stamp] as its `created_*` and `updated_*`. Call
  /// it inside the transaction that changes the row.
  Future<void> record({
    required String table,
    required String rowId,
    required Map<String, FieldChange> fields,
    required Stamp stamp,
  }) async {
    for (final MapEntry(key: field, value: change) in fields.entries) {
      await db
          .into(db.changes)
          .insert(
            ChangesCompanion.insert(
              id: newId(),
              createdAt: stamp.at,
              createdBy: stamp.by,
              updatedAt: stamp.at,
              updatedBy: stamp.by,
              changedTable: table,
              changedRowId: rowId,
              field: field,
              oldValue: Value(changeValue(change.before)),
              newValue: Value(changeValue(change.after)),
            ),
          );
    }
  }

  /// The changes recorded for row [rowId] of [table], oldest first.
  Future<List<ChangeRecord>> changesFor(String table, String rowId) =>
      (db.select(db.changes)
            ..where(
              (c) =>
                  c.changedTable.equals(table) & c.changedRowId.equals(rowId),
            )
            ..orderBy([
              (c) => OrderingTerm.asc(c.createdAt),
              (c) => OrderingTerm.asc(c.id),
            ]))
          .get();
}
