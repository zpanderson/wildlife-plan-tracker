// S03-10: saving an entry with its map features in one transaction (AC8),
// the queries the sheet and the Entry screen read (AC2, AC9), and moving a
// point (AC5).

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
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
  late EntryService service;
  late ChangeRecorder recorder;
  late String propertyId;

  setUp(() async {
    data = TestData();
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
    service = EntryService(
      db: data.db,
      entries: data.entries,
      entryFeatures: links,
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

  EntryFields fields(String date, {String notes = 'Filled'}) {
    final day = DateTime.parse('${date}T00:00:00Z');
    return EntryFields(
      propertyId: propertyId,
      activity: Activity.supplementalFood,
      startDate: day,
      endDate: day,
      description: 'Filled the feeders',
      notes: notes,
    );
  }

  Future<List<LogEntry>> allEntries() =>
      data.db.select(data.db.logEntries).get();

  group('S03-10 AC8: Save writes the entry and then its links in one '
      'transaction', () {
    test('S03-10 AC8: a new entry is stored with its features', () async {
      final a = await feature('Feeder 1');
      final b = await feature('Feeder 2');
      final entry = await service.add(fields('2026-07-15'), featureIds: [a, b]);
      expect((await links.featureIdsFor(entry.id)).toSet(), {a, b});
    });

    test('S03-10 AC8: a feature of another property is refused, and the '
        'entry isn\'t written either (Q110)', () async {
      final other = (await data.property('Other Ranch')).id;
      final theirs = await feature('Their feeder', onProperty: other);
      await expectLater(
        service.add(fields('2026-07-15'), featureIds: [theirs]),
        throwsArgumentError,
      );
      expect(await allEntries(), isEmpty);
      expect(await data.db.select(data.db.entryFeatures).get(), isEmpty);
    });

    test('S03-10 AC8: an update whose links fail leaves the entry as it '
        'was', () async {
      final entry = await service.add(fields('2026-07-15'));
      final other = (await data.property('Other Ranch')).id;
      final theirs = await feature('Their feeder', onProperty: other);
      data.stamps.advance(const Duration(minutes: 1));
      await expectLater(
        service.update(
          entry.id,
          fields('2026-07-15', notes: 'Changed'),
          featureIds: [theirs],
        ),
        throwsArgumentError,
      );
      final stored = (await allEntries()).single;
      expect(stored.notes, 'Filled');
      expect(stored.updatedAt, entry.updatedAt);
    });

    test('S03-10 AC8: linking and unlinking are recorded in changes, and an '
        'entry whose only change is its links keeps its updated_at', () async {
      final a = await feature('Feeder 1');
      final b = await feature('Feeder 2');
      final entry = await service.add(fields('2026-07-15'), featureIds: [a]);
      data.stamps.advance(const Duration(minutes: 5));

      final result = await service.update(
        entry.id,
        fields('2026-07-15'),
        featureIds: [b],
      );
      expect(result.changed, isTrue);
      expect(result.entry.updatedAt, entry.updatedAt);
      expect((await allEntries()).single.updatedAt, entry.updatedAt);
      expect(await links.featureIdsFor(entry.id), [b]);
      // a: linked, then unlinked; b: linked.
      expect(
        await recorder.changesFor(
          'entry_features',
          EntryFeatureRepository.linkId(entry.id, a),
        ),
        hasLength(2),
      );
      expect(
        await recorder.changesFor(
          'entry_features',
          EntryFeatureRepository.linkId(entry.id, b),
        ),
        hasLength(1),
      );
      expect(await recorder.changesFor('log_entries', entry.id), isEmpty);
    });

    test('S03-10 AC8: nothing changed writes nothing and says so', () async {
      final a = await feature('Feeder 1');
      final entry = await service.add(fields('2026-07-15'), featureIds: [a]);
      final before = await data.db.select(data.db.changes).get();
      data.stamps.advance(const Duration(minutes: 5));
      final result = await service.update(
        entry.id,
        fields('2026-07-15'),
        featureIds: [a],
      );
      expect(result.changed, isFalse);
      expect(await data.db.select(data.db.changes).get(), before);
    });

    test(
      'S03-10 AC8: a field change and the links are saved together',
      () async {
        final a = await feature('Feeder 1');
        final entry = await service.add(fields('2026-07-15'));
        data.stamps.advance(const Duration(minutes: 5));
        final result = await service.update(
          entry.id,
          fields('2026-07-15', notes: 'Topped up'),
          featureIds: [a],
        );
        expect(result.changed, isTrue);
        expect(result.entry.notes, 'Topped up');
        expect(result.entry.updatedAt.isAfter(entry.updatedAt), isTrue);
        expect(await links.featureIdsFor(entry.id), [a]);
      },
    );

    test('S03-10 AC8: a link to a deleted feature is kept while it stays '
        'chosen, and unchecking it removes it (Q110)', () async {
      final a = await feature('Feeder 4');
      final entry = await service.add(fields('2026-07-15'), featureIds: [a]);
      await features.softDelete(a);

      var result = await service.update(
        entry.id,
        fields('2026-07-15'),
        featureIds: [a],
      );
      expect(result.changed, isFalse);
      expect(await links.featureIdsFor(entry.id), [a]);

      result = await service.update(
        entry.id,
        fields('2026-07-15'),
        featureIds: const [],
      );
      expect(result.changed, isTrue);
      expect(await links.featureIdsFor(entry.id), isEmpty);
    });
  });

  group('S03-10 AC2/AC9: what the sheet and the Entry screen read', () {
    test("S03-10 AC9: an entry's features, deleted ones included, live "
        'links only', () async {
      final a = await feature('Feeder 1');
      final b = await feature('Feeder 2');
      final c = await feature('Feeder 3');
      final entry = await service.add(
        fields('2026-07-15'),
        featureIds: [a, b, c],
      );
      await features.softDelete(b);
      await links.setFeatures(entry.id, [a, b]);

      final listed = await links.watchFeaturesForEntry(entry.id).first;
      expect(
        {for (final f in listed) f.id: f.deletedAt != null},
        {a: false, b: true},
      );
    });

    test("S03-10 AC2: a feature's entries that aren't deleted, latest start "
        'date first', () async {
      final a = await feature('Feeder 1');
      final march = await service.add(fields('2026-03-01'), featureIds: [a]);
      data.stamps.advance(const Duration(seconds: 1));
      final july = await service.add(fields('2026-07-15'), featureIds: [a]);
      data.stamps.advance(const Duration(seconds: 1));
      final lastYear = await service.add(fields('2025-12-31'), featureIds: [a]);
      data.stamps.advance(const Duration(seconds: 1));
      final deleted = await service.add(fields('2026-08-01'), featureIds: [a]);
      await data.entries.softDelete(deleted.id);
      final unlinked = await service.add(fields('2026-09-01'), featureIds: [a]);
      await links.setFeatures(unlinked.id, const []);

      final listed = await links.watchEntriesForFeature(a).first;
      expect(listed.map((e) => e.id), [july.id, march.id, lastYear.id]);
    });

    test('S03-10 AC2: the list updates when an entry is linked', () async {
      final a = await feature('Feeder 1');
      final emitted = <int>[];
      final sub = links
          .watchEntriesForFeature(a)
          .listen((rows) => emitted.add(rows.length));
      await pumpEventQueue();
      await service.add(fields('2026-07-15'), featureIds: [a]);
      await pumpEventQueue();
      await sub.cancel();
      expect(emitted.first, 0);
      expect(emitted.last, 1);
    });
  });

  group('S03-10 AC5: setGeometry moves a point', () {
    test('S03-10 AC5: the new position is stored and the rest is kept, a '
        'type this version doesn\'t know included (D16)', () async {
      await data.db.customStatement(
        'INSERT INTO map_features (id, created_at, created_by, updated_at, '
        'updated_by, property_id, type, geometry, name, notes, activity) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'f-windmill',
          '2026-03-14T10:00:00.000Z',
          'other-user',
          '2026-03-14T10:00:00.000Z',
          'other-user',
          propertyId,
          'windmill',
          '{"type":"Point","coordinates":[-98.67,30.75]}',
          'Windmill',
          'North pasture',
          'supplementalWater',
        ],
      );
      final moved = await features.setGeometry(
        'f-windmill',
        toGeoJson(PointGeometry(GeoPoint(30.76, -98.68))),
      );
      expect(moved.row.type, 'windmill');
      expect(
        moved.row.geometry,
        '{"type":"Point","coordinates":[-98.68,30.76]}',
      );
      expect(moved.row.name, 'Windmill');
      expect(moved.row.notes, 'North pasture');
      expect(moved.row.activity, Activity.supplementalWater);
      // S05-1 AC9 (2026-12-05): from schema 5 the move is kept on the
      // feature's placement (M10). This feature was written before its
      // placements, so the first placement is made to hold its shape and
      // then takes the new one: the earlier text is kept.
      expect(await recorder.changesFor('map_features', 'f-windmill'), isEmpty);
      final moves = await recorder.changesFor(
        'map_feature_placements',
        firstPlacementId('f-windmill'),
      );
      expect(moves, hasLength(1));
      expect(
        moves.single.oldValue,
        changeValue('{"type":"Point","coordinates":[-98.67,30.75]}'),
      );
    });
  });
}
