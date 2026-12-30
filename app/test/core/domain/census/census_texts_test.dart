// S07-7: the census texts of "Log work" and the entry screens
// (census_texts.dart), as "Texts and labels" gives them.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_texts.dart';

void main() {
  test('S07-7 AC4, AC8: each kind\'s words, in the row\'s order', () {
    expect(
      [for (final kind in censusKindsInOrder) censusKindLabel(kind)],
      [
        'Spotlight count',
        'Observation',
        'Other survey',
        'Harvest record',
        // S17-5: the fifth choice.
        'Nest box check',
      ],
    );
    expect(CensusTexts.addRow, 'Add counts or a harvest record');
  });

  test('S07-7 AC6: "What was done" proposed for unplanned census work, by '
      'kind (design 6.4)', () {
    expect(
      [for (final kind in censusKindsInOrder) censusUnplannedDescription(kind)],
      [
        'Spotlight count',
        'Incidental observation',
        'Census survey',
        'Harvest record',
        // S17-5.
        'Nest box checks',
      ],
    );
  });

  test('S07-7 AC6: "Performed by" reads "Observers", or "Hunter" on a '
      'harvest record', () {
    expect(censusPerformedByLabel(CensusKind.count), 'Observers');
    expect(censusPerformedByLabel(CensusKind.observation), 'Observers');
    expect(censusPerformedByLabel(CensusKind.otherSurvey), 'Observers');
    expect(censusPerformedByLabel(CensusKind.harvest), 'Hunter');
    expect(censusPerformedByLabel(CensusKind.nestBoxCheck), 'Observers');
  });

  test('S07-7 AC9: a survey\'s delete takes its counts, a harvest record\'s '
      'its harvest details; a plain entry\'s nothing more', () {
    expect(censusDeletedWith(CensusKind.otherSurvey), 'counts');
    expect(censusDeletedWith(CensusKind.count), 'counts');
    expect(censusDeletedWith(CensusKind.harvest), 'harvest details');
    expect(censusDeletedWith(CensusKind.nestBoxCheck), 'box checks');
    expect(censusDeletedWith(null), isNull);
  });
}
