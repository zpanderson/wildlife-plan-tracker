// QA for census_mappers.dart (S07-1 AC9, S07-4): rows written with raw
// SQL, holding what this build doesn't know, read back through the
// repositories' mapped reads and the one summary query.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/census_mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/census_survey_repository.dart';

import '../../support/census_helpers.dart';

const _stamp = '2026-09-01T12:00:00.000Z';
const _by = 'local:11111111-2222-4333-8444-555555555555';

void main() {
  late CensusData c;
  late String ranch;
  late String entryId;
  late String harvestEntryId;
  late String routeId;

  Future<void> insert(String table, String id, Map<String, Object?> values) {
    final all = {
      'id': id,
      'created_at': _stamp,
      'created_by': _by,
      'updated_at': _stamp,
      'updated_by': _by,
      ...values,
    };
    return c.db.customStatement(
      'INSERT INTO $table (${all.keys.join(', ')}) '
      'VALUES (${List.filled(all.length, '?').join(', ')})',
      all.values.toList(),
    );
  }

  setUp(() async {
    c = CensusData();
    ranch = await c.property();
    entryId = (await c.data.entries.add(c.countEntry(ranch))).id;
    harvestEntryId = (await c.data.entries.add(c.countEntry(ranch))).id;
    routeId = await c.route(ranch);
  });
  tearDown(() => c.close());

  group('QA S07-1 AC9 (round 2)', () {
    test('QA S07-1 AC9 (round 2): a survey, lines, a harvest record, '
        'measurements and species rows of a later build, written raw, read '
        'through every repository read with nothing thrown and every word '
        'kept', () async {
      await insert('census_surveys', 's1', {
        'property_id': ranch,
        'log_entry_id': entryId,
        'method': 'cameraTrap',
        'observed_from': 'treeStand',
        'wind_direction': 'NNE',
        'start_minute': '1290', // INTEGER affinity: stored as 1290.
        'temperature_f': -200,
      });
      await insert('census_counts', 'l1', {
        'property_id': ranch,
        'survey_id': 's1',
        'species_key': 'elk',
        'class_key': 'yearling',
        'count': '7',
      });
      await insert('census_counts', 'l2', {
        'property_id': ranch,
        'survey_id': 's1',
        'species_key': 'elk',
        'class_key': 'yearling',
        'count': 1000000000,
      });
      await insert('harvest_records', 'h1', {
        'property_id': ranch,
        'log_entry_id': harvestEntryId,
        'species_key': 'custom.gone',
        'quantity': 1000000,
        'age_years': 1000,
        'age_class': 'yearling',
        'weight_lb': 5e-324,
        'weight_kind': 'hogDressed',
        'lactating': '1',
        'measurements':
            '{"points_left":1e999,"points_right":"eight","beard_in":10.5,'
            '"base_left_in":-2,"gross_score_in":null}',
      });
      for (final (id, readings) in [
        ('v1', '[[1e999,10]]'),
        ('v2', '[[-5,10]]'),
        ('v3', '[[10,20,30]]'),
        ('v4', '{"left":1}'),
        ('v5', '[[10,20],[30,"x"]]'),
        ('v6', '[]'),
        ('v7', '[[0,0]]'),
        ('v8', '[[12.5,99999999999999999999]]'),
      ]) {
        await insert('route_visibility', id, {
          'property_id': ranch,
          'map_feature_id': routeId,
          'effective_from': '2026-02-30',
          'readings': readings,
        });
      }
      await insert('property_species', 'p1', {
        'property_id': ranch,
        'species_key': 'custom.no-name',
        'species_group': 'reptile',
        'listed': '0',
      });

      final survey = (await c.entryService.surveys.surveyFor(entryId))!;
      expect(survey.method, 'cameraTrap');
      expect(survey.hasKnownMethod, isFalse);
      expect(survey.observedFrom, 'treeStand');
      expect(survey.knownObservedFrom, isNull);
      expect(survey.windDirection, 'NNE');
      expect(survey.knownWindDirection, isNull);
      expect(survey.startMinute, 1290);
      expect(survey.temperatureF, -200);
      expect((await c.entryService.surveys.getSurvey('s1'))?.id, 's1');

      final lines = await c.census.counts.linesFor('s1');
      expect(
        [for (final l in lines) (l.classKey, l.count)],
        [('yearling', 7), ('yearling', 1000000000)],
      );
      expect(lines.every((l) => !l.hasKnownClass), isTrue);
      expect(lines.map((l) => l.toCountLine().count), [7, 1000000000]);

      final harvest = (await c.entryService.harvests.recordFor(
        harvestEntryId,
      ))!;
      expect(harvest.speciesKey, 'custom.gone');
      expect(harvest.isCustomSpecies, isTrue);
      expect(harvest.knownAgeClass, isNull);
      expect(harvest.knownWeightKind, isNull);
      expect(harvest.lactating, isTrue);
      expect(harvest.ageYears, 1000);
      expect(harvest.measurements.readable, isTrue);
      expect(harvest.measurements['points_left'], isNull);
      expect(harvest.measurements['points_right'], isNull);
      expect(harvest.measurements['base_left_in'], -2);
      expect(harvest.measurements['beard_in'], 10.5);
      expect(harvest.measurements.stored.keys, [
        'points_left',
        'points_right',
        'beard_in',
        'base_left_in',
        'gross_score_in',
      ]);
      expect(harvest.measurements.unknownKeys, ['beard_in']);

      final measurements = {
        for (final m in await c.featureService.measurements.measurementsFor(
          routeId,
        ))
          m.id: m,
      };
      expect(measurements, hasLength(8));
      for (final id in ['v1', 'v2', 'v3', 'v4', 'v5', 'v6']) {
        expect(measurements[id]!.readings, isNull, reason: id);
        expect(measurements[id]!.toMeasurement().saysNothing, isTrue);
      }
      expect(measurements['v7']!.readings, [(left: 0, right: 0)]);
      // A whole number past 2^63 decodes as a double, still finite.
      expect(measurements['v8']!.readings?.single.right, 1e20);
      for (final m in measurements.values) {
        expect(m.effectiveFromText, '2026-02-30');
        expect(m.effectiveFrom, isNull);
        expect(m.unreadableDate, '2026-02-30');
        expect(m.toMeasurement().effectiveFrom, '2026-02-30');
      }

      final species = (await c.species.speciesFor(ranch)).single;
      expect(species.speciesKey, 'custom.no-name');
      expect(species.name, isNull);
      expect(species.speciesGroup, 'reptile');
      expect(species.listed, isFalse);
      expect(species.toPropertySpeciesChoice().group, 'reptile');

      final summaries = await c.entryService.surveys.getSummaries([
        entryId,
        harvestEntryId,
      ]);
      final count = summaries[entryId]! as SurveySummary;
      expect(count.method, 'cameraTrap');
      expect(count.totals.count('elk', 'yearling'), 1000000007);
      final taken = summaries[harvestEntryId]! as HarvestSummary;
      expect(taken.speciesKey, 'custom.gone');
      expect(taken.quantity, 1000000);
      expect(taken.weightLb, 5e-324);
    });
  });
}
