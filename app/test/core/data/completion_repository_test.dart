import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show Value;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/completion_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late String propertyId;

  setUp(() async {
    data = TestData();
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  test(
    'S01-6 AC13: markDone twice keeps one mark; undoDone soft-deletes it',
    () async {
      final first = await data.completions.markDone(propertyId, 'key-1', 2026);
      final second = await data.completions.markDone(propertyId, 'key-1', 2026);
      expect(second.id, first.id);
      expect(
        await data.rawCount('practice_completions', 'deleted_at IS NULL'),
        1,
      );
      final marks = await data.completions
          .watchCompletions(propertyId, 2026)
          .first;
      expect(marks.map((c) => c.id), [first.id]);
      expect(marks.single.practiceKey, 'key-1');
      expect(marks.single.year, 2026);

      data.stamps.advance(const Duration(minutes: 1));
      await data.completions.undoDone(propertyId, 'key-1', 2026);
      expect(
        await data.completions.watchCompletions(propertyId, 2026).first,
        isEmpty,
      );
      expect(await data.rawCount('practice_completions'), 1);
      expect(
        await data.rawCount('practice_completions', 'deleted_at IS NOT NULL'),
        1,
      );
    },
  );

  test('watchCompletions emits when a mark is added or undone', () async {
    final stream = StreamIterator(
      data.completions.watchCompletions(propertyId, 2026),
    );
    expect(await stream.moveNext(), isTrue);
    expect(stream.current, isEmpty);
    await data.completions.markDone(propertyId, 'key-1', 2026);
    expect(await stream.moveNext(), isTrue);
    expect(stream.current, hasLength(1));
    await data.completions.undoDone(propertyId, 'key-1', 2026);
    expect(await stream.moveNext(), isTrue);
    expect(stream.current, isEmpty);
    await stream.cancel();
  });

  test('marks are per year and per property', () async {
    final other = (await data.property('Other')).id;
    await data.completions.markDone(propertyId, 'key-1', 2025);
    await data.completions.markDone(other, 'key-1', 2026);
    expect(
      await data.completions.watchCompletions(propertyId, 2026).first,
      isEmpty,
    );
    final marks2025 = await data.completions
        .watchCompletions(propertyId, 2025)
        .first;
    expect(marks2025.single.toInfo().year, 2025);
  });

  test(
    "S03-25 AC1: a mark's id is derived from property, practice key and year",
    () async {
      final mark = await data.completions.markDone(propertyId, 'key-1', 2026);
      expect(mark.id, practiceCompletionId(propertyId, 'key-1', 2026));
      expect(
        mark.id,
        derivedId(['practice_completions', propertyId, 'key-1', '2026']),
      );
      final other = await data.completions.markDone(propertyId, 'key-1', 2027);
      expect(other.id, practiceCompletionId(propertyId, 'key-1', 2027));
      expect(other.id, isNot(mark.id));
    },
  );

  // Before S03-25 this test said "marking done again after undo makes a new
  // mark"; S03-25 AC1 reverses that: the same row is restored. The new-mark
  // case lives on for marks made before S03-25 (AC2, below).
  test(
    'S03-25 AC1: marking, undoing and marking again leaves one row, live',
    () async {
      final first = await data.completions.markDone(propertyId, 'key-1', 2026);
      data.stamps.advance(const Duration(minutes: 1));
      await data.completions.undoDone(propertyId, 'key-1', 2026);
      expect(
        await data.rawCount('practice_completions', 'deleted_at IS NOT NULL'),
        1,
      );
      data.stamps.advance(const Duration(minutes: 1));
      data.stamps.user = 'user-2';
      final again = await data.completions.markDone(propertyId, 'key-1', 2026);

      expect(again.id, first.id);
      expect(again.deletedAt, isNull);
      expect(await data.rawCount('practice_completions'), 1);
      expect(
        await data.rawCount('practice_completions', 'deleted_at IS NULL'),
        1,
      );
      // The same row, restored through the write path: created as before,
      // updated by the second mark.
      expect(again.createdAt, first.createdAt);
      expect(again.createdBy, 'user-1');
      expect(again.updatedAt, data.stamps.stamp.at);
      expect(again.updatedBy, 'user-2');
      expect(
        (await data.completions.watchCompletions(propertyId, 2026).first).map(
          (c) => c.id,
        ),
        [first.id],
      );

      // And once more round the loop.
      await data.completions.undoDone(propertyId, 'key-1', 2026);
      final third = await data.completions.markDone(propertyId, 'key-1', 2026);
      expect(third.id, first.id);
      expect(await data.rawCount('practice_completions'), 1);
      expect(
        await data.rawCount('practice_completions', 'deleted_at IS NULL'),
        1,
      );
    },
  );

  test('S03-25 AC1: marking, undoing and marking again reports an insert, a '
      'delete and a restore to the change sink', () async {
    final sink = _RecordingSink();
    final completions = CompletionRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
      changeSink: sink,
    );
    final mark = await completions.markDone(propertyId, 'key-1', 2026);
    await completions.undoDone(propertyId, 'key-1', 2026);
    await completions.markDone(propertyId, 'key-1', 2026);
    // Marking a live mark again writes nothing.
    await completions.markDone(propertyId, 'key-1', 2026);
    expect(sink.changes.map((c) => (c.kind, c.rowId)), [
      (RowChangeKind.insert, mark.id),
      (RowChangeKind.delete, mark.id),
      (RowChangeKind.update, mark.id),
    ]);
    expect(sink.changes.last.before['deleted_at'], isNotNull);
    expect(sink.changes.last.after, {'deleted_at': null});
  });

  group('S03-25 AC2: marks made before S03-25 have random ids', () {
    /// A live mark as markDone stored it before S03-25, with a random id.
    Future<String> legacyMark(String practiceKey, int year) async {
      final row = await data.writer.insert(
        data.db.practiceCompletions,
        PracticeCompletionsCompanion(
          propertyId: Value(propertyId),
          practiceKey: Value(practiceKey),
          year: Value(year),
        ),
        data.stamps.stamp,
      );
      expect(row.id, isUuidV4);
      return row.id;
    }

    test('S03-25 AC2: a legacy mark still counts', () async {
      final legacy = await legacyMark('key-1', 2026);
      expect(
        (await data.completions.watchCompletions(propertyId, 2026).first).map(
          (c) => c.id,
        ),
        [legacy],
      );
      // Marking it again returns it as it is: no second row.
      final again = await data.completions.markDone(propertyId, 'key-1', 2026);
      expect(again.id, legacy);
      expect(await data.rawCount('practice_completions'), 1);
    });

    test(
      'S03-25 AC2: a legacy mark counts as work logged (S02-12, Q5, Q92)',
      () async {
        final version = await data.activePlan(propertyId);
        final key = (await data.plans.getPractices(version.id))
            .first
            .practiceKey;
        expect(await data.plans.hasWorkLogged(version.id), isFalse);
        await legacyMark(key, 2026);
        expect(await data.plans.hasWorkLogged(version.id), isTrue);
        await data.completions.undoDone(propertyId, key, 2026);
        expect(await data.plans.hasWorkLogged(version.id), isFalse);
        await data.completions.markDone(propertyId, key, 2026);
        expect(await data.plans.hasWorkLogged(version.id), isTrue);
      },
    );

    test('S03-25 AC2: undoing a legacy mark soft-deletes it', () async {
      final legacy = await legacyMark('key-1', 2026);
      data.stamps.advance(const Duration(minutes: 1));
      await data.completions.undoDone(propertyId, 'key-1', 2026);
      expect(
        await data.completions.watchCompletions(propertyId, 2026).first,
        isEmpty,
      );
      expect(
        await data.rawCount(
          'practice_completions',
          "id = '$legacy' AND deleted_at IS NOT NULL",
        ),
        1,
      );
      expect(await data.rawCount('practice_completions'), 1);
    });

    test(
      'S03-25 AC2: marking again after undoing a legacy mark uses the new id',
      () async {
        final legacy = await legacyMark('key-1', 2026);
        await data.completions.undoDone(propertyId, 'key-1', 2026);
        final again = await data.completions.markDone(
          propertyId,
          'key-1',
          2026,
        );
        expect(again.id, isNot(legacy));
        expect(again.id, practiceCompletionId(propertyId, 'key-1', 2026));
        expect(
          (await data.completions.watchCompletions(propertyId, 2026).first).map(
            (c) => c.id,
          ),
          [again.id],
        );
        // The legacy row stays deleted; from now on the derived row is
        // reused.
        await data.completions.undoDone(propertyId, 'key-1', 2026);
        final third = await data.completions.markDone(
          propertyId,
          'key-1',
          2026,
        );
        expect(third.id, again.id);
        expect(await data.rawCount('practice_completions'), 2);
        expect(
          await data.rawCount('practice_completions', 'deleted_at IS NULL'),
          1,
        );
      },
    );

    test(
      'S03-25 AC2: undo removes a legacy mark and a derived one together',
      () async {
        // A mark made before S03-25 and one made after, for the same
        // practice and year, as a merge of two phones could leave them.
        await legacyMark('key-1', 2026);
        await data.writer.insert(
          data.db.practiceCompletions,
          PracticeCompletionsCompanion(
            id: Value(practiceCompletionId(propertyId, 'key-1', 2026)),
            propertyId: Value(propertyId),
            practiceKey: const Value('key-1'),
            year: const Value(2026),
          ),
          data.stamps.stamp,
        );
        await data.completions.undoDone(propertyId, 'key-1', 2026);
        expect(
          await data.rawCount('practice_completions', 'deleted_at IS NULL'),
          0,
        );
        final again = await data.completions.markDone(
          propertyId,
          'key-1',
          2026,
        );
        expect(again.id, practiceCompletionId(propertyId, 'key-1', 2026));
        expect(await data.rawCount('practice_completions'), 2);
        expect(
          await data.rawCount('practice_completions', 'deleted_at IS NULL'),
          1,
        );
      },
    );
  });
}

class _RecordingSink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}
