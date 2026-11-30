import 'package:drift/drift.dart';

import 'common.dart';

/// Who changed which field of which row, and when (LOG-9, USR-6; the
/// requirements' Change entity, Q28). Append-only: rows are never updated
/// or deleted. `created_at` and `created_by` are the when and who.
@DataClassName('ChangeRecord')
@TableIndex(name: 'changes_table_row', columns: {#changedTable, #changedRowId})
class Changes extends Table with CommonColumns {
  /// The changed row's table, e.g. `log_entries`. (`tableName` is taken by
  /// drift's `Table`.)
  TextColumn get changedTable => text().named('table_name')();

  /// The changed row's id.
  TextColumn get changedRowId => text().named('row_id')();

  /// The changed column, in snake_case, e.g. `amount`.
  TextColumn get field => text()();

  /// The values as JSON text (numbers, strings, `"YYYY-MM-DD"` dates,
  /// ISO-8601 UTC timestamps with milliseconds); SQL NULL for null.
  TextColumn get oldValue => text().nullable()();
  TextColumn get newValue => text().nullable()();
}
