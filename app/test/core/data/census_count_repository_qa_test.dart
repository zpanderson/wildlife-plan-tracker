// QA for CensusCountRepository (S07-4 AC4, AC5, AC11): the 9,999 limit
// at its edge, for a tap, "Set the count" and a counts table's Save; an
// undo that comes twice or after the entry's delete.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/write_refusal_matchers.dart';

void main() {
  late CensusData c;
  late String ranch;
  late CensusRecord count;

  setUp(() async {
    c = CensusData();
    ranch = await c.property();
    count = await c.census.add(c.countEntry(ranch), spotlight);
  });
  tearDown(() => c.close());

  Future<int> total(CountKey key) async {
    var sum = 0;
    for (final line in await c.census.counts.linesFor(count.detailId)) {
      if (line.speciesKey == key.speciesKey && line.classKey == key.classKey) {
        sum += line.count;
      }
    }
    return sum;
  }

  group('QA S07-4 (round 2)', () {
    test(
      'QA S07-4 AC5 (round 2): a tap to 9,999 is taken and the next is '
      'refused (invalid) writing nothing; another class is still taken',
      () async {
        await c.census.setCount(count.detailId, bucks, 9998);
        await c.census.addTap(count.detailId, bucks);
        expect(await total(bucks), 9999);
        final lines = await c.rawCount('census_counts');
        await expectLater(
          c.census.addTap(count.detailId, bucks),
          throwsRefused(WriteRefusalReason.invalid),
        );
        expect(await c.rawCount('census_counts'), lines);
        await c.census.addTap(count.detailId, does);
        expect(await total(does), 1);
      },
    );

    test('QA S07-4 AC5 (round 2): "Set the count" takes 9,999 and 0 and '
        'refuses 10,000 and -1 (invalid), writing nothing', () async {
      await c.census.setCount(count.detailId, bucks, 9999);
      expect(await total(bucks), 9999);
      for (final n in [10000, -1]) {
        await expectLater(
          c.census.setCount(count.detailId, bucks, n),
          throwsRefused(WriteRefusalReason.invalid),
        );
      }
      expect(await total(bucks), 9999);
      await c.census.setCount(count.detailId, bucks, 0);
      expect(await total(bucks), 0);
    });

    test('QA S07-4 AC4 (round 2): a Save whose difference would take the '
        "pair past 9,999 with another phone's lines is refused (invalid), "
        'writing nothing; one that lands on 9,999 is taken', () async {
      await c.otherPhonesLine(count.detailId, bucks, 2);
      final changes = c.census.counts;
      await expectLater(
        changes.applyChange(count.detailId, bucks, from: 0, to: 9998),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await total(bucks), 2);
      await changes.applyChange(count.detailId, bucks, from: 0, to: 9997);
      expect(await total(bucks), 9999);
    });

    test('QA S07-4 AC5 (round 2): undoing a tap twice, or after the entry is '
        'deleted, is gone and writes nothing', () async {
      final tap = await c.census.addTap(count.detailId, bucks);
      c.tick();
      await c.census.undoTap(tap);
      await expectLater(
        c.census.undoTap(tap),
        throwsRefused(WriteRefusalReason.gone),
      );
      final kept = await c.census.addTap(count.detailId, bucks);
      c.tick();
      await c.entryService.softDelete(count.entry.id);
      final before = await c.allLines(count.detailId);
      c.tick();
      await expectLater(
        c.census.undoTap(kept),
        throwsRefused(WriteRefusalReason.gone),
      );
      await expectLater(
        c.census.addTap(count.detailId, bucks),
        throwsRefused(WriteRefusalReason.gone),
      );
      expect(await c.allLines(count.detailId), before);
    });
  });
}
