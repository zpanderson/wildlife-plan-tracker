// S07-3 AC15: the amount a census form proposes once (design 6.4).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_amount.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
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
}
