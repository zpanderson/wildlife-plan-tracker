/// The texts the form's fill rules give (S06-6 AC1, AC2, AC7; reports
/// design 6.6, 7; "Texts and labels" in `docs/backlog/sprint-06.md`): the
/// dates of the year's work, the work's summary sentence, an amount by
/// unit, Part I's accounts and city line, and Part V's attachments. Pure:
/// dates are calendar dates read by their own fields (D2).
///
/// Which practices and entries a rule reads is `form_values.dart`'s.
library;

import '../count_word.dart';
import '../formatting.dart';
import '../practice_unit.dart';
import '../text_input.dart';
import 'report_inputs.dart';

/// How many dates `workDates` writes before "and 3 more" (design 6.6).
const workDatesShown = 10;

/// One piece of the year's work as the date rules read it: its first and
/// last day (equal for one day).
typedef WorkSpan = ({DateTime start, DateTime end});

/// [spans] in order (by first day, then last day), each once (D2: by their
/// calendar dates).
List<WorkSpan> distinctWorkSpans(Iterable<WorkSpan> spans) {
  final seen = <String>{};
  final out = <WorkSpan>[];
  final sorted = [...spans]
    ..sort((a, b) {
      final byStart = _day(a.start).compareTo(_day(b.start));
      return byStart != 0 ? byStart : _day(a.end).compareTo(_day(b.end));
    });
  for (final span in sorted) {
    if (seen.add('${_day(span.start)}/${_day(span.end)}')) out.add(span);
  }
  return out;
}

/// A calendar date as a number that orders as the date does.
int _day(DateTime date) => date.year * 10000 + date.month * 100 + date.day;

/// A date or a range of the year's work: "Feb 3, 2026" for one day, "Mar 1
/// to Mar 4, 2026" for a range in one year (a range never crosses Dec 31),
/// and "Dec 30, 2025 to Jan 2, 2026" otherwise.
String workSpanText(DateTime start, DateTime end) {
  if (_day(start) == _day(end)) return formatDate(start);
  if (start.year == end.year) {
    return '${formatMonthDay(start)} to ${formatDate(end)}';
  }
  return '${formatDate(start)} to ${formatDate(end)}';
}

/// `workDates` (design 6.6): the dates of the work, in order, each once,
/// ranges kept, joined with "; ", and "and 3 more" after
/// [workDatesShown]. Empty for none.
String workDatesText(Iterable<WorkSpan> spans) {
  final distinct = distinctWorkSpans(spans);
  final shown = [
    for (final span in distinct.take(workDatesShown))
      workSpanText(span.start, span.end),
  ];
  final more = distinct.length - shown.length;
  return [...shown, if (more > 0) 'and $more more'].join('; ');
}

/// `workDate` with [number] (from 1): the [number]th of the distinct dates,
/// or empty when there are fewer.
String workDateText(Iterable<WorkSpan> spans, int number) {
  final distinct = distinctWorkSpans(spans);
  if (number < 1 || number > distinct.length) return '';
  final span = distinct[number - 1];
  return workSpanText(span.start, span.end);
}

/// Amounts by unit, summed per unit, in the order first given.
typedef UnitTotals = Map<PracticeUnit, double>;

/// The amounts of [totals] other than zero, each with its unit: "42.5
/// acres", joined with [separator]; [first] first when it is among them.
/// `each` reads [countWord] ("12 boxes") or "done", never "each" (S08-9).
String amountsText(
  UnitTotals totals, {
  PracticeUnit? first,
  String separator = ', ',
  CountWord? countWord,
}) {
  final units = [
    if (first != null && (totals[first] ?? 0) != 0) first,
    for (final MapEntry(key: unit, value: total) in totals.entries)
      if (unit != first && total != 0) unit,
  ];
  return [
    for (final unit in units)
      formatAmount(totals[unit]!, unit, countWord: countWord),
  ].join(separator);
}

/// `loggedAmount` with [unit] (design 6.6; S06-6 AC7): the total in
/// [unit] as a plain number ("42.5") when every amount is in [unit];
/// otherwise each unit's total with its unit, [unit] first, joined with
/// "; " ("12 acres; 3 each"). Empty when nothing was logged.
String loggedAmountText(UnitTotals totals, PracticeUnit unit) {
  final others = totals.entries.where((e) => e.key != unit && e.value != 0);
  final own = totals[unit] ?? 0;
  if (others.isEmpty) return own == 0 ? '' : formatNumber(own);
  return amountsText(totals, first: unit, separator: '; ');
}

/// `loggedAmount` for an item with the [practices]' totals (O89): amounts
/// are never added across practices, so when several have some, each is
/// named with its unit: "10 acres; 5 acres".
String practiceAmountsText(Iterable<UnitTotals> practices, PracticeUnit unit) {
  final logged = [
    for (final totals in practices)
      if (loggedAmountText(totals, unit).isNotEmpty) totals,
  ];
  return logged.length == 1
      ? loggedAmountText(logged.single, unit)
      : [
          for (final totals in logged)
            amountsText(totals, first: unit, separator: '; '),
        ].join('; ');
}

/// `largestAmount` with [unit] (log-details.md 6.6): [loggedAmountText] of
/// the largest total among the [practices] in each unit.
String largestAmountText(Iterable<UnitTotals> practices, PracticeUnit unit) {
  final largest = <PracticeUnit, double>{};
  for (final totals in practices) {
    for (final MapEntry(key: unit, value: total) in totals.entries) {
      if (total > (largest[unit] ?? 0)) largest[unit] = total;
    }
  }
  return loggedAmountText(largest, unit);
}

/// One practice's work as [workSummariesText] reads it.
typedef PracticeWork = ({
  String description,
  int entryCount,
  UnitTotals totals,
  Iterable<WorkSpan> spans,
});

/// `workSummary` (design 6.6; O89) of an item's [practices]: one with work
/// reads as [workSummaryText]; several, one sentence each, led by the
/// practice's description: "Warm-season food plots: 1 entry, 2 acres, Apr
/// 12, 2026. Cool-season food plots: 1 entry, 2 acres, Oct 3, 2026. See
/// Work by activity.". Nothing is added across them. Empty with no entries.
String workSummariesText(Iterable<PracticeWork> practices) {
  final worked = [
    for (final work in practices)
      if (work.entryCount > 0) work,
  ];
  return switch (worked) {
    [] => '',
    [final only] => workSummaryText(
      entryCount: only.entryCount,
      totals: only.totals,
      spans: only.spans,
    ),
    _ => [
      for (final work in worked)
        '${work.description}: '
            '${_workSentence(work.entryCount, work.totals, work.spans)}',
      _seeWork,
    ].join(' '),
  };
}

const _seeWork = 'See Work by activity.';

/// `workSummary` for one practice's work (design 6.6; "Texts and labels"):
/// "3 entries, 42.5 acres, Feb 3 to Mar 12, 2026. See Work by activity.";
/// with no amount "2 entries, Feb 3 to Mar 12, 2026. See Work by
/// activity."; one entry on one day "1 entry, 12 acres, Feb 3, 2026. See
/// Work by activity.". Empty with no entries.
String workSummaryText({
  required int entryCount,
  required UnitTotals totals,
  required Iterable<WorkSpan> spans,
}) => entryCount == 0 || spans.isEmpty
    ? ''
    : '${_workSentence(entryCount, totals, spans)} $_seeWork';

/// "3 entries, 42.5 acres, Feb 3 to Mar 12, 2026.", for at least one entry.
String _workSentence(
  int entryCount,
  UnitTotals totals,
  Iterable<WorkSpan> spans,
) {
  final list = spans.toList();
  var first = list.first.start;
  var last = list.first.end;
  for (final span in list) {
    if (_day(span.start) < _day(first)) first = span.start;
    if (_day(span.end) > _day(last)) last = span.end;
  }
  final amounts = amountsText(totals);
  final parts = [
    entryCountLabel(entryCount),
    if (amounts.isNotEmpty) amounts,
    workSpanText(first, last),
  ];
  return '${parts.join(', ')}.';
}

/// `accounts` (design 7; S06-6 AC1): the accounts in order, joined with
/// ", "; with [withCounties], each with its county's name: "R-0001
/// (Example County)". An account with no county is its number alone.
String accountsText(
  Iterable<ReportAccount> accounts, {
  required bool withCounties,
}) => [
  for (final account in accounts)
    switch (account.countyName) {
      final county? when withCounties && county.trim().isNotEmpty =>
        '${account.number} (${county.trim()})',
      _ => account.number,
    },
].join(', ');

/// Whether Part I's accounts name their counties (design 7): when the
/// property has more than one county, or its accounts are in more than one.
bool accountsNameCounties({
  required Iterable<String> additionalCounties,
  required Iterable<ReportAccount> accounts,
}) =>
    additionalCounties.isNotEmpty ||
    {
          for (final account in accounts)
            if (account.countyName case final name? when name.trim().isNotEmpty)
              name.trim(),
        }.length >
        1;

/// `ownerNames` (design 7): the owners' names joined as [joinWithAnd]
/// does: "Pat Smith and Lee Smith".
String ownerNamesText(Iterable<String> names) =>
    joinWithAnd([for (final name in names) name.trim()]);

/// `ownerCityStateZip` ("Texts and labels"): "Anytown, TX 12345", with
/// what is missing left out.
String cityStateZipText(ReportOwner owner) {
  String? clean(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();
  final stateZip = [?clean(owner.state), ?clean(owner.zip)].join(' ');
  return [?clean(owner.city), if (stateZip.isNotEmpty) stateZip].join(', ');
}

/// `attachments` (design 7): the package's sections with their counts,
/// "Work by activity, 46 entries; Photos, 31; Supporting documents, 4";
/// a section with nothing is left out.
String attachmentsText({
  required int workEntries,
  required int photos,
  required int documents,
}) => [
  if (workEntries > 0) 'Work by activity, ${entryCountLabel(workEntries)}',
  if (photos > 0) 'Photos, $photos',
  if (documents > 0) 'Supporting documents, $documents',
].join('; ');
