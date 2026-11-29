import 'package:drift/drift.dart';

/// Columns every table has: a UUID v4 `id`, who created and last changed the
/// row and when (UTC), and `deleted_at` for soft deletes, so deletes can sync.
/// Rows are never hard-deleted.
mixin CommonColumns on Table {
  TextColumn get id => text()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get updatedBy => text()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
