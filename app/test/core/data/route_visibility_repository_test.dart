// S07-4 AC9, AC11, AC12: a route's visible acres by date (D61): the ids,
// add, update (D41), soft delete, the refusals and the history.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/write_refusal_matchers.dart';
import 'data_test_helpers.dart' show isUuidV4;

void main() {
  late CensusData c;
  late RouteVisibilityRepository repo;
  late String ranch;
  late String route;

  setUp(() async {
    c = CensusData();
    repo = c.featureService.measurements;
    ranch = await c.property();
    route = await c.route(ranch);
  });
  tearDown(() => c.close());

  const acres420 = MeasurementFields(visibleAcres: 420, notes: 'Measured');

  test('S07-4 AC9: a route\'s first measurement gets the id derived from the feature\'s, later ones a UUID v4', () async {
    final first = await repo.add(
      propertyId: ranch,
      featureId: route,
      fields: acres420,
    );
    expect(first.id, firstRouteVisibilityId(route));
    expect(first.propertyId, ranch);
    expect(first.mapFeatureId, route);
    expect(first.visibleAcres, 420);
    final later = await repo.add(
      propertyId: ranch,
      featureId: route,
      fields: MeasurementFields(
        effectiveFrom: DateTime.utc(2026, 8, 1),
        readings: const [(left: 60, right: 40), (left: 80, right: 20)],
        routeMiles: 7.7,
      ),
    );
    expect(later.id, isUuidV4);
    expect(later.effectiveFromText, '2026-08-01');
    expect(later.readingsText, '[[60,40],[80,20]]');
    expect(later.readings, [(left: 60, right: 40), (left: 80, right: 20)]);
    expect(later.routeMiles, 7.7);
    final other = await c.route(ranch, 'South Loop');
    expect(
      (await repo.add(
        propertyId: ranch,
        featureId: other,
        fields: acres420,
      )).id,
      firstRouteVisibilityId(other),
    );
  });

  test('S07-4 AC9: an update writes only what changed (D41): a field another writer changed survives, and the acres, readings and miles merge whole', () async {
    final row = await repo.add(
      propertyId: ranch,
      featureId: route,
      fields: acres420,
    );
    // Another writer changes the notes.
    await repo.update(
      row.id,
      opened: acres420,
      now: const MeasurementFields(visibleAcres: 420, notes: 'Phone 2'),
    );
    c.tick();
    final saved = await repo.update(
      row.id,
      opened: acres420,
      now: const MeasurementFields(
        readings: [(left: 50, right: 50)],
        routeMiles: 3.5,
        notes: 'Measured',
      ),
    );
    expect(saved.notes, 'Phone 2');
    expect(saved.visibleAcres, isNull);
    expect(saved.readingsText, '[[50,50]]');
    expect(saved.routeMiles, 3.5);
  });

  test(
    'S07-4 AC9: a measurement is soft-deleted; deleting it again is gone',
    () async {
      final row = await repo.add(
        propertyId: ranch,
        featureId: route,
        fields: acres420,
      );
      c.tick();
      await repo.softDelete(row.id);
      expect((await repo.getMeasurement(row.id))!.stamps.deletedAt, isNotNull);
      expect(await repo.measurementsFor(route), isEmpty);
      await expectLater(
        repo.softDelete(row.id),
        throwsRefused(WriteRefusalReason.gone),
      );
      await expectLater(
        repo.update(row.id, opened: acres420, now: const MeasurementFields()),
        throwsRefused(WriteRefusalReason.gone),
      );
    },
  );

  test('S07-4 AC9: a feature that isn\'t a line of the same property is refused (invalid); a deleted route is gone; nothing is written', () async {
    final feeder = await c.feeder(ranch);
    final other = await c.property('Other Ranch');
    final elsewhere = await c.route(other);
    final deleted = await c.route(ranch, 'Old Loop');
    await c.featureService.softDelete(deleted);
    await expectLater(
      repo.add(propertyId: ranch, featureId: feeder, fields: acres420),
      throwsRefused(WriteRefusalReason.invalid),
    );
    await expectLater(
      repo.add(propertyId: ranch, featureId: elsewhere, fields: acres420),
      throwsRefused(WriteRefusalReason.invalid),
    );
    await expectLater(
      repo.add(propertyId: ranch, featureId: deleted, fields: acres420),
      throwsRefused(WriteRefusalReason.gone),
    );
    expect(await c.rawCount('route_visibility'), 0);
  });

  test('S07-4 AC11: a measurement out of shape is refused (invalid), writing nothing: acres, miles, readings, a future date, notes', () async {
    for (final fields in [
      const MeasurementFields(visibleAcres: 0),
      const MeasurementFields(visibleAcres: 1000000),
      const MeasurementFields(visibleAcres: 10.125),
      const MeasurementFields(routeMiles: 0),
      const MeasurementFields(routeMiles: 999.5),
      const MeasurementFields(readings: [(left: 1000, right: 0)]),
      const MeasurementFields(readings: [(left: 12.5, right: 0)]),
      MeasurementFields(effectiveFrom: DateTime.utc(2026, 9, 2)),
      MeasurementFields(notes: 'x' * 2001),
    ]) {
      await expectLater(
        repo.add(propertyId: ranch, featureId: route, fields: fields),
        throwsRefused(WriteRefusalReason.invalid),
      );
    }
    expect(await c.rawCount('route_visibility'), 0);
    final row = await repo.add(
      propertyId: ranch,
      featureId: route,
      fields: MeasurementFields(
        effectiveFrom: DateTime.utc(2026, 9, 1),
        visibleAcres: 999999,
        routeMiles: 999,
        readings: const [(left: 999, right: 0)],
      ),
    );
    await expectLater(
      repo.update(
        row.id,
        opened: const MeasurementFields(),
        now: const MeasurementFields(visibleAcres: -1),
      ),
      throwsRefused(WriteRefusalReason.invalid),
    );
    expect((await repo.getMeasurement(row.id))!.visibleAcres, 999999);
  });

  test('S07-4 AC12: a measurement\'s date and values are kept in changes; its notes are not', () async {
    final row = await repo.add(
      propertyId: ranch,
      featureId: route,
      fields: acres420,
    );
    c.tick();
    await repo.update(
      row.id,
      opened: acres420,
      now: MeasurementFields(
        effectiveFrom: DateTime.utc(2026, 7, 1),
        visibleAcres: 380,
        notes: 'Measured again',
      ),
    );
    c.tick();
    await repo.softDelete(row.id);
    final history = await c.history('route_visibility', row.id);
    expect(history, [
      'effective_from: null -> "2026-07-01"',
      'visible_acres: 420.0 -> 380.0',
    ]);
  });

  test('S07-4 AC11 (D07-2): the columns an update checks are the ones it '
      'writes, found without encoding the readings', () {
    final forms = <MeasurementFields>[
      const MeasurementFields(),
      acres420,
      const MeasurementFields(visibleAcres: 420, notes: 'Measured again'),
      MeasurementFields(effectiveFrom: DateTime.utc(2026, 7, 1)),
      const MeasurementFields(readings: [(left: 60, right: 40)]),
      const MeasurementFields(readings: [(left: 60.0, right: 40)]),
      const MeasurementFields(readings: [(left: 6, right: 40)]),
      const MeasurementFields(readings: [(left: 60, right: 40)], routeMiles: 2),
      const MeasurementFields(readings: []),
    ];
    for (final opened in forms) {
      for (final now in forms) {
        expect(
          now.changedColumnsFrom(opened),
          now.changesFrom(opened).toColumns(false).keys.toSet(),
          reason: '$opened -> $now',
        );
      }
    }
    const infinite = MeasurementFields(
      readings: [(left: double.infinity, right: 10)],
    );
    expect(infinite.changedColumnsFrom(infinite), isEmpty);
    expect(infinite.changedColumnsFrom(acres420), {
      'visible_acres',
      'readings',
      'route_miles',
      'notes',
    });
  });
}
