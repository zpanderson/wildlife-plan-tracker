import 'stamp.dart';
import 'table_registry.dart';

/// What a write did to a row.
enum RowChangeKind {
  /// A new row.
  insert,

  /// Shared columns of an existing row changed, including a restore that
  /// clears `deleted_at`.
  update,

  /// The row was soft-deleted: `deleted_at` was set.
  delete,
}

/// One write to one shared row, as [RowWriter] reports it to a [ChangeSink]
/// (S03-21 AC2).
///
/// [before] and [after] hold only the shared columns that changed (for an
/// insert, every shared column it set), by SQL column name, as SQL values:
/// dates as `YYYY-MM-DD` text, enums by name, lists as JSON text, timestamps
/// as UTC [DateTime]s. Derived, local and set-once columns, and the stamp
/// columns `updated_at` and `updated_by`, are never in them (D7).
final class RowChange {
  RowChange({
    required this.table,
    required this.kind,
    required this.rowId,
    required this.propertyId,
    required Map<String, Object?> before,
    required Map<String, Object?> after,
    required this.stamp,
  }) : before = Map.unmodifiable(before),
       after = Map.unmodifiable(after);

  /// The table's registry entry.
  final TableSpec table;
  final RowChangeKind kind;
  final String rowId;

  /// The property the row belongs to (D14), found through the registry's
  /// [TableSpec.property]; null only when the row's parent is missing.
  final String? propertyId;
  final Map<String, Object?> before;
  final Map<String, Object?> after;

  /// When and by whom: the row's new `updated_at` and `updated_by`.
  final Stamp stamp;

  /// The changed columns, in table order.
  Iterable<String> get fields => after.keys;

  @override
  String toString() =>
      'RowChange(${table.name} $rowId, ${kind.name}, $before -> $after)';
}

/// Where [RowWriter] reports every change to a shared row, inside the
/// transaction that writes it: if the sink throws, the write is rolled back.
///
/// The default sink, `ChangeRecorder`, keeps the history of the tables whose
/// registry entry has `history` on (LOG-9). The sync pass adds its own sink;
/// no wire format is decided here. The device id (S03-22) reaches a sink
/// when it is made, not through [RowChange]: S03-7 adds `changes.device_id`.
abstract interface class ChangeSink {
  /// Called once per changed row, in the write's transaction.
  Future<void> rowChanged(RowChange change);
}
