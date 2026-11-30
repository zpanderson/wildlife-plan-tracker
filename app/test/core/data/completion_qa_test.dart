// QA, Sprint 3 round 3: S03-25 "Done marks keep one row".
//
// The expected ids were worked out by QA with Python's uuid.uuid5 and,
// for one vector, with hashlib.sha1 by hand (RFC 4122 section 4.3), over
// the netstring name, independently of the developer's vectors.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/completion_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';

import 'data_test_helpers.dart';

const _property = '8a2c1f4e-3b7d-4e9a-9c1f-2d6e8b4a7c30';

/// Practice keys with characters the name format must survive, and their
/// ids for [_property], from Python.
const _oddKeys = {
  'brush:mgmt,2026': 'c7bcb2ab-a078-5980-984a-a1bf88758b27',
  'é😀 \'quoted\' \\ "x"': '8f529ed1-a190-5190-9504-2129858ccda2',
  '': '1a3eaf9c-aa1a-50c2-bab5-dde5f1b16d21',
};

class _RecordingSink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}

void main() {
  group('QA S03-25 AC1: derived ids agree with an independent UUID v5', () {
    test('QA S03-25 AC1: marks for odd practice keys, a 300-character key '
        'and other years match Python uuid.uuid5', () {
      for (final MapEntry(:key, :value) in _oddKeys.entries) {
        expect(practiceCompletionId(_property, key, 2026), value, reason: key);
      }
      expect(
        practiceCompletionId(_property, 'k' * 300, 2026),
        'd792320f-b921-5da2-a4c7-e085520ee722',
      );
      expect(
        practiceCompletionId(_property, 'key-1', 1999),
        '1ef94dc8-0997-5cd6-8a7a-cfda4cc13128',
      );
      expect(
        practiceCompletionId(_property, 'key-1', 2027),
        'ac940a8c-1c2f-5522-9c28-d0c1b007c11b',
      );
      expect(
        practiceCompletionId(_property, 'key-1', 2026),
        'e6c7eec6-7f47-5d82-b7af-b98d472904ff',
      );
      // Without the table tag the id would be another one (QA's note on
      // the table name: the tag is part of the format).
      expect(
        derivedId([_property, 'key-1', '2026']),
        'e4cd332d-23db-5c0f-9877-66dc6013a344',
      );
    });

    test('QA S03-25 AC1: a NUL inside a part is not a separator', () {
      expect(derivedId(['a\u0000b']), 'c901899c-d6c3-58b9-9f54-8099fd88da56');
      expect(derivedId(['a', 'b']), '193840e8-9ebf-5166-8e8c-423e2e534c67');
    });

    test('QA S03-25 AC1: the namespace is a valid UUID, and the id is lower '
        'case', () {
      expect(
        derivedIdNamespace,
        matches(RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$')),
      );
      final id = practiceCompletionId(_property, 'key-1', 2026);
      expect(id, id.toLowerCase());
    });
  });

  group('QA S03-25 AC1 AC2: marks through the repository', () {
    late TestData data;
    late String propertyId;

    setUp(() async {
      data = TestData();
      propertyId = (await data.property()).id;
    });
    tearDown(() => data.close());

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
      return row.id;
    }

    test('QA S03-25 AC1: odd practice keys mark, undo and mark again on one '
        'row each, with the derived id', () async {
      final keys = [..._oddKeys.keys, 'k' * 300];
      for (final key in keys) {
        final first = await data.completions.markDone(propertyId, key, 2026);
        expect(first.id, practiceCompletionId(propertyId, key, 2026));
        expect(first.practiceKey, key);
        await data.completions.undoDone(propertyId, key, 2026);
        final again = await data.completions.markDone(propertyId, key, 2026);
        expect(again.id, first.id, reason: key);
        expect(again.deletedAt, isNull);
      }
      expect(await data.rawCount('practice_completions'), keys.length);
      expect(
        await data.rawCount('practice_completions', 'deleted_at IS NULL'),
        keys.length,
      );
      final live = await data.completions
          .watchCompletions(propertyId, 2026)
          .first;
      expect(live.map((m) => m.practiceKey).toSet(), keys.toSet());
    });

    test('QA S03-25 AC1: marks for two years and two practices are four '
        'rows; undoing one year leaves the other', () async {
      for (final year in [2025, 2026]) {
        for (final key in ['key-1', 'key-2']) {
          await data.completions.markDone(propertyId, key, year);
        }
      }
      expect(await data.rawCount('practice_completions'), 4);
      final ids = (await data.db.select(data.db.practiceCompletions).get())
          .map((m) => m.id)
          .toSet();
      expect(ids, {
        for (final year in [2025, 2026])
          for (final key in ['key-1', 'key-2'])
            practiceCompletionId(propertyId, key, year),
      });

      await data.completions.undoDone(propertyId, 'key-1', 2026);
      expect(
        (await data.completions.watchCompletions(propertyId, 2025).first)
            .map((m) => m.practiceKey)
            .toSet(),
        {'key-1', 'key-2'},
      );
      expect(
        (await data.completions.watchCompletions(propertyId, 2026).first).map(
          (m) => m.practiceKey,
        ),
        ['key-2'],
      );
      await data.completions.markDone(propertyId, 'key-1', 2026);
      expect(await data.rawCount('practice_completions'), 4);
      expect(
        await data.rawCount('practice_completions', 'deleted_at IS NULL'),
        4,
      );
    });

    test(
      'QA S03-25 AC1: the same practice on two properties gives two ids',
      () async {
        final other = (await data.property('Creek Place')).id;
        final a = await data.completions.markDone(propertyId, 'key-1', 2026);
        final b = await data.completions.markDone(other, 'key-1', 2026);
        expect(a.id, isNot(b.id));
        expect(b.id, practiceCompletionId(other, 'key-1', 2026));
      },
    );

    test('QA S03-25 AC1: two marks at once (a double tap) leave one row and '
        'neither throws', () async {
      final marks = await Future.wait([
        data.completions.markDone(propertyId, 'key-1', 2026),
        data.completions.markDone(propertyId, 'key-1', 2026),
      ]);
      expect(marks[0].id, marks[1].id);
      expect(await data.rawCount('practice_completions'), 1);

      await data.completions.undoDone(propertyId, 'key-1', 2026);
      final again = await Future.wait([
        data.completions.markDone(propertyId, 'key-1', 2026),
        data.completions.markDone(propertyId, 'key-1', 2026),
      ]);
      expect(again.map((m) => m.id).toSet(), {marks[0].id});
      expect(await data.rawCount('practice_completions'), 1);
      expect(
        await data.rawCount('practice_completions', 'deleted_at IS NULL'),
        1,
      );
    });

    test('QA S03-25 AC1: a second phone\'s mark (the same id, written below '
        'the repository) is the row this phone restores', () async {
      // Phone B made the mark and undid it; its row arrived here.
      final id = practiceCompletionId(propertyId, 'key-1', 2026);
      await data.writer.insert(
        data.db.practiceCompletions,
        PracticeCompletionsCompanion(
          id: Value(id),
          propertyId: Value(propertyId),
          practiceKey: const Value('key-1'),
          year: const Value(2026),
        ),
        (at: data.stamps.stamp.at, by: 'phone-b'),
      );
      await data.writer.softDelete(data.db.practiceCompletions, id, (
        at: data.stamps.stamp.at,
        by: 'phone-b',
      ));
      data.stamps.advance(const Duration(minutes: 1));
      final mine = await data.completions.markDone(propertyId, 'key-1', 2026);
      expect(mine.id, id);
      expect(mine.createdBy, 'phone-b');
      expect(mine.updatedBy, 'user-1');
      expect(mine.deletedAt, isNull);
      expect(await data.rawCount('practice_completions'), 1);
    });

    test('QA S03-25 AC2: a live legacy mark beside a deleted derived row is '
        'kept, and marking writes nothing', () async {
      final sink = _RecordingSink();
      final completions = CompletionRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      );
      await completions.markDone(propertyId, 'key-1', 2026);
      await completions.undoDone(propertyId, 'key-1', 2026);
      final legacy = await legacyMark('key-1', 2026);
      sink.changes.clear();

      final mark = await completions.markDone(propertyId, 'key-1', 2026);
      expect(mark.id, legacy);
      expect(sink.changes, isEmpty);
      expect(
        await data.rawCount(
          'practice_completions',
          "id = '${practiceCompletionId(propertyId, 'key-1', 2026)}' "
              'AND deleted_at IS NOT NULL',
        ),
        1,
      );
    });

    test('QA S03-25 AC2: undoing two live legacy marks and marking again '
        'leaves them deleted and one derived row live', () async {
      final a = await legacyMark('key-1', 2026);
      final b = await legacyMark('key-1', 2026);
      expect(
        (await data.completions.watchCompletions(propertyId, 2026).first)
            .map((m) => m.id)
            .toSet(),
        {a, b},
      );
      await data.completions.undoDone(propertyId, 'key-1', 2026);
      expect(
        await data.completions.watchCompletions(propertyId, 2026).first,
        isEmpty,
      );
      final again = await data.completions.markDone(propertyId, 'key-1', 2026);
      expect(again.id, practiceCompletionId(propertyId, 'key-1', 2026));
      expect(await data.rawCount('practice_completions'), 3);
      expect(
        await data.rawCount('practice_completions', 'deleted_at IS NULL'),
        1,
      );
    });

    test('QA S03-25 AC2: Q92, a derived mark counts as work logged only for '
        'a year its version sets; undo and mark again follow', () async {
      final version = await data.activePlan(propertyId);
      final key = (await data.plans.getPractices(version.id)).first.practiceKey;
      // 2025 is before the plan (2026 on): no version sets its targets.
      await data.completions.markDone(propertyId, key, 2025);
      expect(await data.plans.hasWorkLogged(version.id), isFalse);
      await data.completions.markDone(propertyId, key, 2026);
      expect(await data.plans.hasWorkLogged(version.id), isTrue);
      await data.completions.undoDone(propertyId, key, 2026);
      expect(await data.plans.hasWorkLogged(version.id), isFalse);
      final again = await data.completions.markDone(propertyId, key, 2026);
      expect(again.id, practiceCompletionId(propertyId, key, 2026));
      expect(await data.plans.hasWorkLogged(version.id), isTrue);
      // A legacy mark for 2025 still doesn't count.
      await legacyMark(key, 2025);
      await data.completions.undoDone(propertyId, key, 2026);
      expect(await data.plans.hasWorkLogged(version.id), isFalse);
    });
  });
}
