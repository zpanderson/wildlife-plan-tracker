// S07-4 AC9, AC11, AC12: a route's visible acres by date (D61): the ids,
// add, update (D41), soft delete, the refusals and the history. S07-20: a
// stored date that isn't a real date, kept or replaced.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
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
  group('S07-20: a stored date that isn\'t a real date', () {
    const odd = '2026-02-30';

    /// A measurement of 400 acres from Feb 1, 2026, its date then set to
    /// [odd] as another version's data might hold it; as an editor opens
    /// it.
    Future<(RouteVisibilityInfo, MeasurementFields)> oddRow() async {
      final row = await repo.add(
        propertyId: ranch,
        featureId: route,
        fields: MeasurementFields(
          effectiveFrom: DateTime.utc(2026, 2, 1),
          visibleAcres: 400,
          routeMiles: 7.4,
          notes: 'Measured',
        ),
      );
      await c.db.customStatement(
        "UPDATE route_visibility SET effective_from = '$odd' WHERE id = ?",
        [row.id],
      );
      c.tick();
      final stored = (await repo.getMeasurement(row.id))!;
      expect(stored.effectiveFromText, odd);
      return (stored, MeasurementFields.opened(stored));
    }

    /// [opened] with the date given (none: from the beginning), the rest
    /// as it was.
    MeasurementFields withDate(
      MeasurementFields opened, {
      DateTime? effectiveFrom,
      String? unreadableDate,
    }) => MeasurementFields(
      effectiveFrom: effectiveFrom,
      unreadableDate: unreadableDate,
      visibleAcres: opened.visibleAcres,
      readings: opened.readings,
      routeMiles: opened.routeMiles,
      notes: opened.notes,
    );

    test('S07-20 AC1: "From the beginning" for it writes effective_from '
        'NULL in one update, and changes records the date\'s change from '
        "'2026-02-30' to none (LOG-9)", () async {
      final (row, opened) = await oddRow();
      final now = withDate(opened);
      expect(now.changedColumnsFrom(opened), {'effective_from'});
      final saved = await repo.update(row.id, opened: opened, now: now);
      expect(saved.effectiveFromText, isNull);
      expect(saved.visibleAcres, 400);
      expect(saved.routeMiles, 7.4);
      expect(saved.notes, 'Measured');
      expect(saved.stamps.updatedAt, isNot(row.stamps.updatedAt));
      expect((await repo.getMeasurement(row.id))!.effectiveFromText, isNull);
      expect(await c.history('route_visibility', row.id), [
        'effective_from: "$odd" -> null',
      ]);
    });

    test(
      'S07-20 AC2 (unit): a real date for it is written as that date',
      () async {
        final (row, opened) = await oddRow();
        final saved = await repo.update(
          row.id,
          opened: opened,
          now: withDate(opened, effectiveFrom: DateTime.utc(2026, 9, 1)),
        );
        expect(saved.effectiveFromText, '2026-09-01');
        expect(await c.history('route_visibility', row.id), [
          'effective_from: "$odd" -> "2026-09-01"',
        ]);
      },
    );

    test('S07-20 AC3: a change to only its acres, miles or notes leaves '
        "'2026-02-30' unwritten and raises no date error", () async {
      final (row, opened) = await oddRow();
      for (final now in [
        MeasurementFields(
          unreadableDate: odd,
          visibleAcres: 410,
          routeMiles: opened.routeMiles,
          notes: opened.notes,
        ),
        MeasurementFields(
          unreadableDate: odd,
          visibleAcres: 410,
          routeMiles: 8,
          notes: opened.notes,
        ),
        MeasurementFields(
          unreadableDate: odd,
          visibleAcres: 410,
          routeMiles: 8,
          notes: 'Checked again',
        ),
      ]) {
        final before = (await repo.getMeasurement(row.id))!;
        final last = MeasurementFields.opened(before);
        expect(now.changedColumnsFrom(last), isNot(contains('effective_from')));
        expect(now.changesFrom(last).effectiveFrom.present, isFalse);
        c.tick();
        final saved = await repo.update(row.id, opened: last, now: now);
        expect(saved.effectiveFromText, odd);
      }
      final kept = (await repo.getMeasurement(row.id))!;
      expect(
        (kept.effectiveFromText, kept.visibleAcres, kept.routeMiles),
        (odd, 410, 8),
      );
      expect(kept.notes, 'Checked again');
      expect(
        (await c.history(
          'route_visibility',
          row.id,
        )).where((h) => h.startsWith('effective_from')),
        isEmpty,
      );
      // Unchanged, nothing at all is written.
      final same = MeasurementFields.opened(kept);
      final unchanged = await repo.update(row.id, opened: same, now: same);
      expect(unchanged.stamps.updatedAt, kept.stamps.updatedAt);
    });

    test('S07-20 AC4: it tells apart from the beginning, a real date and a '
        'stored text that isn\'t a real date, compared text against text', () {
      final real = DateTime.utc(2026, 9, 1);
      const forms = <MeasurementFields>[
        MeasurementFields(visibleAcres: 400),
        MeasurementFields(unreadableDate: odd, visibleAcres: 400),
        MeasurementFields(unreadableDate: '2026-13-01', visibleAcres: 400),
      ];
      final all = [
        ...forms,
        MeasurementFields(effectiveFrom: real, visibleAcres: 400),
        MeasurementFields(
          effectiveFrom: DateTime.utc(2026, 2, 28),
          visibleAcres: 400,
        ),
      ];
      String? text(MeasurementFields f) =>
          f.unreadableDate ??
          switch (f.effectiveFrom) {
            final d? => d.toIso8601String().substring(0, 10),
            null => null,
          };
      for (final opened in all) {
        for (final now in all) {
          final columns = now.changedColumnsFrom(opened);
          expect(
            columns.contains('effective_from'),
            text(now) != text(opened),
            reason: '${text(opened)} -> ${text(now)}',
          );
          // D07-2: the columns checked are the ones written.
          expect(
            columns,
            now.changesFrom(opened).toColumns(false).keys.toSet(),
            reason: '${text(opened)} -> ${text(now)}',
          );
        }
      }
      // Each of the three as opened from a row.
      MeasurementFields fromRow(String? stored) => MeasurementFields.opened(
        RouteVisibilityInfo(
          stamps: CensusRowStamps(
            id: 'm',
            createdAt: DateTime.utc(2026, 9, 1),
            createdBy: 'local:test-user',
            updatedAt: DateTime.utc(2026, 9, 1),
            updatedBy: 'local:test-user',
          ),
          propertyId: 'p',
          mapFeatureId: 'f',
          effectiveFromText: stored,
          visibleAcres: 400,
        ),
      );
      final beginning = fromRow(null);
      final dated = fromRow('2026-09-01');
      final unreadable = fromRow(odd);
      expect((beginning.effectiveFrom, beginning.unreadableDate), (null, null));
      expect((dated.effectiveFrom, dated.unreadableDate), (real, null));
      expect(
        (unreadable.effectiveFrom, unreadable.unreadableDate),
        (null, odd),
      );
      expect(unreadable.changedColumnsFrom(beginning), {'effective_from'});
      expect(beginning.changedColumnsFrom(unreadable), {'effective_from'});
      expect(unreadable.changedColumnsFrom(unreadable), isEmpty);
      expect(unreadable.errors(DateTime.utc(2026, 9, 1)).keys, [
        'effective_from',
      ]);
    });

    test('S07-20 AC4: neither add nor update writes a text that isn\'t a '
        'real date: the Save is refused invalid, writing nothing', () async {
      await expectLater(
        repo.add(
          propertyId: ranch,
          featureId: route,
          fields: const MeasurementFields(
            unreadableDate: odd,
            visibleAcres: 400,
          ),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await c.rawCount('route_visibility'), 0);

      final row = await repo.add(
        propertyId: ranch,
        featureId: route,
        fields: const MeasurementFields(visibleAcres: 420),
      );
      final opened = MeasurementFields.opened(row);
      c.tick();
      for (final now in [
        const MeasurementFields(unreadableDate: odd, visibleAcres: 420),
        const MeasurementFields(unreadableDate: odd, visibleAcres: 380),
      ]) {
        await expectLater(
          repo.update(row.id, opened: opened, now: now),
          throwsRefused(WriteRefusalReason.invalid),
        );
      }
      // From another unreadable text, the change is refused too.
      final (oddOne, oddOpened) = await oddRow();
      await expectLater(
        repo.update(
          oddOne.id,
          opened: oddOpened,
          now: withDate(oddOpened, unreadableDate: '2026-02-31'),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      final kept = (await repo.getMeasurement(row.id))!;
      expect((kept.effectiveFromText, kept.visibleAcres), (null, 420));
      expect(kept.stamps.updatedAt, row.stamps.updatedAt);
      expect((await repo.getMeasurement(oddOne.id))!.effectiveFromText, odd);
      expect(await c.history('route_visibility', row.id), isEmpty);
    });
  });
}
