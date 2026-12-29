// S15-4: what the map's places are used for (D102, D103): the rows, the
// clean-up where a practice ends, and the retired column.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/feature_practice_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/test_app.dart' show FakeFileStore;
import 'data_test_helpers.dart';

PracticeFields _practice(
  String description, {
  Activity activity = Activity.supplementalFood,
}) => PracticeFields(
  activity: activity,
  description: description,
  unit: PracticeUnit.acres,
);

void main() {
  late TestData data;
  late MapFeatureRepository features;
  late FeaturePracticeRepository uses;
  late PlanImportService service;
  late String ranch;

  setUp(() async {
    data = TestData();
    final clock = data.stamps.clock;
    final user = data.stamps.currentUserId;
    features = MapFeatureRepository(data.db, clock: clock, currentUserId: user);
    uses = FeaturePracticeRepository(
      data.db,
      clock: clock,
      currentUserId: user,
    );
    service = PlanImportService(
      db: data.db,
      plans: data.plans,
      properties: data.properties,
      documents: data.documents,
      planDocuments: data.planDocuments,
      store: FakeFileStore(),
    );
    ranch = (await data.property('Home Ranch')).id;
  });

  tearDown(() => data.close());

  Future<String> place(String name, {String? property}) async =>
      (await features.add(
        property ?? ranch,
        MapFeatureFields(
          type: MapFeatureType.gate,
          name: name,
          geometry: '{"type":"Point","coordinates":[-98.67,30.75]}',
        ),
      )).id;

  /// A saved plan with [names], one key for each.
  Future<List<String>> savedPlan(List<String> names) async {
    final draft = await data.plans.getOrCreateDraft(ranch);
    await data.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(startYear: Value(2026)),
    );
    final keys = [
      for (final name in names)
        (await data.plans.addPractice(draft.id, _practice(name))).practiceKey,
    ];
    await data.plans.activateDraft(draft.id);
    return keys;
  }

  Future<Set<String>> placesOf(String key) async =>
      (await uses.getForProperty(ranch)).placesOf(key);

  Future<List<FeaturePractice>> rows() =>
      data.db.select(data.db.featurePractices).get();

  test('S15-4: ticked, unticked and ticked again is one row, with the id '
      'from the place and the practice, and an unchanged choice writes '
      'nothing', () async {
    final [warm, cool] = await savedPlan(['Warm plots', 'Cool plots']);
    final north = await place('North plot');
    final south = await place('South plot');

    await uses.setPlaces(ranch, warm, [north, south]);
    await uses.setPlaces(ranch, cool, [north]);
    final read = await uses.getForProperty(ranch);
    expect(read.placesOf(warm), {north, south});
    expect(read.practicesOf(north), {warm, cool});
    expect(read.practicesOf(south), {warm});
    expect(read.placesOf(null), isEmpty);
    expect(
      {for (final row in await rows()) row.id},
      {
        featurePracticeId(north, warm),
        featurePracticeId(south, warm),
        featurePracticeId(north, cool),
      },
    );

    data.stamps.advance(const Duration(hours: 1));
    await uses.setPlaces(ranch, warm, [south]);
    expect(await placesOf(warm), {south});
    expect(await placesOf(cool), {north});
    data.stamps.advance(const Duration(hours: 1));
    await uses.setPlaces(ranch, warm, [north, south]);
    expect(await rows(), hasLength(3));
    final again = (await rows()).singleWhere(
      (row) => row.id == featurePracticeId(north, warm),
    );
    expect(again.deletedAt, isNull);
    expect(again.updatedAt, data.stamps.stamp.at);

    final before = await rows();
    data.stamps.advance(const Duration(hours: 1));
    await uses.setPlaces(ranch, warm, [south, north]);
    expect(await rows(), before);
  });

  test("S15-4: a place's practices are set the same way, and both are "
      'watched', () async {
    final [warm, cool] = await savedPlan(['Warm plots', 'Cool plots']);
    final north = await place('North plot');
    final seen = <Set<String>>[];
    final watching = uses
        .watchForProperty(ranch)
        .listen((read) => seen.add(read.practicesOf(north)));
    addTearDown(watching.cancel);
    await pumpEventQueue();
    await uses.setPractices(ranch, north, [warm, cool]);
    await pumpEventQueue();
    await uses.setPractices(ranch, north, [cool]);
    await pumpEventQueue();
    // A deleted place is simply gone from the lists.
    await features.softDelete(north);
    await pumpEventQueue();
    expect(seen, [
      <String>{},
      {warm, cool},
      {cool},
      <String>{},
    ]);
  });

  test('S15-4: a deleted place keeps its use through a new choice, and has '
      'it again when it is restored', () async {
    final [warm] = await savedPlan(['Warm plots']);
    final north = await place('North plot');
    final south = await place('South plot');
    await uses.setPlaces(ranch, warm, [north]);
    await features.softDelete(north);
    final deletedAt = (await features.getFeature(north))!.deletedAt!;
    await uses.setPlaces(ranch, warm, [south]);
    expect(await placesOf(warm), {south});
    await features.restore(north, deletedAt);
    expect(await placesOf(warm), {north, south});
  });

  test(
    'S16-1: each place ever chosen has the year it was chosen, a deleted '
    "one too; one taken off isn't there, and put back keeps its year",
    () async {
      final [warm] = await savedPlan(['Warm plots']);
      final north = await place('North plot');
      final south = await place('South plot');
      final year = data.stamps.stamp.at.toLocal().year;
      await uses.setPlaces(ranch, warm, [north]);
      data.stamps.advance(const Duration(days: 400));
      await uses.setPlaces(ranch, warm, [north, south]);
      final read = await uses.getForProperty(ranch);
      expect(read.everChosenFor(warm).toSet(), {
        (featureId: north, sinceYear: year),
        (featureId: south, sinceYear: year + 1),
      });
      await uses.setPlaces(ranch, warm, [south]);
      await features.softDelete(south);
      final later = await uses.getForProperty(ranch);
      expect(later.placesOf(warm), isEmpty);
      expect(later.everChosenFor(warm), [
        (featureId: south, sinceYear: year + 1),
      ]);
      await uses.setPlaces(ranch, warm, [north]);
      expect(
        (await uses.getForProperty(ranch)).everChosenFor(warm),
        contains((featureId: north, sinceYear: year)),
      );
    },
  );

  test("S15-4: a place that is missing, deleted or another property's, and a "
      'practice no plan has, are refused with nothing written', () async {
    final [warm] = await savedPlan(['Warm plots']);
    final north = await place('North plot');
    final gone = await place('Gone');
    await features.softDelete(gone);
    final other = (await data.property('Hilltop')).id;
    final far = await place('Far', property: other);
    for (final bad in ['nowhere', gone, far]) {
      await expectLater(
        uses.setPlaces(ranch, warm, [north, bad]),
        throwsArgumentError,
      );
    }
    await expectLater(
      uses.setPractices(ranch, north, [warm, 'no such practice']),
      throwsArgumentError,
    );
    expect(await rows(), isEmpty);
  });

  group('S15-4: with a practice, in one transaction', () {
    test('S15-4: a new practice is written with its places, and neither when '
        'one is refused', () async {
      final draft = await data.plans.getOrCreateDraft(ranch);
      final north = await place('North plot');
      final south = await place('South plot');
      final added = await data.plans.addPractice(
        draft.id,
        _practice('Warm plots'),
        placeIds: [north, south],
      );
      expect(await placesOf(added.practiceKey), {north, south});
      await expectLater(
        data.plans.addPractice(
          draft.id,
          _practice('Cool plots'),
          placeIds: [north, 'nowhere'],
        ),
        throwsArgumentError,
      );
      expect(await data.plans.getPractices(draft.id), hasLength(1));
      expect(await rows(), hasLength(2));
    });

    test("S15-4: an edited practice's places change with it; without any "
        'given they stay', () async {
      final draft = await data.plans.getOrCreateDraft(ranch);
      final north = await place('North plot');
      final south = await place('South plot');
      final practice = await data.plans.addPractice(
        draft.id,
        _practice('Warm plots'),
        placeIds: [north],
      );
      await data.plans.updatePractice(practice.id, _practice('Plots'));
      expect(await placesOf(practice.practiceKey), {north});
      await data.plans.updatePractice(
        practice.id,
        _practice('Plots'),
        placeIds: [south],
      );
      expect(await placesOf(practice.practiceKey), {south});
    });
  });

  group('S15-4: the clean-up where a practice ends (D103)', () {
    /// An "Edit plan" draft on a saved "Warm plots", used at North plot, with
    /// "Cool plots" new in the draft, used at both plots.
    Future<
      ({String draft, String warm, String cool, String north, String south})
    >
    editing() async {
      final [warm] = await savedPlan(['Warm plots']);
      final north = await place('North plot');
      final south = await place('South plot');
      await uses.setPlaces(ranch, warm, [north]);
      final draft = await data.plans.startEdit(ranch);
      final cool = await data.plans.addPractice(
        draft.id,
        _practice('Cool plots'),
        placeIds: [north, south],
      );
      return (
        draft: draft.id,
        warm: warm,
        cool: cool.practiceKey,
        north: north,
        south: south,
      );
    }

    Future<String> practiceId(String version, String key) async =>
        (await data.plans.getPractices(version))
            .singleWhere((p) => p.practiceKey == key)
            .id;

    Future<void> expectPlacesOnMap() async =>
        expect(await features.watchForProperty(ranch).first, hasLength(2));

    test("S15-4: a discarded edit removes the uses of the draft's own "
        'practice and keeps those of the practices the saved plan has, one '
        'ticked during the edit too', () async {
      final e = await editing();
      await uses.setPlaces(ranch, e.warm, [e.north, e.south]);
      // Dropped from the draft: the saved plan still has it.
      await data.plans.deletePractice(await practiceId(e.draft, e.warm));
      expect(await placesOf(e.warm), {e.north, e.south});
      await service.discardEdit(e.draft);
      expect(await placesOf(e.warm), {e.north, e.south});
      expect(await placesOf(e.cool), isEmpty);
      await expectPlacesOnMap();
    });

    test('S15-4: a discarded import removes them all', () async {
      final draft = await data.plans.getOrCreateDraft(ranch);
      final north = await place('North plot');
      await place('South plot');
      final added = await data.plans.addPractice(
        draft.id,
        _practice('Warm plots'),
        placeIds: [north],
      );
      await service.discardDraft(draft.id);
      expect(await placesOf(added.practiceKey), isEmpty);
      expect((await rows()).single.deletedAt, isNotNull);
      await expectPlacesOnMap();
    });

    test('S15-4: a practice deleted from a draft takes its uses only when no '
        'other version has it, by itself or with its activity', () async {
      final e = await editing();
      await data.plans.deletePractice(await practiceId(e.draft, e.cool));
      expect(await placesOf(e.cool), isEmpty);
      final again = await data.plans.addPractice(
        e.draft,
        _practice('Cool plots'),
        placeIds: [e.south],
      );
      await data.plans.deletePracticesUnder(e.draft, Activity.supplementalFood);
      expect(await placesOf(again.practiceKey), isEmpty);
      expect(await placesOf(e.warm), {e.north});
      await expectPlacesOnMap();
    });

    test('S15-4: an edit saved in place without a practice removes its uses '
        'and keeps the new one\'s', () async {
      final e = await editing();
      await data.plans.deletePractice(await practiceId(e.draft, e.warm));
      final result = await service.saveEdit(e.draft);
      expect(result.inPlace, isTrue);
      expect(await placesOf(e.warm), isEmpty);
      expect(await placesOf(e.cool), {e.north, e.south});
      await expectPlacesOnMap();
    });

    test('S15-4: a practice a new version drops keeps its uses: the older '
        'version has it', () async {
      final e = await editing();
      await data.entries.add(
        EntryFields(
          propertyId: ranch,
          activity: Activity.supplementalFood,
          practiceKey: e.warm,
          startDate: DateTime.utc(2026, 2, 1),
        ),
      );
      await data.plans.deletePractice(await practiceId(e.draft, e.warm));
      final result = await service.saveEdit(
        e.draft,
        effectiveFrom: DateTime.utc(2026, 3, 1),
        changeNote: 'Dropped the warm plots',
      );
      expect(result.inPlace, isFalse);
      expect(await placesOf(e.warm), {e.north});
      expect(await placesOf(e.cool), {e.north, e.south});
    });

    test("S15-4: another property's uses are never touched", () async {
      final e = await editing();
      final home = ranch;
      ranch = (await data.property('Hilltop')).id;
      final [far] = await savedPlan(['Far plots']);
      final plot = await place('Far plot');
      await uses.setPlaces(ranch, far, [plot]);
      await service.discardEdit(e.draft);
      expect(await placesOf(far), {plot});
      ranch = home;
      expect(await placesOf(e.warm), {e.north});
    });
  });

  test('S15-4, S15-5: the feature service saves a place and what it is used '
      'for together, and neither when one is refused', () async {
    final [warm, cool] = await savedPlan(['Warm plots', 'Cool plots']);
    final places = FeatureService(
      db: data.db,
      features: features,
      photos: PhotoRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
      ),
    );
    MapFeatureFields named(String name) => MapFeatureFields(
      type: MapFeatureType.gate,
      name: name,
      geometry: '{"type":"Point","coordinates":[-98.67,30.75]}',
    );
    final added = await places.add(
      ranch,
      named('North'),
      usedFor: {warm, cool},
    );
    expect((await uses.getForProperty(ranch)).practicesOf(added.id), {
      warm,
      cool,
    });
    await places.update(added.id, named('North plot'));
    expect(await placesOf(warm), {added.id});
    await places.update(added.id, named('North plot'), usedFor: {cool});
    expect(await placesOf(warm), isEmpty);
    await expectLater(
      places.update(added.id, named('Renamed'), usedFor: {'nowhere'}),
      throwsArgumentError,
    );
    await expectLater(
      places.add(ranch, named('South'), usedFor: {'nowhere'}),
      throwsArgumentError,
    );
    expect(
      [
        for (final f in await features.watchForProperty(ranch).first)
          f.row.name,
      ],
      ['North plot'],
    );
  });

  test("S15-4 (D6, D102): nothing in lib/ reads or writes a feature's "
      'practice_key but the version 9 upgrade: its Dart name is '
      'retiredPracticeKey, and no other SQL on map_features names it', () {
    final generated = RegExp(r'\.g\.dart$|database\.steps\.dart$');
    final sources = {
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !generated.hasMatch(file.path))
          file.path.replaceAll(r'\', '/'): file.readAsStringSync(),
    };
    expect(
      [
        for (final MapEntry(:key, :value) in sources.entries)
          if (value.contains('retiredPracticeKey')) key,
      ],
      ['lib/core/data/tables/map_features.dart'],
    );
    expect(
      [
        for (final MapEntry(:key, :value) in sources.entries)
          for (final text in _strings(value))
            if (text.contains('map_features') && text.contains('practice_key'))
              key,
      ],
      ['lib/core/data/database.dart'],
    );
  });
}

/// The string literals of [source], adjacent ones joined.
List<String> _strings(String source) {
  final visitor = _Strings();
  parseString(content: source).unit.accept(visitor);
  return visitor.found;
}

class _Strings extends RecursiveAstVisitor<void> {
  final found = <String>[];

  @override
  void visitAdjacentStrings(AdjacentStrings node) =>
      found.add([for (final part in node.strings) part.toSource()].join());

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) =>
      found.add(node.value);

  @override
  void visitStringInterpolation(StringInterpolation node) =>
      found.add(node.toSource());
}
