// S03-7 AC6 and AC17 (history on the boundary): the property boundary.
// S05-1 AC4, AC7, AC8, AC9: its rows over time (D36).
// QA S05-1 (round 3): redraw, a dated "no boundary" row, observation 15.
// QA S05-2 (round 4): the pure reader's today is the derived boundary.
import 'dart:math';

import 'package:drift/drift.dart' show OrderingTerm, Value, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import 'data_test_helpers.dart';

final _part1 = AreaPart([
  GeoPoint(30.00, -98.00),
  GeoPoint(30.00, -97.99),
  GeoPoint(30.01, -97.99),
  GeoPoint(30.01, -98.00),
]);
final _part2 = AreaPart([
  GeoPoint(30.00, -97.98),
  GeoPoint(30.00, -97.97),
  GeoPoint(30.01, -97.97),
  GeoPoint(30.01, -97.98),
]);
final _bowTie = AreaPart([
  GeoPoint(30.00, -98.00),
  GeoPoint(30.01, -97.99),
  GeoPoint(30.01, -98.00),
  GeoPoint(30.00, -97.99),
]);

void main() {
  late TestData data;
  late String propertyId;

  setUp(() async {
    data = TestData();
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  Future<String?> stored() async =>
      (await data.properties.getById(propertyId))!.boundary;

  test('S03-7 AC6: one part is stored as a canonical Polygon and reads back '
      'as the same area; updatedAt is stamped', () async {
    final area = AreaGeometry([_part1]);
    final before = (await data.properties.getById(propertyId))!.updatedAt;
    data.stamps.advance(const Duration(hours: 1));
    final property = await data.properties.setBoundary(propertyId, area);
    // S05-1 AC4, AC9 (2026-12-05): from schema 5 the outline is written to
    // the property's boundary row, which is stamped; properties.boundary
    // is a derived copy (D36), written without a stamp (D7).
    expect(property.updatedAt, before);
    final row = await (data.db.select(
      data.db.propertyBoundaries,
    )..where((b) => b.id.equals(firstBoundaryId(propertyId)))).getSingle();
    expect(row.updatedAt, data.stamps.stamp.at);
    expect(row.createdAt, data.stamps.stamp.at);
    expect(await stored(), toGeoJson(area));
    expect(await stored(), startsWith('{"type":"Polygon","coordinates":'));
    final reading = await data.properties.getBoundary(propertyId);
    expect(reading.area, area);
    expect(reading.reason, isNull);
  });

  test('S03-7 AC6: several parts are stored as a canonical MultiPolygon and '
      'read back as the same area', () async {
    final area = AreaGeometry([_part1, _part2]);
    await data.properties.setBoundary(propertyId, area);
    expect(await stored(), toGeoJson(area));
    expect(await stored(), startsWith('{"type":"MultiPolygon","coordinates":'));
    expect((await data.properties.getBoundary(propertyId)).area, area);
  });

  test('S03-7 AC6: an area with a part that fails S03-6 AC4 throws an '
      'ArgumentError and writes nothing', () async {
    await expectLater(
      data.properties.setBoundary(propertyId, AreaGeometry([_part1, _bowTie])),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          areaEdgesCrossMessage,
        ),
      ),
    );
    expect(await stored(), isNull);
  });

  test(
    'S03-7 AC6: clearBoundary sets it to null and leaves the map point',
    () async {
      const point = '{"type":"Point","coordinates":[-97.995,30.005]}';
      await data.db.customStatement(
        'UPDATE properties SET map_point = ? WHERE id = ?',
        [point, propertyId],
      );
      await data.properties.setBoundary(propertyId, AreaGeometry([_part1]));
      await data.properties.clearBoundary(propertyId);
      final property = (await data.properties.getById(propertyId))!;
      expect(property.boundary, isNull);
      expect(property.mapPoint, point);
      final reading = await data.properties.getBoundary(propertyId);
      expect(reading.area, isNull);
      expect(reading.isUnreadable, isFalse);
    },
  );

  test("S03-7 AC6: a stored boundary that can't be read gives no boundary "
      'and a reason, without throwing (D16)', () async {
    for (final text in [
      '{"type":"GeometryCollection","geometries":[]}',
      '{"type":"Point","coordinates":[-98,30]}',
      '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30]]]}',
      '{"anything":"else"}',
    ]) {
      // As another writer would store it, telling drift's streams.
      await data.db.customUpdate(
        'UPDATE properties SET boundary = ? WHERE id = ?',
        variables: [Variable<String>(text), Variable<String>(propertyId)],
        updates: {data.db.properties},
      );
      final reading = await data.properties.getBoundary(propertyId);
      expect(reading.area, isNull, reason: text);
      expect(reading.reason, isNotNull, reason: text);
      expect(
        (await data.properties.watchBoundary(propertyId).first).reason,
        reading.reason,
      );
    }
  });

  test('S03-7 AC6: setBoundary on a property that is not there throws a '
      'StateError', () async {
    await expectLater(
      data.properties.setBoundary('no-such', AreaGeometry([_part1])),
      throwsStateError,
    );
  });

  test(
    'S03-7 AC6: saving the property form leaves the boundary as it is',
    () async {
      await data.properties.setBoundary(propertyId, AreaGeometry([_part1]));
      final property = (await data.properties.getById(propertyId))!;
      await data.properties.update(
        propertyId,
        PropertyFields.of(property).copyWith(name: 'Renamed Ranch'),
      );
      expect(await stored(), toGeoJson(AreaGeometry([_part1])));
    },
  );

  test('S03-7 AC17: a boundary change writes one changes row with the '
      'earlier text; a change to the property name writes none', () async {
    final recorder = ChangeRecorder(data.db);
    final first = AreaGeometry([_part1]);
    final second = AreaGeometry([_part1, _part2]);
    await data.properties.setBoundary(propertyId, first);
    data.stamps.advance(const Duration(minutes: 1));
    await data.properties.setBoundary(propertyId, second);
    // The same boundary again changes nothing.
    await data.properties.setBoundary(propertyId, second);
    final property = (await data.properties.getById(propertyId))!;
    await data.properties.update(
      propertyId,
      PropertyFields.of(property).copyWith(name: 'Renamed Ranch'),
    );
    await data.properties.clearBoundary(propertyId);

    // S05-1 AC9 (2026-12-05): from schema 5 the boundary's history is on
    // its property_boundaries row (M10). Drawing the first outline makes
    // the row (its created_at records it), a change writes one row with
    // the earlier text, and clearing soft-deletes the row, which keeps its
    // text; neither the making nor the deletion keeps a `changes` row.
    expect(await recorder.changesFor('properties', propertyId), isEmpty);
    final changes = await recorder.changesFor(
      'property_boundaries',
      firstBoundaryId(propertyId),
    );
    expect([for (final c in changes) c.field], ['boundary']);
    expect(changes[0].oldValue, changeValue(toGeoJson(first)));
    expect(changes[0].newValue, changeValue(toGeoJson(second)));
    for (final c in changes) {
      expect(c.propertyId, propertyId);
    }
    final row = await (data.db.select(
      data.db.propertyBoundaries,
    )..where((b) => b.id.equals(firstBoundaryId(propertyId)))).getSingle();
    expect(row.deletedAt, isNotNull);
    expect(row.boundary, toGeoJson(second));
  });

  group('S05-1: boundary rows', () {
    final first = AreaGeometry([_part1]);
    final second = AreaGeometry([_part1, _part2]);
    final third = AreaGeometry([_part2]);

    /// Property [propertyId]'s boundary rows, deleted ones included, by
    /// date ("from the beginning" first), created_at, id.
    Future<List<PropertyBoundary>> rows() =>
        (data.db.select(data.db.propertyBoundaries)
              ..where((b) => b.propertyId.equals(propertyId))
              ..orderBy([
                (b) => OrderingTerm.asc(b.effectiveFrom),
                (b) => OrderingTerm.asc(b.createdAt),
                (b) => OrderingTerm.asc(b.id),
              ]))
            .get();

    /// A boundary row written through the write path (D5), as S05-9's
    /// writes will, and the derived column worked out again.
    Future<PropertyBoundary> border({String? from, String? text}) async {
      final row = await data.writer.insert(
        data.db.propertyBoundaries,
        PropertyBoundariesCompanion(
          propertyId: Value(propertyId),
          effectiveFrom: Value(from),
          boundary: Value(text),
        ),
        data.stamps.stamp,
      );
      await data.properties.deriveBoundary(propertyId);
      return row;
    }

    Future<void> rawBorder(
      String id, {
      String? from,
      String? text,
      String? deletedAt,
    }) => data.db.customStatement(
      'INSERT INTO property_boundaries (id, created_at, created_by, '
      'updated_at, updated_by, deleted_at, property_id, effective_from, '
      'boundary) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        '2026-03-14T11:00:00.000Z',
        'other-user',
        '2026-03-14T11:00:00.000Z',
        'other-user',
        deletedAt,
        propertyId,
        from,
        text,
      ],
    );

    group('S05-1 AC7: the first boundary row', () {
      test('S05-1 AC7: drawing a boundary on a property with no row writes '
          'the row whose id is the UUID v5 of property_boundaries and the '
          'property id, from the beginning', () async {
        await data.properties.setBoundary(propertyId, first);
        final kept = await rows();
        expect(kept, hasLength(1));
        expect(kept.single.id, firstBoundaryId(propertyId));
        expect(kept.single.id, derivedId(['property_boundaries', propertyId]));
        expect(kept.single.effectiveFrom, isNull);
        expect(kept.single.boundary, toGeoJson(first));
        expect(kept.single.deletedAt, isNull);
        expect(await stored(), toGeoJson(first));
      });

      test('S05-1 AC7: when that row was soft-deleted, drawing restores it '
          'with the new shape and writes no second row', () async {
        await data.properties.setBoundary(propertyId, first);
        await data.properties.clearBoundary(propertyId);
        expect((await rows()).single.deletedAt, isNotNull);
        expect(await stored(), isNull);

        data.stamps.advance(const Duration(minutes: 5));
        await data.properties.setBoundary(propertyId, second);
        final restored = await rows();
        expect(restored, hasLength(1));
        expect(restored.single.id, firstBoundaryId(propertyId));
        expect(restored.single.deletedAt, isNull);
        expect(restored.single.boundary, toGeoJson(second));
        expect(restored.single.updatedAt, data.stamps.stamp.at);
        expect(await stored(), toGeoJson(second));
      });

      test('S05-1 AC7 (D1): two phones that each draw the first boundary '
          'make the same row id', () async {
        final other = TestData();
        addTearDown(other.close);
        await other.db.customStatement(
          'INSERT INTO properties (id, created_at, created_by, updated_at, '
          'updated_by, name, account_numbers, owners, report_required, '
          "additional_counties) VALUES (?, ?, ?, ?, ?, ?, '[]', '[]', "
          "'unknown', '[]')",
          [
            propertyId,
            '2026-03-14T10:00:00.000Z',
            'user-2',
            '2026-03-14T10:00:00.000Z',
            'user-2',
            'Home Ranch',
          ],
        );
        await data.properties.setBoundary(propertyId, first);
        await other.properties.setBoundary(propertyId, second);
        final there = await other.db
            .select(other.db.propertyBoundaries)
            .getSingle();
        expect(there.id, (await rows()).single.id);
      });

      test('S05-1 AC7: a property whose boundary was written before its rows '
          'gets the first row holding it, then the new outline, so the '
          'earlier one is kept in changes', () async {
        final recorder = ChangeRecorder(data.db);
        await data.db.customStatement(
          'UPDATE properties SET boundary = ? WHERE id = ?',
          [toGeoJson(first), propertyId],
        );
        await data.properties.setBoundary(propertyId, second);
        final kept = await rows();
        expect(kept.single.id, firstBoundaryId(propertyId));
        expect(kept.single.boundary, toGeoJson(second));
        final changes = await recorder.changesFor(
          'property_boundaries',
          firstBoundaryId(propertyId),
        );
        expect(changes.single.oldValue, changeValue(toGeoJson(first)));
      });
    });

    group('S05-1 AC4: properties.boundary is the latest row\'s outline', () {
      test(
        'S05-1 AC4: after each write to a boundary row, boundary is the '
        'latest live row\'s outline, null included: a later outline '
        'counts, a later "no boundary" row makes it null, an earlier row '
        'added afterward changes nothing, and a deleted row is ignored',
        () async {
          await data.properties.setBoundary(propertyId, first);
          final later = await border(
            from: '2025-06-01',
            text: toGeoJson(second),
          );
          expect(await stored(), toGeoJson(second));
          await border(from: '2024-01-01', text: toGeoJson(third));
          expect(await stored(), toGeoJson(second));
          final none = await border(from: '2026-01-10');
          expect(await stored(), isNull);
          await data.writer.softDelete(
            data.db.propertyBoundaries,
            none.id,
            data.stamps.stamp,
          );
          await data.properties.deriveBoundary(propertyId);
          expect(await stored(), toGeoJson(second));
          await data.writer.softDelete(
            data.db.propertyBoundaries,
            later.id,
            data.stamps.stamp,
          );
          await data.properties.deriveBoundary(propertyId);
          expect(await stored(), toGeoJson(third));
        },
      );

      test('S05-1 AC4: a row with no date and no outline says nothing: it '
          'doesn\'t clear the boundary', () async {
        await data.properties.setBoundary(propertyId, first);
        data.stamps.advance(const Duration(minutes: 1));
        await border();
        expect(await stored(), toGeoJson(first));
      });

      test('S05-1 AC4 (D7): the derived column is written through '
          'setDerived: the property isn\'t stamped and no change is '
          'recorded for it; running it again changes nothing', () async {
        final recorder = ChangeRecorder(data.db);
        final before = (await data.properties.getById(propertyId))!;
        data.stamps.advance(const Duration(hours: 1));
        await data.properties.setBoundary(propertyId, first);
        await border(from: '2025-06-01', text: toGeoJson(second));
        final after = (await data.properties.getById(propertyId))!;
        expect(after.boundary, toGeoJson(second));
        expect(after.updatedAt, before.updatedAt);
        expect(after.updatedBy, before.updatedBy);
        expect(await recorder.changesFor('properties', propertyId), isEmpty);
        await data.properties.deriveBoundary(propertyId);
        final again = (await data.properties.getById(propertyId))!;
        expect(again.boundary, after.boundary);
        expect(again.updatedAt, after.updatedAt);
      });
    });

    group('S05-1 AC8: reading the rows never throws', () {
      test('S05-1 AC8: getBoundaryRows and watchBoundaryRows hand out the '
          'live rows in date order: an outline this version can\'t read as '
          'stored, a date that isn\'t a date as text, a deleted row and an '
          'empty one left out', () async {
        const point = '{"type":"Point","coordinates":[-98.0,30.0]}';
        await data.properties.setBoundary(propertyId, first);
        await rawBorder('b-odd', from: '2025-02-30', text: point);
        await rawBorder('b-none', from: '2025-06-01');
        await rawBorder('b-empty');
        await rawBorder(
          'b-deleted',
          from: '2024-01-01',
          text: toGeoJson(second),
          deletedAt: '2026-03-14T12:00:00.000Z',
        );
        for (final read in [
          await data.properties.getBoundaryRows(propertyId),
          await data.properties.watchBoundaryRows(propertyId).first,
        ]) {
          expect(read.map((r) => r.id), [
            firstBoundaryId(propertyId),
            'b-odd',
            'b-none',
          ]);
          expect(read[0].geometry, first);
          expect(read[1].shapeText, point);
          expect(read[1].geometry, isNull);
          expect(read[1].unreadableReason, contains('must be an area'));
          expect(read[1].unreadableDate, '2025-02-30');
          expect(read[2].isNotThere, isTrue);
          expect(read[2].effectiveFrom, DateTime.utc(2025, 6));
        }
      });

      test('S05-1 AC8 (D16): an unreadable outline is never rewritten by '
          'deriving or by another field\'s change', () async {
        const odd = '{"type":"Hexagon","coordinates":[1]}';
        await rawBorder('b-odd', text: odd);
        await data.properties.deriveBoundary(propertyId);
        expect(await stored(), odd);
        final property = (await data.properties.getById(propertyId))!;
        await data.properties.update(
          propertyId,
          PropertyFields.of(property).copyWith(name: 'Renamed Ranch'),
        );
        final row = (await rows()).single;
        expect(row.boundary, odd);
        expect(row.updatedAt, DateTime.utc(2026, 3, 14, 11));
        expect(await stored(), odd);
        expect(
          (await data.properties.getBoundary(propertyId)).isUnreadable,
          isTrue,
        );
      });
    });

    group('S05-1 AC9: setBoundary and clearBoundary', () {
      test('S05-1 AC9: setBoundary changes the latest boundary row\'s '
          'outline, not an earlier one, and writes no new row', () async {
        await data.properties.setBoundary(propertyId, first);
        final later = await border(from: '2025-06-01', text: toGeoJson(second));
        await data.properties.setBoundary(propertyId, third);
        final kept = {for (final r in await rows()) r.id: r};
        expect(kept, hasLength(2));
        expect(kept[firstBoundaryId(propertyId)]!.boundary, toGeoJson(first));
        expect(kept[later.id]!.boundary, toGeoJson(third));
        expect(
          (await data.properties.getById(propertyId))!.boundary,
          toGeoJson(third),
        );
      });

      test('S05-1 AC9: clearBoundary soft-deletes every live boundary row, '
          'one that says nothing included, with one deleted_at, and the '
          'boundary is null', () async {
        await data.properties.setBoundary(propertyId, first);
        final empty = await border();
        await border(from: '2025-06-01', text: toGeoJson(second));
        final earlier = await border(
          from: '2024-01-01',
          text: toGeoJson(third),
        );
        await data.writer.softDelete(
          data.db.propertyBoundaries,
          earlier.id,
          data.stamps.stamp,
        );
        final earlierAt = data.stamps.stamp.at;
        data.stamps.advance(const Duration(hours: 1));
        await data.properties.clearBoundary(propertyId);
        final kept = await rows();
        expect(kept, hasLength(4));
        expect(
          {for (final r in kept) r.id: r.deletedAt},
          {
            firstBoundaryId(propertyId): data.stamps.stamp.at,
            empty.id: data.stamps.stamp.at,
            kept.last.id: data.stamps.stamp.at,
            earlier.id: earlierAt,
          },
        );
        expect(kept.last.effectiveFrom, '2025-06-01');
        expect(await stored(), isNull);
        expect(await data.properties.getBoundaryRows(propertyId), isEmpty);
        expect((await data.properties.getBoundary(propertyId)).area, isNull);
      });

      test('S05-1 AC9: clearBoundary on a deleted or missing property still '
          'throws a StateError', () async {
        await expectLater(
          data.properties.clearBoundary('no-such-property'),
          throwsStateError,
        );
        await expectLater(
          data.properties.setBoundary('no-such-property', first),
          throwsStateError,
        );
      });
    });
  });

  group('QA S05-1 (round 3): boundary rows', () {
    final first = AreaGeometry([_part1]);
    final second = AreaGeometry([_part1, _part2]);

    Future<List<PropertyBoundary>> rows() =>
        (data.db.select(data.db.propertyBoundaries)
              ..where((b) => b.propertyId.equals(propertyId))
              ..orderBy([(b) => OrderingTerm.asc(b.createdAt)]))
            .get();

    Future<void> rawBorder(
      String id, {
      String? from,
      String? text,
      String? deletedAt,
    }) => data.db.customStatement(
      'INSERT INTO property_boundaries (id, created_at, created_by, '
      'updated_at, updated_by, deleted_at, property_id, effective_from, '
      'boundary) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        '2026-03-14T11:00:00.000Z',
        'other-user',
        '2026-03-14T11:00:00.000Z',
        'other-user',
        deletedAt,
        propertyId,
        from,
        text,
      ],
    );

    test(
      'QA S05-1 AC9 (reading 2, observation 13): draw, clear, draw '
      'again: one row, restored; one change, holding the cleared outline; '
      'the moment of the clear is kept nowhere once the row is restored',
      () async {
        final recorder = ChangeRecorder(data.db);
        await data.properties.setBoundary(propertyId, first);
        data.stamps.advance(const Duration(minutes: 1));
        await data.properties.clearBoundary(propertyId);
        final clearedAt = data.stamps.stamp.at;
        expect((await rows()).single.deletedAt, clearedAt);
        data.stamps.advance(const Duration(minutes: 1));
        await data.properties.setBoundary(propertyId, second);
        final row = (await rows()).single;
        expect(row.id, firstBoundaryId(propertyId));
        expect(row.deletedAt, isNull);
        expect(row.boundary, toGeoJson(second));
        final changes = await recorder.changesFor(
          'property_boundaries',
          row.id,
        );
        expect(changes.map((c) => c.field), ['boundary']);
        expect(changes.single.oldValue, changeValue(toGeoJson(first)));
        expect(changes.single.newValue, changeValue(toGeoJson(second)));
        final all = await data.db.select(data.db.changes).get();
        expect(all.where((c) => c.createdAt == clearedAt), isEmpty);
      },
    );

    // Changed on 2026-12-06 by S05-8: "No boundary from" (AC2) makes a
    // dated "no boundary" row from the screen, and an outline drawn on
    // today's map after it holds from today (D40: the days since keep no
    // boundary, as the user said). Before, setBoundary wrote the outline
    // into that row, dating it from Jun 1, 2025. A row dated today still
    // takes the outline (below).
    test('QA S05-1 AC9: with a dated "no boundary" row as the latest, '
        'setBoundary writes the outline as a new row from today (S05-8), '
        'and leaves that row and the earlier one as they were', () async {
      await data.properties.setBoundary(propertyId, first);
      await rawBorder('b-none', from: '2025-06-01');
      await data.properties.deriveBoundary(propertyId);
      expect(await stored(), isNull);
      await data.properties.setBoundary(propertyId, second);
      final kept = {for (final r in await rows()) r.id: r};
      expect(kept, hasLength(3));
      expect(kept['b-none']!.boundary, isNull);
      expect(kept['b-none']!.effectiveFrom, '2025-06-01');
      expect(kept[firstBoundaryId(propertyId)]!.boundary, toGeoJson(first));
      final added = kept.values.singleWhere(
        (r) => r.id != 'b-none' && r.id != firstBoundaryId(propertyId),
      );
      expect(added.id, isUuidV4);
      expect(added.effectiveFrom, '2026-03-14', reason: "the clock's today");
      expect(added.boundary, toGeoJson(second));
      expect(await stored(), toGeoJson(second));
    });

    test('S05-8: with a "no boundary" row dated today as the latest, '
        'setBoundary writes the outline to that row, so no second row of '
        'that date is made', () async {
      await data.properties.setBoundary(propertyId, first);
      await rawBorder('b-none', from: '2026-03-14');
      await data.properties.deriveBoundary(propertyId);
      await data.properties.setBoundary(propertyId, second);
      final kept = {for (final r in await rows()) r.id: r};
      expect(kept, hasLength(2));
      expect(kept['b-none']!.boundary, toGeoJson(second));
      expect(kept['b-none']!.effectiveFrom, '2026-03-14');
      expect(await stored(), toGeoJson(second));
    });

    // Changed on 2026-12-07 by S05-8 AC10 (D05-8): a deleted first row is
    // restored from the beginning, its old date cleared, since "Remove it
    // from every year" leaves no date to bring back (D40). It was "restored
    // with its date kept" (S05-1's handoff), which brought back a date no
    // answer had stated.
    test('QA S05-1 AC7, S05-8 AC10: a deleted first row with a date is '
        'restored from the beginning; a live row that says nothing is left '
        'as it is', () async {
      await rawBorder(
        firstBoundaryId(propertyId),
        from: '2024-01-01',
        text: toGeoJson(first),
        deletedAt: '2026-03-14T12:00:00.000Z',
      );
      await rawBorder('b-empty');
      await data.properties.setBoundary(propertyId, second);
      final kept = {for (final r in await rows()) r.id: r};
      expect(kept, hasLength(2));
      final restored = kept[firstBoundaryId(propertyId)]!;
      expect(restored.deletedAt, isNull);
      expect(restored.effectiveFrom, isNull);
      expect(restored.boundary, toGeoJson(second));
      expect(kept['b-empty']!.boundary, isNull);
      expect(kept['b-empty']!.deletedAt, isNull);
      expect(await stored(), toGeoJson(second));
    });

    test('QA S05-1 AC9 (as built, observation 15): clearBoundary on a '
        'property whose boundary was written before its rows sets it to '
        'null and keeps the outline nowhere: no row, no change', () async {
      final recorder = ChangeRecorder(data.db);
      await data.db.customStatement(
        'UPDATE properties SET boundary = ? WHERE id = ?',
        [toGeoJson(first), propertyId],
      );
      await data.properties.clearBoundary(propertyId);
      expect(await stored(), isNull);
      expect(await rows(), isEmpty);
      expect(await recorder.changesFor('properties', propertyId), isEmpty);
      expect(await data.db.select(data.db.changes).get(), isEmpty);
    });
  });
  group('QA S05-2 (round 4): the pure reader and the derived boundary', () {
    const dates = [
      null,
      '2023-12-31',
      '2024-01-01',
      '2024-02-30',
      '2025-13-01',
      '2026-02-28',
      '2026-02-30',
      '9999-99-99',
    ];
    const created = [
      '2026-03-14T11:00:00.000Z',
      '2026-03-14T11:00:00.001Z',
      '2026-03-15T09:30:00.000Z',
    ];
    final outlines = [
      AreaGeometry([_part1]),
      AreaGeometry([_part2]),
      AreaGeometry([_part1, _part2]),
    ];

    Future<void> rawRow(
      String id, {
      String? from,
      String? text,
      required String createdAt,
    }) => data.db.customStatement(
      'INSERT INTO property_boundaries (id, created_at, created_by, '
      'updated_at, updated_by, deleted_at, property_id, effective_from, '
      'boundary) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?)',
      [
        id,
        createdAt,
        'other-user',
        createdAt,
        'other-user',
        propertyId,
        from,
        text,
      ],
    );

    test('QA S05-2 AC1, AC7: over 40 seeded sets of boundary rows written '
        'as stored (dates that aren\'t real dates, ties, "no boundary" rows, '
        'an outline this version can\'t read), the rows come in '
        'comparePlacements\' order and today\'s boundary is '
        'properties.boundary, none included', () async {
      final random = Random(40);
      var none = 0;
      for (var n = 0; n < 40; n++) {
        await data.db.customStatement(
          'DELETE FROM property_boundaries WHERE property_id = ?',
          [propertyId],
        );
        final count = 1 + random.nextInt(5);
        for (var i = 0; i < count; i++) {
          final from = dates[random.nextInt(dates.length)];
          final kind = random.nextInt(6);
          await rawRow(
            '${['A', 'a', 'B', 'b'][random.nextInt(4)]}-$n-$i',
            from: from,
            text: kind == 0
                ? null
                : kind == 1
                ? '{"type":"Point","coordinates":[-98,30]}'
                : toGeoJson(outlines[random.nextInt(outlines.length)]),
            createdAt: created[random.nextInt(created.length)],
          );
        }
        await data.properties.deriveBoundary(propertyId);
        final rows = await data.properties.getBoundaryRows(propertyId);
        expect(
          [
            for (final r in [...rows]..sort(comparePlacements)) r.id,
          ],
          [for (final r in rows) r.id],
        );
        final today = PlaceHistory(rows).today;
        if (today == null) none++;
        expect(today?.placement.shapeText, await stored(), reason: '$rows');
      }
      expect(none, greaterThan(3));
    });
  });
}
