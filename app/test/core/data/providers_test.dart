import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import 'data_test_helpers.dart';

void main() {
  final fixed = DateTime.utc(2026, 3, 14, 10, 30, 15, 123);

  ProviderContainer container({bool overrideUser = false}) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) {
          final db = AppDatabase(NativeDatabase.memory());
          ref.onDispose(db.close);
          return db;
        }),
        clockProvider.overrideWithValue(() => fixed),
        if (overrideUser)
          currentUserIdProvider.overrideWithValue(() async => 'user-1'),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('repositories stamp from the overridden clock and user', () async {
    final c = container(overrideUser: true);
    final property = await c
        .read(propertyRepositoryProvider)
        .create(const PropertyFields(name: 'Home Ranch'));
    expect(property.createdAt, fixed);
    expect(property.createdBy, 'user-1');
    final draft = await c
        .read(planRepositoryProvider)
        .getOrCreateDraft(property.id);
    expect(draft.createdBy, 'user-1');
  });

  test('by default the current user is the local id from settings', () async {
    final c = container();
    final userId = await c.read(currentUserIdProvider)();
    expect(userId, startsWith('local:'));
    expect(userId.substring('local:'.length), isUuidV4);
    final property = await c
        .read(propertyRepositoryProvider)
        .create(const PropertyFields(name: 'Home Ranch'));
    expect(property.createdBy, userId);
    expect(property.updatedBy, userId);
    expect(
      await c.read(localSettingsRepositoryProvider).currentUserId(),
      userId,
    );
  });

  test(
    'a first user id read inside a transaction does not wait on itself',
    () async {
      final c = container();
      final db = c.read(databaseProvider);
      final repo = c.read(propertyRepositoryProvider);
      final property = await db
          .transaction(
            () => repo.create(const PropertyFields(name: 'Home Ranch')),
          )
          .timeout(const Duration(seconds: 5));
      expect(property.createdBy, startsWith('local:'));
    },
  );

  test('every repository provider shares the one database', () {
    final c = container(overrideUser: true);
    final db = c.read(databaseProvider);
    expect(c.read(propertyRepositoryProvider).db, same(db));
    expect(c.read(documentRepositoryProvider).db, same(db));
    expect(c.read(planRepositoryProvider).db, same(db));
    expect(c.read(logEntryRepositoryProvider).db, same(db));
    expect(c.read(completionRepositoryProvider).db, same(db));
  });

  test('the default clock returns UTC now', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final now = c.read(clockProvider)();
    expect(now.isUtc, isTrue);
    expect(now.difference(DateTime.now().toUtc()).inSeconds.abs(), lessThan(5));
  });
}
