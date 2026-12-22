import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/settings_store.dart';

/// A [SettingsStore] in memory, recording each `setValues` call.
class MemorySettings implements SettingsStore {
  MemorySettings([Map<String, String>? values]) : values = {...?values};

  final Map<String, String> values;
  final writes = <Map<String, String>>[];

  @override
  Future<String?> getValue(String key) async => values[key];

  @override
  Future<void> setValues(Map<String, String> values) async {
    writes.add({...values});
    this.values.addAll(values);
  }
}

void main() {
  group('S03-4 AC5: ReminderSettings.load', () {
    test('S03-4 AC5: missing keys give the defaults', () async {
      final settings = await ReminderSettings.load(MemorySettings());
      expect(settings, ReminderSettings());
      expect(settings.onlyMonthly, isFalse);
      expect(settings.monthly, isTrue);
      expect(settings.monthlyDay, 1);
      expect(settings.monthlyTime, 8 * 60);
      expect(settings.windowOpens, isTrue);
      expect(settings.windowMidpoint, isTrue);
      expect(settings.windowClosing, isTrue);
      expect(settings.time, 8 * 60);
      expect(settings.reportDue, isTrue);
      expect(settings.chores, isTrue);
    });

    test('S03-4 AC5: stored values are read', () async {
      final settings = await ReminderSettings.load(
        MemorySettings({
          ReminderSettingKeys.onlyMonthly: 'true',
          ReminderSettingKeys.monthly: 'false',
          ReminderSettingKeys.monthlyDay: '28',
          ReminderSettingKeys.monthlyTime: '18:30',
          ReminderSettingKeys.windowOpens: 'false',
          ReminderSettingKeys.windowMidpoint: 'false',
          ReminderSettingKeys.windowClosing: 'false',
          ReminderSettingKeys.time: '06:05',
          ReminderSettingKeys.reportDue: 'false',
          ReminderSettingKeys.chores: 'false',
        }),
      );
      expect(
        settings,
        ReminderSettings(
          onlyMonthly: true,
          monthly: false,
          monthlyDay: 28,
          monthlyTime: 18 * 60 + 30,
          windowOpens: false,
          windowMidpoint: false,
          windowClosing: false,
          time: 6 * 60 + 5,
          reportDue: false,
          chores: false,
        ),
      );
    });

    test(
      'S03-4 AC5: monthly day "31" gives 1, and other invalid days give 1',
      () async {
        for (final day in ['31', '29', '0', '-1', 'x', '', '1.5', ' ']) {
          final settings = await ReminderSettings.load(
            MemorySettings({ReminderSettingKeys.monthlyDay: day}),
          );
          expect(settings.monthlyDay, 1, reason: day);
        }
      },
    );

    test(
      'S03-4 AC5: time "25:00" gives 08:00, and other invalid times give 08:00',
      () async {
        for (final time in [
          '25:00',
          '24:00',
          '12:60',
          '8.00',
          '0800',
          '-1:00',
          'noon',
          '',
          '08:00:00',
        ]) {
          final settings = await ReminderSettings.load(
            MemorySettings({
              ReminderSettingKeys.monthlyTime: time,
              ReminderSettingKeys.time: time,
            }),
          );
          expect(settings.monthlyTime, 8 * 60, reason: time);
          expect(settings.time, 8 * 60, reason: time);
        }
      },
    );

    test(
      'S03-4 AC5: valid edge times are read: 00:00, 23:59 and 7:05',
      () async {
        for (final (text, minutes) in [
          ('00:00', 0),
          ('23:59', 1439),
          ('7:05', 7 * 60 + 5),
        ]) {
          final settings = await ReminderSettings.load(
            MemorySettings({ReminderSettingKeys.time: text}),
          );
          expect(settings.time, minutes, reason: text);
        }
      },
    );

    test('S03-4 AC5: "maybe" gives the switch\'s default', () async {
      final all = {
        for (final key in [
          ReminderSettingKeys.onlyMonthly,
          ReminderSettingKeys.monthly,
          ReminderSettingKeys.windowOpens,
          ReminderSettingKeys.windowMidpoint,
          ReminderSettingKeys.windowClosing,
          ReminderSettingKeys.reportDue,
          ReminderSettingKeys.chores,
        ])
          key: 'maybe',
      };
      final settings = await ReminderSettings.load(MemorySettings(all));
      expect(settings, ReminderSettings());
      // "TRUE" and "1" aren't switches either.
      final other = await ReminderSettings.load(
        MemorySettings({
          ReminderSettingKeys.onlyMonthly: 'TRUE',
          ReminderSettingKeys.monthly: '0',
        }),
      );
      expect(other.onlyMonthly, isFalse);
      expect(other.monthly, isTrue);
    });

    test('S03-4 AC5: one invalid value leaves the others as stored', () async {
      final settings = await ReminderSettings.load(
        MemorySettings({
          ReminderSettingKeys.monthlyDay: '31',
          ReminderSettingKeys.monthlyTime: '06:30',
          ReminderSettingKeys.chores: 'false',
        }),
      );
      expect(
        settings,
        ReminderSettings(monthlyTime: 6 * 60 + 30, chores: false),
      );
    });
  });

  group('S03-4 AC5: save', () {
    test(
      'S03-4 AC5: save writes the ten keys of the notes, together',
      () async {
        final store = MemorySettings();
        await ReminderSettings(
          onlyMonthly: true,
          monthlyDay: 15,
          monthlyTime: 18 * 60 + 30,
          windowMidpoint: false,
          time: 7 * 60,
        ).save(store);
        expect(store.writes, hasLength(1));
        expect(store.writes.single, {
          'reminders.onlyMonthly': 'true',
          'reminders.monthly': 'true',
          'reminders.monthlyDay': '15',
          'reminders.monthlyTime': '18:30',
          'reminders.windowOpens': 'true',
          'reminders.windowMidpoint': 'false',
          'reminders.windowClosing': 'true',
          'reminders.time': '07:00',
          'reminders.reportDue': 'true',
          'reminders.chores': 'true',
        });
      },
    );

    test('S03-4 AC5: what save writes, load reads back', () async {
      final store = MemorySettings();
      final settings = ReminderSettings(
        monthly: false,
        monthlyDay: 28,
        monthlyTime: 0,
        windowOpens: false,
        windowClosing: false,
        time: 1439,
        reportDue: false,
        chores: false,
      );
      await settings.save(store);
      expect(await ReminderSettings.load(store), settings);
    });

    test('S03-4 AC5: the keys are the notes\' keys', () {
      expect(ReminderSettingKeys.all, [
        'reminders.onlyMonthly',
        'reminders.monthly',
        'reminders.monthlyDay',
        'reminders.monthlyTime',
        'reminders.windowOpens',
        'reminders.windowMidpoint',
        'reminders.windowClosing',
        'reminders.time',
        'reminders.reportDue',
        'reminders.chores',
      ]);
      expect(ReminderSettings().toStored().keys, ReminderSettingKeys.all);
    });
  });

  group('S03-4 AC2: only the monthly notification', () {
    test('S03-4 AC2: turning it on turns the monthly notification on and keeps the other values', () {
      final before = ReminderSettings(
        monthly: false,
        windowOpens: false,
        reportDue: false,
      );
      final on = before.withOnlyMonthly(true);
      expect(on.onlyMonthly, isTrue);
      expect(on.monthly, isTrue);
      expect(on.windowOpens, isFalse);
      expect(on.windowMidpoint, isTrue);
      expect(on.reportDue, isFalse);
      expect(on.chores, isTrue);
      final off = on.withOnlyMonthly(false);
      expect(off, before.copyWith(monthly: true));
    });
  });

  test('S03-4 AC3: ordinalDay gives 1st to 28th', () {
    expect(
      [for (var d = 1; d <= 28; d++) ordinalDay(d)],
      [
        '1st', '2nd', '3rd', '4th', '5th', '6th', '7th', '8th', '9th', //
        '10th', '11th', '12th', '13th', '14th', '15th', '16th', '17th', //
        '18th', '19th', '20th', '21st', '22nd', '23rd', '24th', '25th', //
        '26th', '27th', '28th',
      ],
    );
  });

  test('S03-4 AC5: storedTimeOfDay writes HH:mm', () {
    expect(storedTimeOfDay(0), '00:00');
    expect(storedTimeOfDay(8 * 60), '08:00');
    expect(storedTimeOfDay(18 * 60 + 30), '18:30');
    expect(storedTimeOfDay(1439), '23:59');
    expect(() => storedTimeOfDay(1440), throwsRangeError);
  });

  group('S09-9: one choice of three, on the keys stored today (P5)', () {
    test(
      'S09-9: the defaults are "All reminders"; "Only the monthly plan '
      'notification" is "Monthly summary only"; every kind off is "None"',
      () {
        expect(ReminderSettings().choice, ReminderChoice.all);
        expect(
          ReminderSettings(onlyMonthly: true).choice,
          ReminderChoice.monthlyOnly,
        );
        expect(
          ReminderSettings(
            monthly: false,
            windowOpens: false,
            windowMidpoint: false,
            windowClosing: false,
            reportDue: false,
            chores: false,
          ).choice,
          ReminderChoice.none,
        );
        // One kind on is still "All reminders".
        expect(
          ReminderSettings(
            monthly: false,
            windowOpens: false,
            windowMidpoint: false,
            windowClosing: false,
            reportDue: false,
          ).choice,
          ReminderChoice.all,
        );
      },
    );

    test('S09-9: each choice stores only today\'s keys and reads back as '
        'itself; days and times are kept', () {
      final start = ReminderSettings(monthlyDay: 9, time: 7 * 60);
      for (final choice in ReminderChoice.values) {
        final chosen = start.withChoice(choice);
        expect(chosen.toStored().keys.toSet(), ReminderSettingKeys.all.toSet());
        final back = ReminderSettings.fromStored((k) => chosen.toStored()[k]);
        expect(back.choice, choice, reason: choice.name);
        expect(back.monthlyDay, 9);
        expect(back.time, 7 * 60);
      }
    });

    test('S09-9: "None" plans nothing; "Monthly summary only" plans the '
        'monthly one alone; "All reminders" from "None" turns every kind '
        'on, and from "Monthly summary only" brings back the kinds as they '
        'were', () {
      final none = ReminderSettings().withChoice(ReminderChoice.none);
      expect(none.monthlyOn, isFalse);
      expect(none.windowOpensOn || none.reportDueOn || none.choresOn, isFalse);

      final custom = ReminderSettings(reportDue: false);
      final monthly = custom.withChoice(ReminderChoice.monthlyOnly);
      expect(monthly.monthlyOn, isTrue);
      expect(monthly.windowOpensOn || monthly.choresOn, isFalse);
      final back = monthly.withChoice(ReminderChoice.all);
      expect(back.reportDue, isFalse);
      expect(back.windowOpens, isTrue);

      final all = none.withChoice(ReminderChoice.all);
      expect(all, ReminderSettings());
    });

    test('S09-9 (QA round 1, observation 1): "None", then "Monthly summary '
        'only", then "All reminders" turns every kind on, not the monthly '
        'one alone', () {
      final path = ReminderSettings()
          .withChoice(ReminderChoice.none)
          .withChoice(ReminderChoice.monthlyOnly)
          .withChoice(ReminderChoice.all);
      expect(path, ReminderSettings());
      expect(path.choice, ReminderChoice.all);
      // With one other kind on, "All reminders" keeps the kinds as stored.
      final kept = ReminderSettings(
        onlyMonthly: true,
        windowOpens: false,
        windowMidpoint: false,
        windowClosing: false,
        reportDue: false,
      ).withChoice(ReminderChoice.all);
      expect(kept.chores, isTrue);
      expect(kept.windowOpens, isFalse);
      expect(kept.onlyMonthly, isFalse);
    });
  });
}
