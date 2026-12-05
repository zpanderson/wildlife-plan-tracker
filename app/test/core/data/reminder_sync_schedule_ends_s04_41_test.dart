// S04-41 AC5 through ReminderSync, with the fake scheduler: a phone whose
// only plan ended in 2020 plans no last notification, and the one pending
// from an earlier run is canceled (O40).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/reminder_sync.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_ends.dart';

import '../../support/test_app.dart';

const _user = 'local:test-user';

/// Window reminders on, every other kind off.
final _windowsOnly = ReminderSettings(
  monthly: false,
  reportDue: false,
  chores: false,
);

/// Hilltop Ranch with a plan for 2018 to 2020 (in effect from Jan 1, 2018,
/// with no end date); the wall clock starts on 2019-11-29 10:00, while the
/// plan still covered its years.
class _Phone {
  final app = TestApp(now: DateTime.utc(2026, 12, 4, 16));
  late final scheduler = app.notifications;
  late final reminders = ReminderRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => _user,
  );
  DateTime wallNow = DateTime.utc(2019, 11, 29, 10);
  late String propertyId;

  late final sync = ReminderSync(
    scheduler: scheduler,
    properties: app.properties,
    plans: app.plans,
    entries: app.entries,
    completions: app.completions,
    reminders: reminders,
    settings: app.settings,
    currentUserId: () async => _user,
    now: () => wallNow,
  );

  Future<void> seed() async {
    final property = await app.addProperty('Hilltop Ranch');
    propertyId = property.id;
    await app.addPlan(
      property.id,
      startYear: 2018,
      endYear: 2020,
      practices: [practiceFields('Water bars', Activity.erosionControl)],
    );
  }
}

void main() {
  test('S04-41 AC5: a phone whose only plan ended in 2020, with window '
      'reminders on and a last notification pending from an earlier run: '
      'none is planned, and the pending one is canceled', () async {
    final phone = _Phone();
    addTearDown(phone.app.db.close);
    await phone.seed();
    await _windowsOnly.save(phone.app.settings);

    // The earlier run, in 2019, while the plan's years were current.
    await phone.sync.run();
    expect(phone.scheduler.held.keys, contains(scheduleEndsId));

    // Today: the plan's years are over.
    phone.wallNow = DateTime.utc(2026, 12, 4, 10);
    phone.scheduler.clearCalls();
    await phone.sync.run();
    expect(phone.scheduler.canceled, contains(scheduleEndsId));
    expect(phone.scheduler.held.keys, isNot(contains(scheduleEndsId)));
    expect(
      phone.scheduler.scheduled.where((r) => r.id == scheduleEndsId),
      isEmpty,
    );
    expect(await phone.sync.plan(), isEmpty);
  });

  test('S04-41 AC5: with every switch on as by default, the ended plan '
      'still plans nothing; an enabled chore with chore reminders on brings '
      'the last notification back', () async {
    final phone = _Phone();
    addTearDown(phone.app.db.close);
    await phone.seed();
    await phone.sync.run();
    expect(phone.scheduler.held.keys, contains(scheduleEndsId));

    phone.wallNow = DateTime.utc(2026, 12, 4, 10);
    phone.scheduler.clearCalls();
    await phone.sync.run();
    expect(phone.scheduler.canceled, contains(scheduleEndsId));
    expect(phone.scheduler.held, isEmpty);

    await phone.reminders.add(
      ReminderFields(
        propertyId: phone.propertyId,
        ruleKind: ReminderRuleKind.weekly,
        weekdays: const [1],
        timeOfDay: 7 * 60,
        title: 'Fill feeders',
      ),
    );
    await phone.sync.run();
    expect(
      phone.scheduler.held[scheduleEndsId]?.fireAt,
      DateTime.utc(2027, 3, 4, 8),
    );
  });
}
