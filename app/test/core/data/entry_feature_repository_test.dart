// S03-7 AC5 and AC8: EntryFeatureRepository's links and the years of the
// entries linked to each feature.
// QA S05-1 (round 3): its features' placements (D35).

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late MapFeatureRepository features;
  late EntryFeatureRepository links;
  late ChangeRecorder recorder;
  late String propertyId;

  setUp(() async {
    data = TestData();
    // Entries dated up to the end of 2026 aren't in the future.
    data.stamps.now = DateTime.utc(2026, 12, 31, 12);
    features = MapFeatureRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    );
    links = EntryFeatureRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    );
    recorder = ChangeRecorder(data.db);
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  Future<String> feature(String name, {String? onProperty}) async =>
      (await features.add(
        onProperty ?? propertyId,
        MapFeatureFields(
          type: MapFeatureType.feeder,
          geometry: toGeoJson(PointGeometry(GeoPoint(30.75, -98.67))),
          name: name,
          activity: Activity.supplementalFood,
        ),
      )).id;

  Future<LogEntry> entry(String date, {String? onProperty}) {
    final day = DateTime.parse('${date}T00:00:00Z');
    return data.entries.add(
      EntryFields(
        propertyId: onProperty ?? propertyId,
        activity: Activity.supplementalFood,
        startDate: day,
        endDate: day,
        description: 'Filled the feeders',
      ),
    );
  }

  Future<List<EntryFeature>> rows(String entryId) => (data.db.select(
    data.db.entryFeatures,
  )..where((l) => l.logEntryId.equals(entryId))).get();

  group('S03-7 AC5: setFeatures', () {
    test(
      "S03-7 AC5: the entry's live links are exactly the features given: "
      'missing ones added, others soft-deleted, an empty list unlinks all',
      () async {
        final a = await feature('Feeder 1');
        final b = await feature('Feeder 2');
        final c = await feature('Feeder 3');
        final e = await entry('2026-03-01');

        await links.setFeatures(e.id, [a, b]);
        expect(await links.featureIdsFor(e.id), unorderedEquals([a, b]));

        data.stamps.advance(const Duration(minutes: 1));
        await links.setFeatures(e.id, [b, c]);
        expect(await links.featureIdsFor(e.id), unorderedEquals([b, c]));
        final linkA = (await rows(e.id))
            .singleWhere((l) => l.mapFeatureId == a);
        expect(linkA.deletedAt, data.stamps.stamp.at);

        await links.setFeatures(e.id, []);
        expect(await links.featureIdsFor(e.id), isEmpty);
        expect(await rows(e.id), hasLength(3));
      },
    );

    test("S03-7 AC5: each link's id is derivedId(['entry_features', entryId, "
        'featureId]), so linking, unlinking and linking again uses one row, '
        'restored by clearing deleted_at', () async {
      final a = await feature('Feeder 1');
      final e = await entry('2026-03-01');
      final id = derivedId(['entry_features', e.id, a]);
      expect(EntryFeatureRepository.linkId(e.id, a), id);

      await links.setFeatures(e.id, [a]);
      await links.setFeatures(e.id, []);
      await links.setFeatures(e.id, [a]);
      final all = await rows(e.id);
      expect(all, hasLength(1));
      expect(all.single.id, id);
      expect(all.single.deletedAt, isNull);
      expect(all.single.propertyId, propertyId);
    });

    test('S03-7 AC5: a feature of another property throws an ArgumentError '
        'before anything is written', () async {
      final a = await feature('Feeder 1');
      final other = await data.property('Other Ranch');
      final elsewhere = await feature('Feeder 9', onProperty: other.id);
      final e = await entry('2026-03-01');
      await links.setFeatures(e.id, [a]);

      await expectLater(
        links.setFeatures(e.id, [elsewhere]),
        throwsArgumentError,
      );
      await expectLater(
        links.setFeatures(e.id, ['no-such-feature']),
        throwsArgumentError,
      );
      await expectLater(
        links.setFeatures('no-such-entry', [a]),
        throwsArgumentError,
      );
      // Nothing changed: the link to a is still live.
      expect(await links.featureIdsFor(e.id), [a]);
      expect(await rows(e.id), hasLength(1));
    });

    test('S03-7 AC5 (O18, Q110): a deleted feature is linked like a live '
        'one, whether or not it was linked already', () async {
      final a = await feature('Feeder 1');
      final b = await feature('Feeder 2');
      final e = await entry('2026-03-01');
      await links.setFeatures(e.id, [a]);
      await features.softDelete(a);
      await features.softDelete(b);

      // Kept: a was linked before it was deleted.
      await links.setFeatures(e.id, [a, b]);
      expect(await links.featureIdsFor(e.id), unorderedEquals([a, b]));
      // Deleting a feature leaves its links as they are (Q57).
      expect((await rows(e.id)).every((l) => l.deletedAt == null), isTrue);
    });

    test(
      'S03-7 AC5, AC17: each link, unlink and relink leaves a changes row '
      "for the link's row_id, and the entry's updated_at doesn't change",
      () async {
        final a = await feature('Feeder 1');
        final e = await entry('2026-03-01');
        final linkId = EntryFeatureRepository.linkId(e.id, a);

        await links.setFeatures(e.id, [a]);
        data.stamps.advance(const Duration(minutes: 1));
        final unlinkedAt = data.stamps.stamp.at;
        await links.setFeatures(e.id, []);
        data.stamps.advance(const Duration(minutes: 1));
        await links.setFeatures(e.id, [a]);

        final changes = await recorder.changesFor('entry_features', linkId);
        expect(changes, hasLength(3));
        expect([for (final c in changes) c.field], everyElement('deleted_at'));
        // Linked (a new row), unlinked, linked again.
        expect(
          [for (final c in changes) (c.oldValue, c.newValue)],
          [
            (null, null),
            (null, changeValue(unlinkedAt)),
            (changeValue(unlinkedAt), null),
          ],
        );
        for (final c in changes) {
          expect(c.propertyId, propertyId);
          expect(c.deviceId, isNotNull);
        }
        final stored = await data.entries.getEntry(e.id);
        expect(stored!.updatedAt, e.updatedAt);
        expect(await recorder.changesFor('log_entries', e.id), isEmpty);
      },
    );

    test("S03-7 AC5: setFeatures runs inside the caller's transaction, so an "
        'entry and its links save together', () async {
      final a = await feature('Feeder 1');
      final e = await entry('2026-03-01');
      await expectLater(
        data.db.transaction(() async {
          await links.setFeatures(e.id, [a]);
          throw StateError('the entry form failed');
        }),
        throwsStateError,
      );
      expect(await rows(e.id), isEmpty);

      await data.db.transaction(() async {
        await links.setFeatures(e.id, [a]);
      });
      expect(await links.featureIdsFor(e.id), [a]);
    });
  });

  group('S03-7 AC8: watchEntryYearsByFeature', () {
    test('S03-7 AC8: the years of the entries linked to each feature, by '
        'start date, leaving out deleted links and deleted entries; an entry '
        'linked to two features gives its year to both', () async {
      final a = await feature('Feeder 1');
      final b = await feature('Feeder 2');
      final c = await feature('Feeder 3');
      final e2025 = await entry('2025-06-01');
      final e2026 = await entry('2026-02-01');
      final deletedEntry = await entry('2024-05-01');
      await links.setFeatures(e2025.id, [a]);
      await links.setFeatures(e2026.id, [a, b]);
      await links.setFeatures(deletedEntry.id, [c]);
      await data.entries.softDelete(deletedEntry.id);

      expect(await links.watchEntryYearsByFeature(propertyId).first, {
        a: {2025, 2026},
        b: {2026},
      });

      await links.setFeatures(e2026.id, [b]);
      expect(await links.watchEntryYearsByFeature(propertyId).first, {
        a: {2025},
        b: {2026},
      });
      final other = await data.property('Other Ranch');
      expect(await links.watchEntryYearsByFeature(other.id).first, isEmpty);
    });

    test('S03-7 AC8: it updates when an entry is added, its date or its '
        'links change, or it is deleted', () async {
      final a = await feature('Feeder 1');
      final b = await feature('Feeder 2');
      final emitted = <Map<String, Set<int>>>[];
      final subscription = links
          .watchEntryYearsByFeature(propertyId)
          .listen(emitted.add);
      addTearDown(subscription.cancel);
      // The stream's latest value, once it equals [expected].
      Future<void> emits(Map<String, Set<int>> expected) async {
        for (var i = 0; i < 100; i++) {
          if (emitted.isNotEmpty && _sameYears(emitted.last, expected)) return;
          await pumpEventQueue();
        }
        fail('Expected $expected; emitted $emitted');
      }

      await emits({});
      final e = await entry('2025-06-01');
      // An entry added with its links, as the entry form saves them.
      final added = await data.db.transaction(() async {
        final added = await entry('2024-04-01');
        await links.setFeatures(added.id, [b]);
        return added;
      });
      await emits({
        b: {2024},
      });
      await links.setFeatures(e.id, [a]);
      await emits({
        a: {2025},
        b: {2024},
      });

      // The entry's date changes.
      await data.entries.update(
        e.id,
        EntryFields(
          propertyId: propertyId,
          activity: Activity.supplementalFood,
          startDate: DateTime.utc(2026, 3, 1),
          description: 'Filled the feeders',
        ),
      );
      await emits({
        a: {2026},
        b: {2024},
      });

      // Its links change.
      await links.setFeatures(e.id, [a, b]);
      await emits({
        a: {2026},
        b: {2024, 2026},
      });

      // It is deleted.
      await data.entries.softDelete(e.id);
      await emits({
        b: {2024},
      });
      await data.entries.softDelete(added.id);
      await emits({});
    });
  });

  group('QA S05-1 (round 3): watchFeaturesForEntry', () {
    test('QA S05-1 AC8: an entry\'s features come with their live '
        'placements in date order, a deleted feature with none, and the '
        'list is emitted again when a placement changes', () async {
      final a = await feature('Feeder 1');
      final b = await feature('Feeder 2');
      final logged = await entry('2026-03-01');
      await links.setFeatures(logged.id, [a, b]);
      // QA round 4 (2026-12-06): keyed by feature id. Both links get one
      // stamp, and the list's order then falls to the links' random ids,
      // so a list of counts came out [2, 0] or [0, 2] (flaky).
      final seen = <Map<String, int>>[];
      final sub = links
          .watchFeaturesForEntry(logged.id)
          .listen(
            (list) =>
                seen.add({for (final f in list) f.id: f.placements.length}),
          );
      await pumpEventQueue();
      final moved = await data.writer.insert(
        data.db.mapFeaturePlacements,
        MapFeaturePlacementsCompanion(
          propertyId: Value(propertyId),
          mapFeatureId: Value(a),
          effectiveFrom: const Value('2025-06-01'),
          geometry: Value(toGeoJson(PointGeometry(GeoPoint(30.8, -98.6)))),
        ),
        data.stamps.stamp,
      );
      await features.deriveGeometry(a);
      await pumpEventQueue();
      await features.softDelete(b);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.first, {a: 1, b: 1});
      expect(seen.last, {a: 2, b: 0});
      final listed = await links.watchFeaturesForEntry(logged.id).first;
      expect({for (final f in listed) f.id}, {a, b});
      final withA = listed.firstWhere((f) => f.id == a);
      expect(withA.placements.map((p) => p.id), [
        firstPlacementId(a),
        moved.id,
      ]);
      expect(withA.info.geometry, PointGeometry(GeoPoint(30.8, -98.6)));
      final withB = listed.firstWhere((f) => f.id == b);
      expect(withB.deletedAt, isNotNull);
      expect(withB.placements, isEmpty);
    });
  });

  test("S12-2: watchPlacedWork: the practice's live entries with live "
      'places, each with its date, and nothing else', () async {
    final a = await feature('Feeder 1');
    final b = await feature('Feeder 2');
    Future<LogEntry> worked(String date, {String? practice = 'p1'}) {
      final day = DateTime.parse('${date}T00:00:00Z');
      return data.entries.add(
        EntryFields(
          propertyId: propertyId,
          practiceKey: practice,
          activity: Activity.supplementalFood,
          startDate: day,
          endDate: day,
          description: practice == null ? 'Filled the feeders' : null,
        ),
      );
    }

    final both = await worked('2026-01-14');
    await links.setFeatures(both.id, [a, b]);
    final deleted = await worked('2026-02-14');
    await links.setFeatures(deleted.id, [a]);
    await data.entries.softDelete(deleted.id);
    final unlinked = await worked('2026-03-14');
    await links.setFeatures(unlinked.id, [a]);
    await links.setFeatures(unlinked.id, const []);
    final other = await worked('2026-04-14', practice: 'p2');
    await links.setFeatures(other.id, [a]);

    final work = await links.watchPlacedWork(propertyId, 'p1').first;
    expect(
      [for (final w in work) (w.entryId, w.date, w.createdAt)],
      [(both.id, DateTime.utc(2026, 1, 14), both.createdAt)],
    );
    expect(work.single.featureIds, {a, b});
    expect(await links.watchPlacedWork('elsewhere', 'p1').first, isEmpty);
  });
}

bool _sameYears(Map<String, Set<int>> a, Map<String, Set<int>> b) =>
    a.length == b.length &&
    a.entries.every(
      (e) =>
          b[e.key] != null &&
          b[e.key]!.length == e.value.length &&
          b[e.key]!.containsAll(e.value),
    );
