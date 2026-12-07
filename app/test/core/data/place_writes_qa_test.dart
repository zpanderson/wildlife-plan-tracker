// QA S05-9 (round 5): changing a place, the writes
// (`core/data/place_writes.dart`; `MapFeatureRepository.places`,
// `PropertyRepository.boundaryPlaces`).
//
// - AC1: every change rolls back whole when it fails after its writes (a
//   failing derive) or between them;
// - AC2 to AC4: the order of the refusals (gone, then changed, then
//   invalid) and that a refusal writes nothing, the row a feature with no
//   placement gets first included;
// - AC2 (D40): random boxes opened on stored rows, the rows then changed
//   underneath in each way, then each write: refused as `changed` exactly
//   when the dates shown no longer hold, and otherwise the days it changes
//   are among the ones the box named;
// - AC5 and AC6: an independent check on stored rows that reads neither
//   `changedDates` nor `PlaceHistory` (the days a change alters by design
//   6.3's table, the derived column, the stamps and `changes`), over other
//   seeds, with "Change date" and "Remove this change" (observation 27's
//   retest) as well as the answers;
// - D11: what `storeFromAnotherPhone` skips and what it doesn't;
// - observations 31 and 34 (as built; see S05-25's note below).
//
// Changed on 2026-12-06 by the D05-3 and observation 33 fixes (S05-9): the
// two "(as built, D05-3)" tests went (T3; `place_writes_test.dart`'s
// "S05-9 AC4 (D05-3)" test pins the refusal), and observation 33's first
// test kept only "Fix position" on a "not there" row: "No longer there"
// and "It moved" on a "not there" last row are now refused (its
// "S05-9 AC4 (QA observation 33)" test).
//
// QA round 7 (2026-12-06) added the retest of D05-3 and observation 33
// (the boundary's "not there" row, the refusals' order with D05-3's check,
// and the view check on today's map and on a date), and observation 31's
// "It's back" test lost "(as built)" (closed "No change", D41; T3).
//
// Changed on 2026-12-06 by S05-25 (T3): the writes now refuse what no
// screen offers, in the library's order. Observation 32's "(as built)"
// test and observation 33's two ("Fix position" on a "not there" row,
// "Change date" on a replaced row) went; `place_writes_test.dart`'s
// "S05-25 AC2", "AC3" and "AC4" tests pin the refusals and the order.
// Observation 31's first test was split: its "Change date" half is now a
// test of the refusal, without "(as built)", and its "Remove this change"
// half keeps its name. The AC1 rollback test and the AC5/AC6 stored-row
// check expect "Change date" on a replaced row to be refused.
//
// QA round 10 (2026-12-06) added S05-25's retest: "Fix position" on a
// "not there" row between two places, the refusals' order around each new
// refusal (gone, changed, invalid), "Change date" on a replaced "not
// there" row and on a boundary row that became replaced after its box
// opened, a row that counts with two replaced rows, and "Add to the 2023
// map?" on a property whose boundary was removed.
//
// Changed on 2026-12-07 by the fixes of D05-7 and D05-8 (S05-8 AC10, T3):
// QA round 12's "(as built, D05-7)" test and its two "(as built, D05-8)"
// tests went. `place_writes_test.dart`'s "S05-8 AC10" group pins the fixed
// writes: with no live row, "Add to the 2023 map?" and a boundary drawn on
// today's map write or restore the first row (`firstBoundaryId`) from the
// beginning. Observation 56's "(as built)" test became a test of the line
// S05-8 AC11 gives (`WhyNotOfferedKind.beganToday`), without "(as built)".
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/place_writes.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/placement_helpers.dart';
import '../../support/test_dates.dart';
import '../../support/write_refusal_matchers.dart';
import 'data_test_helpers.dart';

/// The clock's time: Dec 5, 2026, 3 pm local time, so today is Dec 5 in
/// every zone. Changed on 2026-12-07 by S05-28 AC3 (a Sydney run of the
/// shards): it was 3 pm UTC (9 am in US Central time), which is Dec 6 east
/// of UTC+9. In UTC it is the same moment.
final _now = localMoment(2026, 12, 5);
final _today = day(2026, 12, 5);
const _y2023 = MapShown.year(2023);

/// The first day the independent check reads.
final _base = day(2010);

/// A row to seed: [id] from [from] (null: the beginning) with [shape]
/// (null: "not there"), created [order] minutes into 2020.
typedef _Row = ({String id, DateTime? from, Geometry? shape, int order});

_Row _row(String id, DateTime? from, Geometry? shape, {int order = 0}) =>
    (id: id, from: from, shape: shape, order: order);

/// A stored row as the table holds it, deleted ones included: read with
/// drift's table classes, not through `PlaceHistory`.
typedef _Raw = ({
  String id,
  String? from,
  String? shape,
  DateTime createdAt,
  DateTime updatedAt,
  String updatedBy,
  DateTime? deletedAt,
});

/// The stored order (`livePlacementsOrder`): the date as text, null first,
/// then the created time, then the id.
int _order(_Raw a, _Raw b) {
  if (a.from != b.from) {
    if (a.from == null) return -1;
    if (b.from == null) return 1;
    return a.from!.compareTo(b.from!);
  }
  final created = a.createdAt.compareTo(b.createdAt);
  return created != 0 ? created : a.id.compareTo(b.id);
}

/// The live rows that say something, in the stored order.
List<_Raw> _live(List<_Raw> rows) => [
  for (final r in rows)
    if (r.deletedAt == null && (r.from != null || r.shape != null)) r,
]..sort(_order);

/// The days from [_base] to [today], as work dates.
List<String> _days(DateTime today) => [
  for (var i = 0; i <= today.difference(_base).inDays; i++)
    workDateText(addDays(_base, i)),
];

/// The shape (stored text) on each of [days] by the rows alone: the last
/// live row in the stored order whose date is on or before the day; null
/// before any, or when that row is "not there". Not `PlaceHistory`.
List<String?> _states(List<_Raw> rows, List<String> days) {
  final live = _live(rows);
  final out = <String?>[];
  var k = -1;
  for (final d in days) {
    while (k + 1 < live.length &&
        (live[k + 1].from == null || live[k + 1].from!.compareTo(d) <= 0)) {
      k++;
    }
    out.add(k < 0 ? null : live[k].shape);
  }
  return out;
}

/// The rows that count by the rows alone: of each date's live rows, the
/// last in the stored order.
List<_Raw> _counting(List<_Raw> rows) {
  final live = _live(rows);
  return [
    for (var i = 0; i < live.length; i++)
      if (i + 1 == live.length || live[i + 1].from != live[i].from) live[i],
  ];
}

/// Thrown to undo a change made inside a test's own transaction.
class _Undo implements Exception {
  const _Undo();
}

/// [inner]'s writes, failing after the [failOnWrite]th row written, or
/// after the derive (every row and the derived copy written) with
/// [failDerive]: AC1's one transaction, forced to fail mid-way.
final class _Failing extends PlaceWrites {
  _Failing(this.inner, {this.failOnWrite, this.failDerive = false})
    : super(inner.repository);

  final PlaceWrites inner;
  final int? failOnWrite;
  final bool failDerive;
  var written = 0;

  void _wrote() {
    if (++written == failOnWrite) throw StateError('write $written fails');
  }

  @override
  Future<PlaceParent?> parent(String parentId) => inner.parent(parentId);

  @override
  Future<List<Placement>> liveRows(String parentId) => inner.liveRows(parentId);

  @override
  Future<void> beforeChange(String parentId, ShownDates shown, Stamp s) =>
      inner.beforeChange(parentId, shown, s);

  @override
  Future<void> insertRow(
    String parentId,
    String id,
    String? from,
    String? shape,
    Stamp s,
  ) async {
    await inner.insertRow(parentId, id, from, shape, s);
    _wrote();
  }

  @override
  Future<void> updateRow(
    String id,
    Stamp s, {
    Value<String?> from = const Value.absent(),
    Value<String?> shape = const Value.absent(),
  }) async {
    await inner.updateRow(id, s, from: from, shape: shape);
    _wrote();
  }

  @override
  Future<void> deleteRow(String id, Stamp s) async {
    await inner.deleteRow(id, s);
    _wrote();
  }

  @override
  Future<void> derive(String parentId) async {
    await inner.derive(parentId);
    if (failDerive) throw StateError('derive fails after every write');
  }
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

  /// A feature added on Jan 1, 2009 whose live placements are [rows] (the
  /// add's own first placement deleted), [prefix] before each id; the
  /// clock is then [now].
  Future<String> seedFeature(
    List<_Row> rows, {
    String prefix = '',
    DateTime? now,
  }) async {
    data.stamps.now = DateTime.utc(2009, 1, 1, 12);
    final shape = rows.map((r) => r.shape).nonNulls.first;
    final added = await features.add(
      propertyId,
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
          propertyId: Value(propertyId),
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

  /// Feature [id]'s rows as stored, deleted ones included.
  Future<List<_Raw>> rawFeature(String id) async => [
    for (final r in await (data.db.select(
      data.db.mapFeaturePlacements,
    )..where((p) => p.mapFeatureId.equals(id))).get())
      (
        id: r.id,
        from: r.effectiveFrom,
        shape: r.geometry,
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
        updatedBy: r.updatedBy,
        deletedAt: r.deletedAt,
      ),
  ];

  /// Property [id]'s boundary rows as stored, deleted ones included.
  Future<List<_Raw>> rawBoundary(String id) async => [
    for (final r in await (data.db.select(
      data.db.propertyBoundaries,
    )..where((p) => p.propertyId.equals(id))).get())
      (
        id: r.id,
        from: r.effectiveFrom,
        shape: r.boundary,
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
        updatedBy: r.updatedBy,
        deletedAt: r.deletedAt,
      ),
  ];

  Future<String?> featureCopy(String id) async => (await (data.db.select(
    data.db.mapFeatures,
  )..where((f) => f.id.equals(id))).getSingle()).geometry;

  Future<String?> boundaryCopy(String id) async => (await (data.db.select(
    data.db.properties,
  )..where((p) => p.id.equals(id))).getSingle()).boundary;

  /// The `changes` rows of [table], as (row, field, old, new).
  Future<List<(String, String, String?, String?)>> changesOf(
    String table,
  ) async => [
    for (final c in await (data.db.select(
      data.db.changes,
    )..where((c) => c.changedTable.equals(table))).get())
      (c.changedRowId, c.field, c.oldValue, c.newValue),
  ];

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
    // A property's own fields aren't written here (and its lists don't
    // compare by value); its derived boundary, stamps and deletion are.
    for (final p in await (data.db.select(
      data.db.properties,
    )..orderBy([(p) => OrderingTerm.asc(p.id)])).get())
      (p.id, p.boundary, p.updatedAt, p.updatedBy, p.deletedAt),
    ...await (data.db.select(
      data.db.changes,
    )..orderBy([(c) => OrderingTerm.asc(c.id)])).get(),
  ];

  /// Three places, the middle one with two rows it replaced on its date:
  /// "first" (the beginning), "r1" and "r2" replaced by "mid" on Jun 14,
  /// 2022, and "last" from Mar 3, 2024; with [down], "down" ("not there")
  /// from 2025. [prefix] goes before each id.
  Future<String> withReplaced({bool down = true, String prefix = ''}) =>
      seedFeature(prefix: prefix, [
        _row('first', null, spot(1), order: 1),
        _row('r1', day(2022, 6, 14), spot(2), order: 2),
        _row('r2', day(2022, 6, 14), spot(3), order: 3),
        _row('mid', day(2022, 6, 14), spot(4), order: 4),
        _row('last', day(2024, 3, 3), spot(5), order: 5),
        if (down) _row('down', day(2025), null, order: 6),
      ]);

  group('QA S05-9 AC1 (round 5): a change that fails mid-way leaves '
      'nothing', () {
    test('QA S05-9 AC1: each function, failing after every row and the '
        'derived copy are written, or after its first row, rolls back '
        'whole: rows, stamps, the derived column and changes', () async {
      final id = await withReplaced(down: false);
      final h = await featureHistory(id);
      final first = ShownDates.of(h.placeWithId('first')!);
      final mid = ShownDates.of(h.placeWithId('mid')!);
      final last = ShownDates.of(h.placeWithId('last')!);
      final r1 = ShownDates.inHistory(h, 'r1')!;
      final down = await withReplaced(prefix: 'x-');
      final lastDown = ShownDates.of(
        (await featureHistory(down)).placeWithId('x-last')!,
      );
      final calls = <(String, Future<Object?> Function(PlaceWrites w))>[
        ('fix', (w) => w.fix(id, mid, spot(9))),
        ('moved', (w) => w.moved(id, last, date: day(2026), shape: spot(9))),
        (
          'movedLater (a past year)',
          (w) => w.movedLater(
            id,
            mid,
            date: day(2024),
            shape: spot(9),
            view: _y2023,
          ),
        ),
        (
          'movedLater (Add an earlier place)',
          (w) => w.movedLater(id, last, date: day(2024, 6), shape: spot(9)),
        ),
        (
          'setDate (It wasn\'t there yet)',
          (w) => w.setDate(
            id,
            first,
            day(2022, 3),
            view: const MapShown.year(2021),
          ),
        ),
        (
          'setDate (Change date, with two replaced rows)',
          (w) => w.setDate(id, mid, day(2023)),
        ),
        (
          'notThereFrom',
          (w) =>
              w.notThereFrom(id, last, date: day(2025), view: MapShown.today),
        ),
        ('back', (w) => w.back(down, lastDown, date: day(2026))),
        ('remove', (w) => w.remove(id, mid)),
      ];
      final before = await snapshot();
      for (final (name, call) in calls) {
        for (final failing in [
          _Failing(places, failDerive: true),
          _Failing(places, failOnWrite: 1),
        ]) {
          await expectLater(
            call(failing),
            throwsStateError,
            reason: '$name, ${failing.failDerive ? 'derive' : 'first write'}',
          );
          expect(
            await snapshot(),
            before,
            reason: '$name: nothing stored after the failure',
          );
        }
        // The same call is a valid one: undone, it writes.
        try {
          await data.db.transaction(() async {
            await call(places);
            expect(await snapshot(), isNot(before), reason: name);
            throw const _Undo();
          });
        } on _Undo {
          // Undone.
        }
      }
      expect(await snapshot(), before);
      // Changed on 2026-12-06 by S05-25 AC3: "Change date" on a replaced
      // row ("setDate (a replaced row)" above) is refused as invalid
      // (S05-6 AC6), so it writes nothing to roll back: it left the calls
      // and is pinned refused here, by the failing writes too.
      for (final w in [places, _Failing(places, failDerive: true)]) {
        await expectLater(
          w.setDate(id, r1, day(2020)),
          throwsRefused(WriteRefusalReason.invalid),
        );
        expect(await snapshot(), before);
      }
    });

    test('QA S05-9 AC1: the boundary\'s change and "Add to the 2023 map?" '
        'roll back whole too', () async {
      await seedBoundary(propertyId, [
        _row('b1', day(2024, 3, 3), outline(1), order: 1),
      ]);
      final h = await boundaryHistory(propertyId);
      final add = offerYearAdd(h, _y2023, _today)!;
      final before = await snapshot();
      final failing = _Failing(boundary, failDerive: true);
      await expectLater(
        failing.fix(propertyId, ShownDates.of(h.today!), outline(9)),
        throwsStateError,
      );
      // addToYear is BoundaryPlaceWrites' own: a failing write is forced
      // through a sink-free path: a trigger that aborts the insert.
      await data.db.customStatement(
        'CREATE TEMP TRIGGER qa_fail AFTER INSERT ON property_boundaries '
        "BEGIN SELECT RAISE(ABORT, 'qa'); END",
      );
      await expectLater(
        boundary.addToYear(propertyId, add, year: 2023, shape: outline(9)),
        throwsA(isA<Exception>()),
      );
      await data.db.customStatement('DROP TRIGGER qa_fail');
      expect(await snapshot(), before);
    });
  });

  group('QA S05-9 AC2 to AC4 (round 5): the refusals\' order, and nothing '
      'written', () {
    test('QA S05-9 AC2 to AC4: gone comes before changed, and changed '
        'before invalid, for every function', () async {
      final id = await withReplaced();
      final h = await featureHistory(id);
      final mid = ShownDates.of(h.placeWithId('mid')!);
      final last = ShownDates.of(h.placeWithId('last')!);
      final down = ShownDates.of(h.placeWithId('down')!);
      ShownDates stale(ShownDates s) =>
          ShownDates(id: s.id, from: day(2001), next: s.next);
      final line = LineGeometry([GeoPoint(30, -98), GeoPoint(30.01, -98.01)]);
      // Each call is stale (dates no one stored) and invalid (another
      // kind, a future date, a year before 0, or the last shape).
      final calls =
          <(String, Future<Object?> Function(ShownDates Function(ShownDates)))>[
            ('fix', (s) => places.fix(id, s(mid), line)),
            (
              'moved',
              (s) => places.moved(id, s(down), date: day(2027), shape: spot(9)),
            ),
            (
              'movedLater',
              (s) => places.movedLater(
                id,
                s(mid),
                date: day(2023, 6),
                shape: spot(9),
                view: _y2023,
              ),
            ),
            ('setDate', (s) => places.setDate(id, s(mid), DateTime.utc(-1))),
            (
              'notThereFrom',
              (s) => places.notThereFrom(
                id,
                s(mid),
                date: day(2027),
                view: MapShown.today,
              ),
            ),
            ('back', (s) => places.back(id, s(last), date: day(2027))),
          ];
      final before = await snapshot();
      for (final (name, call) in calls) {
        await expectLater(
          call(stale),
          throwsRefused(WriteRefusalReason.changed),
          reason: '$name: stale and invalid',
        );
        await expectLater(
          call((s) => s),
          throwsRefused(WriteRefusalReason.invalid),
          reason: '$name: invalid only',
        );
      }
      expect(await snapshot(), before);
      // A row that isn't live: gone, before its stale dates.
      await expectLater(
        places.fix(id, ShownDates(id: 'no-such-row', from: day(2001)), line),
        throwsRefused(WriteRefusalReason.gone),
      );
      // The feature deleted: gone, before anything else.
      await features.softDelete(id);
      final deleted = await snapshot();
      for (final (name, call) in calls) {
        await expectLater(
          call(stale),
          throwsRefused(WriteRefusalReason.gone),
          reason: '$name: deleted, stale and invalid',
        );
      }
      expect(await snapshot(), deleted);
    });

    test('QA S05-9 AC2, AC3: a feature with no placement (raw rows): the '
        'row made first is rolled back when the change is refused as '
        'changed, and a deleted one is gone with nothing made', () async {
      Future<String> raw(String id) async {
        await data.db.customStatement(
          'INSERT INTO map_features (id, created_at, created_by, '
          'updated_at, updated_by, property_id, type, geometry, name) '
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
            'From elsewhere $id',
          ],
        );
        return id;
      }

      final id = await raw('raw-1');
      final before = await snapshot();
      await expectLater(
        places.fix(
          id,
          ShownDates(id: firstPlacementId(id), from: day(2020)),
          spot(9),
        ),
        throwsRefused(WriteRefusalReason.changed),
      );
      expect(await snapshot(), before);
      final gone = await raw('raw-2');
      await data.db.customStatement(
        'UPDATE map_features SET deleted_at = ? WHERE id = ?',
        ['2020-03-15T10:00:00.000Z', gone],
      );
      final deleted = await snapshot();
      await expectLater(
        places.fix(gone, ShownDates(id: firstPlacementId(gone)), spot(9)),
        throwsRefused(WriteRefusalReason.gone),
      );
      expect(await snapshot(), deleted);
    });
  });

  group('QA S05-9 AC2 (round 5, D40): a box opened, the rows changed '
      'underneath, then the write', () {
    test('QA S05-9 AC2: over seeded boxes and every way the rows can '
        'change, a write is refused as changed exactly when the dates shown '
        'no longer hold, writes nothing when refused, and otherwise '
        'changes only days the box named', () async {
      final random = Random(5091);
      final outcomes = <String, int>{};
      void count(String key) => outcomes[key] = (outcomes[key] ?? 0) + 1;
      var shapes = 5000;
      for (var n = 0; n < 300; n++) {
        final rows = _randomHistory(random, _today, () => spot(++shapes));
        final id = await seedFeature(rows, prefix: 'd$n-');
        final h0 = await featureHistory(id);
        // The box: a view, its place, an offered answer and its date.
        final views = [
          MapShown.today,
          MapShown.year(2012 + random.nextInt(_today.year - 2012)),
          MapShown.on(_randomDay(random, 2012, _today)),
        ];
        final view = views[random.nextInt(views.length)];
        final shown = h0.shownIn(view);
        if (shown == null) continue;
        final q = PlaceQuestion(
          shown: shown,
          view: view,
          today: _today,
          addedOn: day(2009),
        );
        final offered = [
          for (final a in PlaceAnswer.values)
            if (offerFor(a, q) case final Offered o) (a, o),
        ];
        final (answer, offer) = offered[random.nextInt(offered.length)];
        final date = _dateIn(random, offer);
        final named = changedDates(q, answer, date: date);
        final box = ShownDates.of(shown);
        // Underneath.
        final mutation = await _mutate(
          random,
          data,
          id,
          shown.id,
          h0,
          () => spot(++shapes),
        );
        await features.deriveGeometry(id);
        final h1 = await featureHistory(id);
        final stored = ShownDates.inHistory(h1, box.id);
        final rows1 = await rawFeature(id);
        final changes1 = (await changesOf('map_feature_placements')).length;
        final newShape = spot(++shapes);
        Object? error;
        try {
          await switch (answer) {
            PlaceAnswer.fix => places.fix(id, box, newShape),
            PlaceAnswer.moved => places.moved(
              id,
              box,
              date: date!,
              shape: newShape,
            ),
            PlaceAnswer.movedLater => places.movedLater(
              id,
              box,
              date: date!,
              shape: newShape,
              view: view,
            ),
            PlaceAnswer.notThereYet => places.setDate(
              id,
              box,
              date,
              view: view,
            ),
            PlaceAnswer.noLongerThere => places.notThereFrom(
              id,
              box,
              date: date!,
              view: view,
            ),
            PlaceAnswer.back => places.back(id, box, date: date!),
          };
        } catch (e) {
          error = e;
        }
        final reason = '$mutation; ${answer.name} on $view with $date: $h0';
        final expectedReason = stored == null
            ? WriteRefusalReason.gone
            : stored != box
            ? WriteRefusalReason.changed
            : null;
        if (error != null) {
          expect(error, isA<WriteRefused>(), reason: '$error: $reason');
          final why = (error as WriteRefused).reason;
          if (expectedReason != null) {
            expect(why, expectedReason, reason: reason);
          } else {
            expect(why, WriteRefusalReason.invalid, reason: reason);
          }
          expect(await rawFeature(id), rows1, reason: 'nothing: $reason');
          expect(
            (await changesOf('map_feature_placements')).length,
            changes1,
            reason: reason,
          );
          count('${mutation.name}: ${why.name}');
          continue;
        }
        expect(expectedReason, isNull, reason: 'succeeded: $reason');
        // The days it changed, from the rows as they were under the box.
        final days = _days(_today);
        final was = _states(rows1, days);
        final now = _states(await rawFeature(id), days);
        for (var i = 0; i < days.length; i++) {
          if (was[i] != now[i] && !named.contains(addDays(_base, i))) {
            fail('${days[i]} changed outside $named: $reason');
          }
        }
        count('${mutation.name}: written');
      }
      // Every way the rows change was tried, and each outcome seen.
      for (final kind in _Mutation.values) {
        expect(
          outcomes.keys.where((k) => k.startsWith('${kind.name}:')),
          isNotEmpty,
          reason: '$outcomes',
        );
      }
      expect(outcomes.keys.where((k) => k.endsWith('changed')), isNotEmpty);
      expect(outcomes.keys.where((k) => k.endsWith('written')), isNotEmpty);
      expect(outcomes.keys.where((k) => k.endsWith('gone')), isNotEmpty);
      // ignore: avoid_print
      print('QA S05-9 AC2 outcomes: $outcomes');
    });

    // Split on 2026-12-06 by S05-25 AC3 (T3): this "Remove this change"
    // half stays "(as built)" until the sync design pass; its "Change
    // date" half ("a place that becomes replaced moves alone on "Change
    // date"") is now refused, and is the next test, without "(as built)".
    test(
      'QA S05-9 AC2 (as built, observation 31): the dates shown don\'t '
      'say whether the row counts. A replaced row whose replacing row is '
      'removed underneath counts again with the same dates, so "Remove '
      'this change", which changed no day when shown, removes a place',
      () async {
        // The box: "r" is replaced by "q" on 2022 (S05-6 AC6).
        final id = await seedFeature([
          _row('a', null, spot(1), order: 1),
          _row('r', day(2022), spot(2), order: 2),
          _row('q', day(2022), spot(3), order: 3),
          _row('b', day(2024), spot(4), order: 4),
        ]);
        final h0 = await featureHistory(id);
        final box = ShownDates.inHistory(h0, 'r')!;
        expect(h0.replaced.single.id, 'r');
        // Underneath, "q" is removed: "r" counts, with the same dates.
        await data.writer.softDelete(
          data.db.mapFeaturePlacements,
          'q',
          data.stamps.stamp,
        );
        final h1 = await featureHistory(id);
        expect(ShownDates.inHistory(h1, 'r'), box);
        await places.remove(id, box);
        final after = await featureHistory(id);
        // 2022 and 2023 were "r"'s; now they are "a"'s.
        expect(h1.onDate(day(2023))!.id, 'r');
        expect(after.onDate(day(2023))!.id, 'a');
      },
    );

    // Observation 31's "Change date" half, until 2026-12-06 "(as built)":
    // "p" moved alone, so 2022 stayed "q"'s and 2023 became "p"'s. S05-25
    // AC3 refuses it (T3).
    test('QA S05-9 AC2, S05-25 AC3 (observation 31): a place that becomes '
        'replaced after its "Change date" box opened keeps the dates shown, '
        'and "Change date" on it is refused as invalid, writing nothing: a '
        'replaced row takes "Remove this change" only', () async {
      // The box: "p" counts on 2022 to 2023 ("Change date" to 2023).
      final other = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('p', day(2022), spot(2), order: 2),
        _row('b', day(2024), spot(4), order: 4),
      ], prefix: 'x-');
      final p0 = await featureHistory(other);
      final pBox = ShownDates.of(p0.placeWithId('x-p')!);
      // Underneath, another row on 2022, created later, replaces it.
      data.stamps.now = _now;
      await data.writer.insert(
        data.db.mapFeaturePlacements,
        MapFeaturePlacementsCompanion(
          id: const Value('x-q'),
          propertyId: Value(propertyId),
          mapFeatureId: Value(other),
          effectiveFrom: const Value('2022-01-01'),
          geometry: Value(toGeoJson(spot(3))),
        ),
        data.stamps.stamp,
      );
      final p1 = await featureHistory(other);
      expect(ShownDates.inHistory(p1, 'x-p'), pBox);
      expect([for (final r in p1.replaced) r.id], ['x-p']);
      final before = await snapshot();
      await expectLater(
        places.setDate(other, pBox, day(2023)),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await snapshot(), before);
      // 2022 to 2023 stay "q"'s, as the rows were.
      final p2 = await featureHistory(other);
      expect(p2.onDate(day(2022, 6))!.id, 'x-q');
      expect(p2.onDate(day(2023, 6))!.id, 'x-q');
      expect([for (final r in p2.replaced) r.id], ['x-p']);
    });

    // Observation 31's "It's back" half was closed "No change" by the
    // analyst on 2026-12-06 (D41: a write names only its own field), so
    // the name lost "(as built)" in QA round 7 (T3).
    test('QA S05-9 AC2 (observation 31, no change by D41): "It\'s back" puts '
        'back the shape as stored, not the one the box showed, when only the '
        'shape changed underneath (D40 names dates only)', () async {
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('down', day(2024), null, order: 2),
      ]);
      final h0 = await featureHistory(id);
      final box = ShownDates.of(h0.placeWithId('a')!);
      await data.writer.update(
        data.db.mapFeaturePlacements,
        'a',
        MapFeaturePlacementsCompanion(geometry: Value(toGeoJson(spot(7)))),
        data.stamps.stamp,
      );
      await places.back(id, box, date: day(2025));
      expect((await featureHistory(id)).today!.shape, spot(7));
    });
  });

  group('QA S05-9 AC5, AC6 (round 5): the stored rows, read without '
      'changedDates or PlaceHistory', () {
    Future<Map<String, int>> run({
      required int seed,
      required int histories,
      required bool forBoundary,
    }) async {
      final random = Random(seed);
      final stats = <String, int>{};
      void count(String key) => stats[key] = (stats[key] ?? 0) + 1;
      var shapes = 10000;
      Geometry nextShape() =>
          forBoundary ? outline(++shapes % 4000) : spot(++shapes);
      final write = forBoundary ? boundary : places;
      final todays = [day(2026, 12, 5), day(2026), day(2024, 2, 29)];
      for (var n = 0; n < histories; n++) {
        final today = todays[random.nextInt(todays.length)];
        final now = today.add(const Duration(hours: 15));
        final rows = _randomHistory(random, today, nextShape);
        late final String id;
        if (forBoundary) {
          // Changed on 2026-12-06 by S05-8 AC9: the boundary's writes keep
          // the plain case from its added date, which for rows with no
          // first row is the day the property was added. Each property is
          // added on Jan 1, 2009, as each feature is (`seedFeature`), so no
          // seeded today is that day.
          data.stamps.now = DateTime.utc(2009, 1, 1, 12);
          id = (await data.property('P$seed-$n')).id;
          await seedBoundary(id, rows, prefix: 's$seed-$n-', now: now);
        } else {
          id = await seedFeature(rows, prefix: 's$seed-$n-', now: now);
        }
        Future<List<_Raw>> raw() =>
            forBoundary ? rawBoundary(id) : rawFeature(id);
        Future<String?> copy() =>
            forBoundary ? boundaryCopy(id) : featureCopy(id);
        final h = forBoundary
            ? await boundaryHistory(id)
            : await featureHistory(id);
        final before = await raw();
        final days = _days(today);
        final was = _states(before, days);
        final table = forBoundary
            ? 'property_boundaries'
            : 'map_feature_placements';
        final changesBefore = await changesOf(table);
        final stamp = data.stamps.stamp;

        /// Runs [change] undone and checks the rows it left: the days
        /// against [expected], the derived copy, the stamps and changes.
        Future<void> check(
          String what,
          Future<Object?> Function() change,
          List<String?> Function()? expected,
        ) async {
          List<_Raw>? after;
          String? derived;
          List<(String, String, String?, String?)>? changes;
          Object? error;
          try {
            await data.db.transaction(() async {
              try {
                await change();
              } on WriteRefused catch (e) {
                error = e;
              }
              after = await raw();
              derived = await copy();
              changes = await changesOf(table);
              throw const _Undo();
            });
          } on _Undo {
            // Undone.
          }
          final reason = '$what: $h';
          if (expected == null) {
            expect(
              error,
              refusedWith(WriteRefusalReason.invalid),
              reason: reason,
            );
            expect(after, before, reason: reason);
            count('$what refused');
            return;
          }
          expect(error, isNull, reason: reason);
          final now = _states(after!, days);
          final want = expected();
          for (var i = 0; i < days.length; i++) {
            if (now[i] != want[i]) {
              fail(
                '$reason\n${days[i]}: was ${was[i]}, now ${now[i]}, '
                'expected ${want[i]}',
              );
            }
          }
          // The derived copy (S05-1 AC4): the latest live row with a
          // shape; for the boundary, the latest live row.
          final live = _live(after!);
          expect(
            derived,
            forBoundary
                ? live.last.shape
                : live.lastWhere((r) => r.shape != null).shape,
            reason: 'derived: $reason',
          );
          // Stamps and changes (AC5, M10).
          final old = {for (final r in before) r.id: r};
          final expectedChanges = <(String, String, String?, String?)>{};
          for (final r in after!) {
            final o = old[r.id];
            if (o == null) {
              expect(r.createdAt, stamp.at, reason: 'new ${r.id}: $reason');
              expect(r.deletedAt, isNull, reason: reason);
              continue;
            }
            final touched =
                o.from != r.from ||
                o.shape != r.shape ||
                o.deletedAt != r.deletedAt;
            if (!touched) {
              expect(r, o, reason: 'untouched ${r.id}: $reason');
              continue;
            }
            expect(r.updatedAt, stamp.at, reason: 'stamped ${r.id}: $reason');
            expect(r.updatedBy, stamp.by, reason: reason);
            if (o.deletedAt == null && r.deletedAt != null) {
              expect(r.deletedAt, stamp.at, reason: reason);
            }
            if (o.from != r.from) {
              expectedChanges.add((
                r.id,
                'effective_from',
                o.from == null ? null : _json(o.from!),
                r.from == null ? null : _json(r.from!),
              ));
            }
            if (o.shape != r.shape) {
              expectedChanges.add((
                r.id,
                forBoundary ? 'boundary' : 'geometry',
                o.shape == null ? null : _json(o.shape!),
                r.shape == null ? null : _json(r.shape!),
              ));
            }
          }
          final newChanges = changes!.skip(changesBefore.length).toList();
          expect(newChanges.toSet(), expectedChanges, reason: reason);
          expect(newChanges, hasLength(expectedChanges.length), reason: reason);
          count(what);
        }

        List<String?> fill(DateTime? from, DateTime? last, String? value) {
          final out = [...was];
          final a = from == null ? 0 : from.difference(_base).inDays;
          final b = last == null
              ? days.length - 1
              : last.difference(_base).inDays;
          for (var i = max(a, 0); i <= b && i < days.length; i++) {
            out[i] = value;
          }
          return out;
        }

        // The answers, on each view's place (design 6.3's table).
        for (final view in [
          MapShown.today,
          MapShown.year(today.year),
          MapShown.year(2012 + random.nextInt(today.year - 2012)),
          MapShown.on(_randomDay(random, 2011, today)),
        ]) {
          final shown = h.shownIn(view);
          if (shown == null) continue;
          final box = ShownDates.of(shown);
          final q = PlaceQuestion(
            shown: shown,
            view: view,
            today: today,
            addedOn: forBoundary ? null : day(2009),
          );
          for (final answer in PlaceAnswer.values) {
            final offer = offerFor(answer, q);
            if (offer is! Offered) continue;
            final date = _dateIn(random, offer);
            final shape = nextShape();
            final text = toGeoJson(shape);
            final first = shown.firstDay;
            final (call, expected) = switch (answer) {
              PlaceAnswer.fix => (
                () => write.fix(id, box, shape),
                () => fill(first, shown.lastDay, text),
              ),
              PlaceAnswer.moved => (
                () => write.moved(id, box, date: date!, shape: shape),
                () => fill(date, null, text),
              ),
              PlaceAnswer.movedLater => (
                () => write.movedLater(
                  id,
                  box,
                  date: date!,
                  shape: shape,
                  view: view,
                ),
                () => fill(first, addDays(date!, -1), text),
              ),
              PlaceAnswer.notThereYet => (
                () => write.setDate(id, box, date, view: view),
                () => fill(null, addDays(date!, -1), null),
              ),
              PlaceAnswer.noLongerThere => (
                () => write.notThereFrom(id, box, date: date!, view: view),
                () => fill(date, null, null),
              ),
              PlaceAnswer.back => (
                () => write.back(id, box, date: date!),
                () => fill(date, null, shown.placement.shapeText),
              ),
            };
            await check(answer.name, call, expected);
          }
        }

        // "Change date" and "Remove this change" on every row, the
        // replaced ones included (observation 27).
        final live = _live(before);
        final counting = {for (final r in _counting(before)) r.id};
        final groups = <String?>[
          for (final r in live)
            if (counting.contains(r.id)) r.from,
        ];
        for (final r in live) {
          final box = ShownDates.inHistory(h, r.id)!;
          final g = groups.indexOf(r.from);
          final prev = g == 0 ? null : groups[g - 1];
          final next = g + 1 < groups.length ? groups[g + 1] : null;
          final f = r.from == null ? null : _dayOf(r.from!);
          final isCounting = counting.contains(r.id);
          // The place [r] holds (or its date's place holds) until.
          final nextDay = next == null ? null : _dayOf(next);
          final lastDay = nextDay == null ? null : addDays(nextDay, -1);

          // Remove: refused exactly when no counted row with a shape is
          // left; a replaced row changes no day; a counted one changes
          // only its own days.
          final rest = [
            for (final o in before)
              if (o.id != r.id) o,
          ];
          final shapeLeft = _counting(rest).any((o) => o.shape != null);
          await check(
            'remove${isCounting ? '' : ' replaced'}',
            () => write.remove(id, box),
            !shapeLeft
                ? null
                : () {
                    final out = _states(rest, days);
                    if (!isCounting) {
                      expect(out, was, reason: 'remove replaced ${r.id}');
                    } else {
                      final inside = fill(f, lastDay, '*');
                      for (var i = 0; i < days.length; i++) {
                        if (inside[i] != '*') {
                          expect(
                            out[i],
                            was[i],
                            reason: 'remove ${r.id}: ${days[i]} outside',
                          );
                        }
                      }
                    }
                    return out;
                  },
          );

          // Change date: a day strictly between the dates before and
          // after, not its own, up to today; or the beginning.
          final lo = prev == null ? _base : addDays(_dayOf(prev), 1);
          // From the beginning only for the first date's rows, and not for
          // a "not there" row (D05-3, below).
          final first = g == 0 && f != null && r.shape != null;
          final hi = nextDay == null ? today : addDays(nextDay, -1);
          DateTime? d;
          if (first && random.nextInt(4) == 0) {
            d = null;
          } else {
            if (hi.isBefore(lo)) continue;
            d = addDays(lo, random.nextInt(hi.difference(lo).inDays + 1));
            if (d == f) continue;
          }
          final shape = r.shape;
          final List<String?> Function()? expected;
          if (isCounting) {
            if (d == null) {
              expected = () => fill(null, addDays(f!, -1), shape);
            } else if (f != null && d.isBefore(f)) {
              expected = () => fill(d, addDays(f, -1), shape);
            } else {
              // Later: its days before d are the place before's, or
              // nothing; the rows it replaced go with it.
              final index = f == null ? 0 : f.difference(_base).inDays;
              final prior = index > 0 ? was[index - 1] : null;
              expected = () => fill(f, addDays(d!, -1), prior);
            }
          } else {
            // Changed on 2026-12-06 by S05-25 AC3: a replaced row takes
            // "Remove this change" only (S05-6 AC6), so "Change date" on it
            // is refused as invalid and writes nothing, where it moved the
            // row alone to its new date.
            expected = null;
          }
          await check(
            'setDate${isCounting ? '' : ' replaced'}',
            () => write.setDate(id, box, d),
            expected,
          );
        }
      }
      return stats;
    }

    test('QA S05-9 AC6, AC5: features, seeds 1, 2 and 3: each change '
        'alters exactly the days design 6.3\'s table gives it, and the '
        'derived column, stamps and changes follow', () async {
      final all = <String, int>{};
      for (final seed in [1, 2, 3]) {
        final stats = await run(seed: seed, histories: 60, forBoundary: false);
        stats.forEach((k, v) => all[k] = (all[k] ?? 0) + v);
      }
      for (final answer in PlaceAnswer.values) {
        expect(all[answer.name] ?? 0, greaterThan(15), reason: '$all');
      }
      // S05-25 AC3 (2026-12-06): "setDate replaced" is now always refused.
      for (final key in [
        'remove',
        'remove replaced',
        'remove refused',
        'setDate',
        'setDate replaced refused',
      ]) {
        expect(all[key] ?? 0, greaterThan(5), reason: '$key: $all');
      }
      expect(all['setDate replaced'], isNull, reason: '$all');
      // ignore: avoid_print
      print('QA S05-9 AC6 features: $all');
    });

    test('QA S05-9 AC6, AC5: the boundary, seed 4', () async {
      final stats = await run(seed: 4, histories: 50, forBoundary: true);
      for (final answer in PlaceAnswer.values) {
        expect(stats[answer.name] ?? 0, greaterThan(3), reason: '$stats');
      }
      // S05-25 AC3 (2026-12-06): refused now, as for features.
      expect(
        stats['setDate replaced refused'] ?? 0,
        greaterThan(3),
        reason: '$stats',
      );
      expect(stats['setDate replaced'], isNull, reason: '$stats');
      // ignore: avoid_print
      print('QA S05-9 AC6 boundary: $stats');
    });

    test('QA S05-9 AC5: a change that changes nothing writes nothing: the '
        'same date, the same shape', () async {
      final id = await withReplaced();
      final h = await featureHistory(id);
      final mid = ShownDates.of(h.placeWithId('mid')!);
      final before = await snapshot();
      await places.setDate(id, mid, day(2022, 6, 14));
      await places.fix(id, mid, spot(4));
      expect(await snapshot(), before);
    });
  });

  group('QA S05-9 (round 5, D11): changes from another phone', () {
    test('QA S05-9 (D11): storeFromAnotherPhone skips the validations '
        '(a future date, another kind, the last shape), the dates shown '
        'and the deleted feature, and still stamps, keeps changes (M10) '
        'and derives the copy (D7)', () async {
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('b', day(2024), spot(2), order: 2),
      ]);
      final h = await featureHistory(id);
      final line = LineGeometry([GeoPoint(30, -98), GeoPoint(30.01, -98.01)]);
      // The dates the user saw here are no longer the stored ones; the
      // rows given have a date in the future, a shape of another kind,
      // and no place with a shape counts after them ("a" is removed).
      final after = await places.storeFromAnotherPhone(id, [
        place('b', day(2027), line, order: 2),
        place('c', day(2030), null, order: 3),
      ]);
      expect({for (final r in after) r.id}, {'b', 'c'});
      expect(
        ShownDates.inHistory(PlaceHistory(after), 'b'),
        isNot(ShownDates.inHistory(h, 'b')),
      );
      final raw = {for (final r in await rawFeature(id)) r.id: r};
      expect(raw['a']!.deletedAt, data.stamps.stamp.at);
      expect(raw['b']!.from, '2027-01-01');
      expect(raw['b']!.updatedAt, data.stamps.stamp.at);
      expect(raw['c']!.createdAt, data.stamps.stamp.at);
      // M10: one changes row per field changed, with the earlier value.
      expect(
        {
          for (final c in await changesOf('map_feature_placements'))
            if (c.$1 == 'b') (c.$2, c.$3),
        },
        {
          ('effective_from', _json('2024-01-01')),
          ('geometry', _json(toGeoJson(spot(2)))),
        },
      );
      // D7: the copy is the latest live shape.
      expect(await featureCopy(id), toGeoJson(line));
      // The parent's deletion is skipped too (design 6.6): a row moved on
      // another phone stays live under a deleted feature.
      await features.softDelete(id);
      await places.storeFromAnotherPhone(id, [
        place('remote', day(2026), spot(5), order: 4),
      ]);
      expect(
        [
          for (final r in await rawFeature(id))
            if (r.deletedAt == null) r.id,
        ],
        ['remote'],
      );
    });

    test('QA S05-9 (D11, as built, observation 34): a row given that is '
        'stored deleted (a restore by merge) isn\'t handled: the insert '
        'fails on its id and nothing is stored', () async {
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('b', day(2024), spot(2), order: 2),
      ]);
      await data.writer.softDelete(
        data.db.mapFeaturePlacements,
        'b',
        data.stamps.stamp,
      );
      final before = await snapshot();
      await expectLater(
        places.storeFromAnotherPhone(id, [
          place('a', null, spot(1), order: 1),
          place('b', day(2024), spot(2), order: 2),
        ]),
        throwsA(anything),
      );
      expect(await snapshot(), before);
    });
  });

  group('QA S05-9 (round 7): D05-3 and observation 33, retest', () {
    test('QA S05-9 AC4 (round 7, D05-3): the boundary\'s "not there" row '
        '("No boundary from") takes no "from the beginning" either: refused '
        'as invalid, nothing written; a date is taken, and a boundary row '
        'with an outline still takes none', () async {
      await seedBoundary(propertyId, [
        _row('b1', null, outline(1), order: 1),
        _row('b2', day(2018), outline(2), order: 2),
        _row('none', day(2020), null, order: 3),
      ]);
      final h = await boundaryHistory(propertyId);
      expect(h.today, isNull);
      final before = await snapshot();
      await expectLater(
        boundary.setDate(
          propertyId,
          ShownDates.of(h.placeWithId('none')!),
          null,
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await snapshot(), before);
      expect((await boundaryHistory(propertyId)).today, isNull);

      await boundary.setDate(
        propertyId,
        ShownDates.of(h.placeWithId('none')!),
        day(2021),
      );
      final h2 = await boundaryHistory(propertyId);
      expect(h2.onDate(day(2020, 6))!.id, 'b2');
      expect(h2.today, isNull);
      await boundary.setDate(
        propertyId,
        ShownDates.of(h2.placeWithId('b2')!),
        null,
      );
      final h3 = await boundaryHistory(propertyId);
      expect(h3.onDate(day(2010))!.id, 'b2');
      expect(h3.today, isNull);
    });

    test('QA S05-9 AC2 to AC4 (round 7, D05-3): the null-date refusal keeps '
        'the order gone, changed, invalid: a deleted feature is gone, stale '
        'dates are changed, and only then is no date invalid', () async {
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('down', day(2020), null, order: 2),
      ]);
      final h = await featureHistory(id);
      final shown = ShownDates.of(h.placeWithId('down')!);
      final stale = ShownDates(id: 'down', from: day(2019), next: shown.next);
      final before = await snapshot();
      await expectLater(
        places.setDate(id, stale, null),
        throwsRefused(WriteRefusalReason.changed),
      );
      await expectLater(
        places.setDate(id, shown, null),
        throwsRefused(WriteRefusalReason.invalid),
      );
      // With a past year's view ("It wasn't there yet"), no date is
      // refused by the answer's own check.
      await expectLater(
        places.setDate(
          id,
          ShownDates.of(h.placeWithId('a')!),
          null,
          view: _y2023,
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await snapshot(), before);
      await features.softDelete(id);
      final deleted = await snapshot();
      await expectLater(
        places.setDate(id, shown, null),
        throwsRefused(WriteRefusalReason.gone),
      );
      expect(await snapshot(), deleted);
    });

    test('QA S05-9 AC4 (round 7, observation 33): on today\'s map, "It '
        'moved" and "No longer there" about a place today\'s map doesn\'t '
        'show (an earlier place with a shape) are refused as invalid; '
        '"It\'s back", exempt from the view check, is still refused about '
        'a place that is on today\'s map, by its own offer', () async {
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('b', day(2024), spot(2), order: 2),
      ]);
      final h = await featureHistory(id);
      expect(h.today!.id, 'b');
      final earlier = ShownDates.of(h.placeWithId('a')!);
      final before = await snapshot();
      for (final (name, change) in <(String, Future<Object?> Function())>[
        (
          'moved',
          () => places.moved(id, earlier, date: day(2025), shape: spot(8)),
        ),
        (
          'notThereFrom',
          () => places.notThereFrom(
            id,
            earlier,
            date: day(2025),
            view: MapShown.today,
          ),
        ),
        (
          'back',
          () => places.back(
            id,
            ShownDates.of(h.placeWithId('b')!),
            date: day(2025),
          ),
        ),
      ]) {
        await expectLater(
          change(),
          throwsRefused(WriteRefusalReason.invalid),
          reason: name,
        );
        expect(await snapshot(), before, reason: name);
      }
      // The place today's map shows still takes both.
      final shown = ShownDates.of(h.placeWithId('b')!);
      final rows = await places.notThereFrom(
        id,
        shown,
        date: day(2025),
        view: MapShown.today,
      );
      expect(PlaceHistory(rows).today, isNull);
      // And "It's back" on the place before the "not there" row.
      final h2 = await featureHistory(id);
      final back = await places.back(
        id,
        ShownDates.of(h2.placeWithId('b')!),
        date: day(2026),
      );
      expect(PlaceHistory(back).today!.shape, spot(2));
    });

    test('QA S05-9 AC4 (round 7, observation 33): on a date, "No longer '
        'there" about a place the visit doesn\'t show (a later one) is '
        'refused as invalid, as before the fix', () async {
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('b', day(2024), spot(2), order: 2),
      ]);
      final h = await featureHistory(id);
      final visit = MapShown.on(day(2023, 6));
      expect(h.shownIn(visit)!.id, 'a');
      final before = await snapshot();
      await expectLater(
        places.notThereFrom(
          id,
          ShownDates.of(h.placeWithId('b')!),
          date: day(2025),
          view: visit,
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await snapshot(), before);
    });
  });

  group('QA S05-25 (round 10): the writes refuse what no screen offers', () {
    test('QA S05-25 AC2 (round 10): "Fix position" / "Fix the outline" on a '
        '"not there" row between two places is refused as invalid and '
        'writes nothing, with a shape of the wrong kind too; the order '
        'stays gone, changed, invalid (an id with no live row, a deleted '
        'feature or property is gone; stale dates are changed); the places '
        'either side of it still take a fix', () async {
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('gap', day(2022), null, order: 2),
        _row('b', day(2024), spot(2), order: 3),
      ]);
      await seedBoundary(propertyId, [
        _row('b1', null, outline(1), order: 1),
        _row('b-gap', day(2022), null, order: 2),
        _row('b2', day(2024), outline(2), order: 3),
      ]);
      final h = await featureHistory(id);
      final hb = await boundaryHistory(propertyId);
      expect(h.today!.id, 'b');
      expect(hb.today!.id, 'b2');
      final gap = ShownDates.of(h.placeWithId('gap')!);
      final bGap = ShownDates.of(hb.placeWithId('b-gap')!);
      final line = LineGeometry([GeoPoint(30.1, -98.1), GeoPoint(30.2, -98.2)]);
      final before = await snapshot();
      for (final (name, change, reason)
          in <(String, Future<Object?> Function(), WriteRefusalReason)>[
            (
              'feature',
              () => places.fix(id, gap, spot(9)),
              WriteRefusalReason.invalid,
            ),
            (
              'feature, a line',
              () => places.fix(id, gap, line),
              WriteRefusalReason.invalid,
            ),
            (
              'boundary',
              () => boundary.fix(propertyId, bGap, outline(9)),
              WriteRefusalReason.invalid,
            ),
            (
              'boundary, a point',
              () => boundary.fix(propertyId, bGap, spot(9)),
              WriteRefusalReason.invalid,
            ),
            (
              'feature, stale',
              () => places.fix(
                id,
                ShownDates(id: 'gap', from: day(2021), next: gap.next),
                spot(9),
              ),
              WriteRefusalReason.changed,
            ),
            (
              'boundary, stale',
              () => boundary.fix(
                propertyId,
                ShownDates(id: 'b-gap', from: bGap.from, next: day(2025)),
                outline(9),
              ),
              WriteRefusalReason.changed,
            ),
            (
              'feature, no such row',
              () => places.fix(
                id,
                ShownDates(id: 'nope', from: gap.from, next: gap.next),
                spot(9),
              ),
              WriteRefusalReason.gone,
            ),
          ]) {
        await expectLater(change(), throwsRefused(reason), reason: name);
        expect(await snapshot(), before, reason: name);
      }

      // The places either side of the gap, with a shape, are fixed.
      await places.fix(id, ShownDates.of(h.placeWithId('a')!), spot(7));
      await places.fix(id, ShownDates.of(h.placeWithId('b')!), spot(8));
      await boundary.fix(
        propertyId,
        ShownDates.of(hb.placeWithId('b1')!),
        outline(7),
      );
      final fixed = await featureHistory(id);
      expect(fixed.onDate(day(2021))!.shape, spot(7));
      expect(fixed.onDate(day(2023)), isNull);
      expect(fixed.today!.shape, spot(8));
      final fixedB = await boundaryHistory(propertyId);
      expect(fixedB.onDate(day(2021))!.shape, outline(7));
      expect(fixedB.onDate(day(2023)), isNull);

      // A deleted feature or property is gone first, whatever is asked.
      await features.softDelete(id);
      await data.writer.softDelete(
        data.db.properties,
        propertyId,
        data.stamps.stamp,
      );
      final deleted = await snapshot();
      await expectLater(
        places.fix(id, gap, spot(9)),
        throwsRefused(WriteRefusalReason.gone),
      );
      await expectLater(
        boundary.fix(propertyId, bGap, outline(9)),
        throwsRefused(WriteRefusalReason.gone),
      );
      expect(await snapshot(), deleted);
    });

    test('QA S05-25 AC3 (round 10): "Change date" on a replaced row keeps '
        'the order gone, changed, invalid (stale dates are changed, a '
        'deleted feature is gone); a replaced "not there" row, a future '
        'date, the row\'s own date, "It wasn\'t there yet" on a replaced '
        'row and a boundary row that became replaced after its box opened '
        'are all refused as invalid, writing nothing; "Remove this change" '
        'on the row that became replaced still removes it', () async {
      // "older" (a shape) and "down" ("not there") are replaced by "newer"
      // on 2024.
      final id = await seedFeature([
        _row('a', null, spot(1), order: 1),
        _row('older', day(2024), spot(2), order: 2),
        _row('down', day(2024), null, order: 3),
        _row('newer', day(2024), spot(3), order: 4),
      ]);
      final h = await featureHistory(id);
      expect([for (final r in h.replaced) r.id], ['older', 'down']);
      final older = ShownDates.inHistory(h, 'older')!;
      final down = ShownDates.inHistory(h, 'down')!;
      final before = await snapshot();
      for (final (name, change, reason)
          in <(String, Future<Object?> Function(), WriteRefusalReason)>[
            (
              'stale',
              () => places.setDate(
                id,
                ShownDates(id: 'older', from: day(2023), next: older.next),
                day(2023),
              ),
              WriteRefusalReason.changed,
            ),
            (
              'not there, a date',
              () => places.setDate(id, down, day(2023)),
              WriteRefusalReason.invalid,
            ),
            (
              'not there, no date',
              () => places.setDate(id, down, null),
              WriteRefusalReason.invalid,
            ),
            (
              'a future date',
              () => places.setDate(id, older, addDays(_today, 1)),
              WriteRefusalReason.invalid,
            ),
            (
              'its own date',
              () => places.setDate(id, older, day(2024)),
              WriteRefusalReason.invalid,
            ),
            (
              "It wasn't there yet, 2023",
              () => places.setDate(id, older, day(2024), view: _y2023),
              WriteRefusalReason.invalid,
            ),
          ]) {
        await expectLater(change(), throwsRefused(reason), reason: name);
        expect(await snapshot(), before, reason: name);
      }

      // The boundary: "p" counts when its box opens; underneath, a row
      // created later on its date replaces it, with the same dates shown.
      await seedBoundary(propertyId, [
        _row('b1', null, outline(1), order: 1),
        _row('p', day(2022), outline(2), order: 2),
        _row('b3', day(2024), outline(4), order: 3),
      ]);
      final opened = ShownDates.of(
        (await boundaryHistory(propertyId)).placeWithId('p')!,
      );
      data.stamps.now = _now;
      await data.writer.insert(
        data.db.propertyBoundaries,
        PropertyBoundariesCompanion(
          id: const Value('q'),
          propertyId: Value(propertyId),
          effectiveFrom: const Value('2022-01-01'),
          boundary: Value(toGeoJson(outline(3))),
        ),
        data.stamps.stamp,
      );
      final underneath = await boundaryHistory(propertyId);
      expect([for (final r in underneath.replaced) r.id], ['p']);
      expect(ShownDates.inHistory(underneath, 'p'), opened);
      final beforeBoundary = await snapshot();
      for (final date in [day(2023), day(2021), null]) {
        await expectLater(
          boundary.setDate(propertyId, opened, date),
          throwsRefused(WriteRefusalReason.invalid),
          reason: '$date',
        );
        expect(await snapshot(), beforeBoundary, reason: '$date');
      }
      // "Remove this change" on it, as before: 2022 stays "q"'s.
      await boundary.remove(propertyId, opened);
      final removed = await boundaryHistory(propertyId);
      expect(removed.replaced, isEmpty);
      expect(removed.onDate(day(2022, 6))!.id, 'q');

      // A deleted feature is gone first.
      await features.softDelete(id);
      final deleted = await snapshot();
      await expectLater(
        places.setDate(id, older, day(2023)),
        throwsRefused(WriteRefusalReason.gone),
      );
      expect(await snapshot(), deleted);
    });

    test('QA S05-25 AC3 (round 10, observation 27): "Change date" on the '
        'row that counts takes both rows it replaced with it, for a '
        'feature and for the boundary; they stay replaced and still take '
        'no date', () async {
      final id = await withReplaced(down: false);
      await seedBoundary(propertyId, [
        _row('first', null, outline(1), order: 1),
        _row('r1', day(2022, 6, 14), outline(2), order: 2),
        _row('r2', day(2022, 6, 14), outline(3), order: 3),
        _row('mid', day(2022, 6, 14), outline(4), order: 4),
        _row('last', day(2024, 3, 3), outline(5), order: 5),
      ], prefix: 'b-');
      for (final (write, parent, prefix, read)
          in <
            (PlaceWrites, String, String, Future<PlaceHistory> Function(String))
          >[
            (places, id, '', featureHistory),
            (boundary, propertyId, 'b-', boundaryHistory),
          ]) {
        final h = await read(parent);
        expect(
          [for (final r in h.replaced) r.id],
          ['${prefix}r1', '${prefix}r2'],
          reason: prefix,
        );
        await write.setDate(
          parent,
          ShownDates.of(h.placeWithId('${prefix}mid')!),
          day(2023, 2, 2),
        );
        final after = await read(parent);
        expect(after.placeWithId('${prefix}mid')!.firstDay, day(2023, 2, 2));
        expect(
          [for (final r in after.replaced) r.id],
          ['${prefix}r1', '${prefix}r2'],
          reason: prefix,
        );
        for (final r in after.replaced) {
          expect(r.effectiveFrom, day(2023, 2, 2), reason: r.id);
        }
        // 2022's second half is the first place's again.
        expect(after.onDate(day(2022, 7))!.id, '${prefix}first');
        final before = await snapshot();
        for (final r in ['${prefix}r1', '${prefix}r2']) {
          await expectLater(
            write.setDate(
              parent,
              ShownDates.inHistory(after, r)!,
              day(2022, 6, 14),
            ),
            throwsRefused(WriteRefusalReason.invalid),
            reason: r,
          );
        }
        expect(await snapshot(), before, reason: prefix);
      }
    });

    test('QA S05-25 AC4 (round 10): "Add to the 2023 map?" compares the add '
        'shown first: on a property whose boundary was removed, the add the '
        'rows give for the current year or a later one is invalid (not a '
        'past year) and any other add is changed; on a property whose '
        'current year has a boundary, any add for it is changed; a deleted '
        'property is gone with an add that still matches; nothing is '
        'written', () async {
      final removed = (await data.property('Removed')).id;
      await seedBoundary(removed, [
        _row('r-b1', null, outline(1), order: 1),
        _row('r-none', day(2020, 5, 5), null, order: 2),
      ]);
      final rh = await boundaryHistory(removed);
      expect(rh.today, isNull);
      // Past and current years alike, the rows give "from Jan 1".
      expect(yearAddOn(rh, 2023), YearAdd(day(2023)));
      expect(yearAddOn(rh, 2026), YearAdd(day(2026)));
      expect(offerYearAdd(rh, _y2023, _today), YearAdd(day(2023)));
      expect(offerYearAdd(rh, const MapShown.year(2026), _today), isNull);
      final before = await snapshot();
      for (final (year, add, reason) in [
        (2026, YearAdd(day(2026)), WriteRefusalReason.invalid),
        (2027, YearAdd(day(2027)), WriteRefusalReason.invalid),
        (2026, const YearAdd(null), WriteRefusalReason.changed),
        (2026, YearAdd(day(2023)), WriteRefusalReason.changed),
        (2023, const YearAdd(null), WriteRefusalReason.changed),
        (2023, YearAdd(day(2023, 1, 2)), WriteRefusalReason.changed),
      ]) {
        await expectLater(
          boundary.addToYear(removed, add, year: year, shape: outline(9)),
          throwsRefused(reason),
          reason: '$year, $add',
        );
        expect(await snapshot(), before, reason: '$year, $add');
      }

      // The current year has a boundary on this property: whatever add is
      // asked for it is stale (the rows give none).
      await seedBoundary(propertyId, [_row('b1', null, outline(1), order: 1)]);
      final h = await boundaryHistory(propertyId);
      expect(yearAddOn(h, 2026), isNull);
      final withOne = await snapshot();
      for (final add in [const YearAdd(null), YearAdd(day(2026))]) {
        await expectLater(
          boundary.addToYear(propertyId, add, year: 2026, shape: outline(9)),
          throwsRefused(WriteRefusalReason.changed),
          reason: '$add',
        );
      }
      expect(await snapshot(), withOne);

      // Gone first: the add still matches the rows, the year is past and
      // the shape good, but the property is deleted.
      await data.writer.softDelete(
        data.db.properties,
        removed,
        data.stamps.stamp,
      );
      final deleted = await snapshot();
      await expectLater(
        boundary.addToYear(
          removed,
          YearAdd(day(2023)),
          year: 2023,
          shape: outline(9),
        ),
        throwsRefused(WriteRefusalReason.gone),
      );
      expect(await snapshot(), deleted);
    });
  });

  group("QA S05-8 (round 12): the boundary's first row and its added "
      'date', () {
    /// The outline [view] shows, as a box would name it.
    Future<ShownDates> shownOn(String id, MapShown view) async =>
        ShownDates.of((await boundaryHistory(id)).shownIn(view)!);

    // Changed on 2026-12-07 by S05-28 AC3: the clock, `_now`, is 3 pm local
    // time on Dec 5, 2026, so today is Dec 5 in every zone; at 3 pm UTC it
    // was Dec 6 east of UTC+9. The assertions are as they were.
    test(
      'QA S05-8 (round 12, reading 1): through the writes, "No boundary '
      'from" Jun 1, 2026 and an outline drawn on today\'s map: the old '
      'outline holds until May 31, none from Jun 1 to yesterday, the new '
      'one from today; an edit the same day is the plain case (a fix)',
      () async {
        data.stamps.now = DateTime.utc(2025, 3, 3, 15);
        await data.properties.setBoundary(propertyId, outline(1));
        data.stamps.now = _now;
        await boundary.notThereFrom(
          propertyId,
          await shownOn(propertyId, MapShown.today),
          date: day(2026, 6),
          view: MapShown.today,
        );
        expect((await data.properties.getById(propertyId))!.boundary, isNull);
        await data.properties.setBoundary(propertyId, outline(2));
        final h = await boundaryHistory(propertyId);
        expect(h.rows, hasLength(3));
        expect(h.onDate(day(2026, 5, 31))!.shape, outline(1));
        expect(h.onDate(day(2026, 6)), isNull);
        expect(h.onDate(day(2026, 12, 4)), isNull);
        expect(h.today!.shape, outline(2));
        expect(h.today!.firstDay, _today);
        expect(h.inYear(2025)!.shape, outline(1));
        expect(
          (await data.properties.getById(propertyId))!.boundary,
          toGeoJson(outline(2)),
        );

        // The outline began today: "The property changed" today is refused,
        // and a fix is written to that row (S05-8 AC9's "the day the outline
        // shown began").
        final todays = await shownOn(propertyId, MapShown.today);
        await expectLater(
          boundary.moved(propertyId, todays, date: _today, shape: outline(3)),
          throwsRefused(WriteRefusalReason.invalid),
        );
        await boundary.fix(propertyId, todays, outline(3));
        final fixed = await boundaryHistory(propertyId);
        expect(fixed.rows, hasLength(3));
        expect(fixed.today!.shape, outline(3));
        expect(fixed.onDate(day(2026, 6)), isNull);
      },
    );

    test('QA S05-8 (round 12, reading 1): "No boundary from" Jan 1 of this '
        "year, then an outline drawn today: last year's map keeps the old "
        "outline; this year's map shows the new one, today's", () async {
      data.stamps.now = DateTime.utc(2025, 3, 3, 15);
      await data.properties.setBoundary(propertyId, outline(1));
      data.stamps.now = _now;
      await boundary.notThereFrom(
        propertyId,
        await shownOn(propertyId, MapShown.today),
        date: day(2026),
        view: MapShown.today,
      );
      await data.properties.setBoundary(propertyId, outline(2));
      final h = await boundaryHistory(propertyId);
      expect(h.inYear(2025)!.shape, outline(1));
      expect(h.inYear(2026)!.shape, outline(2));
      expect(h.onDate(day(2026, 12, 4)), isNull);
    });

    // Changed on 2026-12-07 by S05-8 AC11 (T3): this was observation 56's
    // "(as built)" test, which pinned "No boundary from" left out with no
    // reason. The reason is now `WhyNotOfferedKind.beganToday`, and the
    // box's line says it (`boundary_change_box_test.dart`, "S05-8 AC11").
    // Changed on 2026-12-07 by S05-28 AC3: the clock, `_now`, is 3 pm local
    // time on Dec 5, 2026, so today is Dec 5 in every zone; at 3 pm UTC it
    // was Dec 6 east of UTC+9. The assertions are as they were.
    test('QA S05-8 AC11 (round 12, observation 56): on the day an outline '
        "began (here drawn on today's map after \"No boundary from\"), \"No "
        "boundary from\" isn't offered, with the reason that the outline "
        'began today, and the write refuses it; the next day it is offered. '
        '"Remove it from every year" still takes the earlier outline '
        'too', () async {
      data.stamps.now = DateTime.utc(2025, 3, 3, 15);
      await data.properties.setBoundary(propertyId, outline(1));
      data.stamps.now = _now;
      await boundary.notThereFrom(
        propertyId,
        await shownOn(propertyId, MapShown.today),
        date: day(2026, 6),
        view: MapShown.today,
      );
      await data.properties.setBoundary(propertyId, outline(2));
      final h = await boundaryHistory(propertyId);
      final q = PlaceQuestion(
        shown: h.today!,
        view: MapShown.today,
        today: _today,
        addedOn: await data.properties.boundaryAddedOn(propertyId),
      );
      final offer = offerNoLongerThere(q);
      expect(
        offer,
        NotOffered(WhyNotOffered(WhyNotOfferedKind.beganToday, _today)),
      );
      expect(boundaryWhyNotOfferedLines([offer]), [
        'The property has had this boundary since today, so "No boundary '
            'from" can be chosen from tomorrow.',
      ]);
      await expectLater(
        boundary.notThereFrom(
          propertyId,
          await shownOn(propertyId, MapShown.today),
          date: _today,
          view: MapShown.today,
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      final tomorrow = PlaceQuestion(
        shown: h.today!,
        view: MapShown.today,
        today: day(2026, 12, 6),
      );
      expect(offerNoLongerThere(tomorrow).isOffered, isTrue);
      // The answer left removes Mar 2025's outline as well (a list that
      // could end one change is "Out of scope for v0.5.0").
      await data.properties.clearBoundary(propertyId);
      expect((await boundaryHistory(propertyId)).inYear(2025), isNull);
    });
  });

  group('QA S05-8 (round 13): D05-7 and D05-8 retest, AC10', () {
    /// The outline [view] shows, as a box would name it.
    Future<ShownDates> shownOn(String id, MapShown view) async =>
        ShownDates.of((await boundaryHistory(id)).shownIn(view)!);

    // Changed on 2026-12-07 by S05-28 AC3: the clock, `_now`, is 3 pm local
    // time on Dec 5, 2026, and the next day's clock is 3 pm local time on
    // Dec 6, so today is that day in every zone; at 3 pm UTC each was the
    // next day east of UTC+9. The assertions are as they were.
    test('QA S05-8 AC9, AC10 (round 13, D05-7 retest): round 12\'s steps: '
        '"Add to the 2023 map?" on a property added in 2009 that never had '
        'a boundary writes the first row (`firstBoundaryId`) from the '
        'beginning, created today; the added date is today, so "The '
        'property changed" is refused as invalid that day and "Fix the '
        'outline" is written', () async {
      data.stamps.now = _now;
      final add = offerYearAdd(
        await boundaryHistory(propertyId),
        _y2023,
        _today,
      );
      expect(add, const YearAdd(null));
      await boundary.addToYear(propertyId, add!, year: 2023, shape: outline(1));
      final rows = await rawBoundary(propertyId);
      expect(rows, hasLength(1));
      expect(rows.single.id, firstBoundaryId(propertyId));
      expect(rows.single.from, isNull);
      expect(rows.single.createdAt, _now);
      expect(await data.properties.boundaryAddedOn(propertyId), _today);
      for (final view in [_y2023, const MapShown.year(2009), MapShown.today]) {
        expect(
          (await boundaryHistory(propertyId)).shownIn(view)?.shape,
          outline(1),
          reason: '$view',
        );
      }
      final before = await snapshot();
      await expectLater(
        boundary.moved(
          propertyId,
          await shownOn(propertyId, MapShown.today),
          date: _today,
          shape: outline(2),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await snapshot(), before);
      await boundary.fix(
        propertyId,
        await shownOn(propertyId, MapShown.today),
        outline(2),
      );
      final after = await boundaryHistory(propertyId);
      expect(after.rows, hasLength(1));
      expect(after.today!.shape, outline(2));
      expect(await boundaryCopy(propertyId), toGeoJson(outline(2)));
      // The next day the edit asks, and "The property changed" is written.
      data.stamps.now = localMoment(2026, 12, 6);
      await boundary.moved(
        propertyId,
        await shownOn(propertyId, MapShown.today),
        date: day(2026, 12, 6),
        shape: outline(3),
      );
      expect((await boundaryHistory(propertyId)).rows, hasLength(2));
    });

    // Changed on 2026-12-07 by S05-28 AC3: the clock, `_now`, is 3 pm local
    // time on Dec 5, 2026 (today in every zone), and the added date expected
    // is the local date of the first row's created_at, derived as the app
    // reads it (D2), where it was Mar 3, 2025, which is Mar 4 east of
    // UTC+9. The clocks and the assertions are as they were.
    for (final how in ['No boundary yet', 'It changed later']) {
      test('QA S05-8 AC2, AC5, AC10 (round 13, D05-8 retest): round 12\'s '
          'steps with "$how" on the 2023 map: after "Remove it from every '
          'year", a boundary drawn again on today\'s map is the first row '
          'from the beginning, on 2023\'s map and earlier, with no second '
          'row; the other rows stay deleted', () async {
        data.stamps.now = DateTime.utc(2025, 3, 3, 15);
        await data.properties.setBoundary(propertyId, outline(1));
        data.stamps.now = _now;
        final shown = await shownOn(propertyId, _y2023);
        if (how == 'No boundary yet') {
          await boundary.setDate(propertyId, shown, day(2024), view: _y2023);
        } else {
          await boundary.movedLater(
            propertyId,
            shown,
            date: day(2024),
            shape: outline(2),
            view: _y2023,
          );
        }
        expect(
          (await rawBoundary(propertyId))
              .singleWhere((r) => r.id == firstBoundaryId(propertyId))
              .from,
          '2024-01-01',
        );
        await data.properties.clearBoundary(propertyId);
        expect((await boundaryHistory(propertyId)).rows, isEmpty);
        await data.properties.setBoundary(propertyId, outline(3));
        final raw = await rawBoundary(propertyId);
        final live = [
          for (final r in raw)
            if (r.deletedAt == null) r,
        ];
        expect(live.map((r) => r.id), [firstBoundaryId(propertyId)]);
        expect(live.single.from, isNull);
        expect(live.single.shape, toGeoJson(outline(3)));
        expect(
          live.single.createdAt,
          DateTime.utc(2025, 3, 3, 15),
          reason: 'its created_at kept (observation 55)',
        );
        expect(raw, hasLength(how == 'No boundary yet' ? 1 : 2));
        final h = await boundaryHistory(propertyId);
        for (final year in [2009, 2023, 2024, 2026]) {
          expect(h.inYear(year)?.shape, outline(3), reason: '$year');
        }
        expect(h.onDate(day(2023, 6, 1))?.shape, outline(3));
        expect(await boundaryCopy(propertyId), toGeoJson(outline(3)));
        // Observation 55, as decided (decision 14): the added date is the
        // day it was first drawn, so the same day "The property changed"
        // is offered and written.
        expect(
          await data.properties.boundaryAddedOn(propertyId),
          localDate(DateTime.utc(2025, 3, 3, 15)),
        );
        await boundary.moved(
          propertyId,
          await shownOn(propertyId, MapShown.today),
          date: _today,
          shape: outline(4),
        );
        expect((await boundaryHistory(propertyId)).today!.shape, outline(4));
      });
    }

    test('QA S05-8 AC10 (round 13): after "No boundary from" dated, then '
        '"Remove it from every year", a past year\'s "Add to the 2023 map?" '
        'restores the first row from the beginning too, with its created_at, '
        'and no second row', () async {
      data.stamps.now = DateTime.utc(2025, 3, 3, 15);
      await data.properties.setBoundary(propertyId, outline(1));
      data.stamps.now = _now;
      await boundary.notThereFrom(
        propertyId,
        await shownOn(propertyId, MapShown.today),
        date: day(2026, 6),
        view: MapShown.today,
      );
      await data.properties.clearBoundary(propertyId);
      final add = offerYearAdd(
        await boundaryHistory(propertyId),
        _y2023,
        _today,
      );
      expect(add, const YearAdd(null));
      await boundary.addToYear(propertyId, add!, year: 2023, shape: outline(2));
      final raw = await rawBoundary(propertyId);
      final live = [
        for (final r in raw)
          if (r.deletedAt == null) r,
      ];
      expect(live.map((r) => r.id), [firstBoundaryId(propertyId)]);
      expect(live.single.from, isNull);
      expect(live.single.createdAt, DateTime.utc(2025, 3, 3, 15));
      expect(raw, hasLength(2), reason: 'the "no boundary" row stays deleted');
      expect(
        (await boundaryHistory(propertyId)).today!.shape,
        outline(2),
        reason: "on today's map too",
      );
    });

    test('QA S05-8 AC10 (round 13, reading 1): storeFromAnotherPhone '
        'restores a deleted first row sent live, keeping its created_at, '
        'where it used to fail on its key; a deleted row that isn\'t the '
        'first still fails as observation 34 says (as built, observation '
        '34)', () async {
      data.stamps.now = DateTime.utc(2025, 3, 3, 15);
      await data.properties.setBoundary(propertyId, outline(1));
      data.stamps.now = _now;
      await boundary.moved(
        propertyId,
        await shownOn(propertyId, MapShown.today),
        date: day(2026, 6),
        shape: outline(2),
      );
      final second = (await rawBoundary(propertyId))
          .singleWhere((r) => r.id != firstBoundaryId(propertyId))
          .id;
      await data.properties.clearBoundary(propertyId);

      // The other phone sends the first row live, from Jan 1, 2024.
      final first = firstBoundaryId(propertyId);
      await boundary.storeFromAnotherPhone(propertyId, [
        place(first, day(2024), outline(5), order: 1),
      ]);
      final raw = {for (final r in await rawBoundary(propertyId)) r.id: r};
      expect(raw[first]!.deletedAt, isNull);
      expect(raw[first]!.from, '2024-01-01');
      expect(raw[first]!.shape, toGeoJson(outline(5)));
      expect(raw[first]!.createdAt, DateTime.utc(2025, 3, 3, 15));
      expect(raw[second]!.deletedAt, isNotNull);

      // A deleted row that isn't the first, sent live: the insert fails on
      // its key and nothing is stored (observation 34).
      final before = await snapshot();
      await expectLater(
        boundary.storeFromAnotherPhone(propertyId, [
          place(first, day(2024), outline(5), order: 1),
          place(second, day(2026, 6), outline(2), order: 2),
        ]),
        throwsA(anything),
      );
      expect(await snapshot(), before);
    });
  });

  // QA S05-28 (round 17, 2026-12-07): S05-28 made `_now` here and in
  // `place_writes_test.dart` a local time. At 3 pm local time a clock's
  // UTC and local dates are the same day in UTC, Chicago and Sydney (and
  // they were at 3 pm UTC in UTC and Chicago), so no test of a stored
  // moment's added date tells a created_at read in UTC from one read in
  // local time (D2) in CI's two zones. These write the first row at a
  // moment whose UTC date is another day than its local date in the zone
  // the test runs in, so such a read fails in every zone but UTC.
  group('QA S05-28 (round 17): an added date is its created_at\'s local '
      'date', () {
    /// A moment on Mar 3, 2025 in UTC that is Mar 4 east of UTC and Mar 2
    /// west of it.
    DateTime split() {
      final offset = DateTime.utc(2025, 3, 3, 12).toLocal().timeZoneOffset;
      return offset > Duration.zero
          ? DateTime.utc(2025, 3, 3, 23, 59)
          : DateTime.utc(2025, 3, 3, 0, 1);
    }

    test('QA S05-28 (round 17): a boundary first drawn at a moment whose '
        'UTC date is another day: its added date, for the write and the '
        'screen alike, is the local date', () async {
      final drawn = split();
      data.stamps.now = drawn;
      await data.properties.setBoundary(propertyId, outline(1));
      data.stamps.now = _now;
      expect((await rawBoundary(propertyId)).single.createdAt, drawn);
      expect(
        await data.properties.boundaryAddedOn(propertyId),
        localDate(drawn),
      );
      expect((await boundary.parent(propertyId))!.addedOn, localDate(drawn));
      if (drawn.toLocal().timeZoneOffset != Duration.zero) {
        expect(localDate(drawn), isNot(day(2025, 3, 3)));
      }
    });

    test('QA S05-28 (round 17): a feature added at a moment whose UTC date '
        'is another day: its added date is the local date', () async {
      final added = split();
      data.stamps.now = added;
      final feature = await features.add(
        propertyId,
        MapFeatureFields(
          type: MapFeatureType.feeder,
          name: 'Feeder 1',
          geometry: toGeoJson(PointGeometry(GeoPoint(30.75, -98.67))),
        ),
      );
      data.stamps.now = _now;
      expect((await places.parent(feature.id))!.addedOn, localDate(added));
      if (added.toLocal().timeZoneOffset != Duration.zero) {
        expect(localDate(added), isNot(day(2025, 3, 3)));
      }
    });
  });
}

/// [text] as a `changes` value: the stored text as JSON (M10).
String _json(String text) => jsonEncode(text);

/// The stored work date [text] (`YYYY-MM-DD`) as a calendar date.
DateTime _dayOf(String text) {
  final parts = text.split('-').map(int.parse).toList();
  return DateTime.utc(parts[0], parts[1], parts[2]);
}

/// The ways the rows change under an open box (D40).
enum _Mutation {
  ownDate,
  otherDate,
  insertAfter,
  insertBefore,
  sameDateLater,
  sameDateEarlier,
  deleteOther,
  ownShape,
  deleteOwn,
}

/// Changes feature [id]'s rows under a box asked about [shownId], one of
/// [_Mutation]'s ways, written as another writer would (no check).
Future<_Mutation> _mutate(
  Random random,
  TestData data,
  String id,
  String shownId,
  PlaceHistory h,
  Geometry Function() nextShape,
) async {
  final kind = _Mutation.values[random.nextInt(_Mutation.values.length)];
  final table = data.db.mapFeaturePlacements;
  final others = [
    for (final r in [...h.rows, ...h.replaced])
      if (r.id != shownId) r,
  ];
  final own = [...h.rows, ...h.replaced].firstWhere((r) => r.id == shownId);
  String? ownDate() => dateKey(own);
  Future<void> insert(String? from, Geometry? shape, DateTime at) async {
    data.stamps.now = at;
    await data.writer.insert(
      table,
      MapFeaturePlacementsCompanion(
        propertyId: Value(
          (await (data.db.select(
            data.db.mapFeatures,
          )..where((f) => f.id.equals(id))).getSingle()).propertyId,
        ),
        mapFeatureId: Value(id),
        effectiveFrom: Value(from),
        geometry: Value(shape == null ? null : toGeoJson(shape)),
      ),
      data.stamps.stamp,
    );
    data.stamps.now = _now;
  }

  final someDay = workDateText(_randomDay(random, 2011, _today));
  switch (kind) {
    case _Mutation.ownDate:
      await data.writer.update(
        table,
        shownId,
        MapFeaturePlacementsCompanion(effectiveFrom: Value(someDay)),
        data.stamps.stamp,
      );
    case _Mutation.otherDate:
      if (others.isEmpty) {
        return _mutate(random, data, id, shownId, h, nextShape);
      }
      await data.writer.update(
        table,
        others[random.nextInt(others.length)].id,
        MapFeaturePlacementsCompanion(effectiveFrom: Value(someDay)),
        data.stamps.stamp,
      );
    case _Mutation.insertAfter:
      await insert(
        someDay,
        random.nextBool() ? null : nextShape(),
        _now.subtract(const Duration(hours: 1)),
      );
    case _Mutation.insertBefore:
      // Before its date; from the beginning, created before it, for a
      // place from the beginning (it still counts).
      final own = ownDate();
      if (own == null) {
        await insert(null, nextShape(), DateTime.utc(2015));
      } else {
        await insert(
          workDateText(addDays(_dayOf(own), -1 - random.nextInt(400))),
          nextShape(),
          _now.subtract(const Duration(hours: 1)),
        );
      }
    case _Mutation.sameDateLater:
      await insert(
        ownDate(),
        random.nextInt(4) == 0 ? null : nextShape(),
        _now.subtract(const Duration(hours: 1)),
      );
    case _Mutation.sameDateEarlier:
      await insert(ownDate(), nextShape(), DateTime.utc(2015));
    case _Mutation.deleteOther:
      if (others.isEmpty) {
        return _mutate(random, data, id, shownId, h, nextShape);
      }
      await data.writer.softDelete(
        table,
        others[random.nextInt(others.length)].id,
        data.stamps.stamp,
      );
    case _Mutation.ownShape:
      await data.writer.update(
        table,
        shownId,
        MapFeaturePlacementsCompanion(geometry: Value(toGeoJson(nextShape()))),
        data.stamps.stamp,
      );
    case _Mutation.deleteOwn:
      await data.writer.softDelete(table, shownId, data.stamps.stamp);
  }
  return kind;
}

/// A random history as S05-13 AC5's (1 to 5 dates, the first from the
/// beginning half the time, "not there" rows), a quarter of the dates
/// holding one or two more rows, created before or after.
List<_Row> _randomHistory(
  Random random,
  DateTime today,
  Geometry Function() nextShape,
) {
  final count = 1 + random.nextInt(5);
  final dates = <DateTime>{};
  while (dates.length < count) {
    dates.add(_randomDay(random, 2012, today));
  }
  final sorted = dates.toList()..sort();
  final rows = <_Row>[];
  for (var i = 0; i < sorted.length; i++) {
    final from = i == 0 && random.nextBool() ? null : sorted[i];
    final notThere =
        i > 0 && random.nextInt(10) < (i == sorted.length - 1 ? 5 : 3);
    rows.add(
      _row(
        'r$i',
        from,
        notThere ? null : nextShape(),
        order: random.nextInt(50),
      ),
    );
    if (random.nextInt(4) == 0) {
      for (var k = 1 + random.nextInt(2); k > 0; k--) {
        rows.add(
          _row(
            'r$i-$k',
            from,
            random.nextInt(10) < 3 && (i > 0 || from != null)
                ? null
                : nextShape(),
            order: random.nextInt(50),
          ),
        );
      }
    }
  }
  return rows;
}

/// A day from [firstYear] to [today], often Jan 1 or Dec 31.
DateTime _randomDay(Random random, int firstYear, DateTime today) {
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
DateTime? _dateIn(Random random, Offered offer) {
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
