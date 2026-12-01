// S03-4: the reminder settings in `local_settings`, and the chore editor's
// Name rule in the repository (D11).
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/settings_store.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late LocalSettingsRepository settings;

  setUp(() {
    data = TestData();
    settings = LocalSettingsRepository(data.db, clock: data.stamps.clock);
  });
  tearDown(() => data.close());

  Future<Map<String, String>> storedReminderRows() async {
    final rows = await (data.db.select(
      data.db.localSettings,
    )..where((s) => s.key.like('reminders.%') & s.deletedAt.isNull())).get();
    return {for (final row in rows) row.key: row.value};
  }

  test('S03-4 AC5: the settings repository is a SettingsStore', () {
    expect(settings, isA<SettingsStore>());
  });

  test(
    'S03-4 AC5: load on an empty local_settings gives the defaults',
    () async {
      expect(await ReminderSettings.load(settings), ReminderSettings());
    },
  );

  test('S03-4 AC5: save writes the notes\' keys to local_settings, and load reads them', () async {
    final changed = ReminderSettings(
      monthlyDay: 15,
      monthlyTime: 18 * 60 + 30,
      windowClosing: false,
      time: 6 * 60 + 30,
      chores: false,
    );
    await changed.save(settings);
    expect(await storedReminderRows(), {
      'reminders.onlyMonthly': 'false',
      'reminders.monthly': 'true',
      'reminders.monthlyDay': '15',
      'reminders.monthlyTime': '18:30',
      'reminders.windowOpens': 'true',
      'reminders.windowMidpoint': 'true',
      'reminders.windowClosing': 'false',
      'reminders.time': '06:30',
      'reminders.reportDue': 'true',
      'reminders.chores': 'false',
    });
    expect(await ReminderSettings.load(settings), changed);

    // Saved again: the same rows are updated, not added.
    await changed.copyWith(chores: true).save(settings);
    final count = await data.db
        .customSelect(
          "SELECT COUNT(*) AS n FROM local_settings WHERE key LIKE 'reminders.%'",
        )
        .getSingle();
    expect(count.read<int>('n'), 10);
    expect((await ReminderSettings.load(settings)).chores, isTrue);
  });

  test(
    'S03-4 AC5: invalid stored values fall back to their defaults',
    () async {
      await settings.setValues({
        ReminderSettingKeys.monthlyDay: '31',
        ReminderSettingKeys.monthlyTime: '25:00',
        ReminderSettingKeys.reportDue: 'maybe',
        ReminderSettingKeys.chores: 'false',
      });
      expect(
        await ReminderSettings.load(settings),
        ReminderSettings(chores: false),
      );
    },
  );

  test('S03-4 AC5: a removed key gives its default', () async {
    await ReminderSettings(windowOpens: false).save(settings);
    await settings.remove(ReminderSettingKeys.windowOpens);
    expect((await ReminderSettings.load(settings)).windowOpens, isTrue);
    // Saving again brings the removed row back.
    await ReminderSettings(windowOpens: false).save(settings);
    expect((await ReminderSettings.load(settings)).windowOpens, isFalse);
  });

  test(
    'S03-4 AC4: setValues writes in one transaction: a failure leaves nothing',
    () async {
      await settings.currentUserId();
      // A trigger that refuses one key makes the second write fail.
      await data.db.customStatement('''
      CREATE TRIGGER refuse BEFORE INSERT ON local_settings
      WHEN NEW.key = 'reminders.chores'
      BEGIN SELECT RAISE(ABORT, 'refused'); END
    ''');
      await expectLater(ReminderSettings().save(settings), throwsA(anything));
      expect(await storedReminderRows(), isEmpty);
    },
  );

  test('S03-4: setValue still stores one key', () async {
    await settings.setValue(SettingKeys.lastPropertyId, 'p1');
    expect(await settings.getValue(SettingKeys.lastPropertyId), 'p1');
    await settings.setValue(SettingKeys.lastPropertyId, 'p2');
    expect(await settings.getValue(SettingKeys.lastPropertyId), 'p2');
  });

  group('S03-4 AC8 and D11: the Name rule in the repository', () {
    late ReminderRepository reminders;
    late Property property;

    setUp(() async {
      reminders = ReminderRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
      );
      property = await data.property();
    });

    ReminderFields named(String title) => ReminderFields(
      propertyId: property.id,
      title: title,
      ruleKind: ReminderRuleKind.weekly,
      weekdays: const [1],
      timeOfDay: 8 * 60,
    );

    test('S03-4 AC8: a name over 100 characters is refused before anything is written', () async {
      await expectLater(
        reminders.add(named('a' * 101)),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            'Use 100 characters or fewer',
          ),
        ),
      );
      expect(await data.rawCount('reminders'), 0);
      final added = await reminders.add(named('🦌' * 100));
      expect(added.title, '🦌' * 100);
    });

    test(
      'S03-4 AC8 and S03-31: an update checks the name only when it changes',
      () async {
        final added = await reminders.add(named('Fill feeders'));
        await expectLater(
          reminders.update(added.id, named('b' * 101)),
          throwsArgumentError,
        );
        // A long name stored below the checks (another phone) doesn't block
        // turning the chore off.
        await (data.db.update(data.db.reminders)
              ..where((r) => r.id.equals(added.id)))
            .write(RemindersCompanion(title: Value('c' * 150)));
        final off = await reminders.update(
          added.id,
          ReminderFields(
            propertyId: property.id,
            title: 'c' * 150,
            ruleKind: ReminderRuleKind.weekly,
            weekdays: const [1],
            timeOfDay: 8 * 60,
            enabled: false,
          ),
        );
        expect(off.enabled, isFalse);
      },
    );
  });
}
