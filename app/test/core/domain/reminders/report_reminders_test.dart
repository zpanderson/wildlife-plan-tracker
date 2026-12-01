import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/report_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_input.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';

import 'reminder_fixtures.dart';

List<PlannedNotification> plan(
  DateTime now,
  List<PropertyScheduleInput> properties, {
  ReminderSettings? settings,
  int horizonDays = defaultHorizonDays,
}) => planReportReminders(
  now: now,
  settings: settings ?? ReminderSettings(),
  properties: properties,
  horizonDays: horizonDays,
);

PropertyScheduleInput dueOn(
  int month,
  int day, {
  ReportRequirement requirement = ReportRequirement.unknown,
  String? district,
  String id = 'P1',
}) => hilltop(
  id: id,
  reportRequirement: requirement,
  reportDue: MonthDay(month, day),
  districtName: district,
);

void main() {
  group('S03-2 AC13: nextReportDue', () {
    test('S03-2 AC13: later this year, today, or next year', () {
      expect(nextReportDue(at(2026, 11, 29), 4, 30), at(2027, 4, 30));
      expect(nextReportDue(at(2027, 4, 30), 4, 30), at(2027, 4, 30));
      expect(nextReportDue(at(2027, 5, 1), 4, 30), at(2028, 4, 30));
    });

    test('S03-2 AC13: Feb 29 falls back to Feb 28 in a year without it', () {
      expect(nextReportDue(at(2026, 11, 29), 2, 29), at(2027, 2, 28));
      expect(nextReportDue(at(2027, 3, 1), 2, 29), at(2028, 2, 29));
      expect(nextReportDue(at(2027, 2, 28), 2, 29), at(2027, 2, 28));
      expect(nextReportDue(at(2028, 2, 29), 2, 29), at(2028, 2, 29));
    });

    test('S03-2 AC13: Jan 1 and Dec 31', () {
      expect(nextReportDue(at(2026, 12, 31), 1, 1), at(2027, 1, 1));
      expect(nextReportDue(at(2027, 1, 1), 1, 1), at(2027, 1, 1));
      expect(nextReportDue(at(2026, 12, 31), 12, 31), at(2026, 12, 31));
      expect(nextReportDue(at(2027, 1, 1), 12, 31), at(2027, 12, 31));
    });

    test('S03-2 AC13: the time of day of today is ignored', () {
      expect(nextReportDue(at(2027, 4, 30, 23, 59), 4, 30), at(2027, 4, 30));
    });

    test('S03-2 AC13: a day no year has is refused', () {
      expect(() => nextReportDue(at(2027, 1, 1), 2, 30), throwsRangeError);
      expect(() => nextReportDue(at(2027, 1, 1), 13, 1), throwsRangeError);
    });
  });

  group('S03-2 AC14: planReportReminders', () {
    final now = at(2026, 11, 29, 10);

    test('S03-2 AC14: 30 and 7 days before Jan 15', () {
      expect(plan(now, [dueOn(1, 15)]), [
        PlannedNotification(
          key: 'P1|reportDue30|2027-01-15',
          kind: ReminderKind.reportDue30,
          propertyId: 'P1',
          fireAt: at(2026, 12, 16, 8),
          title: 'Annual report due in 30 days',
          body: 'Hilltop Ranch · Due Jan 15, 2027 to your appraisal district',
          route: '/properties/P1',
        ),
        PlannedNotification(
          key: 'P1|reportDue7|2027-01-15',
          kind: ReminderKind.reportDue7,
          propertyId: 'P1',
          fireAt: at(2027, 1, 8, 8),
          title: 'Annual report due in 7 days',
          body: 'Hilltop Ranch · Due Jan 15, 2027 to your appraisal district',
          route: '/properties/P1',
        ),
      ]);
    });

    test('S03-2 AC14: the district name, when stored, ends the body', () {
      final result = plan(now, [
        dueOn(1, 15, district: 'Llano Appraisal District'),
      ]);
      expect(result, hasLength(2));
      for (final n in result) {
        expect(
          n.body,
          'Hilltop Ranch · Due Jan 15, 2027 to Llano Appraisal District',
        );
      }
      final blank = plan(now, [dueOn(1, 15, district: '  ')]);
      expect(blank.first.body, endsWith('to your appraisal district'));
    });

    test('S03-2 AC14: Feb 29 is due Feb 28, 2027', () {
      final result = plan(now, [dueOn(2, 29)]);
      expect(times(result), ['2027-01-29 08:00', '2027-02-21 08:00']);
      expect(result.first.body, contains('Due Feb 28, 2027'));
      expect(result.first.key, 'P1|reportDue30|2027-02-28');
    });

    test('S03-2 AC14: Dec 20 gives only the 7-day reminder', () {
      final result = plan(now, [dueOn(12, 20)]);
      expect(times(result), ['2026-12-13 08:00']);
      expect(result.single.kind, ReminderKind.reportDue7);
      expect(result.single.key, 'P1|reportDue7|2026-12-20');
    });

    test('S03-2 AC14: Mar 15 gives only the 30-day reminder', () {
      final result = plan(now, [dueOn(3, 15)]);
      expect(times(result), ['2027-02-13 08:00']);
      expect(result.single.kind, ReminderKind.reportDue30);
    });

    test('S03-2 AC14: due Jan 1 and Dec 31', () {
      expect(times(plan(now, [dueOn(1, 1)])), [
        '2026-12-02 08:00',
        '2026-12-25 08:00',
      ]);
      expect(times(plan(at(2026, 11, 30, 7), [dueOn(12, 31)])), [
        '2026-12-01 08:00',
        '2026-12-24 08:00',
      ]);
    });

    test('S03-2 AC14: a reminder at 08:00 today is kept only before 08:00', () {
      expect(times(plan(at(2026, 12, 8, 7, 59), [dueOn(12, 15)])), [
        '2026-12-08 08:00',
      ]);
      expect(plan(at(2026, 12, 8, 8), [dueOn(12, 15)]), isEmpty);
    });

    test('S03-2 AC14: a horizon over a year (to 2028-01-13) covers the next due date too', () {
      final result = plan(now, [dueOn(1, 15)], horizonDays: 410);
      expect(times(result), [
        '2026-12-16 08:00',
        '2027-01-08 08:00',
        '2027-12-16 08:00',
        '2028-01-08 08:00',
      ]);
    });

    test('S03-2 AC14: the reminder time sets the time of day', () {
      final result = plan(now, [
        dueOn(1, 15),
      ], settings: ReminderSettings(time: 6 * 60 + 15));
      expect(times(result), ['2026-12-16 06:15', '2027-01-08 06:15']);
    });
  });

  group('S03-2 AC15: when report reminders are planned', () {
    final now = at(2026, 11, 29, 10);

    test('S03-2 AC15: "Report required" No gives none', () {
      expect(
        plan(now, [dueOn(1, 15, requirement: ReportRequirement.notRequired)]),
        isEmpty,
      );
    });

    test('S03-2 AC15: no due date gives none', () {
      expect(plan(now, [hilltop()]), isEmpty);
      expect(
        plan(now, [hilltop(reportRequirement: ReportRequirement.required)]),
        isEmpty,
      );
    });

    test('S03-2 AC15: Unknown and Yes with a due date are scheduled', () {
      expect(plan(now, [dueOn(1, 15)]), hasLength(2));
      expect(
        plan(now, [dueOn(1, 15, requirement: ReportRequirement.required)]),
        hasLength(2),
      );
    });

    test('S03-2 AC15: reportDue off or onlyMonthly on gives none', () {
      expect(
        plan(now, [dueOn(1, 15)], settings: ReminderSettings(reportDue: false)),
        isEmpty,
      );
      expect(
        plan(now, [
          dueOn(1, 15),
        ], settings: ReminderSettings(onlyMonthly: true)),
        isEmpty,
      );
    });
  });

  test('S03-2 AC16: report reminders are sorted by fireAt then key, and '
      'route to the property', () {
    final now = at(2026, 11, 29, 10);
    final result = plan(now, [dueOn(1, 15, id: 'P2'), dueOn(1, 15)]);
    expect(
      [for (final n in result) n.key],
      [
        'P1|reportDue30|2027-01-15',
        'P2|reportDue30|2027-01-15',
        'P1|reportDue7|2027-01-15',
        'P2|reportDue7|2027-01-15',
      ],
    );
    expect(result[1].route, '/properties/P2');
    expect(plan(now, [dueOn(1, 15, id: 'P2'), dueOn(1, 15)]), result);
  });
}
