// S04-41 (O40): the last notification counts only what can still bring a
// reminder. A plan counts only when a saved version with a practice is in
// effect today or later, in a year it covers; the monthly notification
// doesn't count an enabled chore alone.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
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

/// Window reminders on, everything else off.
final _windowsOnly = _allOff.copyWith(
  windowOpens: true,
  windowMidpoint: true,
  windowClosing: true,
);

/// The monthly notification on, everything else off.
final _monthlyOnly = _allOff.copyWith(monthly: true);

final _chore = ChoreInfo(
  id: 'c1',
  title: 'Check game cameras',
  rule: ChoreRule.weekly([6], timeOfDay: 9 * 60),
);

/// A Dec–Feb practice, as AC1's 2026-only case has.
final _winter = practice('Winter burn', Activity.habitatControl, 12, 2);

bool _could(
  ReminderSettings settings,
  List<PropertyScheduleInput> properties, {
  DateTime? now,
}) => remindersCouldCome(
  now: now ?? _now,
  settings: settings,
  properties: properties,
);

/// What a run plans from [now]: S03-3's reminders with the last one.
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

PlannedNotification? _last(Iterable<PlannedNotification> planned) =>
    planned.where((n) => n.kind == ReminderKind.scheduleEnds).singleOrNull;

/// Whether [plans.planOn] gives a practice on some day from [today]
/// through [through]: the day-by-day reading AC1 must agree with.
bool _bruteForce(PropertyPlans plans, DateTime today, DateTime through) {
  for (
    var day = DateTime.utc(today.year, today.month, today.day);
    !day.isAfter(through);
    day = DateTime.utc(day.year, day.month, day.day + 1)
  ) {
    if (plans.planOn(day)?.practices.isNotEmpty ?? false) return true;
  }
  return false;
}

void main() {
  group('S04-41 AC1: a plan counts only when it is in effect today or '
      'later, in a year it covers', () {
    test('S04-41 AC1: a plan for 2018 to 2020 whose only version is active '
        'with no end date doesn\'t count', () {
      final ended = hilltop(
        versions: [version(startYear: 2018, endYear: 2020)],
        practices: s033Practices,
      );
      expect(ended.plans.hasPracticesFrom(_now), isFalse);
      expect(_could(_windowsOnly, [ended]), isFalse);
      expect(_could(_monthlyOnly, [ended]), isFalse);
    });

    test('S04-41 AC1: a plan "2024 onward" counts', () {
      final ongoing = hilltop(
        versions: [version(startYear: 2024)],
        practices: s033Practices,
      );
      expect(ongoing.plans.hasPracticesFrom(_now), isTrue);
      expect(_could(_windowsOnly, [ongoing]), isTrue);
      expect(_could(_monthlyOnly, [ongoing]), isTrue);
    });

    test('S04-41 AC1: a plan for 2027 to 2031 whose version takes effect on '
        'Jan 1, 2027 counts', () {
      final later = hilltop(
        versions: [
          version(startYear: 2027, endYear: 2031, from: at(2027, 1, 1)),
        ],
        practices: s033Practices,
      );
      expect(later.plans.planOn(_now), isNull, reason: 'not yet in effect');
      expect(later.plans.hasPracticesFrom(_now), isTrue);
      expect(_could(_windowsOnly, [later]), isTrue);
    });

    test('S04-41 AC1: a plan for 2026 only, with a Dec-Feb window, counts '
        'on Dec 31, 2026 and doesn\'t on Jan 1, 2027', () {
      final only2026 = hilltop(
        versions: [version(startYear: 2026, endYear: 2026)],
        practices: [_winter],
      );
      final dec31 = at(2026, 12, 31, 10);
      final jan1 = at(2027, 1, 1, 0, 1);
      expect(only2026.plans.hasPracticesFrom(dec31), isTrue);
      expect(_could(_windowsOnly, [only2026], now: dec31), isTrue);
      expect(only2026.plans.hasPracticesFrom(jan1), isFalse);
      expect(_could(_windowsOnly, [only2026], now: jan1), isFalse);
      expect(_could(_monthlyOnly, [only2026], now: jan1), isFalse);
      // No reminder for it fires in 2027: its practices don't apply then.
      expect(
        planReminders(
          now: jan1,
          settings: ReminderSettings(),
          properties: [only2026],
          horizonDays: 1096,
        ),
        isEmpty,
      );
      expect(
        _plan(now: jan1, settings: _windowsOnly, properties: [only2026]),
        isEmpty,
      );
    });

    test('S04-41 AC1: a version superseded on Dec 31, 2025, followed by one '
        'with no practices, doesn\'t count', () {
      final replaced = hilltop(
        versions: [
          version(
            status: PlanVersionStatus.superseded,
            startYear: 2024,
            to: at(2025, 12, 31),
          ),
          version(id: 'v2', number: 2, startYear: 2026),
        ],
        practicesByVersion: {'v1': s033Practices, 'v2': const []},
      );
      expect(replaced.plans.hasPracticesFrom(_now), isFalse);
      expect(_could(_windowsOnly, [replaced]), isFalse);
      // In 2025 the superseded version was still in effect, and counted.
      expect(replaced.plans.hasPracticesFrom(at(2025, 12, 31)), isTrue);
      expect(replaced.plans.hasPracticesFrom(at(2026, 1, 1)), isFalse);
    });

    test('S04-41 AC1: only a draft doesn\'t count', () {
      final draft = hilltop(
        versions: [
          const PlanVersionInfo(
            id: 'v1',
            versionNumber: 1,
            status: PlanVersionStatus.draft,
            startYear: 2026,
          ),
        ],
        practices: s033Practices,
      );
      expect(draft.plans.hasPracticesFrom(_now), isFalse);
      expect(_could(ReminderSettings(), [draft]), isFalse);
      // A draft with dates (as a sync could leave one) is still a draft.
      final dated = hilltop(
        versions: [version(status: PlanVersionStatus.draft)],
        practices: s033Practices,
      );
      expect(dated.plans.hasPracticesFrom(_now), isFalse);
    });

    test('S04-41 AC1: a version that is never in effect (isEverInEffect '
        'false) doesn\'t count', () {
      final never = version(from: at(2027, 6, 1), to: at(2027, 5, 31));
      expect(never.isEverInEffect, isFalse);
      final property = hilltop(versions: [never], practices: s033Practices);
      expect(property.plans.hasPracticesFrom(_now), isFalse);
      expect(_could(ReminderSettings(), [property]), isFalse);
    });

    test('S04-41 AC1: practices limited to plan years: one limited to a '
        'past year doesn\'t count, one limited to a later year does', () {
      PropertyScheduleInput limited(List<int> years) => hilltop(
        versions: [version(startYear: 2024)],
        practices: [
          practice('Brush', Activity.habitatControl, 1, 12, years: years),
        ],
      );
      expect(limited([2025]).plans.hasPracticesFrom(_now), isFalse);
      expect(limited([2026]).plans.hasPracticesFrom(_now), isTrue);
      expect(limited([2030]).plans.hasPracticesFrom(_now), isTrue);
      // Listed, but outside the plan's own years.
      final outside = hilltop(
        versions: [version(startYear: 2024, endYear: 2028)],
        practices: [
          practice('Brush', Activity.habitatControl, 1, 12, years: [2030]),
        ],
      );
      expect(outside.plans.hasPracticesFrom(_now), isFalse);
    });

    test('S04-41 AC1: read as planOn reads it: a later version with no '
        'practices that takes over stops the count from its first day', () {
      final takenOver = hilltop(
        versions: [
          version(startYear: 2024),
          version(id: 'v2', number: 2, startYear: 2027),
        ],
        practicesByVersion: {'v1': s033Practices, 'v2': const []},
      );
      // v1 has no end date, but v2 wins from 2027-01-01 (PLN-9).
      expect(takenOver.plans.hasPracticesFrom(at(2026, 12, 31)), isTrue);
      expect(takenOver.plans.hasPracticesFrom(at(2027, 1, 1)), isFalse);
      // A later version with practices that takes effect after a gap.
      final gap = hilltop(
        versions: [
          version(
            status: PlanVersionStatus.superseded,
            startYear: 2020,
            endYear: 2022,
            to: at(2022, 12, 31),
          ),
          version(id: 'v2', number: 2, startYear: 2028, from: at(2028, 3, 1)),
        ],
        practicesByVersion: {
          'v1': s033Practices,
          'v2': [_winter],
        },
      );
      expect(gap.plans.hasPracticesFrom(_now), isTrue);
    });

    test('S04-41 AC1: the time of day doesn\'t matter: today is now\'s '
        'calendar date', () {
      final only2026 = hilltop(
        versions: [version(startYear: 2026, endYear: 2026)],
        practices: [_winter],
      );
      expect(
        _could(_windowsOnly, [only2026], now: at(2026, 12, 31, 23, 59)),
        isTrue,
      );
      expect(
        _could(_windowsOnly, [only2026], now: at(2027, 1, 1, 0, 0)),
        isFalse,
      );
    });

    test('S04-41 AC1: on seeded random plans, the rule agrees with planOn '
        'read day by day', () {
      final random = Random(4140);
      var counted = 0;
      var notCounted = 0;
      for (var i = 0; i < 300; i++) {
        final plans = _randomPlans(random, 'P$i');
        final today = DateTime.utc(
          2024 + random.nextInt(6),
          1 + random.nextInt(12),
          1 + random.nextInt(28),
        );
        // Random plans start by 2031 and end by 2036, so nothing changes
        // after 2037.
        final expected = _bruteForce(plans, today, DateTime.utc(2037, 12, 31));
        expect(
          plans.hasPracticesFrom(today),
          expected,
          reason: 'case $i on $today: ${plans.versions}',
        );
        expected ? counted++ : notCounted++;
      }
      expect(counted, greaterThan(30));
      expect(notCounted, greaterThan(30));
    });
  });

  group('S04-41 AC2: the monthly notification doesn\'t count a chore '
      'alone', () {
    test('S04-41 AC2: monthly on: a plan that counts, or a report due date '
        '(reportDueOf), counts', () {
      expect(_could(_monthlyOnly, [hilltop(practices: s033Practices)]), isTrue);
      expect(
        _could(_monthlyOnly, [hilltop(reportDue: MonthDay(1, 15))]),
        isTrue,
      );
      expect(
        _could(_monthlyOnly, [
          hilltop(
            reportDue: MonthDay(1, 15),
            reportRequirement: ReportRequirement.notRequired,
          ),
        ]),
        isFalse,
      );
    });

    test('S04-41 AC2: "Only the monthly plan notification" with only an '
        'enabled chore doesn\'t count', () {
      final only = ReminderSettings().withOnlyMonthly(true);
      final choreOnly = hilltop(chores: [_chore]);
      expect(_could(only, [choreOnly]), isFalse);
      expect(_plan(settings: only, properties: [choreOnly]), isEmpty);
      // With a plan that counts, it does.
      expect(
        _could(only, [
          hilltop(practices: s033Practices, chores: [_chore]),
        ]),
        isTrue,
      );
    });

    test('S04-41 AC2: monthly on and chore reminders off, with only an '
        'enabled chore, doesn\'t count; monthlyPlanBody says nothing', () {
      final choreOnly = hilltop(chores: [_chore]);
      expect(_could(_monthlyOnly, [choreOnly]), isFalse);
      expect(
        planReminders(
          now: _now,
          settings: _monthlyOnly,
          properties: [choreOnly],
          horizonDays: 1096,
        ),
        isEmpty,
      );
      // An ended plan and a chore: still nothing to say.
      final endedWithChore = hilltop(
        versions: [version(startYear: 2018, endYear: 2020)],
        practices: s033Practices,
        chores: [_chore],
      );
      expect(_could(_monthlyOnly, [endedWithChore]), isFalse);
    });

    // Changed on 2026-12-05 by S04-48 (O48, observation 68): the practice
    // chore below, whose practice is in no plan (v1 has no practices),
    // counted under S04-41's "as today" and now doesn't. A practice chore
    // whose practice is in the plan still counts. The custom chore's
    // checks are unchanged.
    test('S04-41 AC2: with chore reminders on (and "Only the monthly plan '
        'notification" off), an enabled chore counts, as before; changed by '
        'S04-48 (O48): a practice chore only while its practice applies', () {
      final choreOnly = hilltop(chores: [_chore]);
      expect(_could(_allOff.copyWith(chores: true), [choreOnly]), isTrue);
      expect(_could(ReminderSettings(), [choreOnly]), isTrue);
      expect(
        _last(_plan(settings: ReminderSettings(), properties: [choreOnly])),
        isNotNull,
      );
      // A chore for a practice counts only while its practice applies from
      // today on (S04-48, O48); before 2026-12-05 this one, for a practice
      // in no plan, counted (S04-41 AC2's "as today").
      final burnChore = ChoreInfo(
        id: 'c3',
        practiceKey: 'burn',
        rule: ChoreRule.monthly(1, timeOfDay: 9 * 60),
      );
      final notInPlan = hilltop(chores: [burnChore]);
      expect(_could(_allOff.copyWith(chores: true), [notInPlan]), isFalse);
      final practiceChore = hilltop(practices: [burn], chores: [burnChore]);
      expect(_could(_allOff.copyWith(chores: true), [practiceChore]), isTrue);
      // Turned off by "Only the monthly plan notification": it doesn't
      // (the property without a plan practice, as before: with one, the
      // monthly notification would count the plan).
      expect(
        _could(_allOff.copyWith(chores: true, onlyMonthly: true), [notInPlan]),
        isFalse,
      );
    });
  });

  group('S04-41 AC3: the rule never says no reminder can come when one '
      'would', () {
    test('S04-41 AC3: seeded random properties, every combination of the '
        'reminder settings, dates across a year end: any notification '
        'from planReminders over 1,096 days means remindersCouldCome', () {
      final random = Random(20261204);
      final nows = [
        at(2026, 12, 30, 10),
        at(2026, 12, 31, 23, 59),
        at(2027, 1, 1, 0, 1),
        at(2027, 12, 31, 8),
        at(2028, 1, 1, 9),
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
      var couldNotWithWindowsAndPractices = 0;
      for (var set = 0; set < 30; set++) {
        final properties = [
          for (var p = 0, n = 1 + random.nextInt(3); p < n; p++)
            _randomProperty(random, 'S${set}P$p'),
        ];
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
            final windowsOn =
                settings.windowOpensOn ||
                settings.windowMidpointOn ||
                settings.windowClosingOn;
            if (windowsOn &&
                properties.any(
                  (p) => p.plans.versions.any(
                    (v) => p.plans.practicesOf(v.id).isNotEmpty,
                  ),
                )) {
              couldNotWithWindowsAndPractices++;
            }
          }
        }
      }
      // Both answers are reached, and S04-41's narrowing is exercised:
      // windows on, a version with practices, and still no reminder.
      expect(could, greaterThan(1000));
      expect(couldNot, greaterThan(1000));
      expect(couldNotWithWindowsAndPractices, greaterThan(50));
    });
  });

  group('S04-41 AC4: what S04-20 AC2 still says holds', () {
    final withPlan = hilltop(practices: s033Practices);

    test('S04-41 AC4: a window reminder kind with a plan that counts plans '
        'the last notification', () {
      for (final settings in [
        _allOff.copyWith(windowOpens: true),
        _allOff.copyWith(windowMidpoint: true),
        _allOff.copyWith(windowClosing: true),
      ]) {
        expect(_could(settings, [withPlan]), isTrue, reason: '$settings');
        expect(
          _last(_plan(settings: settings, properties: [withPlan])),
          isNotNull,
        );
      }
    });

    test('S04-41 AC4: report reminders with a due date plan it', () {
      final due = hilltop(reportDue: MonthDay(1, 15));
      final settings = _allOff.copyWith(reportDue: true);
      expect(_could(settings, [due]), isTrue);
      expect(_last(_plan(settings: settings, properties: [due])), isNotNull);
    });

    test('S04-41 AC4: chore reminders with an enabled chore plan it', () {
      final chore = hilltop(chores: [_chore]);
      final settings = _allOff.copyWith(chores: true);
      expect(_could(settings, [chore]), isTrue);
      expect(_last(_plan(settings: settings, properties: [chore])), isNotNull);
    });

    test('S04-41 AC4 (Q180): with window reminders on and an ongoing '
        'plan\'s next window five months away, it is planned on the 90th '
        'day', () {
      final planned = _plan(
        settings: _allOff.copyWith(windowOpens: true),
        properties: [
          hilltop(
            practices: [
              practice('Spring planting', Activity.habitatControl, 5, 6),
            ],
          ),
        ],
      );
      expect(planned, hasLength(1));
      expect(planned.single.kind, ReminderKind.scheduleEnds);
      // 2026-12-04 + 90 days.
      expect(horizonEnd(_now, 90), at(2027, 3, 4));
      expect(planned.single.fireAt, at(2027, 3, 4, 8));
    });

    test('S04-41 AC4: with every kind off, or nothing that counts, it '
        'isn\'t planned, and one pending from an earlier run is '
        'canceled', () {
      final full = hilltop(
        practices: s033Practices,
        chores: [_chore],
        reportDue: MonthDay(1, 15),
      );
      final ended = hilltop(
        versions: [version(startYear: 2018, endYear: 2020)],
        practices: s033Practices,
      );
      final earlier = notificationRequests(
        _plan(settings: ReminderSettings(), properties: [full]),
      );
      expect(earlier.map((r) => r.id), contains(scheduleEndsId));
      for (final (settings, properties) in [
        (_allOff, [full]),
        (ReminderSettings(), [ended]),
        (_windowsOnly, [ended]),
        (
          _monthlyOnly,
          [
            hilltop(chores: [_chore]),
          ],
        ),
      ]) {
        final now = notificationRequests(
          _plan(settings: settings, properties: properties),
        );
        expect(now, isEmpty, reason: '$settings');
        final diff = diffNotifications(
          pending: [
            for (final r in earlier)
              PendingNotification(
                id: r.id,
                title: r.title,
                body: r.body,
                payload: r.payload,
              ),
          ],
          planned: now,
        );
        expect(diff.cancel, contains(scheduleEndsId));
        expect(diff.schedule, isEmpty);
      }
    });
  });
}

/// A random property: up to 3 versions with various statuses, years and
/// effective dates, practices with windows that may wrap the year end and
/// years of their own, chores enabled and not (custom or for a practice),
/// and a report due date that may be marked not required.
PropertyScheduleInput _randomProperty(Random random, String id) {
  final plans = _randomPlans(random, id);
  final keys = [
    for (final version in plans.versions)
      for (final practice in plans.practicesOf(version.id))
        practice.practiceKey,
  ];
  return PropertyScheduleInput(
    id: id,
    name: 'Ranch $id',
    plans: plans,
    reportRequirement: ReportRequirement
        .values[random.nextInt(ReportRequirement.values.length)],
    reportDue: random.nextInt(3) == 0
        ? null
        : MonthDay(1 + random.nextInt(12), 1 + random.nextInt(28)),
    chores: [
      for (var c = 0, n = random.nextInt(3); c < n; c++)
        _randomChore(random, '$id-c$c', keys),
    ],
  );
}

/// A chore enabled or not, custom or for one of [keys].
ChoreInfo _randomChore(Random random, String id, List<String> keys) {
  final key = keys.isNotEmpty && random.nextBool()
      ? keys[random.nextInt(keys.length)]
      : null;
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

/// Up to 3 random versions with up to 3 practices each. Plans start from
/// 2018 to 2031 and end by 2036.
PropertyPlans _randomPlans(Random random, String id) {
  final versions = <PlanVersionInfo>[];
  final practicesByVersion = <String, List<PlannedPracticeInfo>>{};
  final count = random.nextInt(4);
  for (var v = 0; v < count; v++) {
    final versionId = '$id-v$v';
    final startYear = 2018 + random.nextInt(14);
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
      for (var p = 0, n = random.nextInt(4); p < n; p++)
        PlannedPracticeInfo(
          practiceKey: '$id-k$p',
          activity: Activity.values[random.nextInt(Activity.values.length)],
          description: 'Practice $p of $versionId',
          unit: PracticeUnit.acres,
          years: random.nextInt(4) == 0
              ? [startYear + random.nextInt(5)]
              : const [],
          window: TimingWindow(1 + random.nextInt(12), 1 + random.nextInt(12)),
          frequency: const [
            Frequency.once,
            Frequency.weekly,
            Frequency.monthly,
          ][random.nextInt(3)],
        ),
    ];
  }
  return PropertyPlans(
    versions: versions,
    practicesByVersion: practicesByVersion,
  );
}
