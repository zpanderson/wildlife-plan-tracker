// S07-4 AC5, AC11, AC12: a survey's count lines (D58): a tap is one
// insert, a pair's total keeps the field's limit, the form's lines are
// checked again, and a line's count is kept in changes.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/census_count_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/write_refusal_matchers.dart';

void main() {
  late CensusData c;
  late CensusCountRepository repo;
  late String ranch;
  late String surveyId;

  setUp(() async {
    c = CensusData();
    repo = c.census.counts;
    ranch = await c.property();
    surveyId = (await c.census.start(c.countEntry(ranch), spotlight)).detailId;
  });
  tearDown(() => c.close());

  test('S07-4 AC5: a tap is one line of 1 with the survey\'s property; a tap that would take a pair past 9,999 is refused (invalid)', () async {
    final id = await repo.addTap(surveyId, bucks);
    final line = (await repo.linesFor(surveyId)).single;
    expect(line.id, id);
    expect(line.count, 1);
    expect(line.propertyId, ranch);
    expect(line.surveyId, surveyId);
    await repo.setCount(surveyId, bucks, 9999);
    final before = await c.allLines(surveyId);
    await expectLater(
      repo.addTap(surveyId, bucks),
      throwsRefused(WriteRefusalReason.invalid),
    );
    expect(await c.allLines(surveyId), before);
    await repo.addTap(surveyId, does);
  });

  test('S07-4 AC11: lines out of shape (a count over 9,999 or below 0, no species or class) are refused (invalid), writing none', () async {
    for (final counts in [
      {bucks: 3, does: 10000},
      {bucks: -1},
      {(speciesKey: '', classKey: 'adultMale'): 1},
      {(speciesKey: 'white_tailed_deer', classKey: ' '): 1},
    ]) {
      await expectLater(
        repo.addCounts(surveyId, counts),
        throwsRefused(WriteRefusalReason.invalid),
      );
    }
    await expectLater(
      repo.applyChange(surveyId, bucks, from: 0, to: 10000),
      throwsRefused(WriteRefusalReason.invalid),
    );
    await repo.addCounts(surveyId, {bucks: 9999});
    await expectLater(
      repo.applyChange(surveyId, bucks, from: 0, to: 1),
      throwsRefused(WriteRefusalReason.invalid),
    );
    expect([for (final l in await c.allLines(surveyId)) l.count], [9999]);
  });

  test('S07-4 AC12: a line\'s count is kept in changes', () async {
    await repo.addCounts(surveyId, {does: 9});
    final line = (await repo.linesFor(surveyId)).single;
    c.tick();
    await repo.setCount(surveyId, does, 4);
    expect(await c.history('census_counts', line.id), ['count: 9 -> 4']);
  });
}
