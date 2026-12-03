import 'dart:convert';

import 'package:drift/drift.dart';

import '../database.dart';
import '../write/change_sink.dart';
import 'local_settings_repository.dart' show SettingKeys;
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

/// Writes the history of changes to rows (LOG-9, USR-6): the default
/// [ChangeSink] of the write path (S03-21). The table is append-only: this
/// class only inserts, and no code updates or deletes a `changes` row.
///
/// Each row it writes names this phone's device id, a number in this
/// phone's order of changes, and the changed row's property (F1, S03-7
/// AC11), so history has a true order and each property's changes can be
/// picked out.
class ChangeRecorder implements ChangeSink {
  /// [newDeviceId] makes a device id when `local_settings` has none yet
  /// (tests pass a fixed one).
  ChangeRecorder(this.db, {String Function()? newDeviceId})
    : _newDeviceId = newDeviceId ?? newId;

  final AppDatabase db;
  final String Function() _newDeviceId;

  /// Records [change] when its table keeps history (`log_entries`,
  /// `entry_features`, and the columns of others in
  /// `TableSpec.historyColumns`; Q28, Q71, M10): one `changes` row per
  /// changed field that keeps history, as S02-5 AC5 to AC8 describe.
  /// Creating a row records nothing (`created_*` records it), except in a
  /// table whose `historyOnInsert` is on, a link whose existence is its
  /// content. Derived columns never reach a sink (D7).
  @override
  Future<void> rowChanged(RowChange change) async {
    final spec = change.table;
    if (!spec.hasHistory) return;
    if (change.kind == RowChangeKind.insert && !spec.historyOnInsert) return;
    await record(
      table: spec.name,
      rowId: change.rowId,
      propertyId: change.propertyId,
      fields: {
        for (final field in change.fields)
          if (spec.keepsHistoryOf(field))
            field: (before: change.before[field], after: change.after[field]),
      },
      stamp: change.stamp,
    );
  }

  /// Adds one `changes` row per entry of [fields] for row [rowId] of
  /// [table], stamped with [stamp] as its `created_*` and `updated_*`, with
  /// this phone's device id, the next numbers of its counter and
  /// [propertyId]. Call it inside the transaction that changes the row: the
  /// counter is read and raised in it, so numbers only go up and never
  /// repeat.
  Future<void> record({
    required String table,
    required String rowId,
    required String? propertyId,
    required Map<String, FieldChange> fields,
    required Stamp stamp,
  }) async {
    if (fields.isEmpty) return;
    await db.transaction(() async {
      final deviceId = await _deviceId(stamp);
      var seq = await _lastSeq();
      for (final MapEntry(key: field, value: change) in fields.entries) {
        seq++;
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
                deviceId: Value(deviceId),
                seq: Value(seq),
                propertyId: Value(propertyId),
              ),
            );
      }
      await _setSetting(SettingKeys.changesSeq, '$seq', stamp);
    });
  }

  /// This phone's device id (S03-22), as `local_settings` keeps it. When
  /// there is none yet (a change before the first start's device id step
  /// finished), a new one is made and kept there: any new id names this
  /// phone alone, and `DeviceIdentity` renews it at the next start if the
  /// file doesn't match.
  Future<String> _deviceId(Stamp stamp) async {
    final stored = await _setting(SettingKeys.deviceId);
    if (stored != null) return stored;
    final id = _newDeviceId();
    await _setSetting(SettingKeys.deviceId, id, stamp);
    return id;
  }

  /// The last number the counter gave. With no counter yet, or one that
  /// can't be read, it is the highest number on the `changes` rows (0 when
  /// there are none), so numbers never repeat.
  Future<int> _lastSeq() async {
    final stored = int.tryParse(await _setting(SettingKeys.changesSeq) ?? '');
    if (stored != null && stored >= 0) return stored;
    final highest = await db
        .customSelect('SELECT MAX(seq) AS seq FROM changes')
        .getSingle();
    return highest.read<int?>('seq') ?? 0;
  }

  Future<String?> _setting(String key) async {
    final row =
        await (db.select(db.localSettings)
              ..where((s) => s.key.equals(key) & s.deletedAt.isNull()))
            .getSingleOrNull();
    return row?.value;
  }

  /// Stores [value] under [key] in `local_settings` (a local table, written
  /// directly), replacing an earlier or removed value.
  Future<void> _setSetting(String key, String value, Stamp stamp) async {
    final updated =
        await (db.update(
          db.localSettings,
        )..where((s) => s.key.equals(key))).write(
          LocalSettingsCompanion(
            value: Value(value),
            updatedAt: Value(stamp.at),
            updatedBy: Value(stamp.by),
            deletedAt: const Value(null),
          ),
        );
    if (updated > 0) return;
    await db
        .into(db.localSettings)
        .insert(
          LocalSettingsCompanion.insert(
            id: newId(),
            createdAt: stamp.at,
            createdBy: stamp.by,
            updatedAt: stamp.at,
            updatedBy: stamp.by,
            key: key,
            value: value,
          ),
        );
  }

  /// The changes recorded for row [rowId] of [table], in the order they
  /// were made: by `created_at`, then `seq` where set, then id (AC11).
  Future<List<ChangeRecord>> changesFor(String table, String rowId) =>
      (db.select(db.changes)
            ..where(
              (c) =>
                  c.changedTable.equals(table) & c.changedRowId.equals(rowId),
            )
            ..orderBy([
              (c) => OrderingTerm.asc(c.createdAt),
              (c) => OrderingTerm.asc(c.seq, nulls: NullsOrder.first),
              (c) => OrderingTerm.asc(c.id),
            ]))
          .get();
}
