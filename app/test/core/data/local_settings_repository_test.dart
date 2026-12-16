import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';

import 'data_test_helpers.dart';

final localUserId = RegExp(
  r'^local:[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

void main() {
  final stamps = TestStamps();

  group('in memory', () {
    late AppDatabase db;
    late LocalSettingsRepository settings;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      settings = LocalSettingsRepository(db, clock: stamps.clock);
    });
    tearDown(() => db.close());

    test(
      'S01-6 AC5: the first read creates local:<uuid v4> in local_settings',
      () async {
        final id = await settings.currentUserId();
        expect(id, matches(localUserId));
        final rows = await db
            .customSelect(
              'SELECT value, created_by FROM local_settings WHERE key = ?',
              variables: [Variable.withString(SettingKeys.currentUserId)],
            )
            .get();
        expect(rows, hasLength(1));
        expect(rows.single.read<String>('value'), id);
        expect(rows.single.read<String>('created_by'), id);
      },
    );

    test('S01-6 AC5: later reads return the same id', () async {
      final first = await settings.currentUserId();
      expect(await settings.currentUserId(), first);
      final fresh = LocalSettingsRepository(db, clock: stamps.clock);
      expect(await fresh.currentUserId(), first);
    });

    test('S01-6 AC5: concurrent first reads agree on one id', () async {
      final a = LocalSettingsRepository(db, clock: stamps.clock);
      final b = LocalSettingsRepository(db, clock: stamps.clock);
      final ids = await Future.wait([a.currentUserId(), b.currentUserId()]);
      expect(ids[0], ids[1]);
      final count = await db
          .customSelect('SELECT COUNT(*) AS n FROM local_settings')
          .getSingle();
      expect(count.read<int>('n'), 1);
    });

    test('values can be set, replaced, watched and removed', () async {
      expect(await settings.getValue(SettingKeys.lastPropertyId), isNull);
      final watched = StreamIterator(
        settings.watchValue(SettingKeys.lastPropertyId),
      );
      expect(await watched.moveNext(), isTrue);
      expect(watched.current, isNull);

      await settings.setValue(SettingKeys.lastPropertyId, 'p1');
      expect(await watched.moveNext(), isTrue);
      expect(watched.current, 'p1');

      await settings.setValue(SettingKeys.lastPropertyId, 'p2');
      expect(await settings.getValue(SettingKeys.lastPropertyId), 'p2');
      expect(await watched.moveNext(), isTrue);
      expect(watched.current, 'p2');

      await settings.remove(SettingKeys.lastPropertyId);
      expect(await settings.getValue(SettingKeys.lastPropertyId), isNull);

      await settings.setValue(SettingKeys.lastPropertyId, 'p3');
      expect(await settings.getValue(SettingKeys.lastPropertyId), 'p3');
      await watched.cancel();

      final count = await db
          .customSelect(
            'SELECT COUNT(*) AS n FROM local_settings WHERE key = ?',
            variables: [Variable.withString(SettingKeys.lastPropertyId)],
          )
          .getSingle();
      expect(count.read<int>('n'), 1, reason: 'one row per key');
    });

    test('the user id cannot be removed', () async {
      await expectLater(
        settings.remove(SettingKeys.currentUserId),
        throwsArgumentError,
      );
    });

    test(
      'S07-9 AC14: census.activeRun is cleared only while it still names '
      'the count it named, so a count started meanwhile keeps its own',
      () async {
        const key = SettingKeys.censusActiveRun;
        expect(key, 'census.activeRun');
        await settings.setValue(key, 'count-a');
        expect(await settings.removeValue(key, 'count-b'), isFalse);
        expect(await settings.getValue(key), 'count-a');
        expect(await settings.removeValue(key, 'count-a'), isTrue);
        expect(await settings.getValue(key), isNull);
        expect(await settings.removeValue(key, 'count-a'), isFalse);
        await settings.setValue(key, 'count-b');
        expect(await settings.getValue(key), 'count-b');
        await expectLater(
          settings.removeValue(SettingKeys.currentUserId, 'x'),
          throwsArgumentError,
        );
      },
    );

    test('S07-9 AC14: census.activeRun is a local setting that a restore '
        "clears: a restored database is another phone's (census.md 6.10)", () {
      expect(
        SettingKeys.clearedByRestore,
        contains(SettingKeys.censusActiveRun),
      );
    });
  });

  test(
    'S01-6 AC5: the id survives closing and reopening a file database',
    () async {
      final dir = await Directory.systemTemp.createTemp('wpt_settings_');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/app.sqlite');

      final first = AppDatabase(NativeDatabase(file));
      final id = await LocalSettingsRepository(
        first,
        clock: stamps.clock,
      ).currentUserId();
      await first.close();

      final second = AppDatabase(NativeDatabase(file));
      addTearDown(second.close);
      final again = await LocalSettingsRepository(
        second,
        clock: stamps.clock,
      ).currentUserId();
      expect(again, id);
      expect(again, matches(localUserId));
    },
  );
}
