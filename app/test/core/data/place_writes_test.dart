// S05-9: changing a place, the writes (`core/data/place_writes.dart`;
// `MapFeatureRepository.places`, `PropertyRepository.boundaryPlaces`). One
// function per change, each in one transaction (AC1); refused with
// `WriteRefused` when the dates shown changed (AC2, D40), the feature,
// property or place is gone (AC3), or a validation fails (AC4, D11); the
// derived column, the stamps and `changes` afterward (AC5, M10); and, over
// seeded histories stored in the database, each change alters exactly the
// days S05-13's `changedDates` names (AC6). S05-25 (2026-12-06): the
// writes refuse what no screen offers ("Fix position" on a row with no
// readable shape, AC2; "Change date" on a replaced row, AC3), and "Add to
// the 2023 map?" follows the library's order (AC4). S05-8 (2026-12-06): the
// boundary's writes keep the plain case from the day it was first drawn
// (AC9), and today's boundary stays the one its readers read (AC6). S05-8
// AC10 (2026-12-07, D05-7 and D05-8): with no live row, a boundary drawn
// is the first row, from the beginning.
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' show OrderingTerm, Value, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/place_writes.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart'
    show readBoundary;
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/placement_helpers.dart';
import '../../support/test_dates.dart';
import '../../support/write_refusal_matchers.dart';
import 'data_test_helpers.dart';

/// The clock's time: Dec 5, 2026 at 15:00 local time, so today is Dec 5,
/// 2026 in every zone. Changed on 2026-12-07 by S05-28 AC2 (QA
/// observation 41, and the S05-8 AC9 and AC10 tests a Sydney run found,
/// S05-28 AC3): it was 15:00 UTC, which is Dec 6 east of UTC+9. In UTC it
/// is the same moment.
final _now = localMoment(2026, 12, 5);
final _today = day(2026, 12, 5);
const _y2023 = MapShown.year(2023);

/// A row to seed: [id] from [from] (null: the beginning) with [shape]
/// (null: "not there"), created [order] minutes into 2020.
typedef _Row = ({String id, DateTime? from, Geometry? shape, int order});

_Row _row(String id, DateTime? from, Geometry? shape, {int order = 0}) =>
    (id: id, from: from, shape: shape, order: order);

/// A failing sink: the [n]th change reported throws, so the write's
/// transaction rolls back.
class _FailOnChange implements ChangeSink {
  _FailOnChange(this.n);

  final int n;
  var seen = 0;

  @override
  Future<void> rowChanged(RowChange change) async {
    if (++seen == n) throw StateError('change $n fails');
  }
}

/// A `changes` value as stored (JSON text), read back.
Object? _value(String? text) => text == null ? null : jsonDecode(text);

/// Thrown to undo a change made inside a test's own transaction.
class _Undo implements Exception {
  const _Undo();
}

void main() {
  late TestData data;
  late MapFeatureRepository features;
  late PlaceWrites places;
  late BoundaryPlaceWrites boundary;
  late String propertyId;

  setUp(() async {
    data = TestData();
    data.stamps.now = DateTime.utc(2009, 1, 1, 12);
    features = MapFeatureRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    );
    places = features.places;
    boundary = data.properties.boundaryPlaces;
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  MapFeatureType typeOf(GeometryKind kind) => switch (kind) {
    GeometryKind.point => MapFeatureType.feeder,
    GeometryKind.line => MapFeatureType.otherLine,
    GeometryKind.area => MapFeatureType.otherArea,
  };

  /// A feature added on Jan 1, 2009 whose live placements are [rows] (its
  /// first placement made by the add is deleted), [prefix] before each id;
  /// the clock is then [now].
  Future<String> seedFeature(
    List<_Row> rows, {
    String prefix = '',
    DateTime? now,
    String? property,
  }) async {
    data.stamps.now = DateTime.utc(2009, 1, 1, 12);
    final shape = rows.map((r) => r.shape).nonNulls.first;
    final added = await features.add(
      property ?? propertyId,
      MapFeatureFields(
        type: typeOf(shape.kind),
        name: 'Feeder 4',
        geometry: toGeoJson(shape),
      ),
    );
    await data.writer.softDelete(
      data.db.mapFeaturePlacements,
      firstPlacementId(added.id),
      data.stamps.stamp,
    );
    for (final row in rows) {
      data.stamps.now = written(row.order);
      await data.writer.insert(
        data.db.mapFeaturePlacements,
        MapFeaturePlacementsCompanion(
          id: Value('$prefix${row.id}'),
          propertyId: Value(property ?? propertyId),
          mapFeatureId: Value(added.id),
          effectiveFrom: Value(
            row.from == null ? null : workDateText(row.from!),
          ),
          geometry: Value(row.shape == null ? null : toGeoJson(row.shape!)),
        ),
        data.stamps.stamp,
      );
    }
    await features.deriveGeometry(added.id);
    data.stamps.now = now ?? _now;
    return added.id;
  }

  /// Property [id]'s boundary rows are [rows], [prefix] before each id.
  Future<void> seedBoundary(
    String id,
    List<_Row> rows, {
    String prefix = '',
    DateTime? now,
  }) async {
    for (final row in rows) {
      data.stamps.now = written(row.order);
      await data.writer.insert(
        data.db.propertyBoundaries,
        PropertyBoundariesCompanion(
          id: Value('$prefix${row.id}'),
          propertyId: Value(id),
          effectiveFrom: Value(
            row.from == null ? null : workDateText(row.from!),
          ),
          boundary: Value(row.shape == null ? null : toGeoJson(row.shape!)),
        ),
        data.stamps.stamp,
      );
    }
    await data.properties.deriveBoundary(id);
    data.stamps.now = now ?? _now;
  }

  Future<PlaceHistory> featureHistory(String id) async =>
      PlaceHistory((await features.getFeature(id))!.placements);

  Future<PlaceHistory> boundaryHistory(String id) async =>
      PlaceHistory(await data.properties.getBoundaryRows(id));

  Future<String> rawGeometry(String id) async =>
      (await data.db
              .customSelect(
                'SELECT geometry FROM map_features WHERE id = ?',
                variables: [Variable<String>(id)],
              )
              .getSingle())
          .read<String>('geometry');

  /// Every row of the tables a change could write, deleted ones included.
  Future<List<Object>> snapshot() async => [
    ...await (data.db.select(
      data.db.mapFeaturePlacements,
    )..orderBy([(p) => OrderingTerm.asc(p.id)])).get(),
    ...await (data.db.select(
      data.db.propertyBoundaries,
    )..orderBy([(p) => OrderingTerm.asc(p.id)])).get(),
    ...await (data.db.select(
      data.db.mapFeatures,
    )..orderBy([(p) => OrderingTerm.asc(p.id)])).get(),
    // A property's own fields aren't written here; its derived boundary,
    // stamp and deletion are compared.
    for (final p in await (data.db.select(
      data.db.properties,
    )..orderBy([(p) => OrderingTerm.asc(p.id)])).get())
      (p.id, p.boundary, p.updatedAt, p.deletedAt),
    ...await data.db.select(data.db.changes).get(),
  ];

  /// The stored rows of feature [id]: `id from shape-or-dash`.
  Future<List<String>> stored(String id) async => [
    for (final row in (await featureHistory(id)).rows)
      '${row.id} ${row.effectiveFrom == null ? '-' : workDateText(row.effectiveFrom!)} '
          '${row.isNotThere ? 'gone' : (row.geometry as PointGeometry).point}',
  ];

  /// Two places: "first" from Jun 14, 2022 and "moved" from Mar 3, 2024.
  Future<String> twoPlaces() => seedFeature([
    _row('first', day(2022, 6, 14), spot(1), order: 1),
    _row('moved', day(2024, 3, 3), spot(2), order: 2),
  ]);

  group('S05-9 AC1: one function per change, each in one transaction', () {
    test('S05-9 AC1: "Fix position" changes the place\'s shape, every day '
        'of it, and nothing else', () async {
      final id = await twoPlaces();
      final h = await featureHistory(id);
      final after = await places.fix(
        id,
        ShownDates.of(h.inYear(2023)!),
        spot(9),
      );
      expect(await stored(id), [
        'first 2022-06-14 ${spot(9).point}',
        'moved 2024-03-03 ${spot(2).point}',
      ]);
      expect(after, (await features.getFeature(id))!.placements);
    });

    test('S05-9 AC1: "It moved": a new row (a UUID v4) from the date with '
        'the shape', () async {
      final id = await twoPlaces();
      final h = await featureHistory(id);
      await places.moved(
        id,
        ShownDates.of(h.today!),
        date: day(2025, 5, 1),
        shape: spot(9),
      );
      final rows = (await featureHistory(id)).rows;
      expect(rows, hasLength(3));
      expect(rows.last.id, isUuidV4);
      expect(rows.last.effectiveFrom, day(2025, 5, 1));
      expect(rows.last.geometry, spot(9));
      expect(rows.last.createdAt, data.stamps.stamp.at);
    });

    test('S05-9 AC1: "It moved later" (a past year): a new row takes the '
        'place\'s date, and the place takes the move\'s date', () async {
      final id = await twoPlaces();
      final h = await featureHistory(id);
      await places.movedLater(
        id,
        ShownDates.of(h.inYear(2023)!),
        date: day(2024),
        shape: spot(9),
        view: _y2023,
      );
      final rows = await stored(id);
      expect(rows, hasLength(3));
      expect(rows[0], endsWith(' 2022-06-14 ${spot(9).point}'));
      expect(rows.skip(1), [
        'first 2024-01-01 ${spot(1).point}',
        'moved 2024-03-03 ${spot(2).point}',
      ]);
    });

    test('S05-9 AC1: "Add an earlier place" (S05-6, no view): the same '
        'write, on any place, after its first day', () async {
      final id = await twoPlaces();
      final h = await featureHistory(id);
      await places.movedLater(
        id,
        ShownDates.of(h.today!),
        date: day(2025, 2, 1),
        shape: spot(9),
      );
      final rows = await stored(id);
      expect(rows[1], endsWith(' 2024-03-03 ${spot(9).point}'));
      expect(rows[2], 'moved 2025-02-01 ${spot(2).point}');
    });

    test('S05-9 AC1: set a place\'s date: "It wasn\'t there yet" (a past '
        'year), "On the property since" and "Change date" (any day up to '
        'today, or from the beginning)', () async {
      final id = await twoPlaces();
      var h = await featureHistory(id);
      await places.setDate(
        id,
        ShownDates.of(h.inYear(2023)!),
        day(2024),
        view: _y2023,
      );
      expect((await stored(id)).first, 'first 2024-01-01 ${spot(1).point}');
      h = await featureHistory(id);
      await places.setDate(id, ShownDates.of(h.placeWithId('first')!), null);
      expect((await stored(id)).first, 'first - ${spot(1).point}');
      h = await featureHistory(id);
      await places.setDate(id, ShownDates.of(h.today!), day(2026, 12, 5));
      expect((await stored(id)).last, 'moved 2026-12-05 ${spot(2).point}');
    });

    test('S05-9 AC1: "No longer there" adds a "not there" row; "It\'s '
        'back" adds a row with the shape the place had; "Remove this '
        'change" soft-deletes that row alone', () async {
      final id = await twoPlaces();
      var h = await featureHistory(id);
      await places.notThereFrom(
        id,
        ShownDates.of(h.today!),
        date: day(2026, 6, 2),
        view: MapShown.today,
      );
      final down = (await featureHistory(id)).rows.last;
      expect(down.effectiveFrom, day(2026, 6, 2));
      expect(down.isNotThere, isTrue);
      h = await featureHistory(id);
      await places.back(
        id,
        ShownDates.of(h.inYear(2026)!),
        date: day(2026, 11, 1),
      );
      final back = (await featureHistory(id)).rows.last;
      expect(back.effectiveFrom, day(2026, 11, 1));
      expect(back.shapeText, toGeoJson(spot(2)));
      h = await featureHistory(id);
      await places.remove(id, ShownDates.of(h.placeWithId(down.id)!));
      expect(
        [for (final row in (await featureHistory(id)).rows) row.id],
        ['first', 'moved', back.id],
      );
      final removed = await (data.db.select(
        data.db.mapFeaturePlacements,
      )..where((p) => p.id.equals(down.id))).getSingle();
      expect(removed.deletedAt, data.stamps.stamp.at);
    });

    test('S05-9 AC1: a change is one transaction: when its second write '
        'fails, nothing is stored', () async {
      final id = await twoPlaces();
      final h = await featureHistory(id);
      final before = await snapshot();
      final failing = MapFeatureRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: _FailOnChange(2),
      );
      await expectLater(
        failing.places.movedLater(
          id,
          ShownDates.of(h.inYear(2023)!),
          date: day(2024),
          shape: spot(9),
          view: _y2023,
        ),
        throwsStateError,
      );
      expect(await snapshot(), before);
    });

    test('S05-9 AC1: the boundary\'s rows take the same changes, and "Add '
        'to the 2023 map?" adds a row from the date the box named', () async {
      await seedBoundary(propertyId, [
        _row('b1', day(2022, 6, 14), outline(1), order: 1),
        _row('b2', day(2024, 3, 3), outline(2), order: 2),
      ]);
      Future<List<String>> rows() async => [
        for (final row in (await boundaryHistory(propertyId)).rows)
          '${row.id.length == 2 ? row.id : 'new'} '
              '${row.effectiveFrom == null ? '-' : workDateText(row.effectiveFrom!)} '
              '${row.isNotThere ? 'gone' : (row.geometry == outline(1)
                        ? 1
                        : row.geometry == outline(2)
                        ? 2
                        : 9)}',
      ];
      Future<ShownDates> on(MapShown view) async =>
          ShownDates.of((await boundaryHistory(propertyId)).shownIn(view)!);
      Future<String?> derived() async =>
          (await data.properties.getById(propertyId))!.boundary;

      await boundary.fix(propertyId, await on(_y2023), outline(9));
      expect(await rows(), ['b1 2022-06-14 9', 'b2 2024-03-03 2']);
      await boundary.fix(propertyId, await on(_y2023), outline(1));

      await boundary.movedLater(
        propertyId,
        await on(_y2023),
        date: day(2024),
        shape: outline(9),
        view: _y2023,
      );
      expect(await rows(), [
        'new 2022-06-14 9',
        'b1 2024-01-01 1',
        'b2 2024-03-03 2',
      ]);
      await boundary.setDate(propertyId, await on(MapShown.today), day(2025));
      expect((await rows()).last, 'b2 2025-01-01 2');
      await boundary.moved(
        propertyId,
        await on(MapShown.today),
        date: day(2026, 3),
        shape: outline(9),
      );
      expect((await rows()).last, 'new 2026-03-01 9');
      expect(await derived(), toGeoJson(outline(9)));
      await boundary.notThereFrom(
        propertyId,
        await on(MapShown.today),
        date: day(2026, 6),
        view: MapShown.today,
      );
      expect((await rows()).last, 'new 2026-06-01 gone');
      expect(await derived(), isNull);
      final shown = ShownDates.of(
        (await boundaryHistory(propertyId)).inYear(2026)!,
      );
      await boundary.back(propertyId, shown, date: day(2026, 7));
      expect((await rows()).last, 'new 2026-07-01 9');
      expect(await derived(), toGeoJson(outline(9)));
      final last = (await boundaryHistory(propertyId)).today!;
      await boundary.remove(propertyId, ShownDates.of(last));
      expect(await derived(), isNull);

      // "Add to the 2023 map?" on a property whose outline begins in 2024.
      final other = (await data.property('Other')).id;
      await seedBoundary(other, [
        _row('c1', day(2024, 3, 3), outline(2), order: 1),
      ]);
      final h = await boundaryHistory(other);
      final add = offerYearAdd(h, _y2023, _today)!;
      expect(add, const YearAdd(null));
      await boundary.addToYear(other, add, year: 2023, shape: outline(9));
      final after = await boundaryHistory(other);
      expect(after.inYear(2023)!.shape, outline(9));
      expect(after.today!.shape, outline(2));
      expect(
        (await data.properties.getById(other))!.boundary,
        toGeoJson(outline(2)),
      );
    });
  });

  group('S05-9 AC2 (D40): the dates shown no longer match', () {
    test('S05-9 AC2: after another write changed the place\'s dates, each '
        'change asked with the dates shown is refused as changed and '
        'writes nothing', () async {
      final id = await twoPlaces();
      final h = await featureHistory(id);
      final first = ShownDates.of(h.inYear(2023)!);
      final todays = ShownDates.of(h.today!);
      // Meanwhile (a test can do what only sync could): "first" gets a
      // later date, and today's place is followed by "not there".
      await data.writer.update(
        data.db.mapFeaturePlacements,
        'first',
        const MapFeaturePlacementsCompanion(effectiveFrom: Value('2022-07-01')),
        data.stamps.stamp,
      );
      data.stamps.now = written(3);
      await data.writer.insert(
        data.db.mapFeaturePlacements,
        MapFeaturePlacementsCompanion(
          propertyId: Value(propertyId),
          mapFeatureId: Value(id),
          effectiveFrom: const Value('2026-01-01'),
        ),
        data.stamps.stamp,
      );
      await features.deriveGeometry(id);
      data.stamps.now = _now;
      final before = await snapshot();
      for (final (name, change) in <(String, Future<Object?> Function())>[
        ('fix', () => places.fix(id, first, spot(9))),
        (
          'moved',
          () => places.moved(id, todays, date: day(2025), shape: spot(9)),
        ),
        (
          'movedLater',
          () => places.movedLater(
            id,
            first,
            date: day(2024),
            shape: spot(9),
            view: _y2023,
          ),
        ),
        ('setDate', () => places.setDate(id, first, day(2021))),
        (
          'notThereFrom',
          () => places.notThereFrom(
            id,
            todays,
            date: day(2025),
            view: MapShown.today,
          ),
        ),
        ('back', () => places.back(id, todays, date: day(2026, 2))),
        ('remove', () => places.remove(id, todays)),
      ]) {
        await expectLater(
          change(),
          throwsRefused(WriteRefusalReason.changed),
          reason: name,
        );
      }
      expect(await snapshot(), before);
    });

    test('S05-9 AC2: each date shown counts, its own and the next '
        'place\'s; the same dates pass', () async {
      final id = await twoPlaces();
      final shown = ShownDates.of((await featureHistory(id)).inYear(2023)!);
      expect(
        shown,
        ShownDates(id: 'first', from: day(2022, 6, 14), next: day(2024, 3, 3)),
      );
      for (final stale in [
        ShownDates(id: 'first', from: day(2022, 6, 15), next: shown.next),
        ShownDates(id: 'first', from: null, next: shown.next),
        ShownDates(id: 'first', from: shown.from, next: day(2024, 3, 2)),
        ShownDates(id: 'first', from: shown.from, next: null),
      ]) {
        await expectLater(
          places.fix(id, stale, spot(9)),
          throwsRefused(WriteRefusalReason.changed),
          reason: '$stale',
        );
      }
      await places.fix(id, shown, spot(9));
      expect((await featureHistory(id)).rows.first.geometry, spot(9));
    });

    test('S05-9 AC2: the boundary\'s writes and "Add to the 2023 map?" are '
        'refused as changed too', () async {
      await seedBoundary(propertyId, [
        _row('b1', day(2024, 3, 3), outline(1), order: 1),
      ]);
      final h = await boundaryHistory(propertyId);
      final shown = ShownDates.of(h.today!);
      final add = offerYearAdd(h, _y2023, _today)!;
      // Meanwhile the outline is dated from 2023.
      await data.writer.update(
        data.db.propertyBoundaries,
        'b1',
        const PropertyBoundariesCompanion(effectiveFrom: Value('2023-05-01')),
        data.stamps.stamp,
      );
      final before = await snapshot();
      await expectLater(
        boundary.fix(propertyId, shown, outline(9)),
        throwsRefused(WriteRefusalReason.changed),
      );
      await expectLater(
        boundary.addToYear(propertyId, add, year: 2023, shape: outline(9)),
        throwsRefused(WriteRefusalReason.changed),
      );
      expect(await snapshot(), before);
    });
  });

  group('S05-9 AC3: a feature or a place that is gone', () {
    List<(String, Future<Object?> Function())> everyChange(
      String id,
      ShownDates first,
      ShownDates todays,
    ) => [
      ('fix', () => places.fix(id, first, spot(9))),
      (
        'moved',
        () => places.moved(id, todays, date: day(2025), shape: spot(9)),
      ),
      (
        'movedLater',
        () => places.movedLater(
          id,
          first,
          date: day(2024),
          shape: spot(9),
          view: _y2023,
        ),
      ),
      ('setDate', () => places.setDate(id, first, day(2021))),
      (
        'notThereFrom',
        () => places.notThereFrom(
          id,
          todays,
          date: day(2025),
          view: MapShown.today,
        ),
      ),
      ('back', () => places.back(id, todays, date: day(2026, 2))),
      ('remove', () => places.remove(id, todays)),
    ];

    test('S05-9 AC3: a deleted feature: every change is refused as gone '
        'and writes nothing, as setGeometry refuses one', () async {
      final id = await twoPlaces();
      final h = await featureHistory(id);
      final first = ShownDates.of(h.inYear(2023)!);
      final todays = ShownDates.of(h.today!);
      await features.softDelete(id);
      final before = await snapshot();
      for (final (name, change) in everyChange(id, first, todays)) {
        await expectLater(
          change(),
          throwsRefused(WriteRefusalReason.gone),
          reason: name,
        );
      }
      await expectLater(
        places.fix('no-such-feature', first, spot(9)),
        throwsRefused(WriteRefusalReason.gone),
      );
      expect(await snapshot(), before);
      // A row another phone moved it to while it was deleted stays live
      // under it (design 6.6); a change asked about that row is refused
      // too, for the feature is gone.
      final remote = (await places.storeFromAnotherPhone(id, [
        place('remote', day(2025), spot(5), order: 3),
      ])).single;
      final shown = ShownDates.of(PlaceHistory([remote]).today!);
      final withRemote = await snapshot();
      await expectLater(
        places.fix(id, shown, spot(9)),
        throwsRefused(WriteRefusalReason.gone),
      );
      await expectLater(
        places.remove(id, shown),
        throwsRefused(WriteRefusalReason.gone),
      );
      expect(await snapshot(), withRemote);
    });

    test('S05-9 AC3: a place removed meanwhile, or one of another feature, '
        'is gone', () async {
      final id = await twoPlaces();
      final h = await featureHistory(id);
      final first = ShownDates.of(h.inYear(2023)!);
      final todays = ShownDates.of(h.today!);
      await data.writer.softDelete(
        data.db.mapFeaturePlacements,
        'moved',
        data.stamps.stamp,
      );
      await data.writer.softDelete(
        data.db.mapFeaturePlacements,
        'first',
        data.stamps.stamp,
      );
      final other = await seedFeature([_row('third', null, spot(3), order: 1)]);
      final before = await snapshot();
      for (final (name, change) in everyChange(id, first, todays)) {
        await expectLater(
          change(),
          throwsRefused(WriteRefusalReason.gone),
          reason: name,
        );
      }
      await expectLater(
        places.fix(
          other,
          ShownDates(id: 'first', from: first.from, next: first.next),
          spot(9),
        ),
        throwsRefused(WriteRefusalReason.gone),
      );
      expect(await snapshot(), before);
    });

    test('S05-9 AC3: a deleted property\'s boundary, or a boundary row '
        'removed meanwhile, is gone', () async {
      await seedBoundary(propertyId, [_row('b1', null, outline(1), order: 1)]);
      final shown = ShownDates.of((await boundaryHistory(propertyId)).today!);
      await data.writer.softDelete(
        data.db.propertyBoundaries,
        'b1',
        data.stamps.stamp,
      );
      await expectLater(
        boundary.fix(propertyId, shown, outline(9)),
        throwsRefused(WriteRefusalReason.gone),
      );
      final other = (await data.property('Sold')).id;
      await seedBoundary(other, [_row('c1', null, outline(1), order: 1)]);
      final otherShown = ShownDates.of((await boundaryHistory(other)).today!);
      await data.writer.softDelete(
        data.db.properties,
        other,
        data.stamps.stamp,
      );
      final before = await snapshot();
      await expectLater(
        boundary.fix(other, otherShown, outline(9)),
        throwsRefused(WriteRefusalReason.gone),
      );
      await expectLater(
        boundary.addToYear(
          other,
          const YearAdd(null),
          year: 2023,
          shape: outline(9),
        ),
        throwsRefused(WriteRefusalReason.gone),
      );
      expect(await snapshot(), before);
    });
  });

  group('S05-9 AC4 (D11): S05-13\'s validations run before writing', () {
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 41): the clock,
    // `_now`, is 15:00 local time on Dec 5, 2026, so Dec 6 ("in the
    // future") is tomorrow in every zone; at 15:00 UTC it was today east of
    // UTC+9. The cases and the assertions are as they were.
    test(
      'S05-9 AC4: each change refuses what S05-13 refuses, as invalid, '
      'and writes nothing; isWriteRefusal is true for every refusal',
      () async {
        final id = await twoPlaces();
        final h = await featureHistory(id);
        final first = ShownDates.of(h.inYear(2023)!);
        final todays = ShownDates.of(h.today!);
        final line = LineGeometry([GeoPoint(30, -98), GeoPoint(30.01, -98.01)]);
        final before = await snapshot();
        final cases = <(String, Future<Object?> Function())>[
          ('fix: another kind', () => places.fix(id, first, line)),
          (
            'moved: in the future',
            () => places.moved(
              id,
              todays,
              date: day(2026, 12, 6),
              shape: spot(9),
            ),
          ),
          (
            'moved: on the place\'s own date',
            () =>
                places.moved(id, todays, date: day(2024, 3, 3), shape: spot(9)),
          ),
          (
            'moved: a time of day',
            () => places.moved(
              id,
              todays,
              date: DateTime.utc(2025, 1, 1, 12),
              shape: spot(9),
            ),
          ),
          (
            'moved: a place with one after it',
            () => places.moved(id, first, date: day(2023), shape: spot(9)),
          ),
          (
            'moved: another kind',
            () => places.moved(id, todays, date: day(2025), shape: line),
          ),
          (
            'movedLater: inside the year shown',
            () => places.movedLater(
              id,
              first,
              date: day(2023, 6),
              shape: spot(9),
              view: _y2023,
            ),
          ),
          (
            'movedLater: after the place\'s last day',
            () => places.movedLater(
              id,
              first,
              date: day(2024, 3, 3),
              shape: spot(9),
              view: _y2023,
            ),
          ),
          (
            'movedLater: a place the view doesn\'t show',
            () => places.movedLater(
              id,
              todays,
              date: day(2025),
              shape: spot(9),
              view: _y2023,
            ),
          ),
          (
            'movedLater (Add an earlier place): on the place\'s first day',
            () => places.movedLater(
              id,
              todays,
              date: day(2024, 3, 3),
              shape: spot(9),
            ),
          ),
          (
            'movedLater (Add an earlier place): in the future',
            () => places.movedLater(
              id,
              todays,
              date: day(2026, 12, 6),
              shape: spot(9),
            ),
          ),
          (
            'setDate (It wasn\'t there yet): no date',
            () => places.setDate(id, first, null, view: _y2023),
          ),
          (
            'setDate (It wasn\'t there yet): inside the year',
            () => places.setDate(id, first, day(2023, 12, 31), view: _y2023),
          ),
          (
            'setDate (It wasn\'t there yet): not the first place',
            () => places.setDate(
              id,
              todays,
              day(2025),
              view: MapShown.year(2024),
            ),
          ),
          (
            'setDate (Change date): in the future',
            () => places.setDate(id, todays, day(2026, 12, 6)),
          ),
          (
            'setDate (Change date): a year before 0',
            () => places.setDate(id, todays, DateTime.utc(-1, 6)),
          ),
          (
            'notThereFrom: on the place\'s own date',
            () => places.notThereFrom(
              id,
              todays,
              date: day(2024, 3, 3),
              view: MapShown.today,
            ),
          ),
          (
            'notThereFrom: a place with one after it',
            () => places.notThereFrom(
              id,
              first,
              date: day(2023, 6),
              view: _y2023,
            ),
          ),
          (
            'back: not followed by "not there"',
            () => places.back(id, todays, date: day(2026)),
          ),
          (
            'remove: the last place with a shape',
            () async {
              // Only after "first" is gone is "moved" the last with a shape.
              return places.remove(id, first).then((_) async {
                final now = ShownDates.of((await featureHistory(id)).today!);
                return places.remove(id, now);
              });
            },
          ),
        ];
        for (final (name, change) in cases) {
          Object? error;
          try {
            await change();
          } catch (e) {
            error = e;
          }
          expect(error, refusedWith(WriteRefusalReason.invalid), reason: name);
          expect(isWriteRefusal(error!), isTrue, reason: name);
          expect(
            refusalReason(error),
            WriteRefusalReason.invalid,
            reason: name,
          );
          if (name.startsWith('remove')) continue;
          expect(await snapshot(), before, reason: name);
        }
        // The removal of "first" went through; the last place is kept.
        expect(
          [for (final r in (await featureHistory(id)).rows) r.id],
          ['moved'],
        );
      },
    );

    test('S05-9 AC4: "It moved" isn\'t offered in the plain case, a feature '
        'added today (a local date, D2): it is a fix', () async {
      final id = await seedFeature([_row('only', null, spot(1), order: 1)]);
      await data.db.customStatement(
        'UPDATE map_features SET created_at = ? WHERE id = ?',
        [stampTime(_now).toIso8601String(), id],
      );
      final shown = ShownDates.of((await featureHistory(id)).today!);
      await expectLater(
        places.moved(id, shown, date: day(2026, 12, 4), shape: spot(9)),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await places.fix(id, shown, spot(9));
    });

    test('S05-9 AC4: a line or an area that breaks today\'s rules is '
        'refused, and the boundary takes only an area', () async {
      await seedBoundary(propertyId, [_row('b1', null, outline(1), order: 1)]);
      final shown = ShownDates.of((await boundaryHistory(propertyId)).today!);
      final bowTie = AreaGeometry([
        AreaPart([
          GeoPoint(30.00, -98.00),
          GeoPoint(30.01, -97.99),
          GeoPoint(30.01, -98.00),
          GeoPoint(30.00, -97.99),
        ]),
      ]);
      await expectLater(
        boundary.fix(propertyId, shown, bowTie),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectLater(
        boundary.fix(propertyId, shown, spot(1)),
        throwsRefused(WriteRefusalReason.invalid),
      );
      // Changed on 2026-12-06 by S05-25 AC4: "Add to the 2023 map?" checks
      // the add shown before the year, so a year that isn't past is
      // refused as invalid when the rows give the add asked: here a
      // property with no boundary, where every year would take it from the
      // beginning. This property's 2026 has a boundary, so the same call
      // on it is now `changed` (S05-25 AC4's test).
      final none = (await data.property('No outline')).id;
      await expectLater(
        boundary.addToYear(
          none,
          const YearAdd(null),
          year: 2026,
          shape: outline(9),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
    });

    // Changed on 2026-12-06 by S05-25 AC3: "Change date" on a replaced row
    // is refused as invalid, writing nothing, where it moved the row alone
    // (design 6.1, "Where it's been"; S05-6 AC6). Its name said "takes
    // "Change date" and "Remove this change" only".
    test('S05-9 AC4, S05-25 AC3: a replaced row takes "Remove this change" '
        'only (S05-6 AC6)', () async {
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('older', day(2024), spot(2), order: 2),
        _row('newer', day(2024), spot(3), order: 3),
      ]);
      final h = await featureHistory(id);
      final replaced = ShownDates.inHistory(h, 'older')!;
      expect(replaced, ShownDates(id: 'older', from: day(2024)));
      await expectLater(
        places.fix(id, replaced, spot(9)),
        throwsRefused(WriteRefusalReason.invalid),
      );
      final before = await snapshot();
      await expectLater(
        places.setDate(id, replaced, day(2023)),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await snapshot(), before);
      final after = await featureHistory(id);
      expect([for (final r in after.rows) r.id], ['a', 'newer']);
      expect([for (final r in after.replaced) r.id], ['older']);
      final again = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('older', day(2024), spot(2), order: 2),
        _row('newer', day(2024), spot(3), order: 3),
      ], prefix: 'x-');
      final h2 = await featureHistory(again);
      await places.remove(again, ShownDates.inHistory(h2, 'x-older')!);
      expect((await featureHistory(again)).replaced, isEmpty);
    });

    test('S05-9 AC4 (D05-3): "Change date" or "On the property since" with '
        'no date ("from the beginning") on a "not there" row is refused as '
        'invalid and writes nothing: "No longer there" needs a date, and a '
        'row with neither says nothing (S05-2 AC6)', () async {
      // The plain case: the feature would be back on today's map.
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('down', day(2020), null, order: 2),
      ]);
      // A merge: "down" replaced "r0" on its date, so "r0" would move with
      // it and count again from the beginning (observation 27).
      final merged = await seedFeature([
        _row('r0', day(2012, 5, 30), spot(1), order: 1),
        _row('down', day(2012, 5, 30), null, order: 2),
        _row('r1', day(2016), spot(2), order: 3),
      ], prefix: 'm-');
      // A replaced "not there" row would say nothing too.
      final under = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('gone', day(2020), null, order: 2),
        _row('back', day(2020), spot(2), order: 3),
      ], prefix: 'u-');
      final h = await featureHistory(id);
      final hm = await featureHistory(merged);
      final hu = await featureHistory(under);
      expect([for (final r in hm.replaced) r.id], ['m-r0']);
      expect([for (final r in hu.replaced) r.id], ['u-gone']);
      final before = await snapshot();
      for (final (parent, shown) in [
        (id, ShownDates.of(h.placeWithId('down')!)),
        (merged, ShownDates.of(hm.placeWithId('m-down')!)),
        (under, ShownDates.inHistory(hu, 'u-gone')!),
      ]) {
        await expectLater(
          places.setDate(parent, shown, null),
          throwsRefused(WriteRefusalReason.invalid),
          reason: shown.id,
        );
        expect(await snapshot(), before, reason: shown.id);
      }
      expect(h.today, isNull);
      expect((await featureHistory(id)).today, isNull);
      expect((await featureHistory(merged)).onDate(day(2013)), isNull);
      // A date is taken, and a place with a shape still takes none.
      await places.setDate(
        id,
        ShownDates.of(h.placeWithId('down')!),
        day(2021),
      );
      expect(await stored(id), [
        'a - ${spot(1).point}',
        'down 2021-01-01 gone',
      ]);
      await places.setDate(
        merged,
        ShownDates.of(hm.placeWithId('m-r1')!),
        null,
      );
      expect((await featureHistory(merged)).rows.first.id, 'm-r1');
    });

    test('S05-9 AC4 (QA observation 33): "No longer there" and "It moved" '
        'on today\'s map are refused as invalid when asked about a "not '
        'there" last row, which today\'s map doesn\'t show; "It\'s back" is '
        'still asked about the place before it', () async {
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('down', day(2024), null, order: 2),
      ]);
      final h = await featureHistory(id);
      expect(h.today, isNull);
      final down = ShownDates.of(h.placeWithId('down')!);
      final before = await snapshot();
      for (final (name, change) in <(String, Future<Object?> Function())>[
        (
          'notThereFrom',
          () => places.notThereFrom(
            id,
            down,
            date: day(2025),
            view: MapShown.today,
          ),
        ),
        (
          'moved',
          () => places.moved(id, down, date: day(2025, 6), shape: spot(8)),
        ),
      ]) {
        await expectLater(
          change(),
          throwsRefused(WriteRefusalReason.invalid),
          reason: name,
        );
        expect(await snapshot(), before, reason: name);
      }
      final rows = await places.back(
        id,
        ShownDates.of(h.placeWithId('a')!),
        date: day(2025),
      );
      expect(PlaceHistory(rows).today!.shape, spot(1));
    });
  });

  group('S05-25: the writes refuse what no screen offers', () {
    /// A shape no version reads, stored as text (D16).
    const circle = '{"type":"Circle"}';
    final bowTie = AreaGeometry([
      AreaPart([
        GeoPoint(30.00, -98.00),
        GeoPoint(30.01, -97.99),
        GeoPoint(30.01, -98.00),
        GeoPoint(30.00, -97.99),
      ]),
    ]);

    test('S05-25 AC2 (D16, D40): "Fix position" / "Fix the outline" on a '
        '"not there" row or a shape this version can\'t read is refused as '
        'invalid and writes nothing, for a feature and for the boundary; a '
        'place with a readable shape is fixed, today\'s or not', () async {
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('odd', day(2022), spot(2), order: 2),
        _row('down', day(2024), null, order: 3),
      ]);
      await data.writer.update(
        data.db.mapFeaturePlacements,
        'odd',
        const MapFeaturePlacementsCompanion(geometry: Value(circle)),
        data.stamps.stamp,
      );
      await seedBoundary(propertyId, [
        _row('b1', null, outline(1), order: 1),
        _row('b-odd', day(2022), outline(2), order: 2),
        _row('b-down', day(2024), null, order: 3),
      ]);
      await data.writer.update(
        data.db.propertyBoundaries,
        'b-odd',
        const PropertyBoundariesCompanion(boundary: Value(circle)),
        data.stamps.stamp,
      );
      final h = await featureHistory(id);
      final hb = await boundaryHistory(propertyId);
      final before = await snapshot();
      for (final (write, parent, history, row, shape) in [
        (places, id, h, 'odd', spot(9)),
        (places, id, h, 'down', spot(9)),
        (boundary, propertyId, hb, 'b-odd', outline(9)),
        (boundary, propertyId, hb, 'b-down', outline(9)),
      ]) {
        final place = history.placeWithId(row)!;
        expect(place.isDrawn, isFalse, reason: row);
        await expectLater(
          write.fix(parent, ShownDates.of(place), shape),
          throwsRefused(WriteRefusalReason.invalid),
          reason: row,
        );
        // The library's order: dates no longer shown are `changed` first.
        await expectLater(
          write.fix(parent, ShownDates(id: place.id, from: day(2001)), shape),
          throwsRefused(WriteRefusalReason.changed),
          reason: '$row, stale',
        );
        expect(await snapshot(), before, reason: row);
      }
      expect(h.today, isNull);
      expect(hb.today, isNull);
      // A place with a shape, off today's map, takes a fix.
      await places.fix(id, ShownDates.of(h.placeWithId('a')!), spot(9));
      await boundary.fix(
        propertyId,
        ShownDates.of(hb.placeWithId('b1')!),
        outline(9),
      );
      expect((await featureHistory(id)).onDate(day(2021))!.shape, spot(9));
      expect(
        (await boundaryHistory(propertyId)).onDate(day(2021))!.shape,
        outline(9),
      );
      expect((await featureHistory(id)).today, isNull);
      // Today's place, as before.
      final other = await twoPlaces();
      final today = ShownDates.of((await featureHistory(other)).today!);
      await places.fix(other, today, spot(8));
      expect((await featureHistory(other)).today!.shape, spot(8));
    });

    test('S05-25 AC3: "Change date" (no view) on a replaced row is refused as '
        'invalid and writes nothing, with a date or none, for a feature and '
        'for the boundary, also when it became replaced after its box '
        'opened; on the row that counts it takes the rows it replaced with '
        'it; "Remove this change" on a replaced row is unchanged', () async {
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('older', day(2024), spot(2), order: 2),
        _row('newer', day(2024), spot(3), order: 3),
      ]);
      await seedBoundary(propertyId, [
        _row('b1', null, outline(1), order: 1),
        _row('b-older', day(2024), outline(2), order: 2),
        _row('b-newer', day(2024), outline(3), order: 3),
      ]);
      final h = await featureHistory(id);
      final hb = await boundaryHistory(propertyId);
      expect([for (final r in h.replaced) r.id], ['older']);
      expect([for (final r in hb.replaced) r.id], ['b-older']);
      final before = await snapshot();
      for (final (write, parent, shown) in [
        (places, id, ShownDates.inHistory(h, 'older')!),
        (boundary, propertyId, ShownDates.inHistory(hb, 'b-older')!),
      ]) {
        for (final date in [day(2023), day(2025), null]) {
          await expectLater(
            write.setDate(parent, shown, date),
            throwsRefused(WriteRefusalReason.invalid),
            reason: '${shown.id} to $date',
          );
          expect(await snapshot(), before, reason: '${shown.id} to $date');
        }
      }

      // A box opened on a place that counts; underneath, a row created
      // later on its date replaces it, with the same dates shown.
      final flipped = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('p', day(2022), spot(2), order: 2),
        _row('b', day(2024), spot(4), order: 3),
      ], prefix: 'l-');
      final opened = ShownDates.of(
        (await featureHistory(flipped)).placeWithId('l-p')!,
      );
      await data.writer.insert(
        data.db.mapFeaturePlacements,
        MapFeaturePlacementsCompanion(
          id: const Value('l-q'),
          propertyId: Value(propertyId),
          mapFeatureId: Value(flipped),
          effectiveFrom: const Value('2022-01-01'),
          geometry: Value(toGeoJson(spot(3))),
        ),
        data.stamps.stamp,
      );
      final underneath = await featureHistory(flipped);
      expect([for (final r in underneath.replaced) r.id], ['l-p']);
      expect(ShownDates.inHistory(underneath, 'l-p'), opened);
      final beforeFlipped = await snapshot();
      await expectLater(
        places.setDate(flipped, opened, day(2023)),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await snapshot(), beforeFlipped);

      // The row that counts takes the rows it replaced (observation 27).
      await places.setDate(
        id,
        ShownDates.of(h.placeWithId('newer')!),
        day(2025),
      );
      final moved = await featureHistory(id);
      expect(moved.placeWithId('newer')!.firstDay, day(2025));
      expect([for (final r in moved.replaced) r.id], ['older']);
      expect(moved.replaced.single.effectiveFrom, day(2025));
      expect(moved.onDate(day(2024, 6))!.id, 'a');
      // "Remove this change" on a replaced row, as before.
      await boundary.remove(propertyId, ShownDates.inHistory(hb, 'b-older')!);
      final removed = await boundaryHistory(propertyId);
      expect(removed.replaced, isEmpty);
      expect(removed.today!.id, 'b-newer');
    });

    test('S05-25 AC4: "Add to the 2023 map?" with an add the rows no longer '
        'give is refused as changed whatever its shape and year, as every '
        'write is (gone, then changed, then invalid); with the add the rows '
        'give, a bad shape or a year that isn\'t past is invalid', () async {
      Future<(String, YearAdd)> stale(String name) async {
        final id = (await data.property(name)).id;
        await seedBoundary(id, [
          _row('$name-b1', day(2024, 3, 3), outline(1), order: 1),
        ]);
        final add = offerYearAdd(await boundaryHistory(id), _y2023, _today)!;
        expect(add, const YearAdd(null));
        // Underneath, the outline moves to May 1, 2023: 2023 has one now.
        await data.writer.update(
          data.db.propertyBoundaries,
          '$name-b1',
          const PropertyBoundariesCompanion(effectiveFrom: Value('2023-05-01')),
          data.stamps.stamp,
        );
        return (id, add);
      }

      final (id, add) = await stale('Stale');
      final before = await snapshot();
      for (final (year, shape) in [
        (2023, bowTie),
        (2026, outline(9)),
        (2026, bowTie),
        (2023, outline(9)),
      ]) {
        await expectLater(
          boundary.addToYear(id, add, year: year, shape: shape),
          throwsRefused(WriteRefusalReason.changed),
          reason: '$year, $shape',
        );
      }
      expect(await snapshot(), before);

      // Fresh: the rows give the add asked.
      final none = (await data.property('No outline')).id;
      final fresh = (await data.property('Fresh')).id;
      await seedBoundary(fresh, [
        _row('f1', day(2024, 3, 3), outline(1), order: 1),
      ]);
      final freshAdd = offerYearAdd(
        await boundaryHistory(fresh),
        _y2023,
        _today,
      )!;
      final beforeFresh = await snapshot();
      for (final (parent, year, shape) in [
        (fresh, 2023, bowTie),
        (none, 2026, outline(9)),
        (none, 2026, bowTie),
        (none, 2027, outline(9)),
      ]) {
        await expectLater(
          boundary.addToYear(
            parent,
            parent == fresh ? freshAdd : const YearAdd(null),
            year: year,
            shape: shape,
          ),
          throwsRefused(WriteRefusalReason.invalid),
          reason: '$parent, $year, $shape',
        );
      }
      expect(await snapshot(), beforeFresh);

      // Gone comes first: a deleted property, stale and invalid.
      final (sold, soldAdd) = await stale('Sold');
      await data.writer.softDelete(data.db.properties, sold, data.stamps.stamp);
      await expectLater(
        boundary.addToYear(sold, soldAdd, year: 2026, shape: bowTie),
        throwsRefused(WriteRefusalReason.gone),
      );

      // The same fresh add with a good shape on a past year is written.
      await boundary.addToYear(fresh, freshAdd, year: 2023, shape: outline(9));
      expect((await boundaryHistory(fresh)).inYear(2023)!.shape, outline(9));
    });
  });

  group('S05-9 AC5 (M10): the derived column, the stamps and changes', () {
    test(
      'S05-9 AC5: after each change the derived column is the latest '
      'live shape, the changed rows are stamped, the others aren\'t, and '
      'changes holds one row per field changed with the earlier value',
      () async {
        final recorder = ChangeRecorder(data.db);
        final id = await twoPlaces();
        Future<List<MapFeaturePlacement>> rows() => (data.db.select(
          data.db.mapFeaturePlacements,
        )..where((p) => p.mapFeatureId.equals(id))).get();
        Future<void> check(
          String what,
          Future<void> Function() change,
          Map<String, Map<String, (String?, String?)>> expected,
        ) async {
          data.stamps.advance(const Duration(minutes: 1));
          final before = {for (final r in await rows()) r.id: r};
          final seen = {
            for (final id in before.keys)
              id: (await recorder.changesFor(
                'map_feature_placements',
                id,
              )).length,
          };
          await change();
          final live = (await featureHistory(id)).rows;
          final derived = [...live, ...(await featureHistory(id)).replaced]
            ..sort(comparePlacements);
          expect(
            await rawGeometry(id),
            derived.lastWhere((r) => r.hasShape).shapeText,
            reason: what,
          );
          for (final row in await rows()) {
            final was = before[row.id];
            final fields = expected[row.id];
            if (was == null) {
              expect(row.createdAt, data.stamps.stamp.at, reason: what);
              continue;
            }
            if (fields == null) {
              expect(row, was, reason: '$what: ${row.id} untouched');
              continue;
            }
            expect(row.updatedAt, data.stamps.stamp.at, reason: what);
            expect(row.updatedBy, data.stamps.user, reason: what);
            final changes = (await recorder.changesFor(
              'map_feature_placements',
              row.id,
            )).skip(seen[row.id]!).toList();
            expect(
              {
                for (final c in changes)
                  c.field: (_value(c.oldValue), _value(c.newValue)),
              },
              fields,
              reason: '$what: ${row.id}',
            );
            expect(changes, hasLength(fields.length), reason: what);
          }
        }

        final one = toGeoJson(spot(1));
        final nine = toGeoJson(spot(9));
        var h = await featureHistory(id);
        await check(
          'fix',
          () => places.fix(id, ShownDates.of(h.inYear(2023)!), spot(9)),
          {
            'first': {'geometry': (one, nine)},
          },
        );
        h = await featureHistory(id);
        await check(
          'movedLater',
          () => places.movedLater(
            id,
            ShownDates.of(h.inYear(2023)!),
            date: day(2024),
            shape: spot(8),
            view: _y2023,
          ),
          {
            'first': {'effective_from': ('2022-06-14', '2024-01-01')},
          },
        );
        h = await featureHistory(id);
        await check(
          'setDate',
          () => places.setDate(id, ShownDates.of(h.today!), day(2025)),
          {
            'moved': {'effective_from': ('2024-03-03', '2025-01-01')},
          },
        );
        h = await featureHistory(id);
        await check(
          'moved',
          () => places.moved(
            id,
            ShownDates.of(h.today!),
            date: day(2026),
            shape: spot(7),
          ),
          {},
        );
        expect(await rawGeometry(id), toGeoJson(spot(7)));
        h = await featureHistory(id);
        await check(
          'notThereFrom',
          () => places.notThereFrom(
            id,
            ShownDates.of(h.today!),
            date: day(2026, 6),
            view: MapShown.today,
          ),
          {},
        );
        expect(await rawGeometry(id), toGeoJson(spot(7)), reason: 'kept');
        h = await featureHistory(id);
        await check(
          'back',
          () => places.back(
            id,
            ShownDates.of(h.inYear(2026)!),
            date: day(2026, 7),
          ),
          {},
        );
        h = await featureHistory(id);
        final moved = h.placeWithId('moved')!;
        data.stamps.advance(const Duration(minutes: 1));
        await places.remove(id, ShownDates.of(moved));
        final removed = (await rows()).singleWhere((r) => r.id == 'moved');
        expect(removed.deletedAt, data.stamps.stamp.at);
        expect(removed.updatedAt, data.stamps.stamp.at);
        expect(await rawGeometry(id), toGeoJson(spot(7)));
      },
    );

    test('S05-9 AC5: the boundary\'s derived column follows each change, '
        'null included, and its rows keep their history', () async {
      final recorder = ChangeRecorder(data.db);
      await seedBoundary(propertyId, [_row('b1', null, outline(1), order: 1)]);
      Future<String?> derived() async =>
          (await data.properties.getById(propertyId))!.boundary;
      var h = await boundaryHistory(propertyId);
      await boundary.fix(propertyId, ShownDates.of(h.today!), outline(2));
      expect(await derived(), toGeoJson(outline(2)));
      final b1 = await recorder.changesFor('property_boundaries', 'b1');
      expect(b1.single.field, 'boundary');
      expect(_value(b1.single.oldValue), toGeoJson(outline(1)));
      h = await boundaryHistory(propertyId);
      await boundary.notThereFrom(
        propertyId,
        ShownDates.of(h.today!),
        date: day(2026),
        view: MapShown.today,
      );
      expect(await derived(), isNull);
      expect(
        (await data.properties.getById(propertyId))!.updatedAt,
        isNot(data.stamps.stamp.at),
        reason: 'derived, not stamped (D7)',
      );
    });

    test('S05-9 AC5: a feature written before its placements (raw rows): '
        'a change of its one place first makes the row, holding the stored '
        'shape, so changes keeps it', () async {
      final recorder = ChangeRecorder(data.db);
      const id = 'raw-feature';
      await data.db.customStatement(
        'INSERT INTO map_features (id, created_at, created_by, updated_at, '
        'updated_by, property_id, type, geometry, name) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          id,
          '2020-03-14T10:00:00.000Z',
          'other-user',
          '2020-03-14T10:00:00.000Z',
          'other-user',
          propertyId,
          'feeder',
          toGeoJson(spot(1)),
          'From elsewhere',
        ],
      );
      final info = (await features.getFeature(id))!;
      expect(info.placements, isEmpty);
      final h = PlaceHistory(
        info.placements,
        whenEmpty: info.row.toInfo().placements.single,
      );
      final shown = ShownDates.of(h.today!);
      expect(shown, ShownDates(id: firstPlacementId(id)));
      await places.fix(id, shown, spot(9));
      final changes = await recorder.changesFor(
        'map_feature_placements',
        firstPlacementId(id),
      );
      expect(_value(changes.single.oldValue), toGeoJson(spot(1)));
      expect(await rawGeometry(id), toGeoJson(spot(9)));
      // Refused, the row made first is rolled back too.
      final other = 'raw-2';
      await data.db.customStatement(
        'INSERT INTO map_features (id, created_at, created_by, updated_at, '
        'updated_by, property_id, type, geometry, name) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          other,
          '2020-03-14T10:00:00.000Z',
          'other-user',
          '2020-03-14T10:00:00.000Z',
          'other-user',
          propertyId,
          'feeder',
          toGeoJson(spot(1)),
          'From elsewhere 2',
        ],
      );
      final before = await snapshot();
      await expectLater(
        places.moved(
          other,
          ShownDates(id: firstPlacementId(other)),
          date: day(2027),
          shape: spot(9),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await snapshot(), before);
    });
  });

  group('S05-9 (D11): changes from another phone', () {
    test('S05-9 (D11): storeFromAnotherPhone skips the validations, the '
        'dates shown and the deleted feature: the rows are stored as given '
        'and the copy is derived', () async {
      final id = await twoPlaces();
      await features.softDelete(id);
      // The feature is deleted, its rows with it (S05-1 AC6). A move made
      // on another phone meanwhile arrives as a new live row under it
      // (design 6.6), dated today, which "It moved" there allowed.
      final after = await places.storeFromAnotherPhone(id, [
        place('remote', day(2026, 12, 5), spot(5), order: 3),
      ]);
      expect([for (final r in after) r.id], ['remote']);
      expect(await rawGeometry(id), toGeoJson(spot(5)));
      // Only "not there" left: the last shape can be removed this way.
      await places.storeFromAnotherPhone(id, [
        place('remote', day(2026, 12, 5), null, order: 3),
      ]);
      expect(await rawGeometry(id), toGeoJson(spot(5)), reason: 'NOT NULL');
    });

    test('S05-9 (D11): on a deleted property, the boundary\'s copy keeps '
        'its outline (QA round 3, observation 14)', () async {
      await seedBoundary(propertyId, [_row('b1', null, outline(1), order: 1)]);
      await data.writer.softDelete(
        data.db.properties,
        propertyId,
        data.stamps.stamp,
      );
      await boundary.storeFromAnotherPhone(propertyId, [
        place('b1', null, outline(1), order: 1),
        place('b2', day(2025), null, order: 2),
      ]);
      final row = await (data.db.select(
        data.db.properties,
      )..where((p) => p.id.equals(propertyId))).getSingle();
      expect(row.boundary, toGeoJson(outline(1)));
    });
  });

  group('S05-8 AC9 (D11, QA observation 35): the boundary\'s writes keep the '
      'plain case, from the day it was first drawn', () {
    /// The outline today's map shows, as a box would name it.
    Future<ShownDates> todays() async =>
        ShownDates.of((await boundaryHistory(propertyId)).today!);

    test('S05-8 AC9: on the day the boundary was first drawn, "The property '
        'changed" is refused as invalid, writing nothing, and "Fix the '
        'outline" is written; the next day "The property changed" is '
        'written', () async {
      // Drawn today, Dec 5, 2026, at 15:00 local time: its first row's
      // created_at. (Changed on 2026-12-07 by S05-28 AC3: the clock, `_now`,
      // is a local time; it was 15:00 UTC.)
      data.stamps.now = _now;
      await data.properties.setBoundary(propertyId, outline(1));
      expect(await data.properties.boundaryAddedOn(propertyId), _today);
      final before = await snapshot();
      await expectLater(
        boundary.moved(
          propertyId,
          await todays(),
          date: _today,
          shape: outline(2),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await snapshot(), before, reason: 'nothing written');

      await boundary.fix(propertyId, await todays(), outline(2));
      final fixed = await boundaryHistory(propertyId);
      expect(fixed.rows, hasLength(1));
      expect(fixed.today!.shape, outline(2));

      data.stamps.now = _now.add(const Duration(days: 1));
      await boundary.moved(
        propertyId,
        await todays(),
        date: day(2026, 12, 6),
        shape: outline(3),
      );
      final moved = await boundaryHistory(propertyId);
      expect(moved.rows, hasLength(2));
      expect(moved.today!.firstDay, day(2026, 12, 6));
      expect(moved.onDate(_today)!.shape, outline(2));
    });

    test('S05-8 AC9: on the day the outline shown began, "The property '
        'changed" is refused as invalid and a fix is written, though the '
        'boundary was first drawn earlier', () async {
      await seedBoundary(propertyId, [
        _row('b1', null, outline(1), order: 1),
        _row('b2', _today, outline(2), order: 2),
      ]);
      expect(
        await data.properties.boundaryAddedOn(propertyId),
        isNot(_today),
        reason: 'the property was added in 2009',
      );
      final before = await snapshot();
      await expectLater(
        boundary.moved(
          propertyId,
          await todays(),
          date: _today,
          shape: outline(3),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await snapshot(), before);
      await boundary.fix(propertyId, await todays(), outline(3));
      expect((await boundaryHistory(propertyId)).today!.shape, outline(3));
    });

    test(
      'S05-8 AC9: the added date is the local date of the first row\'s '
      'created_at, the row with the derived id, deleted or not; with no '
      'such row, the day the property was added; none for no property',
      () async {
        // Changed on 2026-12-07 by S05-28 AC3: each added date expected is
        // the local date of the UTC moment it was written at, derived as
        // the app reads it (D2), where it was the UTC date (Jan 1, 2009
        // and Mar 3, 2025), which is the next day east of UTC+12 and UTC+9.
        // The clocks and the assertions are as they were.
        // The property was added on Jan 1, 2009 (setUp).
        expect(
          await data.properties.boundaryAddedOn(propertyId),
          localDate(DateTime.utc(2009, 1, 1, 12)),
        );
        final drawn = DateTime.utc(2025, 3, 3, 15);
        data.stamps.now = drawn;
        await data.properties.setBoundary(propertyId, outline(1));
        expect(
          await data.properties.boundaryAddedOn(propertyId),
          localDate(drawn),
        );
        // "Remove it from every year", then drawn again today: the first row
        // is restored, with its created_at.
        data.stamps.now = _now;
        await data.properties.clearBoundary(propertyId);
        expect(
          await data.properties.boundaryAddedOn(propertyId),
          localDate(drawn),
        );
        await data.properties.setBoundary(propertyId, outline(2));
        expect(
          await data.properties.boundaryAddedOn(propertyId),
          localDate(drawn),
        );
        expect(
          await data.properties.boundaryAddedOn('no-such-property'),
          isNull,
        );
      },
    );

    test('S05-8 AC9: the write reads its added date from the same function '
        'the screen does: a first row created today in this zone makes '
        'today plain', () async {
      // Created at 15:00 local time, which is today in every zone. (Changed
      // on 2026-12-07 by S05-28 AC3: the clock, `_now`, is a local time; it
      // was 15:00 UTC, today only in UTC and west of it.)
      data.stamps.now = _now;
      await data.writer.insert(
        data.db.propertyBoundaries,
        PropertyBoundariesCompanion(
          id: Value(firstBoundaryId(propertyId)),
          propertyId: Value(propertyId),
          boundary: Value(toGeoJson(outline(1))),
        ),
        data.stamps.stamp,
      );
      await data.properties.deriveBoundary(propertyId);
      expect(
        (await boundary.parent(propertyId))!.addedOn,
        await data.properties.boundaryAddedOn(propertyId),
      );
      expect((await boundary.parent(propertyId))!.addedOn, _today);
      await expectLater(
        boundary.moved(
          propertyId,
          await todays(),
          date: _today,
          shape: outline(2),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
    });

    test('S05-8: a stored boundary with no row (written before its rows) is '
        'fixed through its default row, which the fix makes first', () async {
      await data.db.customStatement(
        'UPDATE properties SET boundary = ? WHERE id = ?',
        [toGeoJson(outline(1)), propertyId],
      );
      final shown = ShownDates(id: firstBoundaryId(propertyId));
      await boundary.fix(propertyId, shown, outline(2));
      final rows = await data.properties.getBoundaryRows(propertyId);
      expect(rows.single.id, firstBoundaryId(propertyId));
      expect(rows.single.effectiveFrom, isNull);
      expect(rows.single.geometry, outline(2));
      expect(
        (await data.properties.getById(propertyId))!.boundary,
        toGeoJson(outline(2)),
      );
    });
  });

  group('S05-8 AC10 (D05-7, D05-8, QA observation 55): with no live row, a '
      'boundary drawn is the first row, from the beginning', () {
    /// Every boundary row of the property, deleted ones included, by id.
    Future<Map<String, PropertyBoundary>> allRows([String? id]) async => {
      for (final row in await (data.db.select(
        data.db.propertyBoundaries,
      )..where((b) => b.propertyId.equals(id ?? propertyId))).get())
        row.id: row,
    };

    /// The outline [view] shows, as a box would name it.
    Future<ShownDates> shownOn(MapShown view) async =>
        ShownDates.of((await boundaryHistory(propertyId)).shownIn(view)!);

    Future<String?> derived() async =>
        (await data.properties.getById(propertyId))!.boundary;

    test('S05-8 AC10 (D05-7): "Add to the 2023 map?" on a property that '
        'never had a boundary inserts the first row (firstBoundaryId) from '
        'the beginning; its created_at is the added date, so that day "The '
        'property changed" on today\'s map is refused as invalid and "Fix '
        'the outline" is written to the same row', () async {
      // The property was added on Jan 1, 2009 (setUp); today is Dec 5, 2026.
      // (Changed on 2026-12-07 by S05-28 AC3: the clock, `_now`, is a local
      // time, so today is Dec 5 in every zone.)
      data.stamps.now = _now;
      final add = offerYearAdd(
        await boundaryHistory(propertyId),
        _y2023,
        _today,
      );
      expect(add, const YearAdd(null), reason: 'no boundary in any year');
      await boundary.addToYear(propertyId, add!, year: 2023, shape: outline(1));
      final rows = await allRows();
      expect(rows.keys, [firstBoundaryId(propertyId)]);
      final first = rows.values.single;
      expect(first.effectiveFrom, isNull);
      expect(first.deletedAt, isNull);
      expect(first.createdAt, _now, reason: 'first drawn today');
      expect(await data.properties.boundaryAddedOn(propertyId), _today);
      expect(await derived(), toGeoJson(outline(1)));

      final before = await snapshot();
      await expectLater(
        boundary.moved(
          propertyId,
          await shownOn(MapShown.today),
          date: _today,
          shape: outline(2),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await snapshot(), before, reason: 'nothing written');
      await boundary.fix(propertyId, await shownOn(MapShown.today), outline(2));
      final fixed = await boundaryHistory(propertyId);
      expect(fixed.rows.single.id, firstBoundaryId(propertyId));
      expect(fixed.inYear(2023)!.shape, outline(2));
      expect(fixed.today!.shape, outline(2));
    });

    test('S05-8 AC10: "Add to the 2023 map?" on a property with a live row '
        '(its outline begins in 2024) still adds a new row, and the first '
        'row keeps its own', () async {
      await seedBoundary(propertyId, [
        _row(firstBoundaryId(propertyId), day(2024), outline(1), order: 1),
      ]);
      final add = offerYearAdd(
        await boundaryHistory(propertyId),
        _y2023,
        _today,
      )!;
      await boundary.addToYear(propertyId, add, year: 2023, shape: outline(2));
      final rows = await allRows();
      expect(rows, hasLength(2));
      expect(rows[firstBoundaryId(propertyId)]!.effectiveFrom, '2024-01-01');
      final added = rows.values.singleWhere(
        (r) => r.id != firstBoundaryId(propertyId),
      );
      expect(added.id, isUuidV4);
      expect(added.effectiveFrom, isNull);
    });

    test('S05-8 AC10 (D05-8, observation 55): after "No boundary yet" dated '
        'the first row, "Remove it from every year" and a boundary drawn '
        "again on today's map restore the first row from the beginning, "
        "with no second row: every year's map has the new outline, and the "
        'added date stays the day it was first drawn, so "The property '
        'changed" that day is written', () async {
      // Changed on 2026-12-07 by S05-28 AC3: the added date expected is the
      // local date of the first row's created_at, derived as the app reads
      // it (D2), where it was Mar 3, 2025, which is Mar 4 east of UTC+9;
      // and today is Dec 5 in every zone (`_now`). The clock and the
      // assertions are as they were.
      final drawn = DateTime.utc(2025, 3, 3, 15);
      data.stamps.now = drawn;
      await data.properties.setBoundary(propertyId, outline(1));
      data.stamps.now = _now;
      // "No boundary yet" on the 2023 map, Jan 1, 2024 (S05-8 AC5).
      await boundary.setDate(
        propertyId,
        await shownOn(_y2023),
        day(2024),
        view: _y2023,
      );
      expect(
        (await allRows())[firstBoundaryId(propertyId)]!.effectiveFrom,
        '2024-01-01',
      );
      // "Remove it from every year" (S05-8 AC2).
      await data.properties.clearBoundary(propertyId);
      expect((await boundaryHistory(propertyId)).rows, isEmpty);

      await data.properties.setBoundary(propertyId, outline(2));
      final rows = await allRows();
      expect(rows.keys, [firstBoundaryId(propertyId)], reason: 'no second');
      final first = rows.values.single;
      expect(first.deletedAt, isNull);
      expect(first.effectiveFrom, isNull, reason: 'from the beginning');
      expect(first.boundary, toGeoJson(outline(2)));
      expect(first.createdAt, drawn);
      final h = await boundaryHistory(propertyId);
      expect(h.inYear(2023)!.shape, outline(2));
      expect(h.inYear(2010)!.shape, outline(2));
      expect(h.today!.shape, outline(2));
      expect(await derived(), toGeoJson(outline(2)));

      // Observation 55: the added date is the first row's created_at.
      expect(
        await data.properties.boundaryAddedOn(propertyId),
        localDate(drawn),
      );
      await boundary.moved(
        propertyId,
        await shownOn(MapShown.today),
        date: _today,
        shape: outline(3),
      );
      final moved = await boundaryHistory(propertyId);
      expect(moved.rows, hasLength(2));
      expect(moved.today!.firstDay, _today);
      expect(moved.inYear(2023)!.shape, outline(2));
    });

    test('S05-8 AC10 (D05-8): after "It changed later" dated the first row '
        '(and a new row took the beginning), "Remove it from every year" '
        "and a boundary drawn again on today's map restore only the first "
        'row, from the beginning; the other stays deleted', () async {
      data.stamps.now = DateTime.utc(2025, 3, 3, 15);
      await data.properties.setBoundary(propertyId, outline(1));
      data.stamps.now = _now;
      await boundary.movedLater(
        propertyId,
        await shownOn(_y2023),
        date: day(2024),
        shape: outline(2),
        view: _y2023,
      );
      final changed = await allRows();
      expect(changed, hasLength(2));
      expect(changed[firstBoundaryId(propertyId)]!.effectiveFrom, '2024-01-01');
      final other = changed.keys.singleWhere(
        (id) => id != firstBoundaryId(propertyId),
      );
      await data.properties.clearBoundary(propertyId);
      await data.properties.setBoundary(propertyId, outline(3));
      final rows = await allRows();
      expect(rows, hasLength(2));
      expect(rows[other]!.deletedAt, isNotNull, reason: 'stays deleted');
      final first = rows[firstBoundaryId(propertyId)]!;
      expect(first.deletedAt, isNull);
      expect(first.effectiveFrom, isNull);
      final h = await boundaryHistory(propertyId);
      expect(h.rows.single.id, firstBoundaryId(propertyId));
      expect(h.inYear(2023)!.shape, outline(3));
      expect(h.today!.shape, outline(3));
    });

    test('S05-8 AC10 (D05-7, D05-8): after "Remove it from every year", '
        '"Add to the 2023 map?" restores the first row from the beginning '
        'with the new outline, keeping its created_at, and writes no second '
        'row', () async {
      // Changed on 2026-12-07 by S05-28 AC3: the added date expected is the
      // local date of the first row's created_at, derived as the app reads
      // it (D2), where it was Mar 3, 2025, which is Mar 4 east of UTC+9;
      // and today is Dec 5 in every zone (`_now`). The clock and the
      // assertions are as they were.
      final drawn = DateTime.utc(2025, 3, 3, 15);
      data.stamps.now = drawn;
      await data.properties.setBoundary(propertyId, outline(1));
      data.stamps.now = _now;
      await boundary.setDate(
        propertyId,
        await shownOn(_y2023),
        day(2024),
        view: _y2023,
      );
      await data.properties.clearBoundary(propertyId);
      final add = offerYearAdd(
        await boundaryHistory(propertyId),
        _y2023,
        _today,
      );
      expect(add, const YearAdd(null));
      await boundary.addToYear(propertyId, add!, year: 2023, shape: outline(2));
      final rows = await allRows();
      expect(rows.keys, [firstBoundaryId(propertyId)]);
      final first = rows.values.single;
      expect(first.deletedAt, isNull);
      expect(first.effectiveFrom, isNull);
      expect(first.boundary, toGeoJson(outline(2)));
      expect(first.createdAt, drawn);
      final h = await boundaryHistory(propertyId);
      expect(h.inYear(2023)!.shape, outline(2));
      expect(h.today!.shape, outline(2));
      expect(await derived(), toGeoJson(outline(2)));
      expect(
        await data.properties.boundaryAddedOn(propertyId),
        localDate(drawn),
      );
    });
  });

  group("S05-8 AC6: the overview's point, \"Place on map\" and saved "
      "imagery read today's boundary, unchanged", () {
    test("S05-8 AC6: after each of the boundary's answers, the stored "
        'boundary they read (`properties.boundary`) is today\'s outline, and '
        "the property's point is that outline's inner point; a change to a "
        'past year alone leaves both as they were', () async {
      await seedBoundary(propertyId, [
        _row('b1', null, outline(1), order: 1),
        _row('b2', day(2025), outline(2), order: 2),
      ]);
      Future<ShownDates> on(MapShown view) async =>
          ShownDates.of((await boundaryHistory(propertyId)).shownIn(view)!);
      Future<void> readsToday(String reason) async {
        final row = (await data.properties.getById(propertyId))!;
        final todays = (await boundaryHistory(propertyId)).today?.shape;
        expect(
          row.boundary,
          todays == null ? isNull : toGeoJson(todays),
          reason: reason,
        );
        final point = propertyMapPoint(
          boundary: row.boundary,
          mapPoint: row.mapPoint,
          addressPoint: row.addressPoint,
        );
        expect(
          point.point,
          todays == null ? isNull : areaInnerPoint(todays as AreaGeometry),
          reason: reason,
        );
        expect(
          readBoundary(row.boundary).area,
          todays,
          reason: '$reason: saved imagery and "Place on map"',
        );
      }

      await readsToday('seeded');
      final todayBefore = (await data.properties.getById(propertyId))!.boundary;

      // "It changed later" and "Fix the outline" on 2023: today's map isn't
      // among the dates.
      await boundary.movedLater(
        propertyId,
        await on(_y2023),
        date: day(2024, 7, 1),
        shape: outline(5),
        view: _y2023,
      );
      await boundary.fix(propertyId, await on(_y2023), outline(6));
      expect(
        (await data.properties.getById(propertyId))!.boundary,
        todayBefore,
        reason: 'a past year alone',
      );
      await readsToday('after a past year');

      // "The property changed" on today's map.
      await boundary.moved(
        propertyId,
        await on(MapShown.today),
        date: day(2026, 3),
        shape: outline(7),
      );
      await readsToday('"The property changed"');
      expect(
        (await data.properties.getById(propertyId))!.boundary,
        toGeoJson(outline(7)),
      );

      // "No boundary from" today: none, so the point falls through.
      await boundary.notThereFrom(
        propertyId,
        await on(MapShown.today),
        date: day(2026, 6),
        view: MapShown.today,
      );
      await readsToday('"No boundary from"');
      expect((await data.properties.getById(propertyId))!.boundary, isNull);
    });
  });

  group('S05-9 AC6: rows stored in the database change on exactly the days '
      'changedDates names (seeded)', () {
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 41): each seeded
    // today's clock is 15:00 local time on that day (`_StoredProperty.run`),
    // so the app reads the same today in every zone; at 15:00 UTC it was
    // the next day east of UTC+9. The seeds and the assertions are as they
    // were.
    test('S05-9 AC6: over seeded histories of a feature\'s placements, some '
        'with two or three rows on one date, each offered answer, applied '
        'by its write to the stored rows, changes the place on exactly the '
        'days S05-13\'s changedDates names and no other; today\'s map and '
        'the years\' maps differ exactly as it says; no replaced row counts '
        'again; and map_features.geometry is the latest live shape', () async {
      final stats = await _StoredProperty(
        seed: 20261206,
        seedRows: (rows, prefix, now) =>
            seedFeature(rows, prefix: prefix, now: now),
        history: featureHistory,
        write: places,
        derived: rawGeometry,
        db: data.db,
        stamps: data.stamps,
        shape: spot,
      ).run(histories: 150);
      // Every answer is exercised. The floors are about half the lowest
      // count over this seed and seeds 1 to 12 (fewest: "It wasn't there
      // yet" 48, "It's back" 18, histories with a replaced row 63), so a
      // reseed runs cleanly (QA observation 36, 2026-12-06).
      for (final answer in PlaceAnswer.values) {
        expect(
          stats.applied[answer],
          greaterThanOrEqualTo(answer == PlaceAnswer.back ? 10 : 25),
          reason: answer.name,
        );
      }
      expect(stats.withReplaced, greaterThan(15));
    });

    test('S05-9 AC6: the same for a property\'s boundary rows, with "Add to '
        'the year\'s map" on past years with none', () async {
      var n = 0;
      final stats = await _StoredProperty(
        seed: 20261207,
        seedRows: (rows, prefix, now) async {
          // Changed on 2026-12-06 by S05-8 AC9: the boundary's writes keep
          // the plain case from its added date, which for rows with no
          // first row is the day the property was added. Each property is
          // added on Jan 1, 2009, as each feature is, so no seeded today
          // is that day and the questions here (with no added date) ask
          // what the writes accept.
          data.stamps.now = DateTime.utc(2009, 1, 1, 12);
          final id = (await data.property('P${n++}')).id;
          await seedBoundary(id, rows, prefix: prefix, now: now);
          return id;
        },
        history: boundaryHistory,
        write: boundary,
        derived: (id) async => (await data.properties.getById(id))!.boundary,
        db: data.db,
        stamps: data.stamps,
        shape: outline,
      ).run(histories: 50);
      // The same floors, by the same rule (QA observation 36, 2026-12-06):
      // over this seed and seeds 1 to 12 the fewest were "No boundary yet"
      // 13, "It's back" 3 and "Add to the 2023 map?" 9.
      for (final answer in PlaceAnswer.values) {
        expect(
          stats.applied[answer],
          greaterThanOrEqualTo(answer == PlaceAnswer.back ? 2 : 6),
          reason: answer.name,
        );
      }
      expect(stats.yearAdds, greaterThanOrEqualTo(4));
    });
  });
}

/// AC6's property test on stored rows: histories as S05-13 AC5's (1 to 5
/// places, often a second or third row on one date), stored, and each
/// offered answer written through [write] and compared day by day.
final class _StoredProperty {
  _StoredProperty({
    required int seed,
    required this.seedRows,
    required this.history,
    required this.write,
    required this.derived,
    required this.db,
    required this.stamps,
    required this.shape,
  }) : random = Random(seed);

  final Random random;
  final Future<String> Function(List<_Row> rows, String prefix, DateTime now)
  seedRows;
  final Future<PlaceHistory> Function(String id) history;
  final PlaceWrites write;
  final Future<String?> Function(String id) derived;
  final AppDatabase db;
  final TestStamps stamps;
  final Geometry Function(int n) shape;

  final applied = {for (final a in PlaceAnswer.values) a: 0};
  var withReplaced = 0;
  var yearAdds = 0;
  var _shapes = 1000;

  static final _base = day(2010);
  static final _todays = [
    day(2026, 12, 5),
    day(2026),
    day(2025, 12, 31),
    day(2024, 2, 29),
  ];

  Future<_StoredProperty> run({required int histories}) async {
    for (var n = 0; n < histories; n++) {
      final today = _todays[random.nextInt(_todays.length)];
      // 15:00 local time on [today] (S05-28 AC2, 2026-12-07; it was 15:00
      // UTC).
      final now = localMoment(today.year, today.month, today.day);
      final id = await seedRows(_history(today), 'h$n-', now);
      final h = await history(id);
      if (h.replaced.isNotEmpty) withReplaced++;
      final pastYear = 2012 + random.nextInt(today.year - 2012);
      for (final view in [
        MapShown.today,
        MapShown.year(today.year),
        MapShown.year(pastYear),
        MapShown.on(_randomDay(2011, today)),
      ]) {
        final shown = h.shownIn(view);
        if (shown == null) {
          if (write is BoundaryPlaceWrites) {
            await _yearAdd(id, h, view, today);
          }
          continue;
        }
        final q = PlaceQuestion(shown: shown, view: view, today: today);
        for (final answer in PlaceAnswer.values) {
          final offer = offerFor(answer, q);
          if (offer is! Offered) continue;
          await _check(id, q, answer, _dateIn(offer), today);
          applied[answer] = applied[answer]! + 1;
        }
      }
    }
    return this;
  }

  List<_Row> _history(DateTime today) {
    final count = 1 + random.nextInt(5);
    final dates = <DateTime>{};
    while (dates.length < count) {
      dates.add(_randomDay(2012, today));
    }
    final sorted = dates.toList()..sort();
    final rows = <_Row>[];
    for (var i = 0; i < sorted.length; i++) {
      final from = i == 0 && random.nextBool() ? null : sorted[i];
      // The last row is "not there" more often, so "It's back" is asked.
      final notThere =
          i > 0 && random.nextInt(10) < (i == sorted.length - 1 ? 5 : 3);
      rows.add(
        _row(
          'r$i',
          from,
          notThere ? null : shape(++_shapes),
          order: random.nextInt(50),
        ),
      );
      if (random.nextInt(4) == 0) {
        rows.add(
          _row(
            'r$i-b',
            from,
            random.nextInt(10) < 3 ? null : shape(++_shapes),
            order: random.nextInt(50),
          ),
        );
      }
    }
    return rows;
  }

  DateTime _randomDay(int firstYear, DateTime today) {
    final year = firstYear + random.nextInt(today.year - firstYear + 1);
    final pick = random.nextInt(10);
    final date = pick == 0
        ? DateTime.utc(year)
        : pick == 1
        ? DateTime.utc(year, 12, 31)
        : DateTime.utc(year, 1, 1 + random.nextInt(365));
    return date.isAfter(today) ? today : date;
  }

  /// A limit, the default or a random day between, in turn.
  DateTime? _dateIn(Offered offer) {
    final limits = offer.limits;
    if (limits == null) return null;
    final first = limits.first ?? day(2011, 3, 15);
    return switch (random.nextInt(4)) {
      0 => first,
      1 => limits.last,
      2 => offer.defaultDate,
      _ => addDays(
        first,
        random.nextInt(limits.last.difference(first).inDays + 1),
      ),
    };
  }

  /// Runs [change] inside a transaction that is then undone, and returns
  /// the history and the derived copy it left.
  Future<(PlaceHistory, String?)> _undone(
    String id,
    Future<Object?> Function() change,
  ) async {
    late PlaceHistory after;
    String? copy;
    try {
      await db.transaction(() async {
        await change();
        after = await history(id);
        copy = await derived(id);
        throw const _Undo();
      });
    } on _Undo {
      // Undone.
    }
    return (after, copy);
  }

  Future<void> _check(
    String id,
    PlaceQuestion q,
    PlaceAnswer answer,
    DateTime? date,
    DateTime today,
  ) async {
    final newShape = shape(++_shapes);
    final shown = ShownDates.of(q.shown);
    final view = q.view;
    final reason = '${answer.name} on $view with $date: ${q.history}';
    final (after, copy) = await _undone(id, () {
      return switch (answer) {
        PlaceAnswer.fix => write.fix(id, shown, newShape),
        PlaceAnswer.moved => write.moved(
          id,
          shown,
          date: date!,
          shape: newShape,
        ),
        PlaceAnswer.movedLater => write.movedLater(
          id,
          shown,
          date: date!,
          shape: newShape,
          view: view,
        ),
        PlaceAnswer.notThereYet => write.setDate(id, shown, date, view: view),
        PlaceAnswer.noLongerThere => write.notThereFrom(
          id,
          shown,
          date: date!,
          view: view,
        ),
        PlaceAnswer.back => write.back(id, shown, date: date!),
      };
    });
    final expected = switch (answer) {
      PlaceAnswer.fix ||
      PlaceAnswer.moved ||
      PlaceAnswer.movedLater => newShape as Geometry?,
      PlaceAnswer.notThereYet || PlaceAnswer.noLongerThere => null,
      PlaceAnswer.back => q.shown.shape,
    };
    _compare(
      q.history,
      after,
      changedDates(q, answer, date: date),
      today,
      expected: expected,
      reason: reason,
    );
    expect(
      {for (final row in after.replaced) row.id},
      containsAll({for (final row in q.history.replaced) row.id}),
      reason: 'no replaced row counts again: $reason',
    );
    _checkCopy(after, copy, reason);
  }

  Future<void> _yearAdd(
    String id,
    PlaceHistory h,
    MapShown view,
    DateTime today,
  ) async {
    final add = offerYearAdd(h, view, today);
    if (add == null) return;
    final area = shape(++_shapes) as AreaGeometry;
    final year = (view as YearMap).year;
    final (after, copy) = await _undone(
      id,
      () => (write as BoundaryPlaceWrites).addToYear(
        id,
        add,
        year: year,
        shape: area,
      ),
    );
    final reason = 'add to $year: $h';
    _compare(
      h,
      after,
      yearAddDates(h, add, today),
      today,
      expected: area,
      reason: reason,
    );
    expect(after.inYear(year)!.shape, area, reason: reason);
    _checkCopy(after, copy, reason);
    yearAdds++;
  }

  /// The derived copy is the shape of the latest live row with one, in
  /// the stored order (S05-1 AC4); for the boundary, of the latest row.
  void _checkCopy(PlaceHistory after, String? copy, String reason) {
    final rows = [...after.rows, ...after.replaced]..sort(comparePlacements);
    final expected = write is BoundaryPlaceWrites
        ? rows.last.shapeText
        : rows.lastWhere((row) => row.hasShape).shapeText;
    expect(copy, expected, reason: 'derived: $reason');
  }

  void _compare(
    PlaceHistory before,
    PlaceHistory after,
    ChangedDates changed,
    DateTime today, {
    required Geometry? expected,
    required String reason,
  }) {
    final days = today.difference(_base).inDays + 1;
    for (var i = 0; i < days; i++) {
      final date = addDays(_base, i);
      final was = before.onDate(date)?.shape;
      final now = after.onDate(date)?.shape;
      final inside = changed.contains(date);
      if ((was != now) != inside || (inside && now != expected)) {
        fail(
          '$reason\n${workDateText(date)}: was $was, now $now, '
          'changed $changed',
        );
      }
    }
    expect(
      before.today?.shape != after.today?.shape,
      changed.includesToday,
      reason: reason,
    );
    for (var year = _base.year - 3; year <= today.year; year++) {
      final a = before.inYear(year);
      final b = after.inYear(year);
      final differs = a?.id != b?.id || a?.shape != b?.shape;
      expect(differs, changed.maps.contains(year), reason: '$year: $reason');
    }
  }
}
