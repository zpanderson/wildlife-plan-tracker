// S17-1 (D109): a place's own facts, one row per place and key; and S17-2's
// reading of what a box is for.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/feature_fact_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/write_refusal_matchers.dart';

const _key = FeatureFactKeys.targetSpecies;

void main() {
  late CensusData c;
  late FeatureFactRepository facts;
  late String ranch;
  late String box;

  const fields = MapFeatureFields(
    type: MapFeatureType.nestBox,
    name: 'Box 1',
    geometry: '{"type":"Point","coordinates":[-98.67,30.75]}',
  );

  setUp(() async {
    c = CensusData();
    facts = c.featureService.facts;
    ranch = await c.property();
    box = (await c.features.add(ranch, fields)).id;
  });
  tearDown(() => c.close());

  Future<List<FeatureFactRow>> rows() => c.db.select(c.db.featureFacts).get();

  test('S17-1: the first value makes the row, a change keeps its history, '
      'clearing writes null and keeps the row, and the place is not '
      'stamped', () async {
    final place = (await c.features.getFeature(box))!.row;
    expect(await facts.get(box, _key), isNull);
    c.tick();
    expect(await facts.set(box, _key, 'purple_martin'), isTrue);
    final row = (await rows()).single;
    expect(row.id, featureFactId(box, _key));
    expect((row.propertyId, row.mapFeatureId, row.factKey), (ranch, box, _key));
    c.tick();
    expect(await facts.set(box, _key, 'purple_martin'), isFalse);
    expect((await rows()).single, row);
    expect(await facts.set(box, _key, 'wood_duck'), isTrue);
    expect(await facts.get(box, _key), 'wood_duck');
    expect(await facts.set(box, _key, ' '), isTrue);
    expect(await facts.get(box, _key), isNull);
    expect((await rows()).single.deletedAt, isNull);
    expect(await c.history('feature_facts', row.id), [
      'value: "purple_martin" -> "wood_duck"',
      'value: "wood_duck" -> null',
    ]);
    expect((await c.features.getFeature(box))!.row, place);
  });

  test('S17-1: clearing what was never set writes nothing; a blank key and a '
      'place that is gone are refused', () async {
    expect(await facts.set(box, _key, null), isFalse);
    await expectLater(
      facts.set(box, ' ', 'x'),
      throwsRefused(WriteRefusalReason.invalid),
    );
    await c.featureService.softDelete(box);
    for (final id in [box, 'no such place']) {
      await expectLater(
        facts.set(id, _key, 'wood_duck'),
        throwsRefused(WriteRefusalReason.gone),
      );
    }
    expect(await rows(), isEmpty);
  });

  test('S17-1: watch and watchForProperty emit again on a change, by place, '
      'for that key and that property alone', () async {
    final other = await c.property('Creek Place');
    final otherBox = (await c.features.add(other, fields)).id;
    final one = <String?>[];
    final all = <Map<String, String>>[];
    final subs = [
      facts.watch(box, _key).listen(one.add),
      facts.watchForProperty(ranch, _key).listen(all.add),
    ];
    addTearDown(() async {
      for (final sub in subs) {
        await sub.cancel();
      }
    });
    await pumpEventQueue();
    await facts.set(box, _key, 'wood_duck');
    await facts.set(box, 'nest_box.some_new_fact', 'kept');
    await facts.set(otherBox, _key, 'barn_owl');
    await pumpEventQueue();
    expect((one.first, one.last), (null, 'wood_duck'));
    expect(all.first, isEmpty);
    expect(all.last, {box: 'wood_duck'});
    expect(await facts.getForProperty(other, _key), {otherBox: 'barn_owl'});
  });

  test("S17-1: deleting a place leaves its facts live, as feature_practices' "
      'rows are, and a restored place has them again', () async {
    await facts.set(box, _key, 'wood_duck');
    final before = await rows();
    c.tick();
    final at = (await c.featureService.softDelete(box))!;
    expect(await rows(), before);
    await c.featureService.restore(box, at);
    expect(await facts.get(box, _key), 'wood_duck');
  });

  test('S17-1 (D16): a row with a key this build does not know, deleted by '
      'another phone or not, is left as it is', () async {
    await c.data.writer.insert(
      c.db.featureFacts,
      FeatureFactsCompanion(
        id: Value(featureFactId(box, 'nest_box.some_new_fact')),
        propertyId: Value(ranch),
        mapFeatureId: Value(box),
        factKey: const Value('nest_box.some_new_fact'),
        value: const Value('kept'),
      ),
      c.stamps.stamp,
    );
    final before = (await rows()).single;
    c.tick();
    await c.featureService.update(box, fields, facts: {_key: 'wood_duck'});
    expect(await rows(), contains(before));
  });

  test('S17-2: a place and its facts are one write: a refused place stores '
      'no fact', () async {
    final added = await c.featureService.add(
      ranch,
      fields,
      facts: {_key: 'wood_duck'},
    );
    expect(await facts.get(added.id, _key), 'wood_duck');
    await expectLater(
      c.featureService.add(ranch, fields, facts: {' ': 'x'}),
      throwsRefused(WriteRefusalReason.invalid),
    );
    expect(await c.features.watchForProperty(ranch).first, hasLength(2));
  });

  test('S17-2: a nest box is for what was chosen, a bat house for bats until '
      'one is, and any other place for nothing', () {
    expect(boxTargetSpecies(MapFeatureType.nestBox, null), isNull);
    expect(boxTargetSpecies(MapFeatureType.nestBox, 'barn_owl'), 'barn_owl');
    expect(boxTargetSpecies(MapFeatureType.batHouse, null), 'bats');
    expect(boxTargetSpecies(MapFeatureType.batHouse, 'custom.x'), 'custom.x');
    expect(boxTargetSpecies(MapFeatureType.feeder, 'barn_owl'), isNull);
  });
}
