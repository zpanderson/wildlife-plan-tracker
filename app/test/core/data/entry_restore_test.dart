// S02-14 AC10 and D3: deleting an entry returns which delete it made, and
// "Undo" restores that delete, stamped like an edit.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late Property property;

  setUp(() async {
    data = TestData();
    property = await data.property();
  });
  tearDown(() => data.close());

  Future<LogEntry> rawEntry(String id) => (data.db.select(
    data.db.logEntries,
  )..where((e) => e.id.equals(id))).getSingle();

  Future<List<ChangeRecord>> changesOf(String id) =>
      ChangeRecorder(data.db).changesFor(logEntriesTable, id);

  Future<LogEntry> editedEntry() async {
    final added = await data.entries.add(
      EntryFields(
        propertyId: property.id,
        practiceKey: 'brush',
        activity: Activity.habitatControl,
        startDate: DateTime.utc(2026, 3, 10),
        amount: 12,
        unit: PracticeUnit.acres,
        notes: 'North pasture',
      ),
    );
    data.stamps.advance(const Duration(hours: 1));
    data.stamps.user = 'user-2';
    return data.entries.update(
      added.id,
      EntryFields(
        propertyId: property.id,
        practiceKey: 'brush',
        activity: Activity.habitatControl,
        startDate: DateTime.utc(2026, 3, 10),
        amount: 15,
        unit: PracticeUnit.acres,
        notes: 'North pasture',
      ),
    );
  }

  test('S02-14 AC10: softDelete returns which delete it made', () async {
    final entry = await editedEntry();
    data.stamps.advance(const Duration(hours: 1));
    data.stamps.user = 'user-3';

    final deletion = await data.entries.softDelete(entry.id);

    final stored = await rawEntry(entry.id);
    expect(deletion, isNotNull);
    expect(deletion!.entryId, entry.id);
    expect(deletion.deletedAt, stored.deletedAt);
    expect(await data.entries.softDelete(entry.id), isNull);
    expect(await data.entries.softDelete('no-such-entry'), isNull);
  });

  test('S02-14 AC10 (D3): Undo brings back every value the delete hid, and '
      'records the restore beside the delete', () async {
    final entry = await editedEntry();
    final before = await rawEntry(entry.id);
    data.stamps.advance(const Duration(hours: 1));
    data.stamps.user = 'user-3';
    final deletion = (await data.entries.softDelete(entry.id))!;
    expect(await data.entries.getEntry(entry.id), isNull);

    data.stamps.advance(const Duration(seconds: 5));
    expect(await data.entries.restore(deletion), isTrue);

    // Every column is as it was before the delete, except the stamps,
    // which record the restore like an edit.
    expect(
      await rawEntry(entry.id),
      before.copyWith(updatedAt: data.stamps.now, updatedBy: 'user-3'),
    );
    expect(await data.entries.getEntry(entry.id), isNotNull);
    final deletes = [
      for (final c in await changesOf(entry.id))
        if (c.field == 'deleted_at') c,
    ];
    expect(deletes, hasLength(2));
    expect(deletes.first.oldValue, isNull);
    expect(deletes.first.newValue, changeValue(deletion.deletedAt));
    expect(deletes.last.oldValue, changeValue(deletion.deletedAt));
    expect(deletes.last.newValue, isNull);
    expect(deletes.last.createdBy, 'user-3');
    expect(deletes.last.createdAt, data.stamps.now);
  });

  test('S02-14 AC10 (D3, D5): Undo is stamped like an edit, never moving '
      'updatedAt back before the delete', () async {
    final entry = await editedEntry();
    data.stamps.advance(const Duration(hours: 1));
    data.stamps.user = 'user-3';
    final deletion = (await data.entries.softDelete(entry.id))!;

    data.stamps.advance(const Duration(seconds: 5));
    data.stamps.user = 'user-4';
    expect(await data.entries.restore(deletion), isTrue);

    final restored = await rawEntry(entry.id);
    expect(restored.deletedAt, isNull);
    expect(restored.updatedAt.isAfter(deletion.deletedAt), isTrue);
    expect(restored.updatedAt, data.stamps.now);
    expect(restored.updatedBy, 'user-4');
  });

  test(
    'S02-14 AC10 (D3): Undo restores only the delete it came from',
    () async {
      final entry = await editedEntry();
      final first = (await data.entries.softDelete(entry.id))!;
      expect(await data.entries.restore(first), isTrue);
      // A second Undo of the same delete writes nothing.
      final changes = (await changesOf(entry.id)).length;
      expect(await data.entries.restore(first), isFalse);
      expect(await changesOf(entry.id), hasLength(changes));

      // Deleted again later: the first delete's Undo doesn't bring it back.
      data.stamps.advance(const Duration(minutes: 1));
      final second = (await data.entries.softDelete(entry.id))!;
      expect(await data.entries.restore(first), isFalse);
      expect(await data.entries.getEntry(entry.id), isNull);
      expect(await data.entries.restore(second), isTrue);
      expect(await data.entries.getEntry(entry.id), isNotNull);
    },
  );
}
