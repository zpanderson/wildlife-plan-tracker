// QA, Sprint 3 round 6b: S03-2 and S03-3 re-checks with QA's own
// workings. The hand-worked tables (key dates, report due dates, chore
// counts) are recomputed here by brute force, walking calendar days with a
// UTC Duration (safe in UTC), independent of the rules' own arithmetic.
// Edge cases: windows that wrap the year end, Feb 29, day 31, Jan 1 and
// Dec 31, the horizon's last day, daylight saving in Central time, empty
// plans, practices limited to years, retired practices, and chores linked
// to a Done practice or to one that isn't in effect.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/monthly_plan.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/plan_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/report_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_input.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/seasons.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/window_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import 'reminder_fixtures.dart';

const _day = Duration(days: 1);

/// QA's season: walk from the first day of [w]'s first month to the last
/// day of its last month, one day at a time.
({DateTime start, DateTime end, int days}) _qaSeason(TimingWindow w, int y) {
  final whole = (w.endMonth - w.startMonth + 12) % 12 == 11;
  final start = whole ? DateTime.utc(y) : DateTime.utc(y, w.startMonth);
  final endMonth = whole ? 12 : w.endMonth;
  final endYear = !whole && w.endMonth < w.startMonth ? y + 1 : y;
  var d = start;
  var days = 1;
  // Step until d is in the end month and the next day leaves it.
  while (!(d.year == endYear &&
      d.month == endMonth &&
      d.add(_day).month != endMonth)) {
    d = d.add(_day);
    days++;
  }
  return (start: start, end: d, days: days);
}

/// QA's next due date: walk forward from [today] to the first day that is
/// [month]/[day], or Feb 28 in a year with no Feb 29.
DateTime _qaNextDue(DateTime today, int month, int day) {
  var d = DateTime.utc(today.year, today.month, today.day);
  while (true) {
    final leap = DateTime.utc(d.year, 2, 29).month == 2;
    final wantDay = (month == 2 && day == 29 && !leap) ? 28 : day;
    if (d.month == month && d.day == wantDay) return d;
    d = d.add(_day);
  }
}

List<PlannedNotification> _windows(
  DateTime now,
  List<PropertyScheduleInput> properties, {
  int horizonDays = defaultHorizonDays,
  ReminderSettings? settings,
}) => planWindowReminders(
  now: now,
  settings: settings ?? ReminderSettings(),
  properties: properties,
  horizonDays: horizonDays,
);

List<PlannedNotification> _chores(
  DateTime now,
  List<PropertyScheduleInput> properties, {
  int horizonDays = defaultHorizonDays,
}) => planChoreReminders(
  now: now,
  settings: ReminderSettings(),
  properties: properties,
  horizonDays: horizonDays,
);

void main() {
  group('QA S03-2 AC1, AC2: every window, recomputed', () {
    test('QA S03-2 AC1, AC2: all 144 windows from 2026 to 2029 match QA\'s '
        'day-by-day season and key dates (opens, midpoint first day + '
        'floor(days / 2), closing last day - 14, midpoint dropped when not '
        'before closing)', () {
      var checked = 0;
      for (var s = 1; s <= 12; s++) {
        for (var e = 1; e <= 12; e++) {
          final window = TimingWindow(s, e);
          for (var year = 2026; year <= 2029; year++) {
            final qa = _qaSeason(window, year);
            final season = seasonOf(window, year);
            expect(season.start, qa.start, reason: '$window $year');
            expect(season.end, qa.end, reason: '$window $year');
            expect(season.days, qa.days, reason: '$window $year');
            final dates = keyDates(season);
            final mid = qa.start.add(_day * (qa.days ~/ 2));
            final closing = qa.end.subtract(_day * 14);
            expect(dates.opens, qa.start);
            expect(dates.closing, closing, reason: '$window $year');
            expect(
              dates.midpoint,
              mid.isBefore(closing) ? mid : null,
              reason: '$window $year',
            );
            checked++;
          }
        }
      }
      expect(checked, 576);
    });

    test('QA S03-2 AC2: single-month windows at the year ends: Jan–Jan '
        '(Jan 1, Jan 16, Jan 17) and Dec–Dec (Dec 1, Dec 16, Dec 17)', () {
      final jan = keyDates(seasonOf(TimingWindow(1, 1), 2027));
      expect(jan.opens, at(2027, 1, 1));
      expect(jan.midpoint, at(2027, 1, 16));
      expect(jan.closing, at(2027, 1, 17));
      final dec = keyDates(seasonOf(TimingWindow(12, 12), 2026));
      expect(dec.opens, at(2026, 12, 1));
      expect(dec.midpoint, at(2026, 12, 16));
      expect(dec.closing, at(2026, 12, 17));
    });
  });

  group('QA S03-2: window reminders at the edges', () {
    test('QA S03-2 AC10: the horizon\'s last day is kept and the day after '
        'dropped (Prescribed burning\'s Jan 30 midpoint is now + 62 days)', () {
      final property = hilltop(practices: [burn]);
      final kept = _windows(at(2026, 11, 29, 10), [property], horizonDays: 62);
      expect(times(kept), ['2026-12-01 08:00', '2027-01-30 08:00']);
      final dropped = _windows(at(2026, 11, 29, 10), [
        property,
      ], horizonDays: 61);
      expect(times(dropped), ['2026-12-01 08:00']);
    });

    test('QA S03-2: a year-round practice crossing New Year: the Dec 17 '
        'closing (2026 status), then "Now in season" on Jan 1 with "Year-round, '
        'until Dec 31" (2027 status)', () {
      final feed = practice('Feeders', Activity.supplementalFood, 1, 12);
      final result = _windows(at(2026, 12, 1, 9), [
        hilltop(
          practices: [feed],
          progressByYear: {
            2026: [progress(feed, 2026, inProgress)],
          },
        ),
      ]);
      expect(times(result), ['2026-12-17 08:00', '2027-01-01 08:00']);
      expect(result[0].kind, ReminderKind.windowClosing);
      expect(
        result[0].body,
        'Hilltop Ranch · In progress · Window ends Dec 31',
      );
      expect(result[1].kind, ReminderKind.windowOpens);
      expect(result[1].title, 'Now in season: Feeders');
      expect(result[1].body, 'Hilltop Ranch · Year-round, until Dec 31');
      expect(result[1].key, 'P1|windowOpens|2027-01-01');
      expect(result[1].route, '/schedule?propertyId=P1&month=2027-01');
    });

    test('QA S03-2 AC6: Done in 2026 silences the Dec 1, 2026 opening of a '
        'Dec–Feb window, but its Jan 15, 2027 midpoint follows 2027\'s status '
        '(Q16)', () {
      final winter = practice(
        'Winter food plots',
        Activity.supplementalFood,
        12,
        2,
      );
      final result = _windows(at(2026, 11, 29, 10), [
        hilltop(
          practices: [winter],
          progressByYear: {
            2026: [progress(winter, 2026, done)],
          },
        ),
      ]);
      expect(times(result), ['2027-01-15 08:00', '2027-02-14 08:00']);
      expect(result.first.kind, ReminderKind.windowMidpoint);
    });

    test('QA S03-2 AC8: a Dec–Feb practice limited to [2026] gets its Dec 1, '
        '2026 opening but no 2027 midpoint or closing', () {
      final only2026 = practice(
        'Winter food plots',
        Activity.supplementalFood,
        12,
        2,
        years: [2026],
      );
      final result = _windows(at(2026, 11, 29, 10), [
        hilltop(practices: [only2026]),
      ]);
      expect(times(result), ['2026-12-01 08:00']);
    });

    test('QA S03-2 AC9, AC12: a version that ends Dec 31, 2026 with no '
        'successor: Dec 1 kept; nothing in 2027; and a plan ending 2026 '
        '(endYear) likewise', () {
      final ended = _windows(at(2026, 11, 29, 10), [
        hilltop(
          versions: [
            version(status: PlanVersionStatus.superseded, to: at(2026, 12, 31)),
          ],
          practices: [burn],
        ),
      ]);
      expect(times(ended), ['2026-12-01 08:00']);
      final endYear = _windows(at(2026, 11, 29, 10), [
        hilltop(versions: [version(endYear: 2026)], practices: [burn]),
      ]);
      expect(times(endYear), ['2026-12-01 08:00']);
    });

    test('QA S03-2 AC12: an empty plan, a version that starts after the '
        'horizon, and a draft give no window reminders and nothing throws', () {
      expect(_windows(at(2026, 11, 29, 10), [hilltop()]), isEmpty);
      expect(
        _windows(at(2026, 11, 29, 10), [
          hilltop(versions: [version(startYear: 2028)], practices: [burn]),
        ]),
        isEmpty,
      );
      expect(
        _windows(at(2026, 11, 29, 10), [
          hilltop(
            versions: [version(status: PlanVersionStatus.draft)],
            practices: [burn],
          ),
        ]),
        isEmpty,
      );
    });

    test('QA S03-2: daylight saving in Central time: "now" given as a local '
        'DateTime and as UTC fields gives the same 08:00 wall-clock reminders '
        'over both changes', () {
      final march = practice('Spring burn', Activity.habitatControl, 3, 3);
      final november = practice('Fall counts', Activity.census, 11, 11);
      final property = hilltop(practices: [march, november]);
      final local = _windows(DateTime(2027, 2, 20, 9), [
        property,
      ], horizonDays: 300);
      final utc = _windows(at(2027, 2, 20, 9), [property], horizonDays: 300);
      expect(local, utc);
      expect(
        times(local),
        containsAll([
          '2027-03-01 08:00',
          '2027-03-16 08:00',
          '2027-03-17 08:00',
          '2027-11-01 08:00',
          // Nov has 30 days: the midpoint (Nov 16) is the closing day, so
          // only the closing is kept.
          '2027-11-16 08:00',
        ]),
      );
      for (final n in local) {
        expect(n.fireAt.isUtc, isTrue);
        expect(n.fireAt.hour, 8);
      }
    });
  });

  group('QA S03-2 AC13, AC14: report due dates, recomputed', () {
    test('QA S03-2 AC13: nextReportDue matches QA\'s day walk for every '
        'day of 2026 to 2028 and due dates Jan 1, Feb 28, Feb 29, Apr 30 and '
        'Dec 31', () {
      for (final (month, day) in [
        (1, 1),
        (2, 28),
        (2, 29),
        (4, 30),
        (12, 31),
      ]) {
        for (var d = at(2026, 1, 1); d.year < 2029; d = d.add(_day)) {
          expect(
            nextReportDue(d, month, day),
            _qaNextDue(d, month, day),
            reason: '$d $month/$day',
          );
        }
      }
    });

    test('QA S03-2 AC14: due Jan 1 and Dec 31 from 2026-11-29, and Feb 29 '
        'from 2027-12-01 (due 2028-02-29)', () {
      List<PlannedNotification> report(DateTime now, MonthDay due) =>
          planReportReminders(
            now: now,
            settings: ReminderSettings(),
            properties: [hilltop(reportDue: due)],
          );
      final jan1 = report(at(2026, 11, 29, 10), MonthDay(1, 1));
      expect(times(jan1), ['2026-12-02 08:00', '2026-12-25 08:00']);
      expect(
        jan1.first.body,
        'Hilltop Ranch · Due Jan 1, 2027 to your '
        'appraisal district',
      );
      expect(jan1.first.key, 'P1|reportDue30|2027-01-01');
      final dec31 = report(at(2026, 11, 29, 10), MonthDay(12, 31));
      expect(times(dec31), ['2026-12-01 08:00', '2026-12-24 08:00']);
      expect(
        dec31.last.body,
        'Hilltop Ranch · Due Dec 31, 2026 to your '
        'appraisal district',
      );
      final feb29 = report(at(2027, 12, 1, 10), MonthDay(2, 29));
      expect(times(feb29), ['2028-01-30 08:00', '2028-02-22 08:00']);
      expect(feb29.last.key, 'P1|reportDue7|2028-02-29');
      expect(feb29.last.body, contains('Due Feb 29, 2028'));
      // On the due date itself, the next pair is a year away.
      expect(report(at(2027, 1, 15, 7), MonthDay(1, 15)), isEmpty);
      // 07:59 on the 30-day date keeps it; 08:00 drops it.
      expect(times(report(at(2026, 12, 16, 7, 59), MonthDay(1, 15))), [
        '2026-12-16 08:00',
        '2027-01-08 08:00',
      ]);
      expect(times(report(at(2026, 12, 16, 8), MonthDay(1, 15))), [
        '2027-01-08 08:00',
      ]);
    });

    test(
      'QA S03-2 AC15: "Report required" Yes schedules them, No doesn\'t',
      () {
        List<PlannedNotification> report(ReportRequirement r) =>
            planReportReminders(
              now: at(2026, 11, 29, 10),
              settings: ReminderSettings(),
              properties: [
                hilltop(reportRequirement: r, reportDue: MonthDay(1, 15)),
              ],
            );
        expect(report(ReportRequirement.required), hasLength(2));
        expect(report(ReportRequirement.notRequired), isEmpty);
      },
    );
  });

  group('QA S03-3: chores, recomputed', () {
    test('QA S03-3 AC2, AC3: for weekly and monthly rules (day 1, 29, 30, '
        '31) over a year from several starts, the chore dates match QA\'s day '
        'walk', () {
      final rules = <(ChoreRule, bool Function(DateTime))>[
        (
          ChoreRule.weekly([4, 1], timeOfDay: 420),
          (d) => d.weekday == DateTime.monday || d.weekday == DateTime.thursday,
        ),
        for (final dom in [1, 29, 30, 31])
          (
            ChoreRule.monthly(dom, timeOfDay: 1080),
            (DateTime d) {
              final last = DateTime.utc(d.year, d.month + 1).subtract(_day).day;
              return d.day == (dom > last ? last : dom);
            },
          ),
      ];
      for (final now in [
        at(2026, 11, 29, 10),
        at(2027, 1, 15, 9),
        at(2027, 12, 31, 23, 59),
        at(2028, 2, 28, 12),
      ]) {
        for (final (rule, fires) in rules) {
          final chore = ChoreInfo(id: 'c1', rule: rule, title: 'Chore');
          final result = _chores(now, [
            hilltop(chores: [chore]),
          ], horizonDays: 366);
          final expected = <String>[];
          final today = DateTime.utc(now.year, now.month, now.day);
          for (
            var d = today;
            !d.isAfter(today.add(_day * 366));
            d = d.add(_day)
          ) {
            if (!fires(d)) continue;
            final fireAt = DateTime.utc(
              d.year,
              d.month,
              d.day,
              rule.timeOfDay ~/ 60,
              rule.timeOfDay % 60,
            );
            if (fireAt.isAfter(now)) expected.add(times([_n(fireAt)]).single);
          }
          expect(times(result), expected, reason: '$rule from $now');
        }
      }
    });

    test('QA S03-3 AC2: "Fill feeders" from 2026-11-29 gives 26, Nov 30 to '
        'Feb 25 (QA count: 12 weeks x 2, then Feb 22 and Feb 25)', () {
      final result = _chores(at(2026, 11, 29, 10), [
        hilltop(
          chores: [
            ChoreInfo(
              id: 'fill',
              rule: ChoreRule.weekly([1, 4], timeOfDay: 420),
              title: 'Fill feeders',
            ),
          ],
        ),
      ]);
      expect(result, hasLength(26));
      expect(result.first.key, 'fill|2026-11-30');
      expect(result.last.key, 'fill|2027-02-25');
    });

    test('QA S03-3 AC1: six weekdays list every name; Sunday sorts last', () {
      expect(
        choreRuleLabel(ChoreRule.weekly([7, 6, 5, 4, 3, 2], timeOfDay: 0)),
        'Every Tuesday, Wednesday, Thursday, Friday, Saturday and Sunday at '
        '12:00 AM',
      );
      expect(
        choreRuleLabel(ChoreRule.weekly([7, 1], timeOfDay: 12 * 60)),
        'Every Monday and Sunday at 12:00 PM',
      );
      expect(
        choreRuleLabel(ChoreRule.monthly(31, timeOfDay: 23 * 60 + 59)),
        'Monthly on day 31 at 11:59 PM',
      );
    });

    test('QA S03-3 AC4 (assumption 3): a chore linked to a Done practice '
        'keeps firing in its window', () {
      final result = _chores(at(2027, 4, 20, 8), [
        hilltop(
          practices: [water],
          progressByYear: {
            2027: [progress(water, 2027, done)],
          },
          chores: [
            ChoreInfo(
              id: 'w',
              rule: ChoreRule.weekly([1], timeOfDay: 360),
              practiceKey: 'water',
            ),
          ],
        ),
      ]);
      expect(result, hasLength(12));
    });

    test('QA S03-3 AC4 (assumption 4): a chore linked to a practice that is '
        'in no version, and one whose plan has no version in effect, give '
        'none and nothing throws', () {
      ChoreInfo chore(String key) => ChoreInfo(
        id: key,
        rule: ChoreRule.weekly([1, 2, 3, 4, 5, 6, 7], timeOfDay: 360),
        practiceKey: key,
      );
      expect(
        _chores(at(2027, 4, 20, 8), [
          hilltop(practices: [water], chores: [chore('gone')]),
        ]),
        isEmpty,
      );
      expect(
        _chores(at(2027, 4, 20, 8), [
          hilltop(
            versions: [version(startYear: 2030)],
            practices: [water],
            chores: [chore('water')],
          ),
        ]),
        isEmpty,
      );
    });

    test('QA S03-3 AC4: a chore linked to a Nov–Jan practice fires across '
        'New Year (Dec 31 and Jan 1) and stops on Feb 1; v2 from Jan 1 '
        'retiring the practice stops it on Jan 1', () {
      final harvestChore = ChoreInfo(
        id: 'h',
        rule: ChoreRule.weekly([1, 2, 3, 4, 5, 6, 7], timeOfDay: 360),
        practiceKey: 'harvest',
      );
      final result = _chores(at(2026, 12, 30, 7), [
        hilltop(practices: [harvest], chores: [harvestChore]),
      ], horizonDays: 40);
      // Dec 30's 06:00 is before now (07:00).
      expect(times(result).first, '2026-12-31 06:00');
      expect(times(result), contains('2027-01-01 06:00'));
      expect(times(result).last, '2027-01-31 06:00');

      final retired = _chores(at(2026, 12, 30, 7), [
        hilltop(
          versions: [
            version(status: PlanVersionStatus.superseded, to: at(2026, 12, 31)),
            version(id: 'v2', number: 2, from: at(2027, 1, 1)),
          ],
          practicesByVersion: {
            'v1': [harvest],
            'v2': [burn],
          },
          chores: [harvestChore],
        ),
      ], horizonDays: 40);
      expect(times(retired), ['2026-12-31 06:00']);
    });

    test('QA S03-3 AC5: Central time, now as a local DateTime on the DST '
        'days (2:30 AM on Mar 14 and 1:30 AM on Nov 7, 2027): every Monday '
        'chore stays at 08:00', () {
      final mondays = ChoreInfo(
        id: 'm',
        rule: ChoreRule.weekly([1, 7], timeOfDay: 480),
        title: 'Check cameras',
      );
      for (final now in [
        DateTime(2027, 3, 14, 2, 30),
        DateTime(2027, 11, 7, 1, 30),
      ]) {
        final result = _chores(now, [
          hilltop(chores: [mondays]),
        ], horizonDays: 14);
        expect(result.first.fireAt, at(now.year, now.month, now.day, 8));
        for (final n in result) {
          expect(n.fireAt.hour, 8);
          expect(n.fireAt.minute, 0);
        }
      }
    });
  });

  group('QA S03-3: monthly notifications', () {
    test('QA S03-3 AC8: the December body with Feeders Not started and the '
        'report due Jan 15 also says "On track" (AC10), and a Dec 15 body has '
        'the same lines', () {
      final property = hilltop(
        practices: s033Practices,
        progressByYear: {
          2026: [
            progress(brush, 2026, inProgress),
            progress(harvest, 2026, done),
            progress(spotlight, 2026, done),
          ],
        },
        reportDue: MonthDay(1, 15),
        chores: [
          ChoreInfo(
            id: 'cam',
            rule: ChoreRule.weekly([6], timeOfDay: 480),
            title: 'Check game cameras',
          ),
        ],
      );
      // QA's own working: in season in December are burn (Dec–Mar), brush
      // (Aug–Feb) and feeders (Jan–Dec); harvest (Nov–Jan) is Done. Water
      // (May–Sep) ended Sep 30, Not started: overdue. Met: census only (1).
      // On track: habitat (brush) and census = 2 of 7, 1 month left.
      const expected =
          'In season: Prescribed burning, Brush management and Feeders and '
          'mineral supplements\n'
          'Overdue: Water source checks\n'
          'Chores: Feeders and mineral supplements and Check game cameras\n'
          '3-of-7: 1 of 7 met. Not met yet, 2 more needed.\n'
          'On track: 2 of 7 activities, with 1 month left in 2026. At least 3 '
          'are needed.\n'
          'Annual report due Jan 15, 2027';
      expect(monthlyPlanBody(property, at(2026, 12, 1)), expected);
      expect(monthlyPlanBody(property, at(2026, 12, 15)), expected);
    });

    test('QA S03-3 AC9, AC13: report line windows: due Jan 15 shows on Dec 1 '
        'and Jan 1, not Nov 1 or Feb 1; due Feb 29 shows on Jan 1, 2027 as '
        '"Feb 28, 2027"; with no plan the body is only that line', () {
      final noPlan = hilltop(versions: [], practices: []);
      PropertyScheduleInput withDue(MonthDay due) => PropertyScheduleInput(
        id: 'P1',
        name: 'Hilltop Ranch',
        plans: noPlan.plans,
        reportDue: due,
      );
      final jan15 = withDue(MonthDay(1, 15));
      expect(monthlyPlanBody(jan15, at(2026, 11, 1)), isNull);
      expect(
        monthlyPlanBody(jan15, at(2026, 12, 1)),
        'Annual report due Jan 15, 2027',
      );
      expect(
        monthlyPlanBody(jan15, at(2027, 1, 1)),
        'Annual report due Jan 15, 2027',
      );
      expect(monthlyPlanBody(jan15, at(2027, 2, 1)), isNull);
      expect(
        monthlyPlanBody(withDue(MonthDay(2, 29)), at(2027, 1, 1)),
        'Annual report due Feb 28, 2027',
      );
    });

    test('QA S03-3 AC7, AC11: monthly day 28 from Jan 30, 2027 gives Feb 28, '
        'Mar 28 and Apr 28 with keys by month and Agenda routes', () {
      final result = planMonthlyNotifications(
        now: at(2027, 1, 30, 9),
        settings: ReminderSettings(monthlyDay: 28),
        properties: [
          hilltop(practices: [feeders]),
        ],
      );
      expect(times(result), [
        '2027-02-28 08:00',
        '2027-03-28 08:00',
        '2027-04-28 08:00',
      ]);
      expect(result.first.key, 'P1|monthlyPlan|2027-02');
      expect(result.first.route, '/schedule?propertyId=P1&month=2027-02');
      expect(result.first.title, 'February plan: Hilltop Ranch');
    });

    test('QA S03-3 AC14: planReminders gives the same output for the same '
        'inputs, sorted by fireAt then key, and only monthlyPlan with '
        'onlyMonthly', () {
      final property = hilltop(
        practices: s033Practices,
        reportDue: MonthDay(1, 15),
        chores: [
          ChoreInfo(
            id: 'c',
            rule: ChoreRule.weekly([1], timeOfDay: 480),
            title: 'Fill feeders',
          ),
        ],
      );
      final a = planReminders(
        now: at(2026, 11, 29, 10),
        settings: ReminderSettings(),
        properties: [property],
      );
      final b = planReminders(
        now: at(2026, 11, 29, 10),
        settings: ReminderSettings(),
        properties: [property],
      );
      expect(a, b);
      for (var i = 1; i < a.length; i++) {
        final order = a[i - 1].fireAt.compareTo(a[i].fireAt);
        expect(
          order < 0 || (order == 0 && a[i - 1].key.compareTo(a[i].key) < 0),
          isTrue,
          reason: '${a[i - 1].key} then ${a[i].key}',
        );
      }
      expect({for (final n in a) n.key}, hasLength(a.length));
      final only = planReminders(
        now: at(2026, 11, 29, 10),
        settings: ReminderSettings(onlyMonthly: true),
        properties: [property],
      );
      expect({for (final n in only) n.kind}, {ReminderKind.monthlyPlan});
    });
  });

  test('QA S03-2, S03-3: a Monthly-frequency practice and a frequency of '
      'times are listed under Chores only when Weekly or Monthly', () {
    final times3 = practice(
      'Brush piles',
      Activity.supplementalShelter,
      1,
      12,
      frequency: Frequency.times(3),
    );
    final body = monthlyPlanBody(
      hilltop(practices: [times3, water]),
      at(2027, 6, 1),
    )!;
    expect(body, contains('Chores: Water source checks'));
    expect(body, isNot(contains('Chores: Brush piles')));
  });
}

PlannedNotification _n(DateTime fireAt) => PlannedNotification(
  key: '',
  kind: ReminderKind.chore,
  propertyId: '',
  fireAt: fireAt,
  title: '',
  body: '',
  route: '',
);
