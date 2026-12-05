// S03-7 AC11: each change names its phone, its property and its place in
// the phone's order (F1).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/test_app.dart' show FakeDeviceIdStore;
import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late LocalSettingsRepository settings;
  late ChangeRecorder recorder;
  late String propertyId;

  setUp(() async {
    data = TestData();
    settings = LocalSettingsRepository(data.db, clock: data.stamps.clock);
    recorder = ChangeRecorder(data.db);
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  Future<LogEntry> entry() => data.entries.add(
    EntryFields(
      propertyId: propertyId,
      activity: Activity.habitatControl,
      startDate: DateTime.utc(2026, 3, 1),
      description: 'Cleared cedar',
      amount: 1,
      unit: PracticeUnit.acres,
    ),
  );

  EntryFields edit(LogEntry e, {double? amount, String? notes}) => EntryFields(
    propertyId: propertyId,
    activity: Activity.habitatControl,
    startDate: e.startDate,
    description: 'Cleared cedar',
    amount: amount ?? e.amount,
    unit: PracticeUnit.acres,
    notes: notes ?? e.notes,
  );

  test("S03-7 AC11: a change's row has S03-22's device id, the changed "
      "row's property (from the registry) and a seq", () async {
    final deviceId = await DeviceIdentity(
      store: FakeDeviceIdStore(),
      settings: settings,
    ).ensure();
    final e = await entry();
    await data.entries.update(e.id, edit(e, amount: 2));

    final change = (await recorder.changesFor('log_entries', e.id)).single;
    expect(change.deviceId, deviceId);
    expect(change.propertyId, propertyId);
    expect(change.seq, 1);
    expect(await settings.getValue(SettingKeys.changesSeq), '1');
  });

  test('S03-7 AC11: the counter only goes up and never repeats; two changes '
      'in the same millisecond get consecutive numbers, and changesFor '
      'returns them in the order they were made', () async {
    final e = await entry();
    // One update of two fields, then a second update, all at one instant.
    await data.entries.update(e.id, edit(e, amount: 2, notes: 'First'));
    final updated = (await data.entries.getEntry(e.id))!;
    await data.entries.update(e.id, edit(updated, notes: 'Second'));

    final changes = await recorder.changesFor('log_entries', e.id);
    expect(
      [for (final c in changes) (c.field, c.seq)],
      [('amount', 1), ('notes', 2), ('notes', 3)],
    );
    expect(changes.map((c) => c.createdAt).toSet(), hasLength(1));
    expect(changes.last.newValue, '"Second"');
    expect(await settings.getValue(SettingKeys.changesSeq), '3');
  });

  test('S03-7 AC11: changesFor orders by created_at, then seq where set '
      '(old rows have none), then id', () async {
    Future<void> raw(String id, String createdAt, int? seq) =>
        data.db.customStatement(
          'INSERT INTO changes (id, created_at, created_by, updated_at, '
          'updated_by, table_name, row_id, field, seq) '
          "VALUES (?, ?, 'u', ?, 'u', 'log_entries', 'entry-1', ?, ?)",
          [id, createdAt, createdAt, 'field-$id', seq],
        );
    const t1 = '2026-03-14T10:00:00.000Z';
    const t2 = '2026-03-14T10:00:00.001Z';
    await raw('z-seq-2', t1, 2);
    await raw('a-seq-3', t1, 3);
    await raw('y-seq-1', t1, 1);
    await raw('b-old', t1, null);
    await raw('a-old', t1, null);
    await raw('0-later', t2, 0);
    expect(
      [
        for (final c in await recorder.changesFor('log_entries', 'entry-1'))
          c.id,
      ],
      ['a-old', 'b-old', 'y-seq-1', 'z-seq-2', 'a-seq-3', '0-later'],
    );
  });

  test('S03-7 AC11: the counter is read and raised in the change\'s '
      'transaction: a write that fails leaves it as it was', () async {
    final e = await entry();
    await data.entries.update(e.id, edit(e, amount: 2));
    expect(await settings.getValue(SettingKeys.changesSeq), '1');
    await expectLater(
      data.db.transaction(() async {
        await data.entries.update(e.id, edit(e, amount: 3));
        throw StateError('stopped');
      }),
      throwsStateError,
    );
    expect(await settings.getValue(SettingKeys.changesSeq), '1');
    await data.entries.update(e.id, edit(e, amount: 4));
    final changes = await recorder.changesFor('log_entries', e.id);
    expect([for (final c in changes) c.seq], [1, 2]);
  });

  test('S03-7 AC11: an index on (device_id, seq) exists', () async {
    final columns = await data.db
        .customSelect('PRAGMA index_info(changes_device_seq)')
        .get();
    expect(
      [for (final c in columns) c.read<String>('name')],
      ['device_id', 'seq'],
    );
  });

  test('S03-7 AC11: with no device id yet (before the first start finished '
      'its device id step), the change gets a new one, kept for the next '
      'changes; the next start renews it', () async {
    expect(await settings.getValue(SettingKeys.deviceId), isNull);
    final e = await entry();
    await data.entries.update(e.id, edit(e, amount: 2));
    await data.entries.update(e.id, edit(e, amount: 3));
    final changes = await recorder.changesFor('log_entries', e.id);
    final made = await settings.getValue(SettingKeys.deviceId);
    expect(made, isUuidV4);
    expect(changes.map((c) => c.deviceId).toSet(), {made});

    final renewed = await DeviceIdentity(
      store: FakeDeviceIdStore(),
      settings: settings,
    ).ensure();
    expect(renewed, isNot(made));
    final e2 = (await data.entries.getEntry(e.id))!;
    await data.entries.update(e.id, edit(e2, amount: 4));
    final last = (await recorder.changesFor('log_entries', e.id)).last;
    expect(last.deviceId, renewed);
    // The counter goes on: device and number never repeat together.
    expect(last.seq, 3);
  });

  test('S03-7 AC11: a counter that is missing or unreadable starts above the '
      'highest number already used', () async {
    final e = await entry();
    await data.entries.update(e.id, edit(e, amount: 2));
    await data.entries.update(e.id, edit(e, amount: 3));
    await settings.setValue(SettingKeys.changesSeq, 'garbled');
    await data.entries.update(e.id, edit(e, amount: 4));
    await settings.remove(SettingKeys.changesSeq);
    await data.entries.update(e.id, edit(e, amount: 5));
    final changes = await recorder.changesFor('log_entries', e.id);
    expect([for (final c in changes) c.seq], [1, 2, 3, 4]);
  });
}
