// S04-48 (O48, observation 68): with chore reminders on, a practice chore
// counts toward the last notification only while its practice (by its
// `practiceKey`) is in a saved version in effect on today or a later day,
// in a year its plan covers and the practice applies in. A custom chore
// counts as today.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/plan_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_ends.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_input.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import 'reminder_fixtures.dart';

/// Now, as a wall-clock value: 2026-12-04 10:00 (AC1's today).
final _now = at(2026, 12, 4, 10);

/// Every reminder kind off.
final _allOff = ReminderSettings(
  monthly: false,
  windowOpens: false,
  windowMidpoint: false,
  windowClosing: false,
  reportDue: false,
  chores: false,
);

/// Chore reminders on ("Only the monthly plan notification" off), the
/// window reminders and the monthly notification off (AC1).
final _choresOnly = _allOff.copyWith(chores: true);

/// A chore for [practiceKey], enabled unless said.
ChoreInfo _practiceChore(String practiceKey, {bool enabled = true}) =>
    ChoreInfo(
      id: 'c-$practiceKey',
      practiceKey: practiceKey,
      rule: ChoreRule.weekly([1, 3, 5], timeOfDay: 7 * 60),
      enabled: enabled,
    );

/// A custom chore, enabled unless said.
ChoreInfo _customChore({bool enabled = true}) => ChoreInfo(
  id: 'c-custom',
  title: 'Check game cameras',
  rule: ChoreRule.weekly([6], timeOfDay: 9 * 60),
  enabled: enabled,
);

bool _could(
  ReminderSettings settings,
  List<PropertyScheduleInput> properties, {
  DateTime? now,
}) => remindersCouldCome(
  now: now ?? _now,
  settings: settings,
  properties: properties,
);

/// What a run plans from [now] over [horizonDays]: S03-3's reminders with
/// the last one.
List<PlannedNotification> _plan({
  DateTime? now,
  required ReminderSettings settings,
  required List<PropertyScheduleInput> properties,
  int horizonDays = defaultHorizonDays,
}) {
  final when = now ?? _now;
  return withScheduleEnds(
    now: when,
    settings: settings,
    properties: properties,
    others: planReminders(
      now: when,
      settings: settings,
      properties: properties,
      horizonDays: horizonDays,
    ),
    horizonDays: horizonDays,
  );
}

/// Whether [plans.planOn] gives the practice [key] on some day from [today]
/// through [through]: the day-by-day reading [PropertyPlans.hasPracticeFrom]
/// must agree with.
bool _bruteForce(
  PropertyPlans plans,
  String key,
  DateTime today,
  DateTime through,
) {
  for (
    var day = DateTime.utc(today.year, today.month, today.day);
    !day.isAfter(through);
    day = DateTime.utc(day.year, day.month, day.day + 1)
  ) {
    final practices = plans.planOn(day)?.practices ?? const [];
    if (practices.any((p) => p.practiceKey == key)) return true;
  }
  return false;
}

/// Asserts that a chore that doesn't count also brings nothing: no reminder
/// over 1,096 days from [now], and no last notification.
void _expectNothing(
  PropertyScheduleInput property, {
  DateTime? now,
  String reason = '',
}) {
  expect(_could(_choresOnly, [property], now: now), isFalse, reason: reason);
  expect(
    _plan(
      now: now,
      settings: _choresOnly,
      properties: [property],
      horizonDays: 1096,
    ),
    isEmpty,
    reason: reason,
  );
  expect(
    _plan(now: now, settings: _choresOnly, properties: [property]),
    isEmpty,
    reason: reason,
  );
}

void main() {
  group('S04-48 AC1: a practice chore counts only while its practice '
      'applies from today on', () {
    test('S04-48 AC1: a plan for 2018 to 2020 with the practice doesn\'t '
        'count (observation 68\'s case)', () {
      final property = hilltop(
        versions: [version(startYear: 2018, endYear: 2020)],
        practices: [burn],
        chores: [_practiceChore('burn')],
      );
      expect(property.plans.hasPracticeFrom(_now, 'burn'), isFalse);
      _expectNothing(property);
    });

    test('S04-48 AC1: a plan "2024 onward" with the practice counts', () {
      final property = hilltop(
        versions: [version(startYear: 2024)],
        practices: [burn],
        chores: [_practiceChore('burn')],
      );
      expect(property.plans.hasPracticeFrom(_now, 'burn'), isTrue);
      expect(_could(_choresOnly, [property]), isTrue);
      expect(
        _plan(settings: _choresOnly, properties: [property]).map((n) => n.kind),
        contains(ReminderKind.scheduleEnds),
      );
    });

    test('S04-48 AC1: in an ongoing plan, the practice limited to 2025 '
        'doesn\'t count; limited to 2027 counts', () {
      PropertyScheduleInput limited(int year) => hilltop(
        versions: [version(startYear: 2024)],
        practices: [
          practice(
            'Prescribed burning',
            Activity.habitatControl,
            12,
            3,
            key: 'burn',
            years: [year],
          ),
        ],
        chores: [_practiceChore('burn')],
      );
      expect(limited(2025).plans.hasPracticeFrom(_now, 'burn'), isFalse);
      _expectNothing(limited(2025));
      expect(limited(2027).plans.hasPracticeFrom(_now, 'burn'), isTrue);
      expect(_could(_choresOnly, [limited(2027)]), isTrue);
    });

    test('S04-48 AC1: the version in effect today lacks the practice, and a '
        'version from Jan 1, 2027 has it (the same practiceKey): counts', () {
      final property = hilltop(
        versions: [
          version(
            status: PlanVersionStatus.superseded,
            startYear: 2024,
            to: DateTime.utc(2026, 12, 31),
          ),
          version(
            id: 'v2',
            number: 2,
            startYear: 2024,
            from: DateTime.utc(2027),
          ),
        ],
        practicesByVersion: {
          'v1': [brush],
          'v2': [brush, burn],
        },
        chores: [_practiceChore('burn')],
      );
      expect(property.planOn(_now)!.practices, [brush]);
      expect(property.plans.hasPracticeFrom(_now, 'burn'), isTrue);
      expect(_could(_choresOnly, [property]), isTrue);
    });

    test('S04-48 AC1: a version from Jan 1, 2027 drops the practice: counts '
        'on Dec 31, 2026, and doesn\'t on Jan 1, 2027', () {
      final property = hilltop(
        versions: [
          version(
            status: PlanVersionStatus.superseded,
            startYear: 2024,
            to: DateTime.utc(2026, 12, 31),
          ),
          version(
            id: 'v2',
            number: 2,
            startYear: 2024,
            from: DateTime.utc(2027),
          ),
        ],
        practicesByVersion: {
          'v1': [brush, burn],
          'v2': [brush],
        },
        chores: [_practiceChore('burn')],
      );
      final dec31 = at(2026, 12, 31, 10);
      final jan1 = at(2027, 1, 1, 10);
      expect(property.plans.hasPracticeFrom(dec31, 'burn'), isTrue);
      expect(_could(_choresOnly, [property], now: dec31), isTrue);
      expect(property.plans.hasPracticeFrom(jan1, 'burn'), isFalse);
      // The plan still counts (brush), but the chore is for burn.
      expect(property.plans.hasPracticesFrom(jan1), isTrue);
      _expectNothing(property, now: jan1);
    });

    test('S04-48 AC1: a plan for 2026 only, the practice\'s window Dec-Feb: '
        'counts on Dec 31, 2026, and doesn\'t on Jan 1, 2027', () {
      final property = hilltop(
        versions: [version(startYear: 2026, endYear: 2026)],
        practices: [
          practice('Winter burn', Activity.habitatControl, 12, 2, key: 'burn'),
        ],
        chores: [_practiceChore('burn')],
      );
      for (final now in [at(2026, 12, 31), at(2026, 12, 31, 23, 59)]) {
        expect(property.plans.hasPracticeFrom(now, 'burn'), isTrue);
        expect(_could(_choresOnly, [property], now: now), isTrue);
      }
      for (final now in [at(2027, 1, 1), at(2027, 1, 1, 10)]) {
        expect(property.plans.hasPracticeFrom(now, 'burn'), isFalse);
        _expectNothing(property, now: now);
      }
    });

    test('S04-48 AC1: the practice only in a draft, or only in a version '
        'never in effect, doesn\'t count', () {
      final draft = hilltop(
        versions: [
          version(startYear: 2024),
          version(
            id: 'v2',
            number: 2,
            status: PlanVersionStatus.draft,
            startYear: 2024,
            from: DateTime.utc(2026, 6),
          ),
        ],
        practicesByVersion: {
          'v1': [brush],
          'v2': [brush, burn],
        },
        chores: [_practiceChore('burn')],
      );
      final neverInEffect = hilltop(
        versions: [
          version(startYear: 2024),
          version(
            id: 'v2',
            number: 2,
            status: PlanVersionStatus.superseded,
            startYear: 2024,
            from: DateTime.utc(2027, 6),
            to: DateTime.utc(2027, 5, 31),
          ),
        ],
        practicesByVersion: {
          'v1': [brush],
          'v2': [brush, burn],
        },
        chores: [_practiceChore('burn')],
      );
      expect(neverInEffect.plans.versions[1].isEverInEffect, isFalse);
      for (final property in [draft, neverInEffect]) {
        expect(property.plans.hasPracticeFrom(_now, 'burn'), isFalse);
        _expectNothing(property);
      }
    });

    test('S04-48 AC1: the plan in effect from today has other practices but '
        'not this one: the chore doesn\'t count, so nothing is planned', () {
      final property = hilltop(
        practices: [
          for (final p in s033Practices)
            if (p.practiceKey != 'burn') p,
        ],
        chores: [_practiceChore('burn')],
      );
      expect(property.plans.hasPracticesFrom(_now), isTrue);
      expect(property.plans.hasPracticeFrom(_now, 'burn'), isFalse);
      _expectNothing(property);
    });

    test('S04-48 AC1: hasPracticeFrom agrees with planOn read day by day for '
        'each practice key, and with hasPracticesFrom for any key, on 300 '
        'seeded plans', () {
      final random = Random(20261205);
      var yes = 0;
      var no = 0;
      for (var i = 0; i < 300; i++) {
        final plans = _randomPlans(random, 'R$i');
        final today = DateTime.utc(
          2024 + random.nextInt(8),
          1 + random.nextInt(12),
          1 + random.nextInt(28),
        );
        for (final key in _keys) {
          // Plans start by 2032 and end by 2038: nothing changes after 2042.
          final expected = _bruteForce(
            plans,
            key,
            today,
            DateTime.utc(2042, 12, 31),
          );
          expect(
            plans.hasPracticeFrom(today, key),
            expected,
            reason: 'plan $i, $key on $today: ${plans.versions}',
          );
          expected ? yes++ : no++;
        }
        expect(
          plans.hasPracticesFrom(today),
          _keys.any((key) => plans.hasPracticeFrom(today, key)),
          reason: 'plan $i on $today',
        );
      }
      expect(yes, greaterThan(100), reason: '$yes');
      expect(no, greaterThan(100), reason: '$no');
    });
  });

  group('S04-48 AC2: custom chores, disabled chores and the other kinds', () {
    final ended = [version(startYear: 2018, endYear: 2020)];

    test('S04-48 AC2: with chore reminders on, an enabled custom chore '
        'counts as today, whatever the plan', () {
      for (final property in [
        hilltop(chores: [_customChore()]),
        hilltop(versions: const [], chores: [_customChore()]),
        hilltop(versions: ended, practices: [burn], chores: [_customChore()]),
        hilltop(practices: [burn], chores: [_customChore()]),
        // A practice chore that doesn't count beside it changes nothing.
        hilltop(
          versions: ended,
          practices: [burn],
          chores: [_practiceChore('burn'), _customChore()],
        ),
      ]) {
        expect(_could(_choresOnly, [property]), isTrue);
        expect(
          _plan(
            settings: _choresOnly,
            properties: [property],
          ).where((n) => n.kind == ReminderKind.scheduleEnds),
          hasLength(1),
        );
      }
    });

    test('S04-48 AC2: a disabled chore never counts, custom or for a '
        'practice that applies', () {
      for (final property in [
        hilltop(chores: [_customChore(enabled: false)]),
        hilltop(
          practices: [burn],
          chores: [_practiceChore('burn', enabled: false)],
        ),
      ]) {
        expect(_could(_choresOnly, [property]), isFalse);
        expect(_plan(settings: _choresOnly, properties: [property]), isEmpty);
      }
    });

    test('S04-48 AC2: "Only the monthly plan notification", and the monthly '
        'notification with chore reminders off, don\'t count a chore alone '
        '(S04-41 AC2)', () {
      for (final settings in [
        _allOff.copyWith(chores: true, onlyMonthly: true),
        ReminderSettings(onlyMonthly: true),
        _allOff.copyWith(monthly: true),
      ]) {
        for (final property in [
          hilltop(chores: [_customChore()]),
          hilltop(
            versions: ended,
            practices: [burn],
            chores: [_practiceChore('burn'), _customChore()],
          ),
        ]) {
          expect(_could(settings, [property]), isFalse, reason: '$settings');
          expect(_plan(settings: settings, properties: [property]), isEmpty);
        }
      }
    });

    test('S04-48 AC2: window reminders, the monthly notification and report '
        'reminders count as before', () {
      final withPlan = hilltop(practices: s033Practices);
      final endedPlan = hilltop(versions: ended, practices: s033Practices);
      final due = hilltop(versions: ended, reportDue: MonthDay(1, 15));
      final notRequired = hilltop(
        versions: ended,
        reportDue: MonthDay(1, 15),
        reportRequirement: ReportRequirement.notRequired,
      );
      for (final settings in [
        _allOff.copyWith(windowOpens: true),
        _allOff.copyWith(windowMidpoint: true),
        _allOff.copyWith(windowClosing: true),
        _allOff.copyWith(monthly: true),
      ]) {
        expect(_could(settings, [withPlan]), isTrue, reason: '$settings');
        expect(_could(settings, [endedPlan]), isFalse, reason: '$settings');
      }
      for (final settings in [
        _allOff.copyWith(monthly: true),
        _allOff.copyWith(reportDue: true),
      ]) {
        expect(_could(settings, [due]), isTrue, reason: '$settings');
        expect(_could(settings, [notRequired]), isFalse, reason: '$settings');
      }
      expect(_could(_allOff.copyWith(windowOpens: true), [due]), isFalse);
    });
  });

  group('S04-48 AC3: the rule never says no reminder can come when one '
      'would', () {
    test('S04-48 AC3: seeded random properties with practice and custom '
        'chores, enabled and not, practices kept, added and dropped across '
        'versions, every combination of the settings: any notification '
        'from planReminders over 1,096 days means remindersCouldCome', () {
      final random = Random(2026120548);
      final nows = [
        at(2026, 12, 4, 10),
        at(2026, 12, 31, 23, 59),
        at(2027, 1, 1, 0, 1),
        at(2028, 6, 30, 12),
        at(2030, 1, 1, 9),
      ];
      final settingsList = [
        for (var bits = 0; bits < 128; bits++)
          ReminderSettings(
            onlyMonthly: bits & 1 != 0,
            monthly: bits & 2 != 0,
            windowOpens: bits & 4 != 0,
            windowMidpoint: bits & 8 != 0,
            windowClosing: bits & 16 != 0,
            reportDue: bits & 32 != 0,
            chores: bits & 64 != 0,
            monthlyDay: 1 + random.nextInt(ReminderSettings.maxMonthlyDay),
            time: random.nextInt(24 * 60),
            monthlyTime: random.nextInt(24 * 60),
          ),
      ];
      var could = 0;
      var couldNot = 0;
      var narrowed = 0;
      var keptAddedDropped = 0;
      for (var set = 0; set < 30; set++) {
        final properties = [
          for (var p = 0, n = 1 + random.nextInt(2); p < n; p++)
            _randomProperty(random, 'S${set}P$p'),
        ];
        if (properties.any((p) => _keysChangeAcrossVersions(p.plans))) {
          keptAddedDropped++;
        }
        final onlyPracticeChores = properties.every(
          (p) => p.chores.every((c) => !c.enabled || !c.isCustom),
        );
        final anyPracticeChore = properties.any(
          (p) => p.chores.any((c) => c.enabled && !c.isCustom),
        );
        for (final now in nows) {
          for (final settings in settingsList) {
            if (remindersCouldCome(
              now: now,
              settings: settings,
              properties: properties,
            )) {
              could++;
              continue;
            }
            couldNot++;
            final planned = planReminders(
              now: now,
              settings: settings,
              properties: properties,
              horizonDays: 1096,
            );
            expect(
              planned,
              isEmpty,
              reason:
                  'set $set on $now with $settings: '
                  '${planned.map((n) => n.key).take(3)}',
            );
            expect(
              withScheduleEnds(
                now: now,
                settings: settings,
                properties: properties,
                others: planned,
              ),
              isEmpty,
            );
            if (settings.choresOn && onlyPracticeChores && anyPracticeChore) {
              narrowed++;
            }
          }
        }
      }
      expect(could, greaterThan(1000), reason: '$could');
      expect(couldNot, greaterThan(1000), reason: '$couldNot');
      // S04-48's narrowing is exercised: chore reminders on, only practice
      // chores enabled, and still no reminder.
      expect(narrowed, greaterThanOrEqualTo(50), reason: '$narrowed');
      expect(keptAddedDropped, greaterThan(10), reason: '$keptAddedDropped');
    });
  });
}

/// The practice keys the random plans draw from, so later versions keep,
/// add and drop the same practices.
const _keys = ['k0', 'k1', 'k2', 'k3'];

/// Whether some two versions of [plans] have different practice keys.
bool _keysChangeAcrossVersions(PropertyPlans plans) {
  final sets = {
    for (final version in plans.versions)
      (plans.practicesOf(version.id).map((p) => p.practiceKey).toList()..sort())
          .join(','),
  };
  return sets.length > 1;
}

/// A random property: [_randomPlans], 1 to 3 chores enabled or not (custom,
/// or for a key in [_keys] or one in no plan), and a report due date that
/// may be marked not required.
PropertyScheduleInput _randomProperty(Random random, String id) {
  return PropertyScheduleInput(
    id: id,
    name: 'Ranch $id',
    plans: _randomPlans(random, id),
    reportRequirement: ReportRequirement
        .values[random.nextInt(ReportRequirement.values.length)],
    reportDue: random.nextInt(3) == 0
        ? MonthDay(1 + random.nextInt(12), 1 + random.nextInt(28))
        : null,
    chores: [
      for (var c = 0, n = 1 + random.nextInt(3); c < n; c++)
        _randomChore(random, '$id-c$c'),
    ],
  );
}

/// A chore, enabled two times in three: for a practice key three times in
/// four (one of [_keys], or `gone`, in no plan), custom otherwise.
ChoreInfo _randomChore(Random random, String id) {
  final String? key = random.nextInt(4) == 0
      ? null
      : random.nextInt(8) == 0
      ? 'gone'
      : _keys[random.nextInt(_keys.length)];
  return ChoreInfo(
    id: id,
    practiceKey: key,
    title: key == null ? 'Chore $id' : null,
    enabled: random.nextInt(3) != 0,
    rule: random.nextBool()
        ? ChoreRule.weekly([
            1 + random.nextInt(7),
          ], timeOfDay: random.nextInt(24 * 60))
        : ChoreRule.monthly(
            1 + random.nextInt(31),
            timeOfDay: random.nextInt(24 * 60),
          ),
  );
}

/// Up to 3 random versions (drafts, active, superseded; some never in
/// effect), each with a random subset of [_keys]: a later version keeps,
/// adds or drops practices by key. Practices have windows that may wrap the
/// year end and years of their own. Plans start from 2018 to 2032 and end
/// by 2038.
PropertyPlans _randomPlans(Random random, String id) {
  final versions = <PlanVersionInfo>[];
  final practicesByVersion = <String, List<PlannedPracticeInfo>>{};
  final count = random.nextInt(4);
  for (var v = 0; v < count; v++) {
    final versionId = '$id-v$v';
    final startYear = 2018 + random.nextInt(15);
    final endYear = random.nextBool() ? null : startYear + random.nextInt(6);
    final status = const [
      PlanVersionStatus.draft,
      PlanVersionStatus.active,
      PlanVersionStatus.active,
      PlanVersionStatus.superseded,
      PlanVersionStatus.superseded,
    ][random.nextInt(5)];
    final from = status == PlanVersionStatus.draft && random.nextBool()
        ? null
        : DateTime.utc(
            startYear - 1 + random.nextInt(3),
            1 + random.nextInt(12),
            1 + random.nextInt(28),
          );
    final to = from == null || random.nextInt(3) != 0
        ? null
        : DateTime.utc(
            from.year,
            from.month,
            from.day - 30 + random.nextInt(1500),
          );
    versions.add(
      PlanVersionInfo(
        id: versionId,
        versionNumber: v + 1,
        status: status,
        effectiveFrom: from,
        effectiveTo: to,
        startYear: startYear,
        endYear: endYear,
      ),
    );
    practicesByVersion[versionId] = [
      for (final key in _keys)
        if (random.nextBool())
          PlannedPracticeInfo(
            practiceKey: key,
            activity: Activity.values[random.nextInt(Activity.values.length)],
            description: 'Practice $key of $versionId',
            unit: PracticeUnit.acres,
            years: random.nextInt(4) == 0
                ? [startYear + random.nextInt(5)]
                : const [],
            window: random.nextBool()
                ? TimingWindow(10 + random.nextInt(3), 1 + random.nextInt(3))
                : TimingWindow(1 + random.nextInt(12), 1 + random.nextInt(12)),
          ),
    ];
  }
  return PropertyPlans(
    versions: versions,
    practicesByVersion: practicesByVersion,
  );
}
