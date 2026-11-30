// QA tests for S02-5 AC9: chore reminders (ReminderRepository).
import 'package:drift/drift.dart' show Variable;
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

  ReminderFields weekly({
    List<int> weekdays = const [DateTime.monday, DateTime.thursday],
    int timeOfDay = 7 * 60,
    String? title = 'Fill feeders',
    String? practiceKey,
    String? ownerId,
    bool enabled = true,
  }) => ReminderFields(
    propertyId: property.id,
    ruleKind: ReminderRuleKind.weekly,
    weekdays: weekdays,
    timeOfDay: timeOfDay,
    title: title,
    practiceKey: practiceKey,
    ownerId: ownerId,
    enabled: enabled,
  );

  ReminderFields monthly(int? day, {int timeOfDay = 7 * 60}) => ReminderFields(
    propertyId: property.id,
    ruleKind: ReminderRuleKind.monthly,
    dayOfMonth: day,
    timeOfDay: timeOfDay,
    title: 'Check troughs',
  );

  Future<Map<String, Object?>> raw(String id) async => Map.of(
    (await data.db
            .customSelect(
              'SELECT * FROM reminders WHERE id = ?',
              variables: [Variable(id)],
            )
            .getSingle())
        .data,
  );

  test('QA S02-5 AC9: "Fill feeders" Monday and Thursday at 07:00 is stored as AC9 and the notes say', () async {
    final added = await reminders.add(weekly());
    final row = await raw(added.id);
    expect(row['owner_id'], 'user-1');
    expect(row['created_by'], 'user-1');
    expect(row['title'], 'Fill feeders');
    expect(row['practice_key'], isNull);
    expect(row['rule_kind'], 'weekly');
    expect(row['weekdays'], '[1,4]');
    expect(row['day_of_month'], isNull);
    expect(row['time_of_day'], 420);
    expect(row['enabled'], 1);
    expect(row['property_id'], property.id);
    expect(row['id'], isUuidV4);
  });

  test('QA S02-5 AC9: the edges of each range are accepted: weekdays 1 and 7, minutes 0 and 1439, days 1 and 31', () async {
    for (final fields in [
      weekly(weekdays: const [7, 1], timeOfDay: 0),
      weekly(weekdays: const [1, 2, 3, 4, 5, 6, 7], timeOfDay: 1439),
      monthly(1),
      monthly(31, timeOfDay: 1439),
    ]) {
      data.stamps.advance(const Duration(seconds: 1));
      await reminders.add(fields);
    }
    final rows = await reminders.watchForProperty(property.id, 'user-1').first;
    expect(
      [for (final r in rows) r.weekdays],
      [
        [1, 7],
        [1, 2, 3, 4, 5, 6, 7],
        <int>[],
        <int>[],
      ],
    );
    expect([for (final r in rows) r.timeOfDay], [0, 1439, 420, 1439]);
    expect([for (final r in rows) r.dayOfMonth], [null, null, 1, 31]);
  });

  test('QA S02-5 AC9: invalid values just past each range throw an ArgumentError before anything is written', () async {
    final invalid = {
      'weekday 8': weekly(weekdays: const [8]),
      'weekday 0': weekly(weekdays: const [0]),
      'weekday -1': weekly(weekdays: const [-1]),
      'no weekdays': weekly(weekdays: const []),
      'minute 1440': weekly(timeOfDay: 1440),
      'minute -1': weekly(timeOfDay: -1),
      'day 32': monthly(32),
      'day 0': monthly(0),
      'monthly without a day': monthly(null),
      'neither practice nor title': weekly(title: null),
      'a blank practice key and no title': weekly(
        title: null,
        practiceKey: '  ',
      ),
      'a blank title and no practice key': weekly(title: ''),
    };
    for (final MapEntry(:key, :value) in invalid.entries) {
      await expectLater(reminders.add(value), throwsArgumentError, reason: key);
    }
    expect(await data.rawCount('reminders'), 0);
  });

  test('QA S02-5 AC9: update keeps the owner unless one is given, and moves the reminder between owners\' lists', () async {
    final added = await reminders.add(weekly());
    data.stamps.advance(const Duration(minutes: 1));
    data.stamps.user = 'user-2';
    final kept = await reminders.update(
      added.id,
      weekly(title: 'Fill feeders and troughs'),
    );
    expect(kept.ownerId, 'user-1');
    expect(kept.updatedBy, 'user-2');
    expect(kept.createdBy, 'user-1');

    data.stamps.advance(const Duration(minutes: 1));
    final moved = await reminders.update(added.id, weekly(ownerId: 'user-2'));
    expect(moved.ownerId, 'user-2');
    expect(
      await reminders.watchForProperty(property.id, 'user-1').first,
      isEmpty,
    );
    expect(
      [
        for (final r
            in await reminders.watchForProperty(property.id, 'user-2').first)
          r.id,
      ],
      [added.id],
    );
  });

  test('QA S02-5 AC9: a weekly reminder can become monthly and back, and enabled can be turned off', () async {
    final added = await reminders.add(weekly());
    final asMonthly = await reminders.update(added.id, monthly(15));
    expect(asMonthly.ruleKind, ReminderRuleKind.monthly);
    expect(asMonthly.weekdays, isEmpty);
    expect(asMonthly.dayOfMonth, 15);
    final off = await reminders.update(added.id, weekly(enabled: false));
    expect(off.ruleKind, ReminderRuleKind.weekly);
    expect(off.dayOfMonth, isNull);
    expect(off.enabled, isFalse);
    // A disabled reminder is still listed (it is not deleted).
    expect(
      [
        for (final r
            in await reminders.watchForProperty(property.id, 'user-1').first)
          r.id,
      ],
      [added.id],
    );
  });

  test('QA S02-5 AC9: softDelete hides it, a second softDelete changes nothing, and a deleted one can\'t be updated', () async {
    final added = await reminders.add(weekly());
    final emitted = <List<String>>[];
    final subscription = reminders
        .watchForProperty(property.id, 'user-1')
        .listen((rows) => emitted.add([for (final r in rows) r.id]));
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    expect(emitted.last, [added.id]);

    data.stamps.advance(const Duration(minutes: 1));
    await reminders.softDelete(added.id);
    await pumpEventQueue();
    expect(emitted.last, isEmpty);
    final deleted = await raw(added.id);
    expect(deleted['deleted_at'], isNotNull);

    data.stamps.advance(const Duration(minutes: 1));
    await reminders.softDelete(added.id);
    expect(await raw(added.id), deleted);
    await expectLater(reminders.update(added.id, weekly()), throwsStateError);
    await expectLater(
      reminders.update('no-such-reminder', weekly()),
      throwsStateError,
    );
    expect(await data.rawCount('reminders'), 1);
  });

  test(
    'QA S02-5 AC9: update refuses another property and writes nothing',
    () async {
      final added = await reminders.add(weekly());
      final other = await data.property('Other');
      final before = await raw(added.id);
      await expectLater(
        reminders.update(
          added.id,
          ReminderFields(
            propertyId: other.id,
            ruleKind: ReminderRuleKind.weekly,
            weekdays: const [1],
            timeOfDay: 0,
            title: 'Moved',
          ),
        ),
        throwsArgumentError,
      );
      expect(await raw(added.id), before);
    },
  );
}
