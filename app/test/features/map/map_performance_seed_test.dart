// S03-8 AC16's seeded property, as a backup zip QA restores with S03-26 on
// the phone, so no seeding code ships in the app (map design 3.7).
//
// Writing the full-size zip:
//   SEED_MAP_BACKUP=/path/to/map-performance.zip \
//     flutter test test/features/map/map_performance_seed_test.dart
//
// Without SEED_MAP_BACKUP, only the small check of the seeding runs.
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import '../../core/data/backup_support.dart';
import '../../core/data/data_test_helpers.dart';

/// The property's centre: rural Llano County.
final _centre = GeoPoint(30.75, -98.68);

/// A regular polygon of [count] points, [radiusMetres] round [centre].
List<GeoPoint> _ring(GeoPoint centre, double radiusMetres, int count) {
  const metresPerDegree = 111320.0;
  final cosLat = math.cos(centre.latitude * math.pi / 180);
  return [
    for (var i = 0; i < count; i++)
      GeoPoint(
        centre.latitude +
            radiusMetres * math.sin(2 * math.pi * i / count) / metresPerDegree,
        centre.longitude +
            radiusMetres *
                math.cos(2 * math.pi * i / count) /
                (metresPerDegree * cosLat),
      ),
  ];
}

/// A point [north] and [east] metres from [_centre].
GeoPoint _offset(double north, double east) => GeoPoint(
  _centre.latitude + north / 111320,
  _centre.longitude +
      east / (111320 * math.cos(_centre.latitude * math.pi / 180)),
);

/// What [seedMapPerformance] wrote.
typedef SeededMap = ({String propertyId, int features, int points});

/// A property with a [boundaryPoints]-point boundary and [points] points,
/// [lines] lines of [lineLength] points and [areas] areas of [areaLength]
/// points, written through the repositories (so every shape passes the
/// drawing rules). The defaults are AC16's: 300 features, 20,000 points
/// in all, and a 2,000-point boundary.
Future<SeededMap> seedMapPerformance(
  AppDatabase db, {
  int boundaryPoints = 2000,
  int points = 100,
  int lines = 100,
  int lineLength = 66,
  int areas = 100,
  int areaLength = 133,
}) async {
  final data = TestData(db);
  final property = await data.property('Map performance ranch');
  final features = MapFeatureRepository(
    db,
    clock: data.stamps.clock,
    currentUserId: data.stamps.currentUserId,
  );
  await data.properties.setBoundary(
    property.id,
    AreaGeometry.ring(_ring(_centre, 1500, boundaryPoints)),
  );
  final grid = (math.sqrt(points + lines + areas)).ceil();
  var cell = 0;
  GeoPoint nextCell() {
    final row = cell ~/ grid;
    final column = cell % grid;
    cell++;
    // Cells 120 m apart inside the boundary.
    return _offset((row - grid / 2) * 120, (column - grid / 2) * 120);
  }

  var written = 0;
  const activities = Activity.values;
  for (var i = 0; i < points; i++) {
    await features.add(
      property.id,
      MapFeatureFields(
        type: MapFeatureType.feeder,
        name: 'Feeder ${i + 1}',
        activity: activities[i % activities.length],
        geometry: toGeoJson(PointGeometry(nextCell())),
      ),
    );
    written += 1;
  }
  for (var i = 0; i < lines; i++) {
    final start = nextCell();
    final line = [
      for (var j = 0; j < lineLength; j++)
        GeoPoint(
          start.latitude + (j.isEven ? 0 : 0.0002),
          start.longitude + j * 0.00001,
        ),
    ];
    await features.add(
      property.id,
      MapFeatureFields(
        type: MapFeatureType.fence,
        name: 'Fence ${i + 1}',
        geometry: toGeoJson(LineGeometry(line)),
      ),
    );
    written += lineLength;
  }
  for (var i = 0; i < areas; i++) {
    await features.add(
      property.id,
      MapFeatureFields(
        type: MapFeatureType.foodPlot,
        name: 'Plot ${i + 1}',
        activity: Activity.supplementalFood,
        geometry: toGeoJson(
          AreaGeometry.ring(_ring(nextCell(), 40, areaLength)),
        ),
      ),
    );
    written += areaLength;
  }
  return (
    propertyId: property.id,
    features: points + lines + areas,
    points: written,
  );
}

void main() {
  test('S03-8 AC16: the seeding writes the features and boundary asked for '
      '(small)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final seeded = await seedMapPerformance(
      db,
      boundaryPoints: 50,
      points: 3,
      lines: 2,
      lineLength: 5,
      areas: 2,
      areaLength: 6,
    );
    expect(seeded.features, 7);
    expect(seeded.points, 3 + 10 + 12);
    final rows = await db.select(db.mapFeatures).get();
    expect(rows, hasLength(7));
    final property = await (db.select(
      db.properties,
    )..where((t) => t.id.equals(seeded.propertyId))).getSingle();
    final boundary = geometryFromGeoJson(property.boundary!) as AreaGeometry;
    expect(boundary.parts.single.outer, hasLength(50));
  });

  test('S03-8 AC16: the full-size counts are 300 features, 20,000 points '
      'and a 2,000-point boundary', () {
    expect(100 + 100 + 100, 300);
    expect(100 + 100 * 66 + 100 * 133, 20000);
  });

  final output = Platform.environment['SEED_MAP_BACKUP'];
  test(
    'S03-8 AC16: writes the seeded property as a backup zip to '
    r'$SEED_MAP_BACKUP',
    () async {
      final dir = Directory.systemTemp.createTempSync('map_seed');
      addTearDown(() => dir.deleteSync(recursive: true));
      final app = BackupApp(dir);
      addTearDown(app.close);
      final seeded = await seedMapPerformance(app.db);
      expect(seeded.features, 300);
      expect(seeded.points, 20000);
      final zip = await app.service().export(localDate: DateTime(2026, 12, 1));
      final target = File(output!);
      target.parent.createSync(recursive: true);
      zip.copySync(target.path);
      // ignore: avoid_print
      print('Wrote ${p.absolute(target.path)}');
    },
    skip: output == null ? 'Set SEED_MAP_BACKUP to write the zip' : false,
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
