// S03-1 (CAD-2, SCH-7): the annual report fields' labels and the due
// date's rules.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/annual_report.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';

void main() {
  test('S03-1 AC2: a month needs a day, and a day needs a month', () {
    expect(reportDueErrors(), (month: null, day: null));
    expect(reportDueErrors(month: 4, day: 30), (month: null, day: null));
    expect(reportDueErrors(month: 4), (month: null, day: 'Choose a day'));
    expect(reportDueErrors(day: 30), (month: 'Choose a month', day: null));
  });

  test('S03-1 AC2: changing the month keeps the day when the month has it, '
      'else clears it; February has 29', () {
    expect(dayForMonth(31, 4), isNull);
    expect(dayForMonth(30, 4), 30);
    expect(dayForMonth(29, 2), 29);
    expect(dayForMonth(30, 2), isNull);
    expect(dayForMonth(31, null), 31);
    expect(dayForMonth(null, 3), isNull);
    expect(daysOfMonth(2), hasLength(29));
    expect(daysOfMonth(4), hasLength(30));
    expect(daysOfMonth(12), hasLength(31));
    expect(daysOfMonth(null), hasLength(31));
  });

  test('S03-1 AC1, AC4: the labels', () {
    expect(
      [for (final v in ReportRequirement.values) reportRequiredSegmentLabel(v)],
      ['Unknown', 'Yes', 'No'],
    );
    expect(reportRequiredText(ReportRequirement.required), 'Yes');
    expect(reportRequiredText(ReportRequirement.notRequired), 'No');
    expect(
      reportRequiredText(ReportRequirement.unknown),
      'Unknown, check with your appraisal district',
    );
    expect(reportDueLabel(MonthDay(4, 30)), 'Apr 30 each year');
    expect(reportDueLabel(MonthDay(2, 29)), 'Feb 29 each year');
    expect(reportDueLabel(null), 'Unknown, check with your appraisal district');
    expect(
      suggestedReportDueLine(MonthDay(4, 30)),
      'Suggested by the county list: Apr 30',
    );
    expect(
      [for (var m = 1; m <= 12; m++) shortMonthName(m)],
      [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ],
    );
  });

  test('S03-1 AC5: "Visit <website>" shows while either field is unknown '
      'and a website is set', () {
    const web = 'https://www.llanocad.net';
    bool shows(ReportRequirement r, MonthDay? due, String? website) =>
        showsDistrictVisitLink(required: r, due: due, website: website);
    final due = MonthDay(4, 30);
    expect(shows(ReportRequirement.unknown, due, web), isTrue);
    expect(shows(ReportRequirement.required, null, web), isTrue);
    expect(shows(ReportRequirement.unknown, null, web), isTrue);
    expect(shows(ReportRequirement.required, due, web), isFalse);
    // Due date is hidden when No is chosen, so it isn't "Unknown".
    expect(shows(ReportRequirement.notRequired, null, web), isFalse);
    for (final none in [null, '', '  ']) {
      expect(shows(ReportRequirement.unknown, null, none), isFalse);
    }
    expect(districtVisitLabel(web), 'Visit https://www.llanocad.net');
  });
}
