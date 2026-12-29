// QA, Sprint 5 round 3: S05-1 AC2 and AC9, the 4 to 5 upgrade (from4To5)
// with odd version 4 data, and the app's own writes on an upgraded file
// (D35, D36; map history design 6.7). Each version 4 file is built from the
// committed v4 schema dump (`DatabaseAtV4`), filled with raw SQL, and
// upgraded by the app's own AppDatabase, which drift's verifier checks
// against a new version 5 (the committed v5 dump).
//
// - shapes this version can't read (JSON `null`, an array, a string, an
//   empty object, a Feature wrapper, unicode and a long text) are copied
//   unread, with their SQL type, and the ids are the UUID v5 of the table
//   name and the parent id, worked out here from the namespace and the
//   netstring name (D1), not through the app's helpers;
// - a deleted property with a boundary and a live feature: both rows are
//   made, the boundary row deleted with the property's `deleted_at`;
// - an empty boundary or shape can't exist at schema 4 (its json_valid
//   CHECK refuses it), so there is no such case to upgrade;
// - after the upgrade, a move, an outline, a clear, a redraw and a delete
//   use the rows the upgrade made, and write no second first row;
// - an upgrade of 2,000 features and 200 boundaries in a file, timed.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

import 'generated/schema.dart';
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;

const _user = 'local:11111111-2222-4333-8444-555555555555';
const _other = 'local:99999999-8888-4777-8666-555555555555';
const _t0 = '2026-03-14T10:30:15.123Z';
const _t1 = '2026-12-31T23:59:59.999Z';
const _t2 = '2027-01-01T00:00:00.000Z';

const _stamps =
    'id, created_at, created_by, updated_at, updated_by, deleted_at';

const _boundary =
    '{"type":"Polygon","coordinates":[[[-98.7,30.73],[-98.66,30.73],'
    '[-98.66,30.76],[-98.7,30.76],[-98.7,30.73]]]}';

/// A long name in a Feature wrapper, which `readGeometry` doesn't read.
final _feature =
    '{"type":"Feature","properties":{"name":"Señor Ñandú 🦌 ${'x' * 5000}"},'
    '"geometry":{"type":"Point","coordinates":[-98.68,30.75]}}';

/// The UUID v5 of [parts], worked out from D1's namespace and netstring
/// name here, apart from the app's `derivedId`.
String _uuidV5(List<String> parts) => const Uuid().v5(
  '315ef2f6-080b-4f13-b4c1-d0149114919b',
  [for (final s in parts) '${utf8.encode(s).length}:$s,'].join(),
);

/// The properties, by id: (boundary, deleted_at).
final _properties = <String, (String?, String?)>{
  // The JSON literal null: a text, not SQL NULL, so it gets a row.
  'property-null-text': ('null', null),
  // Deleted, with a boundary and a live feature on it.
  'property-deleted': (_boundary, _t2),
  // A boundary that isn't an area.
  'property-point': ('{"type":"Point","coordinates":[-98.5,30.5]}', null),
  // None.
  'property-none': (null, null),
  // An id that isn't a UUID, with unicode.
  'property-ñ': (_boundary, null),
};

/// The features, by id: (property, geometry, deleted_at).
final _features = <String, (String, String, String?)>{
  'f-null': ('property-null-text', 'null', null),
  'f-array': ('property-null-text', '[]', null),
  'f-string': ('property-none', '"a string"', null),
  'f-empty-object': ('property-none', '{}', _t1),
  'f-wrapper': ('property-point', _feature, null),
  'f-on-deleted-property': (
    'property-deleted',
    '{"type":"Point","coordinates":[-98.68,30.75]}',
    null,
  ),
  'f-ñ 🦌': ('property-ñ', '{"type":"Point","coordinates":[-98.6,30.7]}', null),
};

List<(String, List<Object?>)> _v4Data() => [
  for (final MapEntry(key: id, value: (boundary, deleted))
      in _properties.entries)
    (
      'INSERT INTO properties ($_stamps, name, account_numbers, owners, '
          'report_required, boundary, additional_counties) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        _t0,
        _user,
        _t1,
        _other,
        deleted,
        'Ranch $id',
        '[]',
        '[]',
        'unknown',
        boundary,
        '[]',
      ],
    ),
  for (final MapEntry(key: id, value: (property, geometry, deleted))
      in _features.entries)
    (
      'INSERT INTO map_features ($_stamps, property_id, type, geometry, name) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        _t0,
        _other,
        _t1,
        _user,
        deleted,
        property,
        'otherPoint',
        geometry,
        'Feature $id',
      ],
    ),
];

/// Every row of [table], each value with its SQL type (`quote`), by id.
Future<List<Map<String, Object?>>> _quoted(
  GeneratedDatabase db,
  String table,
) async {
  final columns = [
    for (final c in await db.customSelect('PRAGMA table_info($table)').get())
      c.read<String>('name'),
  ];
  final rows = await db
      .customSelect(
        'SELECT ${[for (final c in columns) 'quote($c) AS $c'].join(', ')} '
        'FROM $table ORDER BY id',
      )
      .get();
  return [for (final r in rows) r.data];
}

Future<List<String>> _tables(GeneratedDatabase db) async => [
  for (final row
      in await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name NOT LIKE 'sqlite_%' ORDER BY name",
          )
          .get())
    row.read<String>('name'),
];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  /// A version 4 connection filled with [data], upgraded by the app and
  /// checked by drift's verifier; returns the schema to reopen it, and the
  /// old tables' rows (quoted) from before.
  Future<(InitializedSchema, Map<String, List<Map<String, Object?>>>)> upgrade(
    List<(String, List<Object?>)> data,
  ) async {
    final schema = await verifier.schemaAt(4);
    final old = v4.DatabaseAtV4(schema.newConnection());
    for (final (sql, args) in data) {
      await old.customStatement(sql, args);
    }
    final before = {
      for (final table in await _tables(old)) table: await _quoted(old, table),
    };
    await old.close();
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 5);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    await db.close();
    return (schema, before);
  }

  group('QA S05-1 (round 3): odd version 4 data', () {
    test('QA S05-1 AC2: shapes this version can\'t read (JSON null, an '
        'array, a string, an empty object, a Feature wrapper with unicode '
        'and 5,000 more characters) are copied unread, as TEXT, byte for '
        'byte; ids are the UUID v5 of the table name and the parent id; '
        'no existing row changes', () async {
      final (schema, before) = await upgrade(_v4Data());
      final db = v5.DatabaseAtV5(schema.newConnection());
      addTearDown(db.close);

      for (final table in before.keys) {
        expect(await _quoted(db, table), before[table], reason: table);
      }

      final placements = {
        for (final row
            in await db
                .customSelect(
                  'SELECT id, map_feature_id, property_id, geometry, '
                  'typeof(geometry) AS t, effective_from, created_at, '
                  'created_by, updated_at, updated_by, deleted_at '
                  'FROM map_feature_placements',
                )
                .get())
          row.read<String>('map_feature_id'): row.data,
      };
      expect(placements.keys.toSet(), _features.keys.toSet());
      for (final MapEntry(key: id, value: (property, geometry, deleted))
          in _features.entries) {
        expect(placements[id], {
          'id': _uuidV5(['map_feature_placements', id]),
          'map_feature_id': id,
          'property_id': property,
          'geometry': geometry,
          't': 'text',
          'effective_from': null,
          'created_at': _t0,
          'created_by': _other,
          'updated_at': _t1,
          'updated_by': _user,
          'deleted_at': deleted,
        }, reason: id);
        expect(placements[id]!['id'], firstPlacementId(id));
      }

      final boundaries = {
        for (final row
            in await db
                .customSelect(
                  'SELECT id, property_id, boundary, typeof(boundary) AS t, '
                  'effective_from, deleted_at FROM property_boundaries',
                )
                .get())
          row.read<String>('property_id'): row.data,
      };
      expect(boundaries.keys.toSet(), {
        'property-null-text',
        'property-deleted',
        'property-point',
        'property-ñ',
      });
      for (final MapEntry(key: id, value: row) in boundaries.entries) {
        final (boundary, deleted) = _properties[id]!;
        expect(row, {
          'id': _uuidV5(['property_boundaries', id]),
          'property_id': id,
          'boundary': boundary,
          't': 'text',
          'effective_from': null,
          'deleted_at': deleted,
        }, reason: id);
      }
      // The live feature on the deleted property keeps a live placement,
      // as the feature itself is live (nothing is worked out, D9).
      expect(placements['f-on-deleted-property']!['deleted_at'], isNull);
    });

    test(
      'QA S05-1 AC2 and AC8: on the upgraded file the repositories hand '
      'out every odd row as stored and rewrite nothing: the JSON null '
      'boundary is listed with a reason, the features with their one '
      'placement from the beginning, the deleted feature with none',
      () async {
        final (schema, _) = await upgrade(_v4Data());
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);
        final features = MapFeatureRepository(
          db,
          clock: () => DateTime.utc(2027, 1, 2),
          currentUserId: () async => _user,
        );
        final properties = PropertyRepository(
          db,
          clock: () => DateTime.utc(2027, 1, 2),
          currentUserId: () async => _user,
        );
        final listed = await features
            .watchForProperty('property-none', includeDeleted: true)
            .first;
        expect(listed.map((f) => f.id), ['f-empty-object', 'f-string']);
        expect(listed.first.placements, isEmpty, reason: 'deleted with it');
        final string = listed.last.placements.single;
        expect(string.shapeText, '"a string"');
        expect(string.geometry, isNull);
        expect(string.unreadableReason, isNotNull);
        expect(string.isFromTheBeginning, isTrue);

        final wrapper = (await features.getFeature('f-wrapper'))!;
        expect(wrapper.placements.single.shapeText, _feature);
        expect(wrapper.row.geometry, _feature);

        final nullRows = await properties.getBoundaryRows('property-null-text');
        expect(nullRows.single.shapeText, 'null');
        expect(nullRows.single.hasShape, isTrue);
        expect(nullRows.single.unreadableReason, isNotNull);
        final pointRows = await properties.getBoundaryRows('property-point');
        expect(pointRows.single.unreadableReason, isNotNull);
        expect(pointRows.single.geometry, isNull);

        // Running both derive functions changes nothing on the upgraded
        // file: every feature, deleted or not, and every live property.
        // (A deleted property: the test below, observation 14.)
        final before = {
          for (final t in ['map_features', 'properties'])
            t: await _quoted(db, t),
        };
        for (final id in _features.keys) {
          await features.deriveGeometry(id);
        }
        for (final MapEntry(key: id, value: (_, deleted))
            in _properties.entries) {
          if (deleted == null) await properties.deriveBoundary(id);
        }
        for (final t in before.keys) {
          expect(await _quoted(db, t), before[t], reason: t);
        }
      },
    );

    test('QA S05-1 AC2 and AC4 (as built, observation 14): on a deleted '
        'property whose boundary row the upgrade made deleted with it, '
        'deriveBoundary finds no live row and writes boundary NULL; a '
        'deleted feature\'s deriveGeometry keeps its shape', () async {
      final (schema, _) = await upgrade(_v4Data());
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      final properties = PropertyRepository(
        db,
        clock: () => DateTime.utc(2027, 1, 2),
        currentUserId: () async => _user,
      );
      final features = MapFeatureRepository(
        db,
        clock: () => DateTime.utc(2027, 1, 2),
        currentUserId: () async => _user,
      );
      Future<String?> stored(String table, String column, String id) async =>
          (await db
                  .customSelect(
                    'SELECT $column AS v FROM $table WHERE id = ?',
                    variables: [Variable<String>(id)],
                  )
                  .getSingle())
              .read<String?>('v');

      expect(
        await stored('properties', 'boundary', 'property-deleted'),
        _boundary,
      );
      await properties.deriveBoundary('property-deleted');
      expect(
        await stored('properties', 'boundary', 'property-deleted'),
        isNull,
      );
      // The boundary row still holds the outline (nothing is lost).
      expect(
        (await (db.select(db.propertyBoundaries)..where(
                  (b) => b.id.equals(firstBoundaryId('property-deleted')),
                ))
                .getSingle())
            .boundary,
        _boundary,
      );

      await features.deriveGeometry('f-empty-object');
      expect(await stored('map_features', 'geometry', 'f-empty-object'), '{}');
    });

    test('QA S05-1 AC2: an empty boundary or shape can\'t exist at schema 4: '
        'the json_valid CHECKs refuse "" and blanks, so the upgrade never '
        'meets one', () async {
      final schema = await verifier.schemaAt(4);
      final old = v4.DatabaseAtV4(schema.newConnection());
      addTearDown(old.close);
      final data = _v4Data();
      await old.customStatement(data[3].$1, data[3].$2); // property-none
      for (final blank in ['', ' ', '\n']) {
        await expectLater(
          old.customStatement(
            "UPDATE properties SET boundary = ? WHERE id = 'property-none'",
            [blank],
          ),
          throwsA(isA<SqliteException>()),
          reason: 'boundary ${blank.codeUnits}',
        );
        await expectLater(
          old.customStatement(
            'INSERT INTO map_features ($_stamps, property_id, type, '
            'geometry, name) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?)',
            [
              'f-blank',
              _t0,
              _user,
              _t0,
              _user,
              'property-none',
              'feeder',
              blank,
              'Feeder',
            ],
          ),
          throwsA(isA<SqliteException>()),
          reason: 'geometry ${blank.codeUnits}',
        );
      }
    });
  });

  group('QA S05-1 (round 3): the app\'s writes on an upgraded file', () {
    test('QA S05-1 AC6, AC7, AC9: a move, an outline change, a clear, a '
        'redraw and a delete use the rows the upgrade made: one placement '
        'and one boundary row each, the history on them, and the derived '
        'copies follow', () async {
      final (schema, _) = await upgrade([
        (
          'INSERT INTO properties ($_stamps, name, account_numbers, owners, '
              'report_required, boundary, additional_counties) '
              "VALUES (?, ?, ?, ?, ?, NULL, ?, '[]', '[]', 'unknown', ?, "
              "'[]')",
          ['p1', _t0, _user, _t0, _user, 'Ranch', _boundary],
        ),
        (
          'INSERT INTO properties ($_stamps, name, account_numbers, owners, '
              'report_required, additional_counties) '
              "VALUES (?, ?, ?, ?, ?, NULL, ?, '[]', '[]', 'unknown', '[]')",
          ['p2', _t0, _user, _t0, _user, 'Bare'],
        ),
        (
          'INSERT INTO map_features ($_stamps, property_id, type, geometry, '
              'name) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?)',
          [
            'f1',
            _t0,
            _user,
            _t0,
            _user,
            'p1',
            'feeder',
            '{"type":"Point","coordinates":[-98.68,30.75]}',
            'Feeder 1',
          ],
        ),
      ]);
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      var now = DateTime.utc(2027, 1, 2, 9);
      final features = MapFeatureRepository(
        db,
        clock: () => now,
        currentUserId: () async => _user,
      );
      final properties = PropertyRepository(
        db,
        clock: () => now,
        currentUserId: () async => _user,
      );
      final recorder = ChangeRecorder(db);
      Future<List<MapFeaturePlacement>> placements() =>
          db.select(db.mapFeaturePlacements).get();
      Future<List<PropertyBoundary>> boundaries(String id) => (db.select(
        db.propertyBoundaries,
      )..where((b) => b.propertyId.equals(id))).get();

      // A move writes to the upgraded placement.
      final east = toGeoJson(PointGeometry(GeoPoint(30.76, -98.66)));
      await features.setGeometry('f1', east);
      expect((await placements()).single.id, firstPlacementId('f1'));
      expect((await placements()).single.geometry, east);
      expect((await placements()).single.updatedAt, now);
      final moves = await recorder.changesFor(
        'map_feature_placements',
        firstPlacementId('f1'),
      );
      expect(moves.single.oldValue, isNotNull);
      expect((await features.getFeature('f1'))!.row.geometry, east);

      // An outline change writes to the upgraded boundary row.
      now = now.add(const Duration(minutes: 1));
      final square = AreaGeometry([
        AreaPart([
          GeoPoint(30.00, -98.00),
          GeoPoint(30.00, -97.99),
          GeoPoint(30.01, -97.99),
          GeoPoint(30.01, -98.00),
        ]),
      ]);
      await properties.setBoundary('p1', square);
      var rows = await boundaries('p1');
      expect(rows.single.id, firstBoundaryId('p1'));
      expect(rows.single.boundary, toGeoJson(square));
      expect(
        (await recorder.changesFor(
          'property_boundaries',
          firstBoundaryId('p1'),
        )).single.oldValue,
        isNotNull,
      );

      // Clear, then redraw: the same row, deleted and restored.
      now = now.add(const Duration(minutes: 1));
      await properties.clearBoundary('p1');
      rows = await boundaries('p1');
      expect(rows.single.deletedAt, now);
      expect((await properties.getById('p1'))!.boundary, isNull);
      now = now.add(const Duration(minutes: 1));
      await properties.setBoundary('p1', square);
      rows = await boundaries('p1');
      expect(rows.single.id, firstBoundaryId('p1'));
      expect(rows.single.deletedAt, isNull);
      expect((await properties.getById('p1'))!.boundary, toGeoJson(square));

      // A property with no boundary before the upgrade gets its first row.
      await properties.setBoundary('p2', square);
      expect((await boundaries('p2')).single.id, firstBoundaryId('p2'));

      // A delete takes the upgraded placement with it.
      now = now.add(const Duration(minutes: 1));
      await features.softDelete('f1');
      expect((await placements()).single.deletedAt, now);
    });
  });

  group('QA S05-1 (round 3): a large version 4 file', () {
    test('QA S05-1 AC2: 2,000 features (100 of them deleted) and 200 '
        'boundaries upgrade in one start, each with its one row, in well '
        'under the time a start may take', () async {
      final tmp = await Directory.systemTemp.createTemp('s05_1_large_');
      addTearDown(() => tmp.delete(recursive: true));
      final file = File(p.join(tmp.path, 'app.sqlite'));
      final old = v4.DatabaseAtV4(NativeDatabase(file));
      const shape =
          '{"type":"Polygon","coordinates":[[[-98.7,30.73],[-98.66,30.73],'
          '[-98.66,30.76],[-98.7,30.76],[-98.7,30.73]]]}';
      await old.transaction(() async {
        for (var i = 0; i < 200; i++) {
          await old.customStatement(
            'INSERT INTO properties ($_stamps, name, account_numbers, '
            'owners, report_required, boundary, additional_counties) '
            "VALUES (?, ?, ?, ?, ?, NULL, ?, '[]', '[]', 'unknown', ?, "
            "'[]')",
            ['p$i', _t0, _user, _t0, _user, 'Ranch $i', _boundary],
          );
        }
        for (var i = 0; i < 2000; i++) {
          await old.customStatement(
            'INSERT INTO map_features ($_stamps, property_id, type, '
            'geometry, name) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
            [
              'f$i',
              _t0,
              _user,
              _t0,
              _user,
              i % 20 == 0 ? _t1 : null,
              'p${i % 200}',
              'foodPlot',
              shape,
              'Plot $i',
            ],
          );
        }
      });
      await old.customStatement('PRAGMA user_version = 4');
      await old.close();

      final watch = Stopwatch()..start();
      final db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);
      // S06-1 (2026-12-08): on to version 6. S07-1 (2026-12-12): on to 7.
      // S17-1 (2026-12-29): now 10.
      expect(await db.storedSchemaVersion(), 10);
      watch.stop();
      // Recorded in the QA report; the bound only catches a step that
      // grows far worse than linear.
      // ignore: avoid_print
      print(
        'QA S05-1: 2,000 features upgraded in ${watch.elapsedMilliseconds} ms',
      );
      expect(watch.elapsed, lessThan(const Duration(seconds: 30)));

      final counts = await db
          .customSelect(
            'SELECT (SELECT count(*) FROM map_feature_placements) AS p, '
            '(SELECT count(*) FROM map_feature_placements '
            'WHERE deleted_at IS NOT NULL) AS d, '
            '(SELECT count(DISTINCT map_feature_id) FROM '
            'map_feature_placements) AS f, '
            '(SELECT count(*) FROM property_boundaries) AS b',
          )
          .getSingle();
      expect(counts.data, {'p': 2000, 'd': 100, 'f': 2000, 'b': 200});
    }, timeout: const Timeout(Duration(minutes: 3)));
  });
}
