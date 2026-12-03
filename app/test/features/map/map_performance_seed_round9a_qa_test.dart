// QA round 9a, S03-8 AC16: the seeded property the owner restores on the
// phone is a backup that S03-26 restores, and its shapes all read, measure
// and build into one scene.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';

import '../../core/data/backup_support.dart';
import 'map_performance_seed_test.dart' show seedMapPerformance;

void main() {
  test('QA S03-8 AC16: the full-size seeded property (300 features, 20,000 '
      'points, a 2,000-point boundary) exports, restores on another phone, '
      'and every shape reads and builds into one scene', () async {
    final tmp = Directory.systemTemp.createTempSync('qa_map_seed');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final source = BackupApp(Directory('${tmp.path}/source'));
    addTearDown(source.close);
    final seeded = await seedMapPerformance(source.db);
    expect(seeded.features, 300);
    expect(seeded.points, 20000);
    final zip = await source.service().export(localDate: DateTime(2026, 12, 1));
    // The handoff's 139 KB, give or take.
    expect(zip.lengthSync(), lessThan(1000 * 1000));

    final phone = BackupApp(Directory('${tmp.path}/phone'));
    addTearDown(phone.close);
    final service = phone.service();
    await service.restore(await service.prepareRestore(zip));

    final features = MapFeatureRepository(
      phone.db,
      clock: () => DateTime.utc(2026, 12, 1),
      currentUserId: () async => 'local:qa',
    );
    final rows = await features.watchForProperty(seeded.propertyId).first;
    final infos = [for (final row in rows) row.info];
    expect(infos, hasLength(300));
    expect(infos.where((f) => f.geometry == null), isEmpty);
    expect(
      infos.fold<int>(0, (sum, f) => sum + f.geometry!.allPoints.length),
      20000,
    );
    final property = await (phone.db.select(
      phone.db.properties,
    )..where((t) => t.id.equals(seeded.propertyId))).getSingle();
    final boundary = readBoundary(property.boundary).area!;
    expect(boundary.parts.single.outer, hasLength(2000));
    expect(areaProblem(boundary), isNull);
    expect(areaAcres(boundary), greaterThan(1700));

    final watch = Stopwatch()..start();
    final scene = buildMapScene(
      infos,
      boundary,
      MapFilter.none(),
      null,
      choices: SymbolChoices.none,
    );
    watch.stop();
    expect(scene.points, hasLength(100));
    expect(scene.lines, hasLength(100));
    expect(scene.areas, hasLength(100));
    expect(scene.boundary, hasLength(1));
    // Built once per change, not per frame (map design 3.7); generous.
    expect(watch.elapsedMilliseconds, lessThan(500));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
