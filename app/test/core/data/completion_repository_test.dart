import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';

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

  test('marking done again after undo makes a new mark', () async {
    final first = await data.completions.markDone(propertyId, 'key-1', 2026);
    await data.completions.undoDone(propertyId, 'key-1', 2026);
    final again = await data.completions.markDone(propertyId, 'key-1', 2026);
    expect(again.id, isNot(first.id));
    expect(
      (await data.completions.watchCompletions(propertyId, 2026).first)
          .single
          .id,
      again.id,
    );
  });
}
