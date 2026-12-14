// QA for FeatureService's delete and restore (S07-4 AC8, D3, D38): a
// route's measurements go and come back with it, and only those.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';

import '../../support/census_helpers.dart';

void main() {
  late CensusData c;
  late String ranch;
  late String route;

  setUp(() async {
    c = CensusData();
    ranch = await c.property();
    route = await c.route(ranch);
  });
  tearDown(() => c.close());

  group('QA S07-4 (round 2)', () {
    test('QA S07-4 AC8 (round 2): a measurement deleted before the route '
        'stays deleted when the route is restored; a second restore and a '
        'restore of an older delete bring nothing back', () async {
      final repo = c.featureService.measurements;
      final kept = await repo.add(
        propertyId: ranch,
        featureId: route,
        fields: const MeasurementFields(visibleAcres: 420),
      );
      c.tick();
      final gone = await repo.add(
        propertyId: ranch,
        featureId: route,
        fields: MeasurementFields(
          effectiveFrom: DateTime.utc(2026, 8, 1),
          visibleAcres: 380,
        ),
      );
      c.tick();
      await repo.softDelete(gone.id);
      final goneAt = (await repo.getMeasurement(gone.id))!.stamps.deletedAt;
      c.tick();
      final first = (await c.featureService.softDelete(route))!;
      expect((await repo.getMeasurement(kept.id))!.stamps.deletedAt, first);
      expect((await repo.getMeasurement(gone.id))!.stamps.deletedAt, goneAt);

      c.tick();
      expect(await c.featureService.restore(route, first), isTrue);
      expect(
        [for (final m in await repo.measurementsFor(route)) m.id],
        [kept.id],
      );
      expect((await repo.getMeasurement(gone.id))!.stamps.deletedAt, goneAt);
      expect(await c.featureService.restore(route, first), isFalse);

      c.tick();
      final second = (await c.featureService.softDelete(route))!;
      c.tick();
      expect(await c.featureService.restore(route, first), isFalse);
      expect(await repo.measurementsFor(route), isEmpty);
      expect(await c.featureService.restore(route, second), isTrue);
      expect(
        [for (final m in await repo.measurementsFor(route)) m.id],
        [kept.id],
      );
    });
  });
}
