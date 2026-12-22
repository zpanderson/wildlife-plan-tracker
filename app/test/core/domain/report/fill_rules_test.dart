// S06-6 AC1, AC2, AC7: the texts the form's fill rules give (reports
// design 6.6, 7; "Texts and labels"): dates, the summary sentence, amounts
// by unit, Part I's accounts and city line, Part V's attachments.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/fill_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';

DateTime _d(int month, int day, [int year = 2026]) =>
    DateTime.utc(year, month, day);

WorkSpan _on(int month, int day) =>
    (start: _d(month, day), end: _d(month, day));

void main() {
  group('S06-6 AC2: workDates and workDate', () {
    test('S06-6 AC2: dates in order, each once, ranges kept, joined with '
        '"; "', () {
      expect(
        workDatesText([
          (start: _d(3, 1), end: _d(3, 4)),
          _on(2, 3),
          _on(3, 1),
          _on(2, 3),
          (start: _d(3, 1), end: _d(3, 4)),
          (start: _d(2, 27), end: _d(3, 2)),
        ]),
        'Feb 3, 2026; Feb 27 to Mar 2, 2026; Mar 1, 2026; '
        'Mar 1 to Mar 4, 2026',
      );
      expect(workDatesText(const []), '');
    });

    test('S06-6 AC2: after ten dates, "and 3 more"', () {
      final spans = [for (var day = 1; day <= 13; day++) _on(5, day)];
      expect(
        workDatesText(spans.reversed),
        '${[for (var day = 1; day <= 10; day++) 'May $day, 2026'].join('; ')}'
        '; and 3 more',
      );
      expect(workDatesText(spans.take(10)), isNot(contains('more')));
    });

    test('S06-6 AC2: workDate is the nth of the distinct dates, blank past '
        'the last', () {
      final spans = [_on(4, 9), _on(4, 2), _on(4, 2), _on(4, 20)];
      expect(workDateText(spans, 1), 'Apr 2, 2026');
      expect(workDateText(spans, 2), 'Apr 9, 2026');
      expect(workDateText(spans, 3), 'Apr 20, 2026');
      expect(workDateText(spans, 4), '');
      expect(workDateText(spans, 0), '');
    });

    test('S06-6 AC2: a range across a year end names both years', () {
      expect(
        workSpanText(_d(12, 30, 2025), _d(1, 2)),
        'Dec 30, 2025 to Jan 2, 2026',
      );
    });
  });

  group('S06-6 AC2, AC7: amounts', () {
    test('S06-6 AC7: loggedAmount is the total as a number when every '
        'amount is in its unit, else each unit with its total, its own '
        'first', () {
      expect(
        loggedAmountText({PracticeUnit.acres: 42.5}, PracticeUnit.acres),
        '42.5',
      );
      expect(
        loggedAmountText({PracticeUnit.acres: 1250}, PracticeUnit.acres),
        '1,250',
      );
      expect(
        loggedAmountText({
          PracticeUnit.each: 3,
          PracticeUnit.acres: 12,
        }, PracticeUnit.acres),
        // S08-9 (2026-12-21, Q283): `each` with no word reads "done".
        '12 acres; 3 done',
      );
      expect(
        loggedAmountText({PracticeUnit.miles: 2}, PracticeUnit.acres),
        '2 miles',
      );
      expect(loggedAmountText({}, PracticeUnit.acres), '');
      expect(loggedAmountText({PracticeUnit.acres: 0}, PracticeUnit.acres), '');
    });

    test('S06-6 AC2: workSummary is "3 entries, 42.5 acres, Feb 3 to Mar 12, '
        '2026. See Work by activity."; with no amount, and one entry on one '
        'day, as "Texts and labels" has them', () {
      expect(
        workSummaryText(
          entryCount: 3,
          totals: {PracticeUnit.acres: 42.5},
          spans: [_on(3, 12), _on(2, 3), _on(2, 20)],
        ),
        '3 entries, 42.5 acres, Feb 3 to Mar 12, 2026. See Work by activity.',
      );
      expect(
        workSummaryText(
          entryCount: 2,
          totals: {},
          spans: [_on(2, 3), (start: _d(3, 10), end: _d(3, 12))],
        ),
        '2 entries, Feb 3 to Mar 12, 2026. See Work by activity.',
      );
      expect(
        workSummaryText(
          entryCount: 1,
          totals: {PracticeUnit.acres: 12},
          spans: [_on(2, 3)],
        ),
        '1 entry, 12 acres, Feb 3, 2026. See Work by activity.',
      );
      expect(workSummaryText(entryCount: 0, totals: {}, spans: const []), '');
    });

    test('S10-3 (O89): over several practices, no amount is added: '
        'loggedAmount names each, largestAmount takes the largest', () {
      const acres = PracticeUnit.acres;
      const ten = {acres: 10.0};
      const five = {acres: 5.0};
      const miles = {PracticeUnit.miles: 2.0};
      expect(practiceAmountsText([ten, five], acres), '10 acres; 5 acres');
      expect(practiceAmountsText([{}, five], acres), '5');
      expect(practiceAmountsText([five, miles], acres), '5 acres; 2 miles');
      expect(practiceAmountsText([{}, {}], acres), '');
      expect(practiceAmountsText([], acres), '');
      expect(largestAmountText([ten, five], acres), '10');
      expect(largestAmountText([five, five], acres), '5');
      expect(largestAmountText([five, miles], acres), '5 acres; 2 miles');
      expect(largestAmountText([{}], acres), '');
    });

    test('S10-3 (O89): the summary of several practices is one sentence for '
        'each with work, led by its description; one alone reads as '
        'before', () {
      PracticeWork work(String description, int count, WorkSpan span) => (
        description: description,
        entryCount: count,
        totals: {if (count > 0) PracticeUnit.acres: 2.0},
        spans: [if (count > 0) span],
      );
      final warm = work('Warm-season food plots', 1, _on(4, 12));
      final cool = work('Cool-season food plots', 2, _on(10, 3));
      final none = work('Feeders', 0, _on(1, 1));
      expect(
        workSummariesText([warm, none, cool]),
        'Warm-season food plots: 1 entry, 2 acres, Apr 12, 2026. '
        'Cool-season food plots: 2 entries, 2 acres, Oct 3, 2026. '
        'See Work by activity.',
      );
      expect(
        workSummariesText([none, warm]),
        '1 entry, 2 acres, Apr 12, 2026. See Work by activity.',
      );
      expect(workSummariesText([none]), '');
    });

    test('S06-6 AC7: the summary names each unit\'s total', () {
      expect(
        workSummaryText(
          entryCount: 2,
          totals: {PracticeUnit.acres: 4, PracticeUnit.each: 2},
          spans: [_on(6, 1)],
        ),
        // S08-9 (2026-12-21, Q283): `each` with no word reads "done".
        '2 entries, 4 acres, 2 done, Jun 1, 2026. See Work by activity.',
      );
    });
  });

  group('S06-6 AC1: Part I', () {
    const one = ReportAccount(number: 'R-0001', countyName: 'Llano County');
    const two = ReportAccount(number: 'R-0002', countyName: 'Llano County');
    const other = ReportAccount(number: 'R-0003', countyName: 'Burnet County');

    test('S06-6 AC1: accounts in one county joined with ", "; with their '
        'counties when the property or its accounts span two', () {
      expect(accountsText([one, two], withCounties: false), 'R-0001, R-0002');
      expect(
        accountsText([one, other], withCounties: true),
        'R-0001 (Llano County), R-0003 (Burnet County)',
      );
      expect(
        accountsText([
          one,
          const ReportAccount(number: 'R-9'),
        ], withCounties: true),
        'R-0001 (Llano County), R-9',
      );
      expect(
        accountsNameCounties(
          additionalCounties: const [],
          accounts: [one, two],
        ),
        isFalse,
      );
      expect(
        accountsNameCounties(
          additionalCounties: const [],
          accounts: [one, other],
        ),
        isTrue,
      );
      expect(
        accountsNameCounties(
          additionalCounties: const ['Burnet County'],
          accounts: [one, two],
        ),
        isTrue,
      );
    });

    test('S06-6 AC1: owners joined as joinWithAnd does', () {
      expect(ownerNamesText(['Pat Smith']), 'Pat Smith');
      expect(
        ownerNamesText(['Pat Smith', 'Lee Smith']),
        'Pat Smith and Lee Smith',
      );
      expect(ownerNamesText(['A', 'B', 'C']), 'A, B and C');
      expect(ownerNamesText(const []), '');
    });

    test('S06-6 AC1: city, state and ZIP as "Anytown, TX 12345", what is '
        'missing left out', () {
      expect(
        cityStateZipText(
          const ReportOwner(
            name: 'P',
            city: 'Anytown',
            state: 'TX',
            zip: '12345',
          ),
        ),
        'Anytown, TX 12345',
      );
      expect(
        cityStateZipText(const ReportOwner(name: 'P', city: 'Anytown')),
        'Anytown',
      );
      expect(
        cityStateZipText(const ReportOwner(name: 'P', state: 'TX', zip: '1')),
        'TX 1',
      );
      expect(cityStateZipText(const ReportOwner(name: 'P', city: ' ')), '');
    });
  });

  test('S06-6: Part V\'s attachments are the sections with their counts', () {
    expect(
      attachmentsText(workEntries: 46, photos: 31, documents: 4),
      'Work by activity, 46 entries; Photos, 31; Supporting documents, 4',
    );
    expect(
      attachmentsText(workEntries: 1, photos: 0, documents: 0),
      'Work by activity, 1 entry',
    );
    expect(attachmentsText(workEntries: 0, photos: 0, documents: 0), '');
  });
}
