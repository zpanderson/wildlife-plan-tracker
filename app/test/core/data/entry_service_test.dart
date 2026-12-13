// S03-10: saving an entry with its map features in one transaction (AC8),
// the queries the sheet and the Entry screen read (AC2, AC9), and moving a
// point (AC5).
// S05-7 AC5: an entry's links stay as they are when its features moved or
// weren't there on its date, and reading its places stores nothing.
// S07-4 AC6: deleting and restoring a census entry takes its survey, its
// live lines or its harvest record with it, by one deleted_at (D3).

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart'
    show photoFeatureOf;
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_links.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';

import '../../support/census_helpers.dart';
import 'data_test_helpers.dart';
import 'photo_test_helpers.dart' show prepared;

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

  group('S05-7 AC5: the links stay as they are, and nothing resolved is '
      'stored (D7, D18, D19)', () {
    /// Every row of every table, as raw SQL reads it.
    Future<Map<String, List<Map<String, Object?>>>> everyRow() async => {
      for (final table in data.db.allTables)
        table.actualTableName: [
          for (final row
              in await data.db
                  .customSelect(
                    'SELECT * FROM "${table.actualTableName}" ORDER BY rowid',
                  )
                  .get())
            row.data,
        ],
    };

    /// Feeder 4 at its first place from the beginning, moved on Jun 14,
    /// 2024, taken down on Mar 1, 2026: rows written below the
    /// repositories, as another phone could leave them.
    Future<String> movedThenGone() async {
      final id = await feature('Feeder 4');
      for (final (rowId, from, shape) in [
        (
          'p-moved',
          '2024-06-14',
          toGeoJson(PointGeometry(GeoPoint(30.76, -98.66))),
        ),
        ('p-gone', '2026-03-01', null),
      ]) {
        await data.db.customStatement(
          'INSERT INTO map_feature_placements (id, created_at, created_by, '
          'updated_at, updated_by, deleted_at, property_id, map_feature_id, '
          'effective_from, geometry) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?)',
          [
            rowId,
            '2026-03-14T11:00:00.000Z',
            'other-user',
            '2026-03-14T11:00:00.000Z',
            'other-user',
            propertyId,
            id,
            from,
            shape,
          ],
        );
      }
      return id;
    }

    test('S05-7 AC5: entry_features keeps its columns: nothing about a '
        'place is added to the link', () async {
      final columns = await data.db
          .customSelect(
            'SELECT name FROM pragma_table_info(\'entry_features\')',
          )
          .get();
      expect(
        {for (final c in columns) c.read<String>('name')},
        {
          'id',
          'created_at',
          'created_by',
          'updated_at',
          'updated_by',
          'deleted_at',
          'property_id',
          'log_entry_id',
          'map_feature_id',
        },
      );
    });

    test("S05-7 AC5: an entry naming a feature on a date it wasn't there is "
        'linked by the same row as one on a date it was', () async {
      final feeder = await movedThenGone();
      final there = await service.add(
        fields('2023-07-01'),
        featureIds: [feeder],
      );
      final gone = await service.add(
        fields('2026-04-01'),
        featureIds: [feeder],
      );
      for (final entry in [there, gone]) {
        final row = (await data.db.select(data.db.entryFeatures).get())
            .singleWhere((l) => l.logEntryId == entry.id);
        expect(row.id, EntryFeatureRepository.linkId(entry.id, feeder));
        expect(row.mapFeatureId, feeder);
        expect(row.propertyId, propertyId);
        expect(row.deletedAt, isNull);
      }
    });

    test("S05-7 AC5: moving the entry's date across the move and the "
        'removal leaves its link row exactly as it was', () async {
      final feeder = await movedThenGone();
      final entry = await service.add(
        fields('2023-07-01'),
        featureIds: [feeder],
      );
      final before = await data.db.select(data.db.entryFeatures).get();
      for (final date in ['2025-01-01', '2026-04-01', '2023-07-02']) {
        data.stamps.advance(const Duration(minutes: 1));
        final update = await service.update(
          entry.id,
          fields(date),
          featureIds: [feeder],
        );
        expect(update.changed, isTrue);
        expect(await data.db.select(data.db.entryFeatures).get(), before);
      }
    });

    test("S05-7 AC5: reading an entry's places (the picker's groups, the "
        'advice, the link and its photos\' fallback) writes nothing', () async {
      final feeder = await movedThenGone();
      final entry = await service.add(
        fields('2026-04-01'),
        featureIds: [feeder],
      );
      final stored = await everyRow();

      final named = await links.watchFeaturesForEntry(entry.id).first;
      final info = named.single.info;
      final date = entry.startDate;
      expect(
        entryFeaturesAdvice([
          (info: info, deleted: false),
        ], date: date).single.text,
        "Feeder 4 wasn't on the map on Apr 1, 2026. The entry keeps it.",
      );
      expect(
        pickerGroups(
          activity: Activity.supplementalFood,
          date: date,
          live: [info],
        ).notThere.single.id,
        feeder,
      );
      expect(photoFeatureOf(named.single).on(date).geometry, isNull);
      expect(
        featureLinkOpens(
          info,
          date: date,
          saved: MapShown.today,
          today: DateTime.utc(2026, 12, 31),
        ).notThereOn,
        date,
      );

      expect(await everyRow(), stored);
    });
  });

  group('S07-4 AC6: a census entry\'s delete and restore (D3)', () {
    late CensusData c;
    late String ranch;

    setUp(() async {
      c = CensusData();
      ranch = await c.property();
    });
    tearDown(() => c.close());

    /// Every row the entry has, deleted or not, as `table id: deleted_at`.
    Future<Map<String, DateTime?>> rowsOf(String entryId) async {
      final rows = <String, DateTime?>{};
      Future<void> read(String table, String where) async {
        for (final row
            in await c.db
                .customSelect('SELECT id, deleted_at FROM $table WHERE $where')
                .get()) {
          rows['$table ${row.read<String>('id')}'] = row.read<DateTime?>(
            'deleted_at',
          );
        }
      }

      await read('log_entries', "id = '$entryId'");
      await read('census_surveys', "log_entry_id = '$entryId'");
      await read(
        'census_counts',
        'survey_id IN (SELECT id FROM census_surveys WHERE log_entry_id = '
            "'$entryId')",
      );
      await read('harvest_records', "log_entry_id = '$entryId'");
      await read('photos', "log_entry_id = '$entryId'");
      await read('documents', "log_entry_id = '$entryId'");
      return rows;
    }

    Set<String> live(Map<String, DateTime?> rows) => {
      for (final MapEntry(:key, :value) in rows.entries)
        if (value == null) key,
    };

    test('S07-4 AC6: the survey, its live lines, photos and documents take the entry\'s deleted_at; restore brings back exactly those, so an undone line stays deleted', () async {
      final saved = await c.census.add(
        c.countEntry(ranch),
        spotlight,
        counts: {bucks: 3, does: 5},
        photoChanges: PhotoChanges(added: [prepared(ranch)]),
        documentChanges: DocumentChanges(added: [receipt(ranch)]),
      );
      c.tick();
      final undone = await c.census.addTap(saved.detailId, fawns);
      c.tick();
      await c.census.undoTap(undone);
      final undoneAt = (await c.allLines(saved.detailId))
          .firstWhere((l) => l.id == undone)
          .deletedAt;
      c.tick();
      final liveBefore = live(await rowsOf(saved.entry.id));
      expect(liveBefore, hasLength(6));

      final deletion = (await c.entryService.softDelete(saved.entry.id))!;
      final deleted = await rowsOf(saved.entry.id);
      for (final key in liveBefore) {
        expect(deleted[key], deletion.deletedAt, reason: key);
      }
      expect(deleted['census_counts $undone'], undoneAt);

      c.tick();
      expect(await c.entryService.restore(deletion), isTrue);
      final restored = await rowsOf(saved.entry.id);
      expect(live(restored), liveBefore);
      expect(restored['census_counts $undone'], undoneAt);
    });

    test('S07-4 AC6: a delete, restore, delete, restore leaves the same live rows each time, for a survey and for a harvest record', () async {
      final count = await c.census.add(
        c.countEntry(ranch),
        spotlight,
        counts: {bucks: 3},
      );
      c.tick();
      final tap = await c.census.addTap(count.detailId, does);
      c.tick();
      await c.census.undoTap(tap);
      final harvest = await c.census.add(
        c.countEntry(ranch),
        buck,
        photoChanges: PhotoChanges(added: [prepared(ranch)]),
      );
      for (final entryId in [count.entry.id, harvest.entry.id]) {
        final first = live(await rowsOf(entryId));
        for (var round = 0; round < 2; round++) {
          c.tick();
          final deletion = (await c.entryService.softDelete(entryId))!;
          expect(live(await rowsOf(entryId)), isEmpty);
          c.tick();
          expect(await c.entryService.restore(deletion), isTrue);
          expect(live(await rowsOf(entryId)), first, reason: 'round $round');
        }
      }
      expect(
        (await c.entryService.harvests.recordFor(harvest.entry.id))?.id,
        harvest.detailId,
      );
    });

    test('S07-4 AC6: restoring an earlier delete after a second one brings nothing back', () async {
      final saved = await c.census.add(
        c.countEntry(ranch),
        spotlight,
        counts: {bucks: 3},
      );
      c.tick();
      final first = (await c.entryService.softDelete(saved.entry.id))!;
      c.tick();
      await c.entryService.restore(first);
      c.tick();
      await c.entryService.softDelete(saved.entry.id);
      c.tick();
      expect(await c.entryService.restore(first), isFalse);
      expect(live(await rowsOf(saved.entry.id)), isEmpty);
    });
  });
}
