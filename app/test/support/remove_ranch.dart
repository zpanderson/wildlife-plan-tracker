// S05-5 and S05-14's ranch for the feature sheet's "Remove", moved here
// from `test/features/map/feature_sheet_remove_test.dart` on 2026-12-07 by
// S05-6, whose "Where it's been" tests use it too (T2: no test imports a
// test file). Unchanged but for its file. S05-28 (2026-12-07): today's
// clock is a local time ([RemoveRanch]).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';

import 'fake_map_surface.dart';
import 'feature_helpers.dart';
import 'photo_widget_helpers.dart' show preparedPhoto;
import 'place_write_fakes.dart';
import 'test_dates.dart';
import 'test_app.dart' show practiceFields;

final feederAt = gp(30.751, -98.675);
final feeder9At = gp(30.741, -98.665);

/// Where the past year's feeders stand (S05-14): their first place, and
/// the place they moved to.
final pastAt = {
  'Feeder 1': gp(30.731, -98.655),
  'Feeder 2': gp(30.721, -98.645),
  'Feeder 3': gp(30.711, -98.635),
  'Feeder 5': gp(30.701, -98.625),
  'Feeder 6': gp(30.691, -98.615),
};
final movedAt = {
  'Feeder 2': gp(30.722, -98.646),
  'Feeder 3': gp(30.712, -98.636),
  'Feeder 5': gp(30.702, -98.626),
};

/// Home Ranch, current, beside Creek Place, with:
/// - Feeder 4 (from Mar 1, 2025), added on May 1, 2026, with a photo and
///   entries naming it on Jun 1, 2025, Jun 1, 2026 and Nov 25, 2026;
/// - Feeder 9, from Mar 1, 2025, taken down on Jun 2, 2026 (this year),
///   added on May 1, 2026.
///
/// With [RemoveRanch.make]'s `past` (S05-14), five feeders more, each
/// there from the beginning ([pastAt]):
/// - Feeder 1, still there, with entries naming it on Jun 1, 2023 and Jun
///   1, 2025 ([pastEntries]);
/// - Feeder 2, moved on Mar 3, 2024;
/// - Feeder 3, moved on Jan 1, 2024;
/// - Feeder 5, moved on Jun 14, 2022;
/// - Feeder 6, taken down on Jun 2, 2023.
///
/// Today is Dec 5, 2026: the clock is 15:00 local time that day, so today
/// is Dec 5 in every zone (changed on 2026-12-07 by S05-28 AC2, QA
/// observations 66 and 67; it was 15:00 UTC, Dec 6 east of UTC+9).
class RemoveRanch {
  RemoveRanch._(
    this.map,
    this.home,
    this.creek,
    this.ids,
    this.entries,
    this.pastEntries,
  );

  final FeatureTestApp map;
  final Property home;
  final Property creek;
  final Map<String, String> ids;

  /// The entries naming Feeder 4, by date.
  final List<LogEntry> entries;

  /// The entries naming Feeder 1, by date (with `past`).
  final List<LogEntry> pastEntries;

  String get feeder4 => ids['Feeder 4']!;
  String get feeder9 => ids['Feeder 9']!;
  String get feeder1 => ids['Feeder 1']!;
  String get feeder2 => ids['Feeder 2']!;
  String get feeder3 => ids['Feeder 3']!;
  String get feeder5 => ids['Feeder 5']!;
  String get feeder6 => ids['Feeder 6']!;

  AppDatabase get db => map.db;

  late final photos = PhotoRepository(
    map.db,
    clock: map.app.clock,
    currentUserId: () async => 'local:test-user',
  );

  static Future<RemoveRanch> make({bool past = false}) async {
    final map = FeatureTestApp(now: DateTime.utc(2026, 5, 1, 15));
    final home = await map.property('Home Ranch');
    final creek = await map.app.addProperty('Creek Place');
    final (_, practices) = await map.app.addPlan(
      home.id,
      startYear: 2023,
      practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
    );
    final ids = <String, String>{};
    final march2025 = DateTime.utc(2025, 3, 1);
    for (final (name, at) in [
      ('Feeder 4', feederAt),
      ('Feeder 9', feeder9At),
    ]) {
      final stored = await map.features.addPlaced(
        home.id,
        MapFeatureFields(
          type: MapFeatureType.feeder,
          name: name,
          geometry: toGeoJson(PointGeometry(at)),
          activity: Activity.supplementalFood,
        ),
        since: march2025,
      );
      ids[name] = stored.id;
    }
    if (past) {
      for (final MapEntry(key: name, value: at) in pastAt.entries) {
        final stored = await map.features.addPlaced(
          home.id,
          MapFeatureFields(
            type: MapFeatureType.feeder,
            name: name,
            geometry: toGeoJson(PointGeometry(at)),
            activity: Activity.supplementalFood,
          ),
        );
        ids[name] = stored.id;
      }
    }
    map.app.now = localMoment(2026, 12, 5);
    await map.rawPlacement(
      'p9-gone',
      home.id,
      ids['Feeder 9']!,
      from: '2026-06-02',
      createdAt: '2026-06-02T15:00:00.000Z',
    );
    await map.features.deriveGeometry(ids['Feeder 9']!);
    final pastEntries = <LogEntry>[];
    if (past) {
      for (final (name, from, at) in [
        ('Feeder 2', '2024-03-03', movedAt['Feeder 2']),
        ('Feeder 3', '2024-01-01', movedAt['Feeder 3']),
        ('Feeder 5', '2022-06-14', movedAt['Feeder 5']),
        ('Feeder 6', '2023-06-02', null),
      ]) {
        await map.rawPlacement(
          'p-$name-$from',
          home.id,
          ids[name]!,
          from: from,
          shape: at == null ? null : point(at),
          createdAt: '2026-05-02T15:00:00.000Z',
        );
        await map.features.deriveGeometry(ids[name]!);
      }
      for (final date in [DateTime.utc(2023, 6, 1), DateTime.utc(2025, 6, 1)]) {
        final entry = await map.app.logWork(
          propertyId: home.id,
          practice: practices.first,
          date: date,
        );
        await map.links.setFeatures(entry.id, [ids['Feeder 1']!]);
        pastEntries.add(entry);
      }
    }
    final entries = <LogEntry>[];
    for (final date in [
      DateTime.utc(2025, 6, 1),
      DateTime.utc(2026, 6, 1),
      DateTime.utc(2026, 11, 25),
    ]) {
      final entry = await map.app.logWork(
        propertyId: home.id,
        practice: practices.first,
        date: date,
      );
      await map.links.setFeatures(entry.id, [ids['Feeder 4']!]);
      entries.add(entry);
    }
    final ranch = RemoveRanch._(map, home, creek, ids, entries, pastEntries);
    await ranch.photos.addAll([
      preparedPhoto(home.id),
    ], featureId: ids['Feeder 4']!);
    return ranch;
  }

  /// Pumps the app with [features] as the feature repository and
  /// [extra] overrides, and opens the Map tab.
  Future<void> open(
    WidgetTester tester, {
    MapFeatureRepository? features,
    List<Override> extra = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...map.app.overrides,
          ...mapOverrides(
            tiles: map.tiles,
            surface: map.surface,
            location: map.location,
          ),
          if (features != null)
            mapFeatureRepositoryProvider.overrideWithValue(features),
          ...extra,
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openMapTab(tester);
  }

  /// A feature repository whose place writes can be held or refused.
  GatedPlacesFeatures gated() => GatedPlacesFeatures(db, clock: map.app.clock);

  /// Feature [id]'s live placements as stored, as (date, shape) in date
  /// order.
  Future<List<(String?, String?)>> rows(String id) async {
    final rows = [
      for (final row in await (db.select(
        db.mapFeaturePlacements,
      )..where((p) => p.mapFeatureId.equals(id))).get())
        if (row.deletedAt == null) row,
    ];
    rows.sort(
      (a, b) => (a.effectiveFrom ?? '').compareTo(b.effectiveFrom ?? ''),
    );
    return [for (final row in rows) (row.effectiveFrom, row.geometry)];
  }

  Future<MapFeature> row(String id) =>
      (db.select(db.mapFeatures)..where((f) => f.id.equals(id))).getSingle();

  Future<List<Photo>> photoRows(String id) =>
      (db.select(db.photos)..where((p) => p.mapFeatureId.equals(id))).get();

  /// The year of the map's saved filter.
  Future<int?> storedYear() async =>
      (await MapFilterStore(map.app.settings).load(home.id)).year;

  /// Saves the map's filter with [year] chosen and nothing else hidden.
  Future<void> chooseYear(int? year) =>
      MapFilterStore(map.app.settings)
          .save(home.id, MapFilter(year: year, onlyWithWork: false));

  Set<String> get drawn => map.surface.scene.featureIds.toSet();
}

String point(GeoPoint p) => toGeoJson(PointGeometry(p));
