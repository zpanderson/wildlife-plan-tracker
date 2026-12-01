/// The annual report fields of a property (S03-1, CAD-2, SCH-7): their
/// labels, and the due date's rules. Pure Dart.
library;

import 'formatting.dart';
import 'month_day.dart';
import 'report_requirement.dart';

/// "Unknown, check with your appraisal district" (shared labels).
const reportUnknownLabel = 'Unknown, check with your appraisal district';

/// The form's "Report required" segment labels: "Unknown", "Yes", "No".
String reportRequiredSegmentLabel(ReportRequirement value) => switch (value) {
  ReportRequirement.unknown => 'Unknown',
  ReportRequirement.required => 'Yes',
  ReportRequirement.notRequired => 'No',
};

/// "Report required" as Property details shows it: "Yes", "No", or
/// [reportUnknownLabel].
String reportRequiredText(ReportRequirement value) => switch (value) {
  ReportRequirement.unknown => reportUnknownLabel,
  ReportRequirement.required => 'Yes',
  ReportRequirement.notRequired => 'No',
};

/// "Apr 30", "Feb 29": a due date's month and day.
String formatDueMonthDay(MonthDay due) =>
    // A leap year, so February 29 can be formatted.
    formatMonthDay(DateTime.utc(2000, due.month, due.day));

/// A month's short name, as the due date's month dropdown lists it: "Jan"
/// to "Dec".
///
/// Throws a [RangeError] when [month] is outside 1–12.
String shortMonthName(int month) => formatMonthName(month).substring(0, 3);

/// "Due date" as Property details shows it: "Apr 30 each year", or
/// [reportUnknownLabel] when not set.
String reportDueLabel(MonthDay? due) =>
    due == null ? reportUnknownLabel : '${formatDueMonthDay(due)} each year';

/// The line under "Due date" when the county list suggests one (S03-1
/// AC3): "Suggested by the county list: Apr 30".
String suggestedReportDueLine(MonthDay due) =>
    'Suggested by the county list: ${formatDueMonthDay(due)}';

/// "Choose a day" (section 1's validation table).
const chooseDayMessage = 'Choose a day';

/// "Choose a month" (section 1's validation table).
const chooseMonthMessage = 'Choose a month';

/// The errors of the due date's month and day (S03-1 AC2): a month needs a
/// day, and a day needs a month. Both or neither set is valid.
({String? month, String? day}) reportDueErrors({int? month, int? day}) => (
  month: day != null && month == null ? chooseMonthMessage : null,
  day: month != null && day == null ? chooseDayMessage : null,
);

/// The day kept when the month changes to [month] (S03-1 AC2): [day] when
/// [month] can have it, else none, so Mar 31 changed to April clears the
/// day. With no month, the day is kept.
int? dayForMonth(int? day, int? month) {
  if (day == null || month == null) return day;
  return day <= MonthDay.longestMonthLength(month) ? day : null;
}

/// The days the day dropdown lists for [month]: 1 to its longest length
/// (29 for February), or 1 to 31 with no month.
List<int> daysOfMonth(int? month) => [
  for (var day = 1; day <= MonthDay.longestMonthLength(month ?? 1); day++) day,
];

/// Whether the Annual report section shows "Visit" and the website (S03-1
/// AC5):
/// a website is set, and "Report required" is Unknown or the due date
/// shows as Unknown (it is hidden when the report isn't required).
bool showsDistrictVisitLink({
  required ReportRequirement required,
  required MonthDay? due,
  required String? website,
}) {
  if (website == null || website.trim().isEmpty) return false;
  return required == ReportRequirement.unknown ||
      (required != ReportRequirement.notRequired && due == null);
}

/// "Visit" and the website, e.g. "Visit https://example.org".
String districtVisitLabel(String website) => 'Visit $website';
