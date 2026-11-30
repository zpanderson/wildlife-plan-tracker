// S02-5 AC9: chore reminders.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late ReminderRepository reminders;
  late Property property;

  setUp(() async {
    data = TestData();
    reminders = ReminderRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    );
    property = await data.property();
  });
  tearDown(() => data.close());

  ReminderFields fillFeeders({
    String? ownerId,
    List<int> weekdays = const [DateTime.monday, DateTime.thursday],
    String? title = 'Fill feeders',
    String? practiceKey,
    ReminderRuleKind kind = ReminderRuleKind.weekly,
    int? dayOfMonth,
    int timeOfDay = 7 * 60,
  }) => ReminderFields(
    propertyId: property.id,
    ownerId: ownerId,
    title: title,
    practiceKey: practiceKey,
    ruleKind: kind,
    weekdays: weekdays,
    dayOfMonth: dayOfMonth,
    timeOfDay: timeOfDay,
  );

  Future<List<Reminder>> listFor(String ownerId) =>
      reminders.watchForProperty(property.id, ownerId).first;

  test('S02-5 AC9: a weekly reminder is added, updated and soft-deleted; its owner defaults to the current user', () async {
    final added = await reminders.add(fillFeeders());
    expect(added.ownerId, 'user-1');
    expect(added.title, 'Fill feeders');
    expect(added.ruleKind, ReminderRuleKind.weekly);
    expect(added.weekdays, [1, 4]);
    expect(added.dayOfMonth, isNull);
    expect(added.timeOfDay, 420);
    expect(added.enabled, isTrue);

    data.stamps.advance(const Duration(minutes: 5));
    final updated = await reminders.update(
      added.id,
      fillFeeders(weekdays: [DateTime.thursday, DateTime.monday, 6]),
    );
    expect(updated.weekdays, [1, 4, 6]);
    expect(updated.ownerId, 'user-1');
    expect(updated.createdAt, added.createdAt);
    expect(updated.updatedAt.isAfter(added.updatedAt), isTrue);

    expect((await listFor('user-1')).map((r) => r.id), [added.id]);
    await reminders.softDelete(added.id);
    expect(await listFor('user-1'), isEmpty);
    expect(await data.rawCount('reminders'), 1);
  });

  test('S02-5 AC9: watchForProperty returns only the owner\'s live reminders, oldest first', () async {
    final first = await reminders.add(fillFeeders(title: 'First'));
    data.stamps.advance(const Duration(minutes: 1));
    final second = await reminders.add(
      fillFeeders(
        title: 'Second',
        kind: ReminderRuleKind.monthly,
        weekdays: const [],
        dayOfMonth: 15,
      ),
    );
    data.stamps.advance(const Duration(minutes: 1));
    await reminders.add(
      fillFeeders(title: 'Someone else\'s', ownerId: 'user-2'),
    );
    data.stamps.advance(const Duration(minutes: 1));
    final deleted = await reminders.add(fillFeeders(title: 'Deleted'));
    await reminders.softDelete(deleted.id);
    final other = await data.property('Other');
    await reminders.add(
      ReminderFields(
        propertyId: other.id,
        title: 'Other property',
        ruleKind: ReminderRuleKind.weekly,
        weekdays: const [1],
        timeOfDay: 0,
      ),
    );

    expect((await listFor('user-1')).map((r) => r.id), [first.id, second.id]);
    expect((await listFor('user-2')).map((r) => r.title), ['Someone else\'s']);
  });

  test('S02-5 AC9: invalid reminders throw an ArgumentError before anything is written', () async {
    final invalid = <String, ReminderFields>{
      'weekly with no weekdays': fillFeeders(weekdays: const []),
      'weekday 8': fillFeeders(weekdays: const [1, 8]),
      'weekday 0': fillFeeders(weekdays: const [0]),
      'monthly with day 32': fillFeeders(
        kind: ReminderRuleKind.monthly,
        weekdays: const [],
        dayOfMonth: 32,
      ),
      'monthly with no day': fillFeeders(
        kind: ReminderRuleKind.monthly,
        weekdays: const [],
      ),
      'a time of 1440 minutes': fillFeeders(timeOfDay: 1440),
      'a time of -1': fillFeeders(timeOfDay: -1),
      'neither a practice key nor a title': fillFeeders(title: null),
      'a blank title': fillFeeders(title: '  '),
    };
    for (final MapEntry(:key, :value) in invalid.entries) {
      await expectLater(reminders.add(value), throwsArgumentError, reason: key);
    }
    expect(await data.rawCount('reminders'), 0);

    final added = await reminders.add(fillFeeders());
    for (final MapEntry(:key, :value) in invalid.entries) {
      await expectLater(
        reminders.update(added.id, value),
        throwsArgumentError,
        reason: key,
      );
    }
    expect((await listFor('user-1')).single.weekdays, [1, 4]);
  });

  test('S02-5 AC9: a practice reminder needs no title', () async {
    final added = await reminders.add(
      fillFeeders(title: null, practiceKey: 'practice-key-1'),
    );
    expect(added.practiceKey, 'practice-key-1');
    expect(added.title, isNull);
  });
}
