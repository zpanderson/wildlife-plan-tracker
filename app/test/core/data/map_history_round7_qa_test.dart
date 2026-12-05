// QA, Sprint 3 round 7: S03-7 AC5, AC6, AC11 and AC17 together. What
// `changes` holds after a drawing is saved, a boundary is set or cleared,
// and a link is made, unmade and made again: one row per save, the earlier
// text, the device, the order and the property.
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import 'data_test_helpers.dart';

AreaGeometry _square(double lat, double lng) => AreaGeometry([
  AreaPart([
    GeoPoint(lat, lng),
    GeoPoint(lat, lng + 0.01),
    GeoPoint(lat + 0.01, lng + 0.01),
    GeoPoint(lat + 0.01, lng),
  ]),
]);

void main() {
  late TestData data;
  late MapFeatureRepository features;
  late EntryFeatureRepository links;
  late String propertyId;

  setUp(() async {
    data = TestData();
    data.stamps.now = DateTime.utc(2026, 12, 31, 12);
    features = MapFeatureRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    );
    links = EntryFeatureRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    );
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  Future<List<ChangeRecord>> changes() => (data.db.select(
    data.db.changes,
  )..orderBy([(c) => OrderingTerm.asc(c.seq)])).get();

  test('QA S03-7 AC17: one save of a drawing that changes its shape, name, '
      'notes and activity together writes one changes row, the shape\'s, '
      'with the earlier text; adding a feature writes none', () async {
    final added = await features.add(
      propertyId,
      MapFeatureFields(
        type: MapFeatureType.foodPlot,
        geometry: toGeoJson(_square(30.0, -98.0)),
        name: 'Plot 1',
        activity: Activity.supplementalFood,
      ),
    );
    expect(await changes(), isEmpty);
    final earlier = added.row.geometry;
    await features.update(
      added.id,
      MapFeatureFields(
        type: MapFeatureType.foodPlot,
        geometry: toGeoJson(_square(30.1, -98.1)),
        name: 'Plot 1 (north)',
        notes: 'Moved',
        activity: Activity.habitatControl,
      ),
    );
    final rows = await changes();
    expect(rows, hasLength(1));
    // S05-1 AC9 (2026-12-05): from schema 5 the shape's history is kept on
    // the feature's placement (M10), not on map_features.geometry, which is
    // a derived copy (D36).
    expect(rows.single.changedTable, 'map_feature_placements');
    expect(rows.single.changedRowId, firstPlacementId(added.id));
    expect(rows.single.field, 'geometry');
    expect(rows.single.oldValue, changeValue(earlier));
    expect(rows.single.propertyId, propertyId);
    expect(rows.single.deviceId, isNotNull);
    expect(rows.single.seq, 1);
  });

  test('QA S03-7 AC6 AC17: setting the same boundary again writes nothing; '
      'clearing it writes one row with the earlier text and a null; each '
      'names the property', () async {
    await data.properties.setBoundary(propertyId, _square(30.0, -98.0));
    final first = (await changes()).length;
    final stored = (await data.properties.getById(propertyId))!.boundary;
    await data.properties.setBoundary(propertyId, _square(30.0, -98.0));
    expect(await changes(), hasLength(first));
    // S05-1 AC9 (2026-12-05): from schema 5 the boundary's history is on
    // its property_boundaries row. Changing the outline writes one row with
    // the earlier text (below); clearing soft-deletes the row, which keeps
    // its text, and a deletion keeps no `changes` row (only the date and
    // the shape do, design 6.2), so clearing writes none.
    final row = firstBoundaryId(propertyId);
    await data.properties.setBoundary(propertyId, _square(30.1, -98.1));
    var rows = await changes();
    expect(rows, hasLength(first + 1));
    expect(rows.last.changedTable, 'property_boundaries');
    expect(rows.last.changedRowId, row);
    expect(rows.last.field, 'boundary');
    expect(rows.last.oldValue, changeValue(stored));
    expect(rows.last.newValue, changeValue(toGeoJson(_square(30.1, -98.1))));
    await data.properties.clearBoundary(propertyId);
    rows = await changes();
    expect(rows, hasLength(first + 1));
    final kept = await (data.db.select(
      data.db.propertyBoundaries,
    )..where((b) => b.id.equals(row))).getSingle();
    expect(kept.deletedAt, isNotNull);
    expect(kept.boundary, toGeoJson(_square(30.1, -98.1)));
    expect(rows.map((r) => r.propertyId).toSet(), {propertyId});
  });

  test('QA S03-7 AC5 AC11: link, unlink and relink each leave one row on the '
      "link's id, in order (seq 1, 2, 3), naming the link's property; the "
      'link\'s creation is a deleted_at change from NULL to NULL '
      '(the developer\'s point 5)', () async {
    final feature = await features.add(
      propertyId,
      MapFeatureFields(
        type: MapFeatureType.feeder,
        geometry: toGeoJson(PointGeometry(GeoPoint(30.75, -98.67))),
        name: 'Feeder 1',
        activity: Activity.supplementalFood,
      ),
    );
    final day = DateTime.utc(2026, 3, 1);
    final entry = await data.entries.add(
      EntryFields(
        propertyId: propertyId,
        activity: Activity.supplementalFood,
        startDate: day,
        endDate: day,
        description: 'Filled',
      ),
    );
    final before = (await changes()).length;
    await links.setFeatures(entry.id, [feature.id]);
    await links.setFeatures(entry.id, []);
    await links.setFeatures(entry.id, [feature.id]);
    final rows = (await changes()).skip(before).toList();
    final id = EntryFeatureRepository.linkId(entry.id, feature.id);
    expect(
      [for (final r in rows) (r.changedRowId, r.field)],
      [(id, 'deleted_at'), (id, 'deleted_at'), (id, 'deleted_at')],
    );
    expect(rows.first.oldValue, isNull);
    expect(rows.first.newValue, isNull);
    expect(rows[1].oldValue, isNull);
    expect(rows[1].newValue, isNotNull);
    expect(rows[2].oldValue, rows[1].newValue);
    expect(rows[2].newValue, isNull);
    expect(rows.map((r) => r.propertyId).toSet(), {propertyId});
    final seqs = [for (final r in rows) r.seq!];
    expect(seqs, [seqs.first, seqs.first + 1, seqs.first + 2]);
  });
}
