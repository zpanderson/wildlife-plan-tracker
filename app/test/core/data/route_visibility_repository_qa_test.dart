// QA for RouteVisibilityRepository (S07-4): its refusals beyond the
// criteria's examples (AC9, AC11), and the first row's id after a delete.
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

  const acres420 = MeasurementFields(visibleAcres: 420);

  group('QA S07-4 (round 2)', () {
    const nonFiniteReadings = <MeasurementFields>[
      MeasurementFields(
        readings: [(left: double.infinity, right: 10)],
        routeMiles: 2,
      ),
      MeasurementFields(
        readings: [(left: 10, right: double.nan)],
        routeMiles: 2,
      ),
    ];
    const nonFiniteNumbers = <MeasurementFields>[
      MeasurementFields(visibleAcres: double.nan),
      MeasurementFields(visibleAcres: double.infinity),
      MeasurementFields(visibleAcres: 420, routeMiles: double.nan),
      MeasurementFields(visibleAcres: 420, routeMiles: double.infinity),
    ];

    Future<void> expectRefused(
      List<MeasurementFields> bad, {
      required bool update,
    }) async {
      final saved = await repo.add(
        propertyId: ranch,
        featureId: route,
        fields: acres420,
      );
      for (final fields in bad) {
        final what =
            '${fields.readings} ${fields.visibleAcres} ${fields.routeMiles}';
        await expectLater(
          update
              ? repo.update(saved.id, opened: acres420, now: fields)
              : repo.add(propertyId: ranch, featureId: route, fields: fields),
          throwsRefused(WriteRefusalReason.invalid),
          reason: what,
        );
      }
      expect(await c.rawCount('route_visibility'), 1);
      final after = (await repo.getMeasurement(saved.id))!;
      expect(after.visibleAcres, 420);
      expect(after.readingsText, isNull);
      expect(after.routeMiles, isNull);
      expect(after.stamps.updatedAt, saved.stamps.updatedAt);
    }

    test('QA S07-4 AC11 (round 2): readings, acres or miles that are not '
        'finite numbers are refused as invalid on an add, writing nothing', () {
      return expectRefused([
        ...nonFiniteReadings,
        ...nonFiniteNumbers,
      ], update: false);
    });

    test('QA S07-4 AC11 (round 2): acres or miles that are not finite '
        'numbers are refused as invalid on an update, writing nothing', () {
      return expectRefused(nonFiniteNumbers, update: true);
    });

    test(
      'QA S07-4 AC11 (round 2, D07-2): readings that are not finite '
      'numbers are refused as invalid on an update, writing nothing',
      () {
        return expectRefused(nonFiniteReadings, update: true);
      },
      skip:
          'D07-2: MeasurementFields.changesFrom builds the readings JSON '
          '(jsonEncode) before RouteVisibilityRepository.update runs the '
          'rules, so it throws a JsonUnsupportedObjectError, not WriteRefused '
          'invalid',
    );

    test('QA S07-4 AC9 (round 2): after the first measurement is deleted, '
        'the next is a UUID v4 and the first stays deleted; another route '
        'still gets its own derived id', () async {
      final first = await repo.add(
        propertyId: ranch,
        featureId: route,
        fields: acres420,
      );
      expect(first.id, firstRouteVisibilityId(route));
      c.tick();
      await repo.softDelete(first.id);
      c.tick();
      final next = await repo.add(
        propertyId: ranch,
        featureId: route,
        fields: acres420,
      );
      expect(next.id, isUuidV4);
      expect((await repo.getMeasurement(first.id))!.isDeleted, isTrue);
      expect(
        [for (final m in await repo.measurementsFor(route)) m.id],
        [next.id],
      );
    });
  });
}
