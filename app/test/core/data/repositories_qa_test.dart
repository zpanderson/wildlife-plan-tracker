import 'dart:async';

import 'package:drift/drift.dart' show Value, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import 'data_test_helpers.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  Future<LogEntry> add(
    String propertyId,
    DateTime start, {
    String? notes,
    bool advance = true,
  }) {
    if (advance) data.stamps.advance(const Duration(minutes: 1));
    return data.entries.add(
      EntryFields(
        propertyId: propertyId,
        activity: Activity.habitatControl,
        startDate: start,
        notes: notes,
        // S03-21 AC4: unplanned work says what was done.
        description: 'Unplanned work',
      ),
    );
  }

  group('watchForYear (AC12)', () {
    // S03-21 AC4: an entry can't be dated after the clock's today, so the
    // clock is after this group's dates (up to 2027-01-01).
    setUp(() => data.stamps.now = DateTime.utc(2027, 1, 15, 10, 30, 15, 123));

    test('QA S01-6 AC12: soft-deleting an entry makes the stream emit without '
        'it', () async {
      final a = (await data.property('A')).id;
      final first = await add(a, DateTime.utc(2026, 2, 1));
      final second = await add(a, DateTime.utc(2026, 3, 1));
      final stream = StreamIterator(data.entries.watchForYear(a, 2026));
      expect(await stream.moveNext(), isTrue);
      expect(stream.current.map((e) => e.id), [second.id, first.id]);
      await data.entries.softDelete(second.id);
      expect(await stream.moveNext(), isTrue);
      expect(stream.current.map((e) => e.id), [first.id]);
      await stream.cancel();
      expect(await data.rawCount('log_entries'), 2);
    });

    test("QA S01-6 AC12: every emission holds only the property's entries for "
        'the year', () async {
      final a = (await data.property('A')).id;
      final b = (await data.property('B')).id;
      final emissions = <List<String?>>[];
      final sub = data.entries
          .watchForYear(a, 2026)
          .listen((list) => emissions.add([for (final e in list) e.notes]));
      await settle();
      await add(a, DateTime.utc(2026, 4, 1), notes: 'a-2026-04');
      await settle();
      await add(b, DateTime.utc(2026, 4, 2), notes: 'b-2026');
      await add(a, DateTime.utc(2025, 12, 31), notes: 'a-2025');
      await add(a, DateTime.utc(2027, 1, 1), notes: 'a-2027');
      await settle();
      await add(a, DateTime.utc(2026, 12, 31), notes: 'a-2026-12');
      await settle();
      await sub.cancel();

      expect(emissions.first, isEmpty);
      for (final emission in emissions) {
        expect(
          emission.every((n) => n == 'a-2026-04' || n == 'a-2026-12'),
          isTrue,
          reason: '$emission',
        );
      }
      expect(emissions.last, ['a-2026-12', 'a-2026-04']);
    });

    test('QA S01-6 AC12: equal start dates and createdAt fall back to the id, '
        'newest id first', () async {
      final a = (await data.property('A')).id;
      final same = [
        for (var i = 0; i < 4; i++)
          await add(a, DateTime.utc(2026, 5, 5), advance: false),
      ];
      final expected = [for (final e in same) e.id]
        ..sort((x, y) => y.compareTo(x));
      final read = await data.entries.getForYear(a, 2026);
      expect(read.map((e) => e.id), expected);
    });
  });

  group('done marks (AC13)', () {
    test('QA S01-6 AC13: undoDone without a mark changes nothing', () async {
      final p = (await data.property()).id;
      await data.completions.undoDone(p, 'key-1', 2026);
      expect(await data.rawCount('practice_completions'), 0);
    });

    test('QA S01-6 AC13: undo affects only that year and property', () async {
      final p = (await data.property()).id;
      final other = (await data.property('Other')).id;
      final y2025 = await data.completions.markDone(p, 'key-1', 2025);
      await data.completions.markDone(p, 'key-1', 2026);
      final otherMark = await data.completions.markDone(other, 'key-1', 2026);
      await data.completions.undoDone(p, 'key-1', 2026);
      expect(await data.completions.watchCompletions(p, 2026).first, isEmpty);
      expect(
        (await data.completions.watchCompletions(p, 2025).first).single.id,
        y2025.id,
      );
      expect(
        (await data.completions.watchCompletions(other, 2026).first).single.id,
        otherMark.id,
      );
    });

    test(
      'QA S01-6 AC13: the undo is stamped with the clock and user',
      () async {
        final p = (await data.property()).id;
        final mark = await data.completions.markDone(p, 'key-1', 2026);
        expect(mark.createdBy, 'user-1');
        data.stamps
          ..advance(const Duration(hours: 1))
          ..user = 'user-2';
        await data.completions.undoDone(p, 'key-1', 2026);
        final raw = await data.db
            .customSelect(
              'SELECT deleted_at, updated_at, updated_by, created_by '
              'FROM practice_completions WHERE id = ?',
              variables: [Variable.withString(mark.id)],
            )
            .getSingle();
        expect(raw.read<String>('deleted_at'), '2026-03-14T11:30:15.123Z');
        expect(raw.read<String>('updated_at'), '2026-03-14T11:30:15.123Z');
        expect(raw.read<String>('updated_by'), 'user-2');
        expect(raw.read<String>('created_by'), 'user-1');
      },
    );
  });

  group('properties (AC2, AC3, AC14)', () {
    test('QA S01-6 AC14: a 10,000-character name and non-ASCII names read '
        'back as saved', () async {
      final long = 'Very Long Ranch ' * 625;
      expect(long.length, 10000);
      final names = [long, 'Rancho Ñandú', 'Café Creek 🦌', '李家牧场'];
      // S03-21 AC4: PropertyRepository refuses a name over 100 characters,
      // so the names are stored through the write path below it.
      for (final name in names) {
        await data.writer.insert(
          data.db.properties,
          PropertiesCompanion(name: Value(name)),
          data.stamps.stamp,
        );
      }
      final read = {for (final p in await data.properties.getAll()) p.name};
      expect(read, names.toSet());
    });

    test(
      'QA S01-6 AC14: names equal apart from case keep a stable order',
      () async {
        for (final name in ['a Ranch', 'B ranch', 'A Ranch', 'b Ranch']) {
          await data.properties.create(PropertyFields(name: name));
        }
        expect((await data.properties.watchAll().first).map((p) => p.name), [
          'A Ranch',
          'a Ranch',
          'B ranch',
          'b Ranch',
        ]);
      },
    );

    test('QA S01-6 AC14: list values with commas, quotes, accents and empty '
        'strings round-trip', () async {
      const accounts = ['R-1, R-2', 'say "hi"', '', r'back\slash'];
      const owners = ['José Ñandú', '李', 'O\'Brien'];
      // S03-21 AC4: PropertyRepository refuses these account numbers (Q44's
      // characters), so they are stored through the write path below it.
      final created = await data.writer.insert(
        data.db.properties,
        const PropertiesCompanion(
          name: Value('Lists Ranch'),
          accountNumbers: Value(accounts),
          owners: Value(owners),
        ),
        data.stamps.stamp,
      );
      final read = (await data.properties.getById(created.id))!;
      expect(read.accountNumbers, accounts);
      expect(read.owners, owners);
      final raw = await data.db
          .customSelect('SELECT account_numbers FROM properties')
          .getSingle();
      expect(
        raw.read<String>('account_numbers'),
        r'["R-1, R-2","say \"hi\"","","back\\slash"]',
      );
    });

    test('QA S01-6 AC3: later updates keep createdAt and createdBy from the '
        'first save', () async {
      final created = await data.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      data.stamps
        ..advance(const Duration(hours: 1))
        ..user = 'user-2';
      await data.properties.update(
        created.id,
        const PropertyFields(name: 'Home Ranch 2'),
      );
      data.stamps
        ..advance(const Duration(hours: 1))
        ..user = 'user-3';
      final last = await data.properties.update(
        created.id,
        const PropertyFields(name: 'Home Ranch 3'),
      );
      expect(last.createdAt, created.createdAt);
      expect(last.createdBy, 'user-1');
      expect(last.updatedBy, 'user-3');
      expect(last.updatedAt, DateTime.utc(2026, 3, 14, 12, 30, 15, 123));
    });
  });

  test(
    'QA S01-6 AC5: a soft-deleted user id row still gives the same id',
    () async {
      final settings = LocalSettingsRepository(
        data.db,
        clock: data.stamps.clock,
      );
      final id = await settings.currentUserId();
      await data.db.customStatement(
        "UPDATE local_settings SET deleted_at = '2026-03-15T00:00:00.000Z' "
        'WHERE key = ?',
        [SettingKeys.currentUserId],
      );
      final fresh = LocalSettingsRepository(data.db, clock: data.stamps.clock);
      expect(await fresh.currentUserId(), id);
      expect(await data.rawCount('local_settings'), 1);
    },
  );
}
