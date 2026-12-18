// QA for RouteVisibilityRepository (S07-4): its refusals beyond the
// criteria's examples (AC9, AC11), the first row's id after a delete, and
// (round 3, D07-2) the changed columns found without encoding. Round 5
// (S07-20): a stored date that isn't a real date against another writer's
// change while the editor was open (D41), and the first measurement's
// derived id kept when its date is replaced.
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

  group('QA S07-20 (round 5): a stored date that isn\'t a real date', () {
    const odd = '2026-02-30';

    /// Measurement [row]'s `effective_from` set to [text] by SQL, as another
    /// version's data might hold it; then read as an editor opens it.
    Future<MeasurementFields> setDate(String id, String text) async {
      await c.db.customStatement(
        'UPDATE route_visibility SET effective_from = ? WHERE id = ?',
        [text, id],
      );
      c.tick();
      return MeasurementFields.opened((await repo.getMeasurement(id))!);
    }

    test('QA S07-20 AC1 (round 5): "From the beginning" saved while another '
        'writer changed the acres keeps their acres and writes only the date '
        '(D41)', () async {
      final row = await repo.add(
        propertyId: ranch,
        featureId: route,
        fields: const MeasurementFields(visibleAcres: 400, routeMiles: 7.4),
      );
      final opened = await setDate(row.id, odd);
      // Another writer changes the acres while the editor is open.
      await repo.update(
        row.id,
        opened: opened,
        now: MeasurementFields(
          unreadableDate: odd,
          visibleAcres: 450,
          routeMiles: 7.4,
        ),
      );
      c.tick();
      final saved = await repo.update(
        row.id,
        opened: opened,
        now: const MeasurementFields(visibleAcres: 400, routeMiles: 7.4),
      );
      expect(saved.effectiveFromText, isNull);
      expect(saved.visibleAcres, 450);
      expect(saved.routeMiles, 7.4);
      // The first measurement keeps the id derived from its route's.
      expect(saved.id, firstRouteVisibilityId(route));
      expect(
        (await c.history(
          'route_visibility',
          row.id,
        )).where((h) => h.startsWith('effective_from')),
        ['effective_from: "$odd" -> null'],
      );
    });

    test('QA S07-20 AC3 (round 5): a kept unreadable date never overwrites '
        'a date another writer set meanwhile: a Save of the notes leaves '
        'their Mar 1', () async {
      final row = await repo.add(
        propertyId: ranch,
        featureId: route,
        fields: MeasurementFields(
          effectiveFrom: DateTime.utc(2026, 2, 1),
          visibleAcres: 400,
        ),
      );
      final opened = await setDate(row.id, odd);
      await setDate(row.id, '2026-03-01');
      final saved = await repo.update(
        row.id,
        opened: opened,
        now: const MeasurementFields(
          unreadableDate: odd,
          visibleAcres: 400,
          notes: 'Checked',
        ),
      );
      expect(saved.effectiveFromText, '2026-03-01');
      expect(saved.notes, 'Checked');
    });

    test('QA S07-20 AC4 (round 5): an unreadable date in the future\'s shape '
        "('2099-02-30') is kept without a date error, and a real future date "
        'is still refused', () async {
      final row = await repo.add(
        propertyId: ranch,
        featureId: route,
        fields: MeasurementFields(
          effectiveFrom: DateTime.utc(2026, 2, 1),
          visibleAcres: 400,
        ),
      );
      final opened = await setDate(row.id, '2099-02-30');
      final kept = await repo.update(
        row.id,
        opened: opened,
        now: const MeasurementFields(
          unreadableDate: '2099-02-30',
          visibleAcres: 410,
        ),
      );
      expect((kept.effectiveFromText, kept.visibleAcres), ('2099-02-30', 410));
      final reopened = MeasurementFields.opened(kept);
      await expectLater(
        repo.update(
          row.id,
          opened: reopened,
          now: MeasurementFields(
            effectiveFrom: DateTime.utc(2099, 3, 1),
            visibleAcres: 410,
          ),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(
        (await repo.getMeasurement(row.id))!.effectiveFromText,
        '2099-02-30',
      );
    });
  });
}
