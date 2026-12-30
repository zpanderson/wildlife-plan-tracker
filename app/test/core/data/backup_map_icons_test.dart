// S04-9 AC9: a property's own map icons travel in a backup (the rows are in
// the database file; `backup_service.dart` names no table), and a v0.3.0
// backup (schema v3) restores with none: every symbol at its default.
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/repositories/map_symbol_choice_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';

import '../../drift/app_database/generated/schema_v3.dart' as v3;
import 'backup_support.dart';
import 'data_test_helpers.dart';

const barrel = 'game-icons:barrel';
const wolf = 'game-icons:wolf-head';

/// A feeder and an "Other point" with Predator control, as the map reads
/// them.
final features = [
  MapFeatureInfo(
    id: 'feeder',
    type: MapFeatureType.feeder,
    name: 'Feeder 1',
    activity: Activity.supplementalFood,
    geometry: PointGeometry(GeoPoint(30.0, -98.0)),
  ),
  MapFeatureInfo(
    id: 'trap',
    type: MapFeatureType.otherPoint,
    name: 'Hog trap',
    activity: Activity.predatorControl,
    geometry: PointGeometry(GeoPoint(30.0, -98.01)),
  ),
];

/// The picture the map draws for each point, by feature id.
Map<String, String> drawn(SymbolChoices choices) => {
  for (final point in buildMapScene(
    features,
    null,
    MapFilter.none(),
    null,
    choices: choices,
  ).points)
    point.featureId: point.picture.id,
};

MapSymbolChoiceRepository choicesOn(BackupApp app) {
  final data = TestData(app.db);
  return MapSymbolChoiceRepository(
    app.db,
    clock: data.stamps.clock,
    currentUserId: data.stamps.currentUserId,
  );
}

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;
  late BackupApp source;
  late BackupApp phone;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('s04_9_backup_');
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
  });
  tearDown(() async {
    await source.close();
    await phone.close();
    await tmp.delete(recursive: true);
  });

  test('S04-9 AC9: a backup made with choices restores them, row for row, '
      'and the map shows them', () async {
    await source.seed();
    final property = (await TestData(source.db).properties.getAll()).single;
    final choices = choicesOn(source);
    await choices.setPicture(property.id, MapSymbol.feeder, barrel);
    await choices.setPicture(property.id, MapSymbol.predatorControl, wolf);
    // A reset row travels too, as a null.
    await choices.setPicture(property.id, MapSymbol.gate, wolf);
    await choices.setPicture(property.id, MapSymbol.gate, null);
    final rows = await source.rows();
    expect(rows['map_symbol_choices'], hasLength(3));

    final backup = await source.service().export(
      localDate: DateTime(2026, 3, 14),
    );
    final service = phone.service();
    await service.restore(await service.prepareRestore(backup));
    expect(await phone.rows(), rows);

    final restored = await choicesOn(phone).getChoices(property.id);
    expect(restored.pictures, {'feeder': barrel, 'predatorControl': wolf});
    expect(drawn(restored), {'feeder': barrel, 'trap': wolf});
  });

  test('S04-9 AC9: a v0.3.0 backup (schema v3) restores with no choices, and '
      'every symbol shows its default', () async {
    // The phone has choices before the restore; the backup replaces them.
    await phone.seed();
    final mine = (await TestData(phone.db).properties.getAll()).single;
    await choicesOn(phone).setPicture(mine.id, MapSymbol.feeder, barrel);

    const user = 'local:11111111-2222-4333-8444-555555555555';
    const t0 = '2026-11-20T09:00:00.000Z';
    final propertyId = newUuid();
    final file = File(p.join(tmp.path, 'v3', databaseEntryName));
    file.parent.createSync(recursive: true);
    final old = v3.DatabaseAtV3(NativeDatabase(file));
    await old
        .into(old.properties)
        .insert(
          v3.PropertiesData(
            id: propertyId,
            createdAt: t0,
            createdBy: user,
            updatedAt: t0,
            updatedBy: user,
            name: 'Ranch from v0.3.0',
            accountNumbers: '[]',
            owners: '[]',
            reportRequired: 'unknown',
            additionalCounties: '[]',
          ),
        );
    await old.customStatement('PRAGMA user_version = 3');
    await old.close();
    final bytes = file.readAsBytesSync();
    final zip = writeZip(p.join(tmp.path, 'v3.zip'), [
      ArchiveFile.string(
        manifestEntryName,
        BackupManifest(
          createdAt: backupTime,
          schemaVersion: 3,
          files: [
            BackupFile(
              path: databaseEntryName,
              size: bytes.length,
              sha256: sha256.convert(bytes).toString(),
            ),
          ],
        ).encode(),
      ),
      ArchiveFile.bytes(databaseEntryName, bytes),
    ]);

    final service = phone.service();
    await service.restore(await service.prepareRestore(zip));
    // S05-1 (2026-12-05): on to schema 5. S06-1 (2026-12-08): on to schema 6.
    // S07-1 (2026-12-12): on to schema 7.
    // S17-1 (2026-12-29): now 10.
    expect(await phone.db.storedSchemaVersion(), 10);
    expect((await phone.rows())['map_symbol_choices'], isEmpty);

    final restored = await choicesOn(phone).getChoices(propertyId);
    expect(restored, SymbolChoices.none);
    for (final symbol in MapSymbol.values) {
      expect(restored.pictureFor(symbol), defaultPictureOf(symbol));
    }
    expect(drawn(restored), {
      'feeder': defaultPictureOf(MapSymbol.feeder).id,
      'trap': defaultPictureOf(MapSymbol.predatorControl).id,
    });
    // The restored property takes a choice.
    await choicesOn(phone).setPicture(propertyId, MapSymbol.feeder, barrel);
    expect((await choicesOn(phone).getChoices(propertyId)).pictures, {
      'feeder': barrel,
    });
  });
}
