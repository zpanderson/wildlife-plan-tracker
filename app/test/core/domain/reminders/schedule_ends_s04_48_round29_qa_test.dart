// QA round 29 (2026-12-05): S04-48 (O48). With chore reminders on, a
// practice chore counts toward the last notification only while its
// practice (by its practiceKey) is in a saved version in effect on today or
// a later day, in a year its plan covers and the practice applies in.
// These add the cases the developer's tests leave out (today on a
// version's first day and the day after its last, a practice limited to
// years its plan doesn't cover, a key in no version beside a current plan,
// a chore on another property than the plan with its practice), and an
// independent seeded check that `remindersCouldCome` for one practice
// chore is exactly "planOn gives its key on some day from today", so it
// never says no reminder can come when one will (the developer's reading
// 2), and says yes only while the practice is in the plan.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/plan_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_ends.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_input.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import 'reminder_fixtures.dart';

/// Chore reminders on, every other kind off.
final _choresOnly = ReminderSettings(
  monthly: false,
  windowOpens: false,
  windowMidpoint: false,
  windowClosing: false,
  reportDue: false,
);

/// A chore for [key] that comes every day at 7:00.
ChoreInfo _chore(String key, {String id = 'c1'}) => ChoreInfo(
  id: id,
  practiceKey: key,
  rule: ChoreRule.weekly([1, 2, 3, 4, 5, 6, 7], timeOfDay: 7 * 60),
);

bool _could(List<PropertyScheduleInput> properties, DateTime now) =>
    remindersCouldCome(now: now, settings: _choresOnly, properties: properties);

List<PlannedNotification> _planned(
  List<PropertyScheduleInput> properties,
  DateTime now,
) => withScheduleEnds(
  now: now,
  settings: _choresOnly,
  properties: properties,
  others: planReminders(
    now: now,
    settings: _choresOnly,
    properties: properties,
    horizonDays: 1096,
  ),
);

void main() {
  group('QA S04-48 AC1 (round 29): more pinned cases', () {
    test('QA S04-48 AC1: today on the first day of the only version with '
        'the practice counts; the day after its last day doesn\'t', () {
      final property = hilltop(
        versions: [
          version(
            status: PlanVersionStatus.superseded,
            startYear: 2024,
            from: DateTime.utc(2026, 12, 4),
            to: DateTime.utc(2027, 3, 31),
          ),
          version(
            id: 'v2',
            number: 2,
            startYear: 2024,
            from: DateTime.utc(2027, 4),
          ),
        ],
        practicesByVersion: {
          'v1': [brush, burn],
          'v2': [brush],
        },
        chores: [_chore('burn')],
      );
      expect(_could([property], at(2026, 12, 4, 23, 59)), isTrue);
      expect(_could([property], at(2027, 3, 31, 10)), isTrue);
      expect(_could([property], at(2027, 4, 1, 0, 1)), isFalse);
      expect(_planned([property], at(2027, 4, 1, 0, 1)), isEmpty);
      // The plan still counts (brush), for the window kinds.
      expect(property.plans.hasPracticesFrom(at(2027, 4, 1)), isTrue);
    });

    test('QA S04-48 AC1: a practice limited to 2025 and 2027 in an ongoing '
        'plan counts on 2026-12-04 and through Dec 31, 2027, not on Jan 1, '
        '2028', () {
      final property = hilltop(
        versions: [version(startYear: 2024)],
        practices: [
          practice(
            'Prescribed burning',
            Activity.habitatControl,
            1,
            12,
            key: 'burn',
            years: [2025, 2027],
          ),
        ],
        chores: [_chore('burn')],
      );
      expect(_could([property], at(2026, 12, 4, 10)), isTrue);
      expect(_could([property], at(2027, 12, 31, 23, 59)), isTrue);
      expect(_could([property], at(2028, 1, 1)), isFalse);
      expect(_planned([property], at(2028, 1, 1)), isEmpty);
    });

    test('QA S04-48 AC1: a practice limited to a year its plan doesn\'t '
        'cover (plan 2024 to 2026, practice 2027) doesn\'t count, as planOn '
        'never gives it', () {
      final property = hilltop(
        versions: [version(startYear: 2024, endYear: 2026)],
        practices: [
          practice(
            'Prescribed burning',
            Activity.habitatControl,
            1,
            12,
            key: 'burn',
            years: [2027],
          ),
        ],
        chores: [_chore('burn')],
      );
      for (
        var day = DateTime.utc(2026, 12, 4);
        day.year < 2029;
        day = DateTime.utc(day.year, day.month, day.day + 1)
      ) {
        expect(property.planOn(day)?.practices ?? const [], isEmpty);
      }
      expect(_could([property], at(2026, 12, 4, 10)), isFalse);
      expect(_planned([property], at(2026, 12, 4, 10)), isEmpty);
    });

    test('QA S04-48 AC1: a key in no version, beside a current "2024 '
        'onward" plan, doesn\'t count', () {
      final property = hilltop(
        versions: [version(startYear: 2024)],
        practices: s033Practices,
        chores: [_chore('gone')],
      );
      expect(property.plans.hasPracticesFrom(at(2026, 12, 4)), isTrue);
      expect(property.plans.hasPracticeFrom(at(2026, 12, 4), 'gone'), isFalse);
      expect(_could([property], at(2026, 12, 4, 10)), isFalse);
      expect(_planned([property], at(2026, 12, 4, 10)), isEmpty);
    });

    test('QA S04-48 AC1: a chore counts by its own property\'s plans: one on '
        'a ranch whose plan ended doesn\'t count because another ranch\'s '
        'current plan has the same practice key', () {
      final ended = hilltop(
        id: 'P1',
        versions: [version(startYear: 2018, endYear: 2020)],
        practices: [burn],
        chores: [_chore('burn')],
      );
      final current = hilltop(
        id: 'P2',
        name: 'Creek Place',
        versions: [version(startYear: 2024)],
        practices: [burn],
      );
      final now = at(2026, 12, 4, 10);
      expect(_could([ended, current], now), isFalse);
      expect(_planned([ended, current], now), isEmpty);
      // The chore on the ranch whose plan has it counts.
      final withChore = hilltop(
        id: 'P2',
        name: 'Creek Place',
        versions: [version(startYear: 2024)],
        practices: [burn],
        chores: [_chore('burn', id: 'c2')],
      );
      expect(_could([ended, withChore], now), isTrue);
    });

    test('QA S04-48 (reading, as built): "in the plan", not "in season": a '
        'chore for a practice limited to 2031, in an ongoing plan, counts on '
        '2026-12-04 though none of its reminders falls within 1,096 days, so '
        'the last notification is planned alone (S04-41\'s reading 1; the '
        'rule may say yes when nothing comes, never no when one will)', () {
      final property = hilltop(
        versions: [version(startYear: 2024)],
        practices: [
          practice(
            'Prescribed burning',
            Activity.habitatControl,
            1,
            12,
            key: 'burn',
            years: [2031],
          ),
        ],
        chores: [_chore('burn')],
      );
      final now = at(2026, 12, 4, 10);
      expect(_could([property], now), isTrue);
      final others = planReminders(
        now: now,
        settings: _choresOnly,
        properties: [property],
        horizonDays: 1096,
      );
      expect(others, isEmpty);
      expect(_planned([property], now).map((n) => n.kind), [
        ReminderKind.scheduleEnds,
      ]);
      // In 2031 the chore comes every day.
      expect(
        planReminders(
          now: at(2031, 1, 1),
          settings: _choresOnly,
          properties: [property],
        ),
        isNotEmpty,
      );
    });
  });

  group('QA S04-48 AC1 and AC3 (round 29): exact, on seeded plans', () {
    test('QA S04-48: on 200 seeded plans, at version boundaries and year '
        'ends, a lone practice chore counts exactly when planOn gives its key '
        'on some day from today; and when it doesn\'t, nothing is planned '
        'over 1,096 days', () {
      final random = Random(29120548);
      var yes = 0;
      var no = 0;
      var checkedEmpty = 0;
      for (var i = 0; i < 200; i++) {
        final plans = _randomPlans(random, 'Q$i');
        // The last day from 2016 to 2050 on which planOn gives each key;
        // nothing changes after 2045, so a key given on 2050-12-31 is given
        // on every later day too.
        final last = <String, DateTime>{};
        for (
          var day = DateTime.utc(2016);
          day.year <= 2050;
          day = DateTime.utc(day.year, day.month, day.day + 1)
        ) {
          for (final p
              in plans.planOn(day)?.practices ??
                  const <PlannedPracticeInfo>[]) {
            last[p.practiceKey] = day;
          }
        }
        final todays = <DateTime>{
          for (final v in plans.versions) ...[
            if (v.effectiveFrom case final from?) ...[
              from,
              DateTime.utc(from.year, from.month, from.day - 1),
            ],
            if (v.effectiveTo case final to?) ...[
              to,
              DateTime.utc(to.year, to.month, to.day + 1),
            ],
            if (v.endYear case final end?) ...[
              DateTime.utc(end, 12, 31),
              DateTime.utc(end + 1),
            ],
          ],
          DateTime.utc(2020 + random.nextInt(12), 1 + random.nextInt(12), 15),
        };
        for (final today in todays) {
          for (final key in [..._keys, 'gone']) {
            final expected = last[key] != null && !last[key]!.isBefore(today);
            final property = PropertyScheduleInput(
              id: 'P$i',
              name: 'Ranch $i',
              plans: plans,
              chores: [_chore(key)],
            );
            final now = today.add(Duration(minutes: random.nextInt(24 * 60)));
            expect(
              plans.hasPracticeFrom(today, key),
              expected,
              reason: 'plan $i, $key on $today: ${plans.versions}',
            );
            expect(
              _could([property], now),
              expected,
              reason: 'plan $i, $key at $now: ${plans.versions}',
            );
            expected ? yes++ : no++;
            if (!expected && random.nextInt(8) == 0) {
              expect(
                _planned([property], now),
                isEmpty,
                reason: 'plan $i, $key at $now',
              );
              checkedEmpty++;
            }
          }
        }
      }
      expect(yes, greaterThan(300), reason: '$yes');
      expect(no, greaterThan(300), reason: '$no');
      expect(checkedEmpty, greaterThan(50), reason: '$checkedEmpty');
    });
  });
}

const _keys = ['k0', 'k1', 'k2'];

/// Up to 4 versions (drafts, active and superseded; some never in effect,
/// some with an end date before their start), each with a random subset of
/// [_keys], whose years may lie outside the plan's years and whose windows
/// may wrap the year end. Every date and year is before 2045.
PropertyPlans _randomPlans(Random random, String id) {
  final versions = <PlanVersionInfo>[];
  final practicesByVersion = <String, List<PlannedPracticeInfo>>{};
  for (var v = 0, n = 1 + random.nextInt(4); v < n; v++) {
    final versionId = '$id-v$v';
    final startYear = 2018 + random.nextInt(14);
    final endYear = random.nextInt(3) == 0
        ? null
        : startYear + random.nextInt(5);
    final status = PlanVersionStatus
        .values[random.nextInt(PlanVersionStatus.values.length)];
    final from = random.nextInt(6) == 0
        ? null
        : DateTime.utc(
            startYear - 1 + random.nextInt(3),
            1 + random.nextInt(12),
            1 + random.nextInt(28),
          );
    final to = from == null || random.nextBool()
        ? null
        : DateTime.utc(
            from.year,
            from.month,
            from.day - 60 + random.nextInt(1800),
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
        if (random.nextInt(3) != 0)
          PlannedPracticeInfo(
            practiceKey: key,
            activity: Activity.values[random.nextInt(Activity.values.length)],
            description: 'Practice $key of $versionId',
            unit: PracticeUnit.acres,
            years: switch (random.nextInt(4)) {
              0 => [startYear - 1 + random.nextInt(8)],
              1 => [startYear + random.nextInt(3), startYear + 4],
              _ => const <int>[],
            },
            window: TimingWindow(
              1 + random.nextInt(12),
              1 + random.nextInt(12),
            ),
          ),
    ];
  }
  return PropertyPlans(
    versions: versions,
    practicesByVersion: practicesByVersion,
  );
}
