// QA round 10b, observation 171 (S03-5 with S03-26, D03-100 follow-up):
// restoring a backup clears `reminders.scheduledAt`, the instants the old
// phone scheduled, and the next run of the new database's ReminderSync
// rebuilds it from what this phone now holds: the restored reminders, each
// once, at this phone's instants, and none of the old phone's ids or this
// phone's own earlier reminders. Through the app's own wiring; only
// path_provider's folders and the phone's notifications are faked.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/app/backup.dart';
import 'package:wildlife_plan_tracker/core/app/notifications.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/reminder_sync.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_ends.dart';
import 'package:wildlife_plan_tracker/core/platform/notification_scheduler.dart';

import '../../support/notification_fakes.dart';
import '../data/data_test_helpers.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

ProviderContainer _phone(Directory tmp, String name, NotificationScheduler s) {
  final docs = Directory(p.join(tmp.path, name, 'app_flutter'))
    ..createSync(recursive: true);
  final cache = Directory(p.join(tmp.path, name, 'cache'))
    ..createSync(recursive: true);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_pathProvider, (call) async {
        return switch (call.method) {
          'getApplicationDocumentsDirectory' => docs.path,
          'getTemporaryDirectory' => cache.path,
          _ => null,
        };
      });
  return ProviderContainer(
    overrides: [notificationSchedulerProvider.overrideWithValue(s)],
  );
}

/// A property with one daily chore at [time] (minutes), every other
/// reminder off.
Future<void> _seed(ProviderContainer phone, String name, int time) async {
  final db = phone.read(databaseProvider);
  final property = await TestData(db).property(name);
  await ReminderSettings(
    monthly: false,
    windowOpens: false,
    windowMidpoint: false,
    windowClosing: false,
    reportDue: false,
  ).save(phone.read(localSettingsRepositoryProvider));
  await phone
      .read(reminderRepositoryProvider)
      .add(
        ReminderFields(
          propertyId: property.id,
          ruleKind: ReminderRuleKind.weekly,
          weekdays: const [1, 2, 3, 4, 5, 6, 7],
          timeOfDay: time,
          title: 'Fill feeders at $name',
        ),
      );
}

Future<Map<int, DateTime>> _stored(ProviderContainer phone) async {
  final text = await phone
      .read(localSettingsRepositoryProvider)
      .getValue(ReminderSync.scheduledAtKey);
  if (text == null) return {};
  return {
    for (final MapEntry(:key, :value)
        in (jsonDecode(text) as Map<String, Object?>).entries)
      int.parse(key): DateTime.parse(value! as String),
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, null),
  );

  test('QA S03-5 AC9 (observation 171): a restore clears '
      "reminders.scheduledAt, and the new database's first run rebuilds it "
      "from this phone's instants: the restored reminders once each, none of "
      "the old phone's ids or this phone's earlier ones", () async {
    // The location prompt's two records were added following D03-191
    // (Q130): like the reminders' prompt, they describe the phone. S07-9
    // (2026-12-15) added census.activeRun, the count this phone was
    // tallying (census.md 6.10): a restored database is another phone's.
    expect(SettingKeys.clearedByRestore, [
      SettingKeys.remindersPermissionAsked,
      SettingKeys.remindersScheduledAt,
      SettingKeys.locationAskedForEntries,
      SettingKeys.locationPermissionAsked,
      SettingKeys.censusActiveRun,
    ]);
    expect(ReminderSync.scheduledAtKey, 'reminders.scheduledAt');

    final tmp = await Directory.systemTemp.createTemp('qa_171_restore_');
    addTearDown(() => tmp.delete(recursive: true));

    // Phone A schedules its chore at 6:00, then adds a stale id to its
    // stored instants (as if from another zone), and exports.
    final schedulerA = FakeNotificationScheduler();
    final a = _phone(tmp, 'a', schedulerA);
    await _seed(a, 'Home Ranch', 6 * 60);
    await a.read(reminderSyncProvider).run();
    final storedA = await _stored(a);
    expect(storedA, isNotEmpty);
    expect(storedA.keys.toSet(), schedulerA.held.keys.toSet());
    await a
        .read(localSettingsRepositoryProvider)
        .setValue(
          ReminderSync.scheduledAtKey,
          jsonEncode({
            for (final MapEntry(:key, :value) in storedA.entries)
              '$key': value
                  .add(const Duration(hours: 3))
                  .toUtc()
                  .toIso8601String(),
            '123456789': '2026-12-02T12:00:00.000Z',
          }),
        );
    final zip =
        (await a
                .read(backupServiceProvider)
                .export(localDate: DateTime(2026, 12, 1)))
            .copySync(p.join(tmp.path, 'backup.zip'));
    a.dispose();

    // Phone B has its own chore at 9:00, scheduled and stored.
    final schedulerB = FakeNotificationScheduler();
    final b = _phone(tmp, 'b', schedulerB);
    await _seed(b, 'Creek Place', 9 * 60);
    final syncBefore = b.read(reminderSyncProvider);
    await syncBefore.run();
    final ownIds = schedulerB.held.keys.toSet();
    expect(ownIds, isNotEmpty);
    expect((await _stored(b)).keys.toSet(), ownIds);

    // B restores A's backup: the key is cleared, not carried over.
    final service = b.read(backupServiceProvider);
    await service.restore(await service.prepareRestore(zip));
    expect(
      await b
          .read(localSettingsRepositoryProvider)
          .getValue(ReminderSync.scheduledAtKey),
      isNull,
    );
    // A new ReminderSync for the new database: no instants kept in memory.
    final syncAfter = b.read(reminderSyncProvider);
    expect(identical(syncAfter, syncBefore), isFalse);

    // Its first run rebuilds the key from what B now holds.
    schedulerB.clearCalls();
    await syncAfter.run();
    final planned = await syncAfter.plan();
    expect(planned, isNotEmpty);
    final held = schedulerB.held;
    // The restored chore's reminders, each once; B's own are canceled.
    // S04-20's last notification has one fixed id on every phone: it stays.
    expect(held.keys.toSet().intersection(ownIds), {scheduleEndsId});
    expect(
      held.values
          .where((n) => n.id != scheduleEndsId)
          .every((n) => '${n.title} ${n.body}'.contains('Home Ranch')),
      isTrue,
      reason: '${held.values.map((n) => '${n.title} / ${n.body}').toSet()}',
    );
    final scheduledIds = schedulerB.scheduled.map((r) => r.id).toList();
    expect(scheduledIds.toSet(), hasLength(scheduledIds.length));
    expect(scheduledIds.toSet(), held.keys.toSet());
    final rebuilt = await _stored(b);
    expect(rebuilt.keys.toSet(), held.keys.toSet());
    expect(rebuilt.containsKey(123456789), isFalse);
    for (final MapEntry(key: id, value: instant) in rebuilt.entries) {
      expect(instant, schedulerB.instants[id], reason: '$id');
    }

    // The run after makes no call at all.
    schedulerB.clearCalls();
    await b.read(reminderSyncProvider).run();
    expect(schedulerB.calls, isEmpty);
    expect(await _stored(b), rebuilt);
    b.dispose();
  });
}
