// QA for RouteVisibilityRepository (S07-4): its refusals beyond the
// criteria's examples (AC9, AC11), the first row's id after a delete, and
// (round 3, D07-2) the changed columns found without encoding.
import 'dart:convert';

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

    test('QA S07-4 AC11 (round 2, D07-2): readings that are not finite '
        'numbers are refused as invalid on an update, writing nothing', () {
      return expectRefused(nonFiniteReadings, update: true);
    });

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
  group('QA S07-4 (round 3, D07-2)', () {
    test('QA S07-4 AC11 (round 3, D07-2): changedColumnsFrom names the '
        'readings exactly when their JSON differs, for -0.0, whole numbers '
        'as ints and as doubles, 1e20 and 1e21, 5e-324, the largest double, '
        '2^53 and 2^53 + 1, and lists of other lengths', () {
      const values = <num>[
        0,
        0.0,
        -0.0,
        5,
        5.0,
        60,
        60.0,
        1e20,
        1e21,
        1e-7,
        0.1 + 0.2,
        0.3,
        5e-324,
        double.maxFinite,
        9007199254740992,
        9007199254740992.0,
        9007199254740993,
        123456789012345678,
      ];
      final lists = <List<({num left, num right})>?>[
        null,
        [],
        for (final v in values) [(left: v, right: 1)],
        for (final v in values) [(left: 1, right: v)],
        [(left: 12, right: 34)],
        [(left: 1, right: 234)],
        [(left: 1, right: 2), (left: 3, right: 4)],
        [(left: 3, right: 4), (left: 1, right: 2)],
        [(left: 1, right: 2), (left: 3, right: 4), (left: 0, right: 0)],
      ];
      String? json(List<({num left, num right})>? readings) => readings == null
          ? null
          : jsonEncode([
              for (final r in readings) [r.left, r.right],
            ]);
      var pairs = 0;
      var differing = 0;
      for (final a in lists) {
        for (final b in lists) {
          final changed = MeasurementFields(readings: b)
              .changedColumnsFrom(MeasurementFields(readings: a));
          final jsonDiffers = json(a) != json(b);
          expect(
            changed.contains('readings'),
            jsonDiffers,
            reason: '${json(a)} -> ${json(b)}',
          );
          expect(
            changed,
            jsonDiffers
                ? {'visible_acres', 'readings', 'route_miles'}
                : isEmpty,
          );
          pairs++;
          if (jsonDiffers) differing++;
        }
      }
      // Some pairs differ only by an int and a double, or by the sign of
      // zero, and are told apart; equal JSON is never a change.
      expect(
        json([(left: -0.0, right: 1)]),
        isNot(json([(left: 0, right: 1)])),
      );
      expect(json([(left: 5.0, right: 1)]), isNot(json([(left: 5, right: 1)])));
      expect(pairs, lists.length * lists.length);
      expect(differing, lessThan(pairs));
    });

    test('QA S07-4 AC11 (round 3, D07-2): an update whose form opened and '
        'stays with the same infinite reading writes nothing and throws '
        'nothing; with the acres changed too, it is refused as invalid, '
        'writing nothing', () async {
      final saved = await repo.add(
        propertyId: ranch,
        featureId: route,
        fields: acres420,
      );
      const opened = MeasurementFields(
        visibleAcres: 420,
        readings: [(left: double.infinity, right: 10)],
      );
      c.tick();
      final same = await repo.update(saved.id, opened: opened, now: opened);
      expect(same.stamps.updatedAt, saved.stamps.updatedAt);
      await expectLater(
        repo.update(
          saved.id,
          opened: opened,
          now: const MeasurementFields(
            visibleAcres: 380,
            readings: [(left: double.infinity, right: 10)],
          ),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      final after = (await repo.getMeasurement(saved.id))!;
      expect(after.visibleAcres, 420);
      expect(after.readingsText, isNull);
      expect(after.stamps.updatedAt, saved.stamps.updatedAt);
    });
  });
}
