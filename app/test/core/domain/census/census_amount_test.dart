// S07-3 AC15: the amount a census form proposes once (design 6.4).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_amount.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_list.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

void main() {
  test('S07-3 AC15: 1 for a count, an observation or another survey when '
      'the unit is each', () {
    for (final kind in [
      CensusKind.count,
      CensusKind.observation,
      CensusKind.otherSurvey,
    ]) {
      expect(
        proposedCensusAmount(kind: kind, unit: PracticeUnit.each, miles: 7.7),
        1,
        reason: '$kind',
      );
    }
  });

  test('S07-3 AC15: the number harvested when the unit is head or each', () {
    for (final unit in [PracticeUnit.head, PracticeUnit.each]) {
      expect(
        proposedCensusAmount(
          kind: CensusKind.harvest,
          unit: unit,
          quantity: 12,
        ),
        12,
        reason: '$unit',
      );
    }
    expect(
      proposedCensusAmount(kind: CensusKind.harvest, unit: PracticeUnit.head),
      isNull,
    );
  });

  test('S07-3 AC15: the run\'s miles, rounded to two decimals, when the unit '
      'is miles', () {
    expect(
      proposedCensusAmount(
        kind: CensusKind.count,
        unit: PracticeUnit.miles,
        miles: 7.7,
      ),
      7.7,
    );
    expect(
      proposedCensusAmount(
        kind: CensusKind.count,
        unit: PracticeUnit.miles,
        miles: 7.4249,
      ),
      7.42,
    );
    expect(
      proposedCensusAmount(
        kind: CensusKind.count,
        unit: PracticeUnit.miles,
        miles: 2.675,
      ),
      2.68,
    );
    expect(
      proposedCensusAmount(kind: CensusKind.count, unit: PracticeUnit.miles),
      isNull,
    );
  });

  test('S07-3 AC15: otherwise none', () {
    for (final (kind, unit) in [
      (CensusKind.count, PracticeUnit.acres),
      (CensusKind.count, PracticeUnit.head),
      (CensusKind.count, null),
      (CensusKind.observation, PracticeUnit.miles),
      (CensusKind.otherSurvey, PracticeUnit.hours),
      (CensusKind.harvest, PracticeUnit.miles),
      (CensusKind.harvest, PracticeUnit.gallons),
      (CensusKind.harvest, null),
    ]) {
      expect(
        proposedCensusAmount(kind: kind, unit: unit, quantity: 3, miles: 7.7),
        isNull,
        reason: '$kind $unit',
      );
    }
  });

  group('S07-31 AC1, AC2: the word after a census amount', () {
    test('S07-31 AC1: under each, "count", "observation", "survey", '
        '"harvest record" and "check" (S17-5), plural for more than one', () {
      final words = {
        for (final kind in CensusKind.values)
          kind: (censusEachWord(kind, 1), censusEachWord(kind, 2)),
      };
      expect(words, {
        CensusKind.count: ('count', 'counts'),
        CensusKind.observation: ('observation', 'observations'),
        CensusKind.otherSurvey: ('survey', 'surveys'),
        CensusKind.harvest: ('harvest record', 'harvest records'),
        CensusKind.nestBoxCheck: ('check', 'checks'),
      });
      expect(censusEachWord(CensusKind.count, 1.5), 'counts');
    });

    test('S07-31 AC1: other units keep their word, and a plain entry or no '
        'unit is as before', () {
      for (final unit in PracticeUnit.values) {
        if (unit == PracticeUnit.each) continue;
        expect(censusUnitWord(unit, CensusKind.count, 1), unit.label);
      }
      expect(censusUnitWord(PracticeUnit.each, null, 1), 'each');
      expect(censusUnitWord(null, CensusKind.count, 1), isNull);
    });

    test('S07-31 AC2: formatAmount takes the word: "1 count", "2.5 miles"; '
        'without one it is as before', () {
      expect(formatAmount(1, PracticeUnit.each, unitWord: 'count'), '1 count');
      // S08-9 (2026-12-21, Q283): `each` with no word reads "done".
      expect(formatAmount(1, PracticeUnit.each), '1 done');
      expect(formatAmount(2.5, PracticeUnit.miles), '2.5 miles');
      expect(formatAmount(3, null), '3');
    });

    test('S07-31 AC2: entryRows names a census entry\'s amount by its kind; '
        'an entry without a kind is as before', () {
      EntryInfo entry(String id) => EntryInfo(
        id: id,
        activity: Activity.census,
        startDate: DateTime.utc(2026, 8, 3),
        endDate: DateTime.utc(2026, 8, 3),
        amount: 2,
        unit: PracticeUnit.each,
      );
      final rows = entryRows(
        year: 2026,
        plan: null,
        plans: null,
        entries: [entry('a'), entry('b'), entry('c')],
        localTime: (t) => t,
        censusKinds: {'a': CensusKind.harvest, 'b': CensusKind.observation},
      );
      expect(
        [for (final r in rows) r.amountLabel],
        // S08-9 (2026-12-21, Q283): `each` with no word reads "done".
        ['2 harvest records', '2 observations', '2 done'],
      );
    });
  });
}
