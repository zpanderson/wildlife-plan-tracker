// QA for schema 7's five census tables (S07-1): the CHECKs probed with raw
// SQL beyond AC6's cases, the architect's wordings (Q250) letter for
// letter, the open lists (D17), and the committed v7 dump.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';

import '../../support/census_helpers.dart';
import 'generated/schema.dart';
import 'generated/schema_v6.dart' as v6;

const _stamp = '2026-09-01T12:00:00.000Z';
const _by = 'local:11111111-2222-4333-8444-555555555555';

void main() {
  late CensusData c;
  late AppDatabase db;
  late String ranch;
  late String entryId;
  late String routeId;
  late String surveyId;
  var n = 0;

  setUp(() async {
    c = CensusData();
    db = c.db;
    ranch = await c.property();
    entryId = (await c.data.entries.add(c.countEntry(ranch))).id;
    routeId = await c.route(ranch);
    surveyId = 'survey-qa';
    await _insert(db, 'census_surveys', surveyId, {
      'property_id': ranch,
      'log_entry_id': entryId,
      'method': 'spotlight',
    });
  });
  tearDown(() => c.close());

  Map<String, Object?> base(String table) => switch (table) {
    'census_surveys' => {
      'property_id': ranch,
      'log_entry_id': entryId,
      'method': 'spotlight',
    },
    'census_counts' => {
      'property_id': ranch,
      'survey_id': surveyId,
      'species_key': 'white_tailed_deer',
      'class_key': 'adultMale',
      'count': 1,
    },
    'harvest_records' => {
      'property_id': ranch,
      'log_entry_id': entryId,
      'species_key': 'white_tailed_deer',
    },
    'route_visibility' => {'property_id': ranch, 'map_feature_id': routeId},
    'property_species' => {'property_id': ranch, 'species_key': 'feral_hog'},
    _ => throw ArgumentError(table),
  };

  /// Inserts a row of [table] with [column] set to [value]; returns what
  /// SQLite stored (`typeof`, value), or throws its refusal.
  Future<(String, Object?)> store(
    String table,
    String column,
    Object? value,
  ) async {
    final id = 'qa-${n++}';
    await _insert(db, table, id, {...base(table), column: value});
    final row = await db
        .customSelect(
          'SELECT typeof($column) AS t, $column AS v FROM $table WHERE id = ?',
          variables: [Variable<String>(id)],
        )
        .getSingle();
    return (row.read<String>('t'), row.data['v']);
  }

  Future<void> refused(String table, String column, Object? value) =>
      expectLater(
        store(table, column, value),
        throwsA(isA<Exception>()),
        reason: '$table.$column $value (${value.runtimeType})',
      );

  group('QA S07-1 (round 2)', () {
    test("QA S07-1 AC5 (round 2): the architect's five CHECK wordings "
        '(Q250) are in the tables letter for letter', () async {
      const wordings = {
        'census_counts':
            "CHECK (typeof(count) = 'integer' AND count BETWEEN 0 AND "
            '1000000000)',
        'census_surveys':
            'CHECK (temperature_f IS NULL OR (typeof(temperature_f) = '
            "'integer' AND temperature_f BETWEEN -200 AND 200))",
      };
      const harvest = [
        "CHECK (lactating IS NULL OR (typeof(lactating) = 'integer' AND "
            'lactating IN (0, 1)))',
        "CHECK (age_years IS NULL OR (typeof(age_years) = 'real' AND "
            'age_years >= 0 AND age_years <= 1000))',
        "CHECK (weight_lb IS NULL OR (typeof(weight_lb) = 'real' AND "
            'weight_lb > 0 AND weight_lb <= 1000000))',
      ];
      Future<String> sql(String table) async =>
          (await db
                  .customSelect(
                    "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
                    variables: [Variable<String>(table)],
                  )
                  .getSingle())
              .read<String>('sql')
              .replaceAll(RegExp(r'\s+'), ' ');
      expect(await sql('census_counts'), contains(wordings['census_counts']));
      expect(await sql('census_surveys'), contains(wordings['census_surveys']));
      final harvestSql = await sql('harvest_records');
      for (final wording in harvest) {
        expect(harvestSql, contains(wording));
      }
    });

    test('QA S07-1 AC6 (round 2): an INTEGER column takes whole numbers '
        "however they arrive ('12', 5.0, -0.0, both ends) and refuses a "
        "fraction as text ('1.5'), a blob, 2^63 - 1 and a number past an "
        'end', () async {
      // Developer's reading 3: INTEGER affinity stores '12' as 12.
      expect(await store('census_counts', 'count', '12'), ('integer', 12));
      expect(await store('census_counts', 'count', ' 12 '), ('integer', 12));
      expect(await store('census_counts', 'count', 5.0), ('integer', 5));
      expect(await store('census_counts', 'count', -0.0), ('integer', 0));
      expect(await store('census_counts', 'count', 0), ('integer', 0));
      expect(await store('census_counts', 'count', 1000000000), (
        'integer',
        1000000000,
      ));
      expect(await store('census_counts', 'count', '1000000000'), (
        'integer',
        1000000000,
      ));
      for (final value in <Object?>[
        '1.5',
        '1e3x',
        Uint8List.fromList([1]),
        1000000001,
        9223372036854775807,
        -1,
        '-1',
        double.nan, // SQLite binds NaN as NULL: NOT NULL refuses it.
        null,
      ]) {
        await refused('census_counts', 'count', value);
      }
      expect(await store('census_surveys', 'temperature_f', '-200'), (
        'integer',
        -200,
      ));
      expect(await store('census_surveys', 'temperature_f', 200.0), (
        'integer',
        200,
      ));
      // NaN arrives as NULL, which a nullable column takes.
      expect(await store('census_surveys', 'wind_mph', double.nan), (
        'null',
        null,
      ));
      for (final (column, low, high) in [
        ('start_minute', 0, 1439),
        ('end_minute', 0, 1439),
        ('temperature_f', -200, 200),
        ('wind_mph', 0, 1000),
        ('cloud_cover_pct', 0, 100),
      ]) {
        for (final value in <Object?>[
          low - 1,
          high + 1,
          '${high + 1}',
          '$low.5',
          Uint8List.fromList([0]),
          double.negativeInfinity,
        ]) {
          await refused('census_surveys', column, value);
        }
      }
      await refused('harvest_records', 'quantity', 0);
      await refused('harvest_records', 'quantity', 1000001);
      expect(await store('harvest_records', 'quantity', '1000000'), (
        'integer',
        1000000,
      ));
      for (final (table, column) in [
        ('harvest_records', 'lactating'),
        ('property_species', 'listed'),
      ]) {
        expect(await store(table, column, '1'), ('integer', 1));
        expect(await store(table, column, 0.0), ('integer', 0));
        await refused(table, column, 'true');
        await refused(table, column, Uint8List.fromList([1]));
      }
    });

    test('QA S07-1 AC6 (round 2): a REAL column takes a number given as '
        "text ('5.5') or as a whole number, and refuses text, a blob, "
        "'1e999' and a value just past an end", () async {
      expect(await store('harvest_records', 'age_years', '5.5'), ('real', 5.5));
      expect(await store('harvest_records', 'age_years', 0), ('real', 0.0));
      expect(await store('harvest_records', 'age_years', '1000'), (
        'real',
        1000.0,
      ));
      expect(await store('harvest_records', 'weight_lb', 5e-324), (
        'real',
        5e-324,
      ));
      expect(await store('route_visibility', 'visible_acres', 10000000), (
        'real',
        10000000.0,
      ));
      expect(await store('route_visibility', 'route_miles', '0.01'), (
        'real',
        0.01,
      ));
      for (final (table, column, past) in [
        ('harvest_records', 'age_years', 1000.0000001),
        ('harvest_records', 'weight_lb', 1000000.0000001),
        ('route_visibility', 'visible_acres', 10000000.000001),
        ('route_visibility', 'route_miles', 100000.0000001),
      ]) {
        for (final value in <Object?>[
          'abc',
          '',
          '1e999',
          Uint8List.fromList([1, 2]),
          past,
          '$past',
          -1,
        ]) {
          await refused(table, column, value);
        }
      }
      await refused('harvest_records', 'age_years', -0.0000001);
      for (final (table, column) in [
        ('harvest_records', 'weight_lb'),
        ('route_visibility', 'visible_acres'),
        ('route_visibility', 'route_miles'),
      ]) {
        await refused(table, column, 0);
        await refused(table, column, -0.0);
        await refused(table, column, '0');
      }
    });

    test('QA S07-1 AC1 to AC4, AC7 (round 2, D17): the open lists take any '
        'word a later build may store; sex alone is a list, by its exact '
        'words', () async {
      for (final (table, column, word) in [
        ('census_surveys', 'method', 'cameraTrap'),
        ('census_surveys', 'observed_from', 'treeStand'),
        ('census_surveys', 'wind_direction', 'NNE'),
        ('census_surveys', 'wind_direction', 'Calm'),
        ('census_counts', 'class_key', 'yearling'),
        ('census_counts', 'species_key', 'custom.not-a-uuid'),
        ('harvest_records', 'age_class', 'yearling'),
        ('harvest_records', 'weight_kind', 'hogDressed'),
        ('harvest_records', 'species_key', 'elk'),
        ('property_species', 'species_group', 'reptile'),
        ('property_species', 'species_group', ''),
      ]) {
        expect(await store(table, column, word), ('text', word));
      }
      for (final word in ['Male', 'MALE', ' male', 'male ', 'm', 'unknown']) {
        await refused('harvest_records', 'sex', word);
      }
      // Blank keys: SQL's trim takes spaces, tabs and line breaks only.
      for (final blank in ['', ' ', '\t\r\n ']) {
        await refused('census_counts', 'class_key', blank);
      }
      expect(await store('census_counts', 'class_key', '\u00a0'), (
        'text',
        '\u00a0',
      ));
      // A blob passes a key's CHECK (length and trim read its bytes), as
      // it would any TEXT column's: observation 11.
      expect(
        (await store(
          'census_counts',
          'species_key',
          Uint8List.fromList([65]),
        )).$1,
        'blob',
      );
    });

    test("QA S07-1 AC4, AC6 (round 2): effective_from holds the placements' "
        "shape only, so '2026-02-30' and '0000-00-00' are taken (developer's "
        'reading 4) and other shapes are refused', () async {
      for (final date in ['2026-02-30', '0000-00-00', '9999-99-99']) {
        expect(await store('route_visibility', 'effective_from', date), (
          'text',
          date,
        ));
      }
      for (final value in <Object?>[
        '２０２６-09-01',
        '2026-09-01 ',
        ' 2026-09-01',
        '2026-09-1',
        '+2026-09-01',
        20260901,
      ]) {
        await refused('route_visibility', 'effective_from', value);
      }
    });

    test('QA S07-1 AC3, AC4, AC6 (round 2): measurements is a JSON object '
        'and readings any valid JSON, whatever their values', () async {
      for (final text in [
        '{"points_left":1e999}',
        '{"points_left":-3,"gross_score_in":"n/a"}',
        '{"a":{"b":[1]}}',
        ' {} ',
      ]) {
        expect(
          (await store('harvest_records', 'measurements', text)).$1,
          'text',
        );
      }
      for (final text in ['[{}]', '"{}"', '{', '{}{}', 'NaN']) {
        await refused('harvest_records', 'measurements', text);
      }
      for (final text in ['[[1e999,1]]', '[[-5,3]]', '[[1,2,3]]', 'true']) {
        expect((await store('route_visibility', 'readings', text)).$1, 'text');
      }
      await refused('route_visibility', 'readings', '[[1,2]');
    });

    test('QA S07-1 AC10 (round 2): from6To7 gives the five tables and seven '
        'indexes the CREATE statements of a fresh version 7 database (spaces '
        'and quotes aside), and '
        "leaves every version 6 object's statement as it was", () async {
      final schema = await SchemaVerifier(GeneratedHelper()).schemaAt(6);
      Future<Map<String, String>> objects(GeneratedDatabase db) async => {
        for (final row
            in await db
                .customSelect(
                  "SELECT type || ' ' || name AS k, sql FROM sqlite_master "
                  'WHERE sql IS NOT NULL',
                )
                .get())
          row.read<String>('k'): row.read<String>('sql'),
      };
      final old = v6.DatabaseAtV6(schema.newConnection());
      final before = await objects(old);
      await old.close();
      final upgraded = AppDatabase(schema.newConnection());
      addTearDown(upgraded.close);
      final after = await objects(upgraded);
      final fresh = await objects(db);
      final added = after.keys.toSet().difference(before.keys.toSet());
      expect(added, {
        'table census_surveys',
        'index census_surveys_entry',
        'index census_surveys_property',
        'table census_counts',
        'index census_counts_survey',
        'table harvest_records',
        'index harvest_records_entry',
        'index harvest_records_property',
        'table route_visibility',
        'index route_visibility_feature',
        'table property_species',
        'index property_species_property',
        // S10-1 (2026-12-22): the app opens it on to version 8.
        'table entry_details',
        'index entry_details_entry',
        'index entry_details_property',
        // S15-4 (2026-12-25): and on to version 9.
        'table feature_practices',
        'index feature_practices_feature',
        'index feature_practices_property',
        // S17-1 (2026-12-29): and on to version 10.
        'table nest_box_checks',
        'index nest_box_checks_link',
        'index nest_box_checks_property',
        'table feature_facts',
        'index feature_facts_feature',
        'index feature_facts_property',
      });
      // Spaces and quotes aside: drift's version 7 snapshot writes
      // `properties(id)` and `PRIMARY KEY(id)` where the app's own CREATE
      // writes `properties (id)` and `PRIMARY KEY("id")`.
      String squeezed(String? sql) => sql!.replaceAll(RegExp(r'[\s"]'), '');
      for (final key in added) {
        expect(squeezed(after[key]), squeezed(fresh[key]), reason: key);
      }
      for (final key in before.keys) {
        // S15-4 (2026-12-25): version 9 builds it again without a CHECK.
        if (key == 'table map_features') continue;
        expect(after[key], before[key], reason: key);
      }
      expect(await upgraded.schemaShape(), await db.schemaShape());
    });

    test(
      'QA S07-17 (round 2, D07-1): the committed v7 schema dump is today\'s: '
      "it records documents.size_bytes' converter, so make-migrations finds "
      'no difference',
      () {
        final dump = jsonDecode(
          File('drift_schemas/app_database/drift_schema_v7.json')
              .readAsStringSync(),
        ) as Map<String, Object?>;
        final entities = (dump['entities']! as List)
            .cast<Map<String, Object?>>();
        final documents = entities.singleWhere(
          (e) => (e['data']! as Map<String, Object?>)['name'] == 'documents',
        );
        final sizeBytes =
            ((documents['data']! as Map<String, Object?>)['columns']! as List)
                .cast<Map<String, Object?>>()
                .singleWhere((col) => col['name'] == 'size_bytes');
        expect(sizeBytes['type_converter'], {
          'dart_expr': 'const StoredSizeBytesConverter()',
          'dart_type_name': 'int?',
        });
      },
    );
  });
}

Future<void> _insert(
  AppDatabase db,
  String table,
  String id,
  Map<String, Object?> values,
) {
  final all = {
    'id': id,
    'created_at': _stamp,
    'created_by': _by,
    'updated_at': _stamp,
    'updated_by': _by,
    ...values,
  };
  return db.customStatement(
    'INSERT INTO $table (${all.keys.join(', ')}) '
    'VALUES (${List.filled(all.length, '?').join(', ')})',
    all.values.toList(),
  );
}
