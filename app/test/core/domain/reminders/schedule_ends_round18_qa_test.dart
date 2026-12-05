// QA round 18 (S04-41, O40): `PropertyPlans.hasPracticesFrom(today)` read
// against `planOn` day by day, on plans the developer's generator doesn't
// make (year ends, leap days, change points on today, equal version
// numbers, versions in any order, local times), and the developer's
// readings: Dec 31 at 23:59, and a chore with chore reminders on.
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

final _allOff = ReminderSettings(
  monthly: false,
  windowOpens: false,
  windowMidpoint: false,
  windowClosing: false,
  reportDue: false,
  chores: false,
);

final _windowsOnly = _allOff.copyWith(
  windowOpens: true,
  windowMidpoint: true,
  windowClosing: true,
);

final _choresOnly = _allOff.copyWith(chores: true);

/// planOn read day by day from [today] through [through].
bool _dayByDay(PropertyPlans plans, DateTime today, DateTime through) {
  for (
    var day = DateTime.utc(today.year, today.month, today.day);
    !day.isAfter(through);
    day = DateTime.utc(day.year, day.month, day.day + 1)
  ) {
    if (plans.planOn(day)?.practices.isNotEmpty ?? false) return true;
  }
  return false;
}

/// Dates that sit on the edges the rule must get right.
const _edges = [(12, 31), (1, 1), (2, 28), (2, 29), (3, 1), (6, 30), (7, 1)];

DateTime _edgeDay(Random random, int year) {
  final (month, day) = _edges[random.nextInt(_edges.length)];
  // Feb 29 in a common year rolls to Mar 1, which is an edge too.
  return DateTime.utc(year, month, day);
}

DateTime _someDay(Random random, int year) => random.nextBool()
    ? _edgeDay(random, year)
    : DateTime.utc(year, 1 + random.nextInt(12), 1 + random.nextInt(31));

PropertyPlans _randomPlans(Random random, String id) {
  final versions = <PlanVersionInfo>[];
  final practicesByVersion = <String, List<PlannedPracticeInfo>>{};
  final count = random.nextInt(5);
  for (var v = 0; v < count; v++) {
    final versionId = '$id-v$v';
    final startYear = 2019 + random.nextInt(12);
    final endYear = random.nextInt(3) == 0
        ? null
        : startYear + random.nextInt(4);
    final status = PlanVersionStatus.values[random.nextInt(3)];
    final from = _someDay(random, startYear - 1 + random.nextInt(3));
    final DateTime? to = switch (random.nextInt(4)) {
      0 => null,
      // Ends on a year end, or the day before it starts (never in effect).
      1 => DateTime.utc(from.year + random.nextInt(4), 12, 31),
      2 => DateTime.utc(from.year, from.month, from.day - 1),
      _ => _someDay(random, from.year + random.nextInt(5)),
    };
    versions.add(
      PlanVersionInfo(
        id: versionId,
        // Numbers can repeat: the first in the list then wins a tie.
        versionNumber: 1 + random.nextInt(count + 1),
        status: status,
        effectiveFrom: from,
        effectiveTo: to,
        startYear: startYear,
        endYear: endYear,
      ),
    );
    practicesByVersion[versionId] = [
      for (var p = 0, n = random.nextInt(3); p < n; p++)
        PlannedPracticeInfo(
          practiceKey: '$id-k$p',
          activity: Activity.values[random.nextInt(Activity.values.length)],
          description: 'Practice $p',
          unit: PracticeUnit.acres,
          // Years of its own, some outside the plan's years.
          years: switch (random.nextInt(3)) {
            0 => [startYear - 1 + random.nextInt(8)],
            1 => [
              startYear + random.nextInt(3),
              startYear + 3 + random.nextInt(5),
            ],
            _ => const [],
          },
          // Windows that wrap the year end half of the time.
          window: random.nextBool()
              ? TimingWindow(10 + random.nextInt(3), 1 + random.nextInt(3))
              : TimingWindow(1 + random.nextInt(12), 1 + random.nextInt(12)),
        ),
    ];
  }
  versions.shuffle(random);
  return PropertyPlans(
    versions: versions,
    practicesByVersion: practicesByVersion,
  );
}

void main() {
  group('QA S04-41 AC1: hasPracticesFrom agrees with planOn read day by '
      'day', () {
    test('QA S04-41 AC1: 600 seeded plans (year ends, leap days, change '
        'points on today, equal version numbers, versions in any order, '
        'Dec-Feb windows), each read on up to 5 days', () {
      final random = Random(18041);
      var yes = 0;
      var no = 0;
      var onChangePoint = 0;
      for (var i = 0; i < 600; i++) {
        final plans = _randomPlans(random, 'Q$i');
        final todays = [
          _edgeDay(random, 2024 + random.nextInt(10)),
          _someDay(random, 2024 + random.nextInt(10)),
          // On a version's first day, last day, and the day after.
          for (final version in plans.versions.take(1))
            if (version.effectiveFrom case final from?) ...[
              from,
              ?version.effectiveTo,
              if (version.effectiveTo case final to?)
                DateTime.utc(to.year, to.month, to.day + 1),
            ],
        ];
        for (final today in todays) {
          // Plans start by 2031 and end by 2037 (versions by 2040): nothing
          // changes after 2041.
          final expected = _dayByDay(plans, today, DateTime.utc(2041, 12, 31));
          expect(
            plans.hasPracticesFrom(today),
            expected,
            reason: 'plan $i on $today: ${plans.versions}',
          );
          // The same day as a local time late in the evening.
          expect(
            plans.hasPracticesFrom(
              DateTime(today.year, today.month, today.day, 23, 59),
            ),
            expected,
            reason: 'plan $i on $today at 23:59 local',
          );
          expected ? yes++ : no++;
          if (plans.versions.any((v) => v.effectiveFrom == today)) {
            onChangePoint++;
          }
        }
      }
      expect(yes, greaterThan(400), reason: '$yes counted');
      expect(no, greaterThan(400), reason: '$no not counted');
      expect(onChangePoint, greaterThan(200), reason: '$onChangePoint');
    });

    test('QA S04-41 AC1: a plan for 2026 only with a Dec-Feb window and a '
        'version that ends on Dec 31, 2026: counts that day, not the next; '
        'its v2 for 2027 on with no practices doesn\'t bring it back', () {
      final winter = practice('Winter burn', Activity.habitatControl, 12, 2);
      final plans = PropertyPlans(
        versions: [
          version(
            id: 'v2',
            number: 2,
            startYear: 2027,
            from: DateTime.utc(2027),
          ),
          version(
            status: PlanVersionStatus.superseded,
            startYear: 2026,
            endYear: 2026,
            to: DateTime.utc(2026, 12, 31),
          ),
        ],
        practicesByVersion: {
          'v1': [winter],
          'v2': const [],
        },
      );
      expect(plans.hasPracticesFrom(DateTime.utc(2026, 12, 31)), isTrue);
      expect(plans.hasPracticesFrom(DateTime(2026, 12, 31, 23, 59)), isTrue);
      expect(plans.hasPracticesFrom(DateTime.utc(2027)), isFalse);
      expect(plans.hasPracticesFrom(DateTime(2027)), isFalse);
    });

    test('QA S04-41 AC1: a version in effect from Feb 29, 2028 whose only '
        'practice is limited to 2028 counts until Dec 31, 2028', () {
      final plans = PropertyPlans(
        versions: [version(startYear: 2028, from: DateTime.utc(2028, 2, 29))],
        practicesByVersion: {
          'v1': [
            practice('Brush', Activity.habitatControl, 11, 2, years: [2028]),
          ],
        },
      );
      expect(plans.hasPracticesFrom(DateTime.utc(2026, 12, 4)), isTrue);
      expect(plans.hasPracticesFrom(DateTime.utc(2028, 12, 31)), isTrue);
      expect(plans.hasPracticesFrom(DateTime.utc(2029)), isFalse);
    });
  });

  group('QA S04-41: the developer\'s readings', () {
    final only2026 = hilltop(
      versions: [version(startYear: 2026, endYear: 2026)],
      practices: [practice('Winter burn', Activity.habitatControl, 12, 2)],
    );

    test(
      'QA S04-41 (reading): a 2026-only plan counts on Dec 31, 2026 at '
      '23:59 (as a local or a UTC value) and not at 00:00 on Jan 1, 2027',
      () {
        for (final now in [
          DateTime(2026, 12, 31, 23, 59),
          DateTime.utc(2026, 12, 31, 23, 59),
          DateTime(2026, 12, 31, 23, 59, 59, 999),
        ]) {
          expect(
            remindersCouldCome(
              now: now,
              settings: _windowsOnly,
              properties: [only2026],
            ),
            isTrue,
            reason: '$now',
          );
        }
        for (final now in [DateTime(2027), DateTime.utc(2027)]) {
          expect(
            remindersCouldCome(
              now: now,
              settings: _windowsOnly,
              properties: [only2026],
            ),
            isFalse,
            reason: '$now',
          );
        }
      },
    );

    test('QA S04-41 (reading, as built): on Dec 31, 2026 at 23:59 the '
        '2026-only plan plans the last notification alone: no window '
        'reminder of its Dec-Feb window falls on a later day (observation '
        '69)', () {
      final now = at(2026, 12, 31, 23, 59);
      final others = planReminders(
        now: now,
        settings: _windowsOnly,
        properties: [only2026],
        horizonDays: 1096,
      );
      expect(others, isEmpty);
      final planned = withScheduleEnds(
        now: now,
        settings: _windowsOnly,
        properties: [only2026],
        others: others,
      );
      expect(planned.map((n) => n.kind), [ReminderKind.scheduleEnds]);
      // The next run, any time on Jan 1, cancels it.
      expect(
        withScheduleEnds(
          now: at(2027, 1, 1, 0, 1),
          settings: _windowsOnly,
          properties: [only2026],
          others: const [],
        ),
        isEmpty,
      );
    });

    // Changed on 2026-12-05 by S04-48 AC5 (O48, observation 68): a
    // practice chore counts only while its practice applies from today on,
    // so this chore, whose practice is in no plan from now, no longer
    // counts and no last notification is planned. The name keeps the old
    // text and adds the change; the other checks stay.
    test('QA S04-41 (reading, as built): with chore reminders on, a practice '
        'chore whose practice no longer applies still counts, though it '
        'brings no reminder over 1,096 days, so the last notification is '
        'planned alone (observation 68); "Only the monthly plan '
        'notification" or a disabled chore plans nothing; changed by S04-48 '
        '(O48): that chore no longer counts, and nothing is planned', () {
      final now = at(2026, 12, 4, 10);
      PropertyScheduleInput ended({bool enabled = true}) => hilltop(
        versions: [version(startYear: 2018, endYear: 2020)],
        practices: [burn],
        chores: [
          ChoreInfo(
            id: 'c1',
            practiceKey: 'burn',
            rule: ChoreRule.weekly([1, 3, 5], timeOfDay: 7 * 60),
            enabled: enabled,
          ),
        ],
      );
      final property = ended();
      expect(property.plans.hasPracticesFrom(now), isFalse);
      // S04-48 (O48): false, where S04-41 as built said true.
      expect(
        remindersCouldCome(
          now: now,
          settings: _choresOnly,
          properties: [property],
        ),
        isFalse,
      );
      final others = planReminders(
        now: now,
        settings: _choresOnly,
        properties: [property],
        horizonDays: 1096,
      );
      expect(others, isEmpty, reason: 'its practice is in no plan from now');
      // S04-48 (O48): nothing, where S04-41 as built planned the last
      // notification alone.
      expect(
        withScheduleEnds(
          now: now,
          settings: _choresOnly,
          properties: [property],
          others: others,
        ),
        isEmpty,
      );
      // A practice chore whose practice applies brings reminders, and counts.
      final current = hilltop(
        practices: [burn],
        chores: [
          ChoreInfo(
            id: 'c1',
            practiceKey: 'burn',
            rule: ChoreRule.weekly([1, 3, 5], timeOfDay: 7 * 60),
          ),
        ],
      );
      expect(
        planReminders(now: now, settings: _choresOnly, properties: [current]),
        isNotEmpty,
      );
      expect(
        remindersCouldCome(
          now: now,
          settings: _choresOnly,
          properties: [current],
        ),
        isTrue,
      );
      // Off, or disabled: nothing counts and nothing is planned.
      for (final (settings, input) in [
        (_choresOnly.copyWith(onlyMonthly: true), property),
        (_choresOnly, ended(enabled: false)),
        (ReminderSettings(), ended(enabled: false)),
      ]) {
        expect(
          remindersCouldCome(now: now, settings: settings, properties: [input]),
          isFalse,
          reason: '$settings',
        );
        expect(
          withScheduleEnds(
            now: now,
            settings: settings,
            properties: [input],
            others: planReminders(
              now: now,
              settings: settings,
              properties: [input],
              horizonDays: 1096,
            ),
          ),
          isEmpty,
        );
      }
    });

    test('QA S04-41 AC2: the monthly notification with a plan that ended and '
        'an enabled custom chore says nothing, and plans nothing; with a '
        'plan in effect but no practice this year, the same', () {
      final now = at(2026, 12, 4, 10);
      final chore = ChoreInfo(
        id: 'c2',
        title: 'Check game cameras',
        rule: ChoreRule.weekly([6], timeOfDay: 9 * 60),
      );
      final monthly = _allOff.copyWith(monthly: true);
      for (final property in [
        hilltop(
          versions: [version(startYear: 2018, endYear: 2020)],
          practices: s033Practices,
          chores: [chore],
        ),
        hilltop(
          versions: [version(startYear: 2024)],
          practices: [
            practice('Brush', Activity.habitatControl, 1, 12, years: [2025]),
          ],
          chores: [chore],
        ),
      ]) {
        expect(
          remindersCouldCome(
            now: now,
            settings: monthly,
            properties: [property],
          ),
          isFalse,
        );
        expect(
          planReminders(
            now: now,
            settings: monthly,
            properties: [property],
            horizonDays: 1096,
          ),
          isEmpty,
        );
      }
    });
  });
}
