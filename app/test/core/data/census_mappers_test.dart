// S07-1 AC9: the census rows, as stored, read into the plain values of
// `core/domain/census/census_records.dart` (D10, D16, D17; census design
// 6.2, "Reading tolerantly"). The rows are written with raw SQL, so they
// hold what this build's writers never would but the CHECKs allow (a
// newer build's words, keys and JSON), and read through Drift as the
// repositories will.
// S07-4: those values mapped once more to what S07-3's rules take.
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/census_mappers.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';

const _user = 'local:11111111-2222-4333-8444-555555555555';
const _other = 'local:99999999-8888-4777-8666-555555555555';
const _t0 = '2026-09-12T03:40:00.000Z';
const _t1 = '2026-09-12T05:50:00.000Z';
const _t2 = '2026-09-13T08:00:00.000Z';

const _property = '0b6f1f0e-1111-4aaa-8bbb-000000000001';
const _entry = '0b6f1f0e-3333-4aaa-8bbb-000000000001';
const _route = '0b6f1f0e-4444-4aaa-8bbb-000000000002';
const _survey = '0b6f1f0e-8888-4aaa-8bbb-000000000001';

Future<void> _insert(
  AppDatabase db,
  String table,
  String id,
  Map<String, Object?> values, {
  String? deleted,
}) {
  final all = {
    'id': id,
    'created_at': _t0,
    'created_by': _user,
    'updated_at': _t1,
    'updated_by': _other,
    'deleted_at': deleted,
    ...values,
  };
  return db.customStatement(
    'INSERT INTO $table (${all.keys.join(', ')}) '
    'VALUES (${List.filled(all.length, '?').join(', ')})',
    all.values.toList(),
  );
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await _insert(db, 'properties', _property, {'name': 'Ranch'});
    await _insert(db, 'log_entries', _entry, {
      'property_id': _property,
      'activity': 'census',
      'start_date': '2026-09-11',
      'end_date': '2026-09-11',
    });
    await _insert(db, 'map_features', _route, {
      'property_id': _property,
      'type': 'spotlightRoute',
      'name': 'North route',
      'geometry':
          '{"type":"LineString","coordinates":[[-98.7,30.73],[-98.66,30.76]]}',
    });
  });
  tearDown(() => db.close());

  group('S07-1 AC9: census_surveys', () {
    test('S07-1 AC9: a survey with every field read as stored, its stamps '
        'as UTC instants, and the words this build knows', () async {
      await _insert(db, 'census_surveys', _survey, {
        'property_id': _property,
        'log_entry_id': _entry,
        'method': 'spotlight',
        'start_minute': 1360,
        'end_minute': 50,
        'observed_from': 'vehicle',
        'temperature_f': 71,
        'wind_mph': 5,
        'wind_direction': 'NW',
        'cloud_cover_pct': 20,
        'weather_notes': 'Clear, “still”',
      }, deleted: _t2);
      final survey = (await db.select(db.censusSurveys).getSingle()).toInfo();
      expect(survey.id, _survey);
      expect(survey.stamps.createdAt, DateTime.parse(_t0));
      expect(survey.stamps.createdAt.isUtc, isTrue);
      expect(survey.stamps.createdBy, _user);
      expect(survey.stamps.updatedAt, DateTime.parse(_t1));
      expect(survey.stamps.updatedBy, _other);
      expect(survey.stamps.deletedAt, DateTime.parse(_t2));
      expect(survey.isDeleted, isTrue);
      expect(survey.propertyId, _property);
      expect(survey.logEntryId, _entry);
      expect(survey.method, CensusMethods.spotlight);
      expect(survey.hasKnownMethod, isTrue);
      expect(survey.methodName, isNull);
      expect((survey.startMinute, survey.endMinute), (1360, 50));
      expect(survey.observedFrom, 'vehicle');
      expect(survey.knownObservedFrom, 'vehicle');
      expect(survey.temperatureF, 71);
      expect(survey.windMph, 5);
      expect(survey.windDirection, 'NW');
      expect(survey.knownWindDirection, 'NW');
      expect(survey.cloudCoverPct, 20);
      expect(survey.weatherNotes, 'Clear, “still”');
    });

    test(
      'S07-1 AC9: a method, observed_from or wind_direction this build '
      "doesn't know is kept as stored and reads as not recorded (an "
      'unknown method: not a method this build knows); nothing throws',
      () async {
        await _insert(db, 'census_surveys', _survey, {
          'property_id': _property,
          'log_entry_id': _entry,
          'method': 'cameraTrap',
          'method_name': null,
          'observed_from': 'treeStand',
          'wind_direction': 'NNW',
        });
        final survey = (await db.select(db.censusSurveys).getSingle()).toInfo();
        expect(survey.method, 'cameraTrap');
        expect(survey.hasKnownMethod, isFalse);
        expect(survey.observedFrom, 'treeStand');
        expect(survey.knownObservedFrom, isNull);
        expect(survey.windDirection, 'NNW');
        expect(survey.knownWindDirection, isNull);
        expect(survey.isDeleted, isFalse);
        expect(survey.startMinute, isNull);
        expect(survey.temperatureF, isNull);
      },
    );
  });

  group('S07-1 AC9: census_counts', () {
    setUp(
      () => _insert(db, 'census_surveys', _survey, {
        'property_id': _property,
        'log_entry_id': _entry,
        'method': 'spotlight',
      }),
    );

    test('S07-1 AC9: lines with a known class, a class this build doesn\'t '
        'know, a custom species and a species in neither the file nor the '
        "property's rows are each read as stored; nothing throws", () async {
      for (final (id, species, classKey, count) in [
        ('line-1', 'white_tailed_deer', 'adultMale', 14),
        ('line-2', 'white_tailed_deer', 'yearlingMale', 3),
        ('line-3', 'custom.0b6f1f0e-7777-4aaa-8bbb-000000000001', 'adult', 2),
        ('line-4', 'a_species_from_a_newer_build', 'unidentified', 0),
      ]) {
        await _insert(db, 'census_counts', id, {
          'property_id': _property,
          'survey_id': _survey,
          'species_key': species,
          'class_key': classKey,
          'count': count,
        });
      }
      final lines = [
        for (final row in await (db.select(
          db.censusCounts,
        )..orderBy([(t) => OrderingTerm.asc(t.id)])).get())
          row.toLine(),
      ];
      expect(
        [for (final l in lines) (l.id, l.speciesKey, l.classKey, l.count)],
        [
          ('line-1', 'white_tailed_deer', 'adultMale', 14),
          ('line-2', 'white_tailed_deer', 'yearlingMale', 3),
          ('line-3', 'custom.0b6f1f0e-7777-4aaa-8bbb-000000000001', 'adult', 2),
          ('line-4', 'a_species_from_a_newer_build', 'unidentified', 0),
        ],
      );
      expect(
        [for (final l in lines) l.hasKnownClass],
        [true, false, true, true],
      );
      expect(
        [for (final l in lines) l.isCustomSpecies],
        [false, false, true, false],
      );
      expect(lines.every((l) => l.surveyId == _survey), isTrue);
      expect(lines.every((l) => l.propertyId == _property), isTrue);
    });
  });

  group('S07-1 AC9: harvest_records', () {
    test('S07-1 AC9: a harvest with every field read as stored: whole '
        'numbers in the REAL columns read as doubles, lactating as a yes or '
        'no, and its measurements by key', () async {
      await _insert(db, 'harvest_records', 'harvest-1', {
        'property_id': _property,
        'log_entry_id': _entry,
        'species_key': 'white_tailed_deer',
        'quantity': 1,
        'sex': 'female',
        'age_years': 4,
        'age_class': 'adult',
        'weight_lb': 98.5,
        'weight_kind': 'fieldDressed',
        'lactating': 1,
        'measurements': '{"points_left": 0}',
      });
      final harvest = (await db.select(db.harvestRecords).getSingle()).toInfo();
      expect(harvest.speciesKey, 'white_tailed_deer');
      expect(harvest.quantity, 1);
      expect(harvest.sex, HarvestSexes.female);
      expect(harvest.ageYears, 4.0);
      expect(harvest.ageClass, 'adult');
      expect(harvest.knownAgeClass, AgeClasses.adult);
      expect(harvest.weightLb, 98.5);
      expect(harvest.knownWeightKind, WeightKinds.fieldDressed);
      expect(harvest.lactating, isTrue);
      expect(harvest.measurements.text, '{"points_left": 0}');
      expect(harvest.measurements[HarvestMeasureKeys.pointsLeft], 0);
      expect(harvest.measurements[HarvestMeasureKeys.pointsRight], isNull);
    });

    test('S07-1 AC9: an age_class, weight_kind, species or measure key this '
        "build doesn't know, and a measure that isn't a number, are kept as "
        'stored: the words read as not recorded, the measure not recorded, '
        'the unknown key kept; defaults read as 1 and {}; nothing '
        'throws', () async {
      await _insert(db, 'harvest_records', 'harvest-1', {
        'property_id': _property,
        'log_entry_id': _entry,
        'species_key': 'custom.0b6f1f0e-7777-4aaa-8bbb-000000000009',
        'age_class': 'yearling',
        'weight_kind': 'hogDressed',
        'lactating': 0,
        'measurements':
            '{"points_left": "eight", "points_right": 8, '
            '"inside_spread_in": null, "beard_in": 10.5, '
            '"gross_score_in": [1], "base_left_in": true}',
      });
      await _insert(db, 'harvest_records', 'harvest-2', {
        'property_id': _property,
        'log_entry_id': _entry,
        'species_key': 'feral_hog',
      });
      final rows = await (db.select(
        db.harvestRecords,
      )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
      final [unknown, plain] = [for (final row in rows) row.toInfo()];

      expect(unknown.speciesKey, 'custom.0b6f1f0e-7777-4aaa-8bbb-000000000009');
      expect(unknown.isCustomSpecies, isTrue);
      expect(unknown.ageClass, 'yearling');
      expect(unknown.knownAgeClass, isNull);
      expect(unknown.weightKind, 'hogDressed');
      expect(unknown.knownWeightKind, isNull);
      expect(unknown.lactating, isFalse);
      expect(unknown.sex, isNull);
      final measures = unknown.measurements;
      expect(measures.readable, isTrue);
      expect(
        measures.text,
        '{"points_left": "eight", "points_right": 8, '
        '"inside_spread_in": null, "beard_in": 10.5, '
        '"gross_score_in": [1], "base_left_in": true}',
      );
      expect(measures.stored, {
        'points_left': 'eight',
        'points_right': 8,
        'inside_spread_in': null,
        'beard_in': 10.5,
        'gross_score_in': [1],
        'base_left_in': true,
      });
      expect(measures[HarvestMeasureKeys.pointsLeft], isNull);
      expect(measures[HarvestMeasureKeys.pointsRight], 8);
      expect(measures[HarvestMeasureKeys.insideSpreadIn], isNull);
      expect(measures[HarvestMeasureKeys.grossScoreIn], isNull);
      expect(measures[HarvestMeasureKeys.baseLeftIn], isNull);
      expect(measures['beard_in'], 10.5);
      expect(measures.numbers, {'points_right': 8, 'beard_in': 10.5});
      expect(measures.unknownKeys, ['beard_in']);

      expect(plain.quantity, 1);
      expect(plain.measurements.text, '{}');
      expect(plain.measurements.stored, isEmpty);
      expect(plain.lactating, isNull);
      expect(plain.ageYears, isNull);
      expect(plain.weightLb, isNull);
    });
  });

  group('S07-1 AC9: route_visibility', () {
    test('S07-1 AC9: a measurement with a date, acres, readable readings and '
        'miles reads as stored', () async {
      await _insert(db, 'route_visibility', 'measure-1', {
        'property_id': _property,
        'map_feature_id': _route,
        'effective_from': '2026-08-01',
        'visible_acres': 170,
        'readings': '[[120, 80], [95.5, 0]]',
        'route_miles': 7.7,
        'notes': 'Measured in August',
      });
      final row = (await db.select(db.routeVisibility).getSingle()).toInfo();
      expect(row.mapFeatureId, _route);
      expect(row.effectiveFromText, '2026-08-01');
      expect(row.effectiveFrom, DateTime.utc(2026, 8));
      expect(row.unreadableDate, isNull);
      expect(row.visibleAcres, 170.0);
      expect(row.readingsText, '[[120, 80], [95.5, 0]]');
      expect(row.readings, [(left: 120, right: 80), (left: 95.5, right: 0)]);
      expect(row.routeMiles, 7.7);
      expect(row.notes, 'Measured in August');
    });

    test('S07-1 AC9: readings that are valid JSON but not a list of pairs of '
        'numbers read as no readings and are kept; a date that isn\'t a '
        'real date is kept and reads as none; nothing throws', () async {
      final texts = [
        '{"left": 120}',
        '"120, 80"',
        '[]',
        '[[120, 80], [95]]',
        '[[120, 80, 60]]',
        '[[120, "80"]]',
        '[120, 80]',
        '[[120, -5]]',
        'null',
      ];
      for (final (i, text) in texts.indexed) {
        await _insert(db, 'route_visibility', 'measure-$i', {
          'property_id': _property,
          'map_feature_id': _route,
          'effective_from': i == 0 ? '2026-02-30' : null,
          'readings': text,
        });
      }
      final rows = [
        for (final row in await (db.select(
          db.routeVisibility,
        )..orderBy([(t) => OrderingTerm.asc(t.id)])).get())
          row.toInfo(),
      ];
      expect([for (final r in rows) r.readingsText], texts);
      for (final row in rows) {
        expect(row.readings, isNull, reason: row.readingsText);
        expect(row.visibleAcres, isNull);
      }
      expect(rows.first.effectiveFromText, '2026-02-30');
      expect(rows.first.effectiveFrom, isNull);
      expect(rows.first.unreadableDate, '2026-02-30');
      expect(rows[1].effectiveFrom, isNull);
      expect(rows[1].unreadableDate, isNull);
    });
  });

  group('S07-1 AC9: property_species', () {
    test('S07-1 AC9: a catalog species unlisted, a custom species with its '
        "name and a group this build doesn't know, and a row with the file's "
        'default, each read as stored', () async {
      for (final (id, key, name, group, listed) in [
        ('species-1', 'bobcat', null, null, 0),
        (
          'species-2',
          'custom.0b6f1f0e-7777-4aaa-8bbb-000000000001',
          'Ringtail',
          'aNewerGroup',
          1,
        ),
        ('species-3', 'a_species_from_a_newer_build', null, null, null),
      ]) {
        await _insert(db, 'property_species', id, {
          'property_id': _property,
          'species_key': key,
          'name': name,
          'species_group': group,
          'listed': listed,
        });
      }
      final rows = [
        for (final row in await (db.select(
          db.propertySpecies,
        )..orderBy([(t) => OrderingTerm.asc(t.id)])).get())
          row.toInfo(),
      ];
      expect(
        [
          for (final r in rows)
            (r.speciesKey, r.name, r.speciesGroup, r.listed, r.isCustom),
        ],
        [
          ('bobcat', null, null, false, false),
          (
            'custom.0b6f1f0e-7777-4aaa-8bbb-000000000001',
            'Ringtail',
            'aNewerGroup',
            true,
            true,
          ),
          ('a_species_from_a_newer_build', null, null, null, false),
        ],
      );
    });
  });

  group('S07-4: the rows as the rules read them, mapped in one place', () {
    CensusRowStamps stamps(String id, {DateTime? deletedAt}) => CensusRowStamps(
      id: id,
      createdAt: DateTime.utc(2026, 9, 12, 3, 40),
      createdBy: _user,
      updatedAt: DateTime.utc(2026, 9, 12, 5, 50),
      updatedBy: _other,
      deletedAt: deletedAt,
    );

    test('S07-4: a survey, a line, a harvest record, a measurement and a species row become SurveyDetail, CountLine, HarvestDetail, VisibilityMeasurement and PropertySpeciesChoice, every field as stored', () {
      final survey = CensusSurveyInfo(
        stamps: stamps(_survey, deletedAt: DateTime.utc(2026, 9, 13)),
        propertyId: _property,
        logEntryId: _entry,
        method: 'camera',
        endMinute: 50,
      ).toDetail();
      expect(survey.method, 'camera');
      expect(survey.endMinute, 50);
      expect(survey.deleted, isTrue);
      expect(surveyKindOf(survey.method), CensusKind.otherSurvey);

      final line = CensusCountLine(
        stamps: stamps('line-1'),
        propertyId: _property,
        surveyId: _survey,
        speciesKey: 'custom.x',
        classKey: 'yearling',
        count: 3,
      ).toCountLine();
      expect(line.id, 'line-1');
      expect(line.speciesKey, 'custom.x');
      expect(line.classKey, 'yearling');
      expect(line.count, 3);
      expect(line.createdAt, DateTime.utc(2026, 9, 12, 3, 40));
      expect(line.deleted, isFalse);
      expect(countTotals([line]).count('custom.x', 'yearling'), 3);

      final harvest = HarvestInfo(
        stamps: stamps('h', deletedAt: DateTime.utc(2026, 9, 13)),
        propertyId: _property,
        logEntryId: _entry,
        speciesKey: 'white_tailed_deer',
        quantity: 1,
        measurements: HarvestMeasurements.none,
      ).toDetail();
      expect(harvest.deleted, isTrue);

      final measurement = RouteVisibilityInfo(
        stamps: stamps('m'),
        propertyId: _property,
        mapFeatureId: _route,
        effectiveFromText: '2026-02-30',
        visibleAcres: 420,
        readingsText: '[[60,40]]',
        routeMiles: 7.7,
      ).toMeasurement();
      expect(measurement.id, 'm');
      expect(measurement.effectiveFrom, '2026-02-30');
      expect(measurement.visibleAcres, 420);
      expect(measurement.readings, [(left: 60, right: 40)]);
      expect(measurement.routeMiles, 7.7);
      expect(measurement.createdAt, DateTime.utc(2026, 9, 12, 3, 40));
      expect(measurement.deleted, isFalse);

      final species = PropertySpeciesInfo(
        stamps: stamps('s'),
        propertyId: _property,
        speciesKey: 'custom.0b8a2f3e-1c4d-4e5f-8a6b-7c8d9e0f1a2b',
        name: 'Red stag',
        speciesGroup: 'hoofed',
        listed: false,
      ).toPropertySpeciesChoice();
      expect(species.key, 'custom.0b8a2f3e-1c4d-4e5f-8a6b-7c8d9e0f1a2b');
      expect(species.name, 'Red stag');
      expect(species.group, 'hoofed');
      expect(species.listed, isFalse);
      expect(species.isCustom, isTrue);
    });
  });
}
