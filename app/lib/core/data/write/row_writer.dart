import 'package:drift/drift.dart';

import 'change_sink.dart';
import 'stamp.dart';
import 'table_registry.dart';

/// The one write path for shared tables (S03-21, D5; foundations review
/// F1). Every insert, update and soft delete of a shared row goes through
/// it, so stamping, comparing and reporting happen in one place, and sync,
/// roles and history attach here.
///
/// - It stamps the common columns: `id` (unless given), `created_*` and
///   `updated_*` on an insert, and `updated_*` on an update that changes a
///   shared column. Times are cut with [stampTime].
/// - It writes nothing when no column differs from the stored row, and does
///   not stamp when only derived or local columns differ (D7).
/// - It refuses to change a set-once column ([StateError]) and never takes
///   `updated_at` or `updated_by` from the caller ([ArgumentError]).
/// - It hands each change to the [ChangeSink] in the write's transaction.
///
/// Values are compared as stored (after type converters), so a list, a
/// date or an enum compares by its text. The caller checks that the row may
/// be written (it is live, it is a draft, the fields are valid); the writer
/// reads the row by id whether or not it is deleted.
///
/// Local tables (`local_settings`) and the append-only `changes` table are
/// not written here.
///
/// The column maps it writes are `RawValuesInsertable<Never>`, which drift
/// accepts for any table: a caller whose context infers another row type
/// (`Future<void> f() => writer.insert(...)`) can't make the write fail.
final class RowWriter {
  RowWriter(this.db, {required this.sink, TableRegistry? registry})
    : registry = registry ?? tableRegistry;

  final GeneratedDatabase db;
  final ChangeSink sink;
  final TableRegistry registry;

  /// Stores a new row with [values] and returns it.
  ///
  /// [values] may give the `id` (e.g. a file copied under its row id first);
  /// otherwise a new UUID v4 is used (D1). `created_*` and `updated_*` come
  /// from [stamp]. The sink gets an [RowChangeKind.insert] with every
  /// shared column set.
  ///
  /// Throws an [ArgumentError] when [values] sets `created_*`, `updated_*`
  /// or `deleted_at`.
  Future<D> insert<T extends Table, D>(
    TableInfo<T, D> table,
    Insertable<D> values,
    Stamp stamp,
  ) {
    final spec = _spec(table);
    final columns = Map.of(values.toColumns(true));
    for (final name in const ['created_at', 'created_by', ...stampColumns]) {
      _refuse(columns, name, 'is set by RowWriter');
    }
    _refuse(columns, 'deleted_at', 'a new row is never deleted');
    final at = stampTime(stamp.at);
    columns
      ..putIfAbsent('id', () => Variable<String>(newId()))
      ..['created_at'] = Variable<DateTime>(at)
      ..['created_by'] = Variable<String>(stamp.by)
      ..['updated_at'] = Variable<DateTime>(at)
      ..['updated_by'] = Variable<String>(stamp.by);
    return db.transaction(() async {
      final row = await db
          .into(table)
          .insertReturning(RawValuesInsertable<Never>(columns));
      final stored = _stored(row);
      await sink.rowChanged(
        RowChange(
          table: spec,
          kind: RowChangeKind.insert,
          rowId: stored['id']! as String,
          propertyId: await _propertyId(spec, stored),
          before: const {},
          after: {
            for (final name in spec.columnsWith(ColumnRole.shared))
              if (!stampColumns.contains(name)) name: stored[name],
          },
          stamp: (at: at, by: stamp.by),
        ),
      );
      return row;
    });
  }

  /// Sets [values] on row [id] and returns the row as stored afterwards, or
  /// null when there is no such row (deleted or not).
  ///
  /// Only columns whose value differs are written. When a shared column
  /// differs, the row is stamped and the sink gets the change (shared
  /// columns only, before and after). When only derived or local columns
  /// differ, they are written without a stamp and the sink gets nothing
  /// (D7). When nothing differs, nothing is written. Setting `deleted_at`
  /// back to null restores the row (D3).
  ///
  /// Throws a [StateError], writing nothing, when [values] would change a
  /// set-once column (`id`, `created_at`, `created_by`, `property_id`), and
  /// an [ArgumentError] when it sets `updated_at` or `updated_by`.
  Future<D?> update<T extends Table, D>(
    TableInfo<T, D> table,
    String id,
    Insertable<D> values,
    Stamp stamp,
  ) {
    final spec = _spec(table);
    final requested = values.toColumns(true);
    for (final name in stampColumns) {
      _refuse(requested, name, 'is set by RowWriter');
    }
    return db.transaction(() async {
      final row = await _read(table, id);
      if (row == null) return null;
      final stored = _stored(row);
      final write = <String, Expression>{};
      final before = <String, Object?>{};
      final after = <String, Object?>{};
      for (final name in _differing(stored, requested)) {
        final expression = requested[name]!;
        final value = _valueOf(expression, name);
        switch (spec.roleOf(name)) {
          case ColumnRole.setOnce:
            throw StateError(
              '${spec.name}.$name is set once; row $id keeps '
              '${stored[name]}, not $value',
            );
          case ColumnRole.shared:
            before[name] = stored[name];
            after[name] = value;
          case ColumnRole.derived || ColumnRole.local:
            break;
        }
        write[name] = expression;
      }
      if (write.isEmpty) return row;
      final at = stampTime(stamp.at);
      if (after.isNotEmpty) {
        write['updated_at'] = Variable<DateTime>(at);
        write['updated_by'] = Variable<String>(stamp.by);
      }
      final rows =
          await (db.update(table)..where((_) => _idColumn(table).equals(id)))
              .writeReturning(RawValuesInsertable<Never>(write));
      if (after.isNotEmpty) {
        final deleted =
            before.containsKey('deleted_at') &&
            before['deleted_at'] == null &&
            after['deleted_at'] != null;
        await sink.rowChanged(
          RowChange(
            table: spec,
            kind: deleted ? RowChangeKind.delete : RowChangeKind.update,
            rowId: id,
            propertyId: await _propertyId(spec, stored),
            before: before,
            after: after,
            stamp: (at: at, by: stamp.by),
          ),
        );
      }
      return rows.single;
    });
  }

  /// The columns of [values] whose value differs from row [id]'s stored
  /// value, compared exactly as [update] compares them when it decides what
  /// to write and whether to stamp: as stored, after type converters, an
  /// instant by its millisecond. Null when there is no such row (deleted or
  /// not). Writes nothing.
  ///
  /// The repositories' `update` methods run only the blocking rules that
  /// read one of these columns (S03-31 AC8, AC9), so "changed" means the
  /// same thing for validating as for stamping.
  Future<Set<String>?> changedColumns<T extends Table, D>(
    TableInfo<T, D> table,
    String id,
    Insertable<D> values,
  ) async {
    _spec(table);
    final row = await _read(table, id);
    if (row == null) return null;
    return _differing(_stored(row), values.toColumns(true)).toSet();
  }

  /// Marks row [id] deleted (`deleted_at` is the stamp's time), stamps it
  /// and reports it, and returns it. Returns null, writing nothing, when
  /// there is no such row or it is already deleted. Rows deleted together
  /// share one stamp, so they share `deleted_at` (D3).
  Future<D?> softDelete<T extends Table, D>(
    TableInfo<T, D> table,
    String id,
    Stamp stamp,
  ) {
    _spec(table);
    return db.transaction(() async {
      final row = await _read(table, id);
      if (row == null || _stored(row)['deleted_at'] != null) return null;
      return update(
        table,
        id,
        RawValuesInsertable<Never>({
          'deleted_at': Variable<DateTime>(stampTime(stamp.at)),
        }),
        stamp,
      );
    });
  }

  /// Sets derived columns of row [id] (D7, O7), as `planTimeline` and
  /// `reassignEntryVersions` work them out, and returns the row, or null
  /// when there is no such row. Only values that differ are written. The
  /// row is not stamped and the sink gets nothing: nobody edited it.
  ///
  /// Throws an [ArgumentError] when [values] sets a column that isn't
  /// derived.
  Future<D?> setDerived<T extends Table, D>(
    TableInfo<T, D> table,
    String id,
    Insertable<D> values,
  ) async {
    final spec = _spec(table);
    final requested = values.toColumns(true);
    for (final name in requested.keys) {
      if (spec.roleOf(name) != ColumnRole.derived) {
        throw ArgumentError.value(
          name,
          'values',
          'is not a derived column of ${spec.name}',
        );
      }
    }
    final row = await _read(table, id);
    if (row == null) return null;
    final stored = _stored(row);
    final write = {
      for (final MapEntry(key: name, value: expression) in requested.entries)
        if (!_same(stored[name], _valueOf(expression, name))) name: expression,
    };
    if (write.isEmpty) return row;
    final rows =
        await (db.update(table)..where((_) => _idColumn(table).equals(id)))
            .writeReturning(RawValuesInsertable<Never>(write));
    return rows.single;
  }

  /// Fills set-once columns of row [id] that are still null, and returns the
  /// row, or null when there is no such row (deleted or not). This is for a
  /// fact about the row that a later schema added and that can be worked out
  /// for older rows once, such as a document's content hash (S03-7 AC13,
  /// D12). Like [setDerived], the row is not stamped and the sink gets
  /// nothing: nobody edited it.
  ///
  /// A column that already holds the same value is left as it is. Throws a
  /// [StateError], writing nothing, when one holds another value, since a
  /// set-once value never changes; and an [ArgumentError] when [values] sets
  /// a column that isn't set once, or sets one to null.
  Future<D?> fillSetOnce<T extends Table, D>(
    TableInfo<T, D> table,
    String id,
    Insertable<D> values,
  ) async {
    final spec = _spec(table);
    final requested = values.toColumns(true);
    for (final MapEntry(key: name, value: expression) in requested.entries) {
      if (spec.roleOf(name) != ColumnRole.setOnce ||
          creationColumns.contains(name)) {
        throw ArgumentError.value(
          name,
          'values',
          'is not a set-once column of ${spec.name} that can be filled',
        );
      }
      if (_valueOf(expression, name) == null) {
        throw ArgumentError.value(name, 'values', 'fills no value');
      }
    }
    return db.transaction(() async {
      final row = await _read(table, id);
      if (row == null) return null;
      final stored = _stored(row);
      final write = <String, Expression>{};
      for (final name in _differing(stored, requested)) {
        if (stored[name] != null) {
          throw StateError(
            '${spec.name}.$name is set once; row $id keeps ${stored[name]}',
          );
        }
        write[name] = requested[name]!;
      }
      if (write.isEmpty) return row;
      final rows =
          await (db.update(table)..where((_) => _idColumn(table).equals(id)))
              .writeReturning(RawValuesInsertable<Never>(write));
      return rows.single;
    });
  }

  /// The registry entry of [table], which must be a shared table that isn't
  /// append-only.
  TableSpec _spec(TableInfo<Table, Object?> table) {
    final spec = registry[table.actualTableName];
    if (!spec.isShared || spec.appendOnly) {
      throw ArgumentError.value(
        spec.name,
        'table',
        'is not a shared table RowWriter writes',
      );
    }
    return spec;
  }

  static void _refuse(
    Map<String, Expression> columns,
    String name,
    String reason,
  ) {
    if (columns.containsKey(name)) {
      throw ArgumentError.value(name, 'values', reason);
    }
  }

  static GeneratedColumn<String> _idColumn(TableInfo<Table, Object?> table) =>
      table.columnsByName['id']! as GeneratedColumn<String>;

  Future<D?> _read<T extends Table, D>(TableInfo<T, D> table, String id) =>
      (db.select(
        table,
      )..where((_) => _idColumn(table).equals(id))).getSingleOrNull();

  /// [row]'s columns as stored: SQL values by column name.
  static Map<String, Object?> _stored<D>(D row) => {
    for (final MapEntry(:key, :value)
        in (row as Insertable<D>).toColumns(false).entries)
      key: _valueOf(value, key),
  };

  static Object? _valueOf(Expression expression, String name) =>
      switch (expression) {
        Variable(:final value) => value,
        Constant(:final value) => value,
        _ => throw ArgumentError.value(
          expression,
          name,
          'must be a value, not an SQL expression',
        ),
      };

  /// The names in [requested] whose value differs from [stored], in
  /// [requested]'s order.
  static Iterable<String> _differing(
    Map<String, Object?> stored,
    Map<String, Expression> requested,
  ) => [
    for (final MapEntry(key: name, value: expression) in requested.entries)
      if (!_same(stored[name], _valueOf(expression, name))) name,
  ];

  /// Whether two stored values are the same. Instants compare by their
  /// millisecond, whatever their time zone flag.
  static bool _same(Object? a, Object? b) => switch ((a, b)) {
    (final DateTime a, final DateTime b) =>
      a.millisecondsSinceEpoch == b.millisecondsSinceEpoch,
    _ => a == b,
  };

  /// The property of the row whose stored values are [stored] (D14).
  Future<String?> _propertyId(
    TableSpec spec,
    Map<String, Object?> stored,
  ) async => switch (spec.property) {
    RowIsProperty() => stored['id'] as String?,
    OwnPropertyColumn(:final column) => stored[column] as String?,
    ThroughParent(:final column, :final parentTable) => await _parentProperty(
      parentTable,
      stored[column] as String?,
    ),
    ThroughChangedRow() || NoProperty() => null,
  };

  Future<String?> _parentProperty(String parentTable, String? parentId) async {
    if (parentId == null) return null;
    final parent = registry[parentTable];
    final column = switch (parent.property) {
      OwnPropertyColumn(:final column) => column,
      _ => throw StateError('$parentTable does not name its property'),
    };
    final row = await db
        .customSelect(
          'SELECT "$column" AS property_id FROM "$parentTable" WHERE id = ?',
          variables: [Variable<String>(parentId)],
        )
        .getSingleOrNull();
    return row?.read<String?>('property_id');
  }
}
