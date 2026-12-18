// S05-1 AC6 (D3): FeatureService.softDelete takes a feature's placements
// with it, with the feature's own `deleted_at`, as its photos.
//
// QA S05-5 (round 13): FeatureService.update, the feature form's Save with
// "On the property since" (S05-5 AC4, AC6): the fields and the first
// place's date in one transaction, a refusal writing neither, and no wait
// that can hang.
//
// S07-4 AC8 (D38, D3): deleting a route takes its visible acres with it,
// and its restore brings them back; "No longer there" leaves them live.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/place_writes.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/test_dates.dart';
import 'photo_test_helpers.dart';

void main() {
  late PhotoData data;
  late FeatureService service;

  setUp(() {
    data = PhotoData();
    service = FeatureService(
      db: data.db,
      features: data.features,
      photos: data.photos,
    );
  });
  tearDown(() => data.close());

  Future<List<MapFeaturePlacement>> placements(String featureId) =>
      (data.db.select(
        data.db.mapFeaturePlacements,
      )..where((p) => p.mapFeatureId.equals(featureId))).get();

  test('S05-1 AC6: deleting a feature with several placements gives each '
      'live placement, and each photo, the feature\'s deleted_at; another '
      'feature\'s placements are untouched', () async {
    final propertyId = await data.property();
    final feature = await data.feature(propertyId);
    final other = await data.feature(propertyId, 'Feeder 5');
    final stamp = data.data.stamps.stamp;
    for (final (from, shape) in [
      ('2024-01-01', '{"type":"Point","coordinates":[-98.6,30.7]}'),
      ('2025-06-01', null),
    ]) {
      await data.data.writer.insert(
        data.db.mapFeaturePlacements,
        MapFeaturePlacementsCompanion(
          propertyId: Value(propertyId),
          mapFeatureId: Value(feature),
          effectiveFrom: Value(from),
          geometry: Value(shape),
        ),
        stamp,
      );
    }
    await data.photos.addAll([prepared(propertyId)], featureId: feature);
    expect(await placements(feature), hasLength(3));

    data.data.stamps.advance(const Duration(minutes: 3));
    final deletedAt = await service.softDelete(feature);
    expect(deletedAt, data.data.stamps.stamp.at);
    final rows = await placements(feature);
    expect(rows, hasLength(3));
    expect(rows.map((r) => r.deletedAt).toSet(), {deletedAt});
    expect(rows.map((r) => r.updatedAt).toSet(), {deletedAt});
    expect(rows.map((r) => r.id), contains(firstPlacementId(feature)));
    expect(
      (await data.allOn(featureId: feature)).map((p) => p.deletedAt).toSet(),
      {deletedAt},
    );
    expect(
      (await placements(other)).single.deletedAt,
      isNull,
      reason: 'another feature',
    );
    expect((await data.features.getFeature(feature))!.placements, isEmpty);
  });

  test('S05-1 AC6: deleting the feature again changes none of its '
      'placements and returns null', () async {
    final propertyId = await data.property();
    final feature = await data.feature(propertyId);
    final first = await service.softDelete(feature);
    final before = await placements(feature);
    data.data.stamps.advance(const Duration(minutes: 3));
    expect(await service.softDelete(feature), isNull);
    expect(await placements(feature), before);
    expect(before.single.deletedAt, first);
  });

  group('QA S05-5 (round 13): update with "On the property since"', () {
    final spot = toGeoJson(PointGeometry(GeoPoint(30.75, -98.67)));

    MapFeatureFields fields(String name, {MapFeatureType? type}) =>
        MapFeatureFields(
          type: type ?? MapFeatureType.feeder,
          geometry: spot,
          name: name,
          activity: Activity.supplementalFood,
        );

    /// Feeder 4, added on May 1, 2026 from Mar 1, 2025; the clock is then
    /// Dec 5, 2026, 3 pm UTC.
    Future<String> feeder() async {
      data.data.stamps.now = DateTime.utc(2026, 5, 1, 15);
      final propertyId = await data.property();
      final added = await data.features.addPlaced(
        propertyId,
        fields('Feeder 4'),
        since: DateTime.utc(2025, 3, 1),
      );
      data.data.stamps.now = DateTime.utc(2026, 12, 5, 15);
      return added.id;
    }

    /// The first place of [id] as the form shows it (D40).
    Future<ShownDates> firstShown(String id) async => ShownDates.of(
      PlaceHistory((await data.features.getFeature(id))!.placements)
          .places
          .first,
    );

    Future<String> nameOf(String id) async =>
        (await data.features.getFeature(id))!.info.name;

    Future<List<String?>> dates(String id) async => [
      for (final p in await placements(id))
        if (p.deletedAt == null) p.effectiveFrom,
    ]..sort((a, b) => (a ?? '').compareTo(b ?? ''));

    test(
      'QA S05-5 AC4 (round 13): the name and the first place\'s date are '
      'written together; null makes the place "from the beginning"',
      () async {
        final id = await feeder();
        final shown = await firstShown(id);
        final saved = await service.update(
          id,
          fields('Feeder 5'),
          firstPlace: shown,
          since: DateTime.utc(2024, 1, 1),
        );
        expect(saved.info.name, 'Feeder 5');
        expect(await dates(id), ['2024-01-01']);
        await service.update(
          id,
          fields('Feeder 6'),
          firstPlace: await firstShown(id),
          since: null,
        );
        expect(await nameOf(id), 'Feeder 6');
        expect(await dates(id), [null]);
      },
    );

    test('QA S05-5 AC6 (round 13, D40): the first place changed by another '
        'write after the form opened: refused as changed, and the name '
        'isn\'t written either (one transaction)', () async {
      final id = await feeder();
      final shown = await firstShown(id);
      // Another write moves the first place's date meanwhile.
      await data.features.places.setDate(id, shown, DateTime.utc(2024, 6, 1));
      await expectLater(
        service.update(
          id,
          fields('Feeder 5'),
          firstPlace: shown,
          since: DateTime.utc(2024, 1, 1),
        ),
        throwsA(
          isA<WriteRefused>().having(
            (e) => e.reason,
            'reason',
            WriteRefusalReason.changed,
          ),
        ),
      );
      expect(await nameOf(id), 'Feeder 4');
      expect(await dates(id), ['2024-06-01']);
    });

    // Changed on 2026-12-07 by S05-28 AC3: the date in the future is the
    // day after the clock's local date, as the app reads today (D2), where
    // it was Dec 6, 2026, which is today east of UTC+9. The clock and the
    // assertions are as they were.
    test('QA S05-5 AC6 (round 13): a date in the future is refused and '
        'writes nothing, the name included', () async {
      final id = await feeder();
      await expectLater(
        service.update(
          id,
          fields('Feeder 5'),
          firstPlace: await firstShown(id),
          since: localDateAfter(data.data.stamps.now, 1),
        ),
        throwsA(anything),
      );
      expect(await nameOf(id), 'Feeder 4');
      expect(await dates(id), ['2025-03-01']);
    });

    test('QA S05-5 AC6 (round 13): fields that fail their check write no '
        'date; a deleted feature takes neither', () async {
      final id = await feeder();
      await expectLater(
        service.update(
          id,
          fields('Feeder 5', type: MapFeatureType.foodPlot),
          firstPlace: await firstShown(id),
          since: DateTime.utc(2024, 1, 1),
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(await nameOf(id), 'Feeder 4');
      expect(await dates(id), ['2025-03-01']);

      final shown = await firstShown(id);
      await service.softDelete(id);
      await expectLater(
        service.update(
          id,
          fields('Feeder 5'),
          firstPlace: shown,
          since: DateTime.utc(2024, 1, 1),
        ),
        throwsA(anything),
      );
      final row = await (data.db.select(
        data.db.mapFeatures,
      )..where((f) => f.id.equals(id))).getSingle();
      expect(row.name, 'Feeder 4');
      expect((await placements(id)).map((p) => p.effectiveFrom).toSet(), {
        '2025-03-01',
      });
    });

    test('QA S05-5 AC4 (round 13): without the first place it is the '
        'repository\'s update alone: the name is written and no place, even '
        'when the places changed meanwhile', () async {
      final id = await feeder();
      await data.features.places.notThereFrom(
        id,
        await firstShown(id),
        date: DateTime.utc(2026, 6, 2),
        view: MapShown.today,
      );
      final before = await placements(id);
      await service.update(id, fields('Feeder 5'));
      expect(await nameOf(id), 'Feeder 5');
      expect(await placements(id), before);
    });

    test('QA S05-5 AC4 (round 13): the one-transaction update doesn\'t hang '
        'beside other reads and writes on the same database: a watched '
        'query, another place write and a plain update all finish, in any '
        'order', () async {
      final id = await feeder();
      final other = await data.features.addPlaced(
        (await data.features.getFeature(id))!.propertyId,
        fields('Feeder 7'),
        since: DateTime.utc(2025, 3, 1),
      );
      final seen = <int>[];
      final watching = data.db
          .select(data.db.mapFeaturePlacements)
          .watch()
          .listen((rows) => seen.add(rows.length));
      addTearDown(watching.cancel);
      final shown = await firstShown(id);
      final otherShown = await firstShown(other.id);
      await Future.wait([
        service.update(
          id,
          fields('Feeder 5'),
          firstPlace: shown,
          since: DateTime.utc(2024, 1, 1),
        ),
        data.features.places.setDate(
          other.id,
          otherShown,
          DateTime.utc(2024, 2, 1),
        ),
        service.update(other.id, fields('Feeder 8')),
        data.features.getFeature(id),
      ]).timeout(const Duration(seconds: 10));
      await pumpEventQueue();
      expect(await nameOf(id), 'Feeder 5');
      expect(await dates(id), ['2024-01-01']);
      expect(await nameOf(other.id), 'Feeder 8');
      expect(await dates(other.id), ['2024-02-01']);
      expect(seen, isNotEmpty);
    });
  });

  group('S07-4 AC8: a route\'s visible acres go and come back with it', () {
    late CensusData c;
    late String ranch;
    late String route;

    setUp(() async {
      c = CensusData();
      c.stamps.now = DateTime.utc(2026, 9, 1, 12);
      ranch = await c.property();
      route = await c.route(ranch);
    });
    tearDown(() => c.close());

    RouteVisibilityRepository measurements() => c.featureService.measurements;

    Future<Map<String, DateTime?>> rows() async => {
      for (final row in await c.db.select(c.db.routeVisibility).get())
        row.id: row.deletedAt,
    };

    test('S07-4 AC8: FeatureService.softDelete gives the route\'s live measurements its deleted_at; its restore brings back exactly those', () async {
      final first = await measurements().add(
        propertyId: ranch,
        featureId: route,
        fields: const MeasurementFields(visibleAcres: 420),
      );
      c.tick();
      final second = await measurements().add(
        propertyId: ranch,
        featureId: route,
        fields: MeasurementFields(
          effectiveFrom: DateTime.utc(2026, 8, 1),
          visibleAcres: 380,
        ),
      );
      c.tick();
      final removed = await measurements().add(
        propertyId: ranch,
        featureId: route,
        fields: const MeasurementFields(visibleAcres: 10),
      );
      c.tick();
      await measurements().softDelete(removed.id);
      final removedAt = (await rows())[removed.id];
      c.tick();
      final deletedAt = (await c.featureService.softDelete(route))!;
      final deleted = await rows();
      expect(deleted[first.id], deletedAt);
      expect(deleted[second.id], deletedAt);
      expect(deleted[removed.id], removedAt);
      expect(await measurements().measurementsFor(route), isEmpty);

      c.tick();
      expect(await c.featureService.restore(route, deletedAt), isTrue);
      final restored = await rows();
      expect(restored[first.id], isNull);
      expect(restored[second.id], isNull);
      expect(restored[removed.id], removedAt);
      expect((await c.features.getFeature(route))!.deletedAt, isNull);
      expect(
        (await c.features.getFeature(route))!.placements,
        hasLength(1),
        reason: 'its placement came back with it',
      );
      expect(await c.featureService.restore(route, deletedAt), isFalse);
    });

    test(
      'S07-4 AC8: "No longer there" leaves the route\'s measurements live',
      () async {
        final measurement = await measurements().add(
          propertyId: ranch,
          featureId: route,
          fields: const MeasurementFields(visibleAcres: 420),
        );
        c.tick();
        final history = PlaceHistory(
          (await c.features.getFeature(route))!.placements,
        );
        await c.features.places.notThereFrom(
          route,
          ShownDates.of(history.today!),
          date: DateTime.utc(2026, 8, 20),
          view: MapShown.today,
        );
        expect((await c.features.getFeature(route))!.deletedAt, isNull);
        expect((await rows())[measurement.id], isNull);
        expect(
          [for (final m in await measurements().measurementsFor(route)) m.id],
          [measurement.id],
        );
      },
    );
  });
}
