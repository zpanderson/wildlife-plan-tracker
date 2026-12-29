// S03-7 with S03-26: a backup of a version 3 database round-trips with the
// new tables' rows, and a version 2 backup (v0.2.0's) is restored through
// the same upgrade step as a phone's own database, owners and accounts
// included (AC19, AC22's notes).
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import '../../drift/app_database/generated/schema_v2.dart' as v2;
import 'backup_support.dart';
import 'data_test_helpers.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;
  late BackupApp source;
  late BackupApp phone;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('s03_7_backup_');
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
  });
  tearDown(() async {
    await source.close();
    await phone.close();
    await tmp.delete(recursive: true);
  });

  test('S03-7 S03-26 AC4: a version 3 backup with map features, links, a '
      'boundary, owners and accounts restores with the same rows, value for '
      'value', () async {
    await source.seed();
    final data = TestData(source.db);
    final property = (await data.properties.getAll()).single;
    final features = MapFeatureRepository(
      source.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    );
    final feature = await features.add(
      property.id,
      MapFeatureFields(
        type: MapFeatureType.feeder,
        geometry: toGeoJson(PointGeometry(GeoPoint(30.75, -98.67))),
        name: 'Feeder 1',
        activity: Activity.supplementalFood,
      ),
    );
    final entry = (await data.entries.getForYear(property.id, 2026)).first;
    await EntryFeatureRepository(
      source.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    ).setFeatures(entry.id, [feature.id]);
    await data.properties.setBoundary(
      property.id,
      AreaGeometry([
        AreaPart([
          GeoPoint(30.00, -98.00),
          GeoPoint(30.00, -97.99),
          GeoPoint(30.01, -97.99),
        ]),
      ]),
    );
    for (final (table, values) in [
      (
        'property_owners',
        "'o-1', '${property.id}', 1, 'Jane Doe', 'PO Box 12', 'Llano', 'TX', "
            "'78643', '325-555-0100'",
      ),
      ('appraisal_accounts', "'a-1', '${property.id}', 1, 'R12345', '48299'"),
    ]) {
      final columns = table == 'property_owners'
          ? 'id, property_id, position, name, mailing_street, mailing_city, '
                'mailing_state, mailing_zip, phone'
          : 'id, property_id, position, account_number, county_fips';
      await source.db.customStatement(
        'INSERT INTO $table (created_at, created_by, updated_at, updated_by, '
        "$columns) VALUES ('2026-03-14T10:00:00.000Z', 'u', "
        "'2026-03-14T10:00:00.000Z', 'u', $values)",
      );
    }
    final rows = await source.rows();
    for (final table in [
      'map_features',
      'entry_features',
      'property_owners',
      'appraisal_accounts',
    ]) {
      expect(rows[table], hasLength(1), reason: table);
    }
    expect(rows['changes']!.any((c) => c['seq'] != null), isTrue);

    final backup = await source.service().export(
      localDate: DateTime(2026, 3, 14),
    );
    final service = phone.service();
    await service.restore(await service.prepareRestore(backup));
    // S04-2: schema 4. S05-1 (2026-12-05): schema 5. S06-1 (2026-12-08): schema 6.
    // S07-1 (2026-12-12): schema 7.
    // S17-1 (2026-12-29): now 10.
    expect(await phone.db.storedSchemaVersion(), 10);
    expect(await phone.rows(), rows);
  });

  test('S03-7 S03-26 AC6: a version 2 backup (v0.2.0) is upgraded as it is '
      "restored, and gets its owners' and accounts' rows", () async {
    const user = 'local:11111111-2222-4333-8444-555555555555';
    const t0 = '2026-01-10T09:00:00.000Z';
    final propertyId = newUuid();
    final file = File(p.join(tmp.path, 'v2', databaseEntryName));
    file.parent.createSync(recursive: true);
    final old = v2.DatabaseAtV2(NativeDatabase(file));
    await old
        .into(old.properties)
        .insert(
          v2.PropertiesData(
            id: propertyId,
            createdAt: t0,
            createdBy: user,
            updatedAt: t0,
            updatedBy: user,
            name: 'Old Ranch',
            county: 'Llano County',
            countyFips: '48299',
            accountNumbers: '["R1","R2"]',
            owners: '["Jane Doe"]',
            reportRequired: 'unknown',
          ),
        );
    await old.customStatement('PRAGMA user_version = 2');
    await old.close();
    final bytes = file.readAsBytesSync();
    final zip = writeZip(p.join(tmp.path, 'v2.zip'), [
      ArchiveFile.string(
        manifestEntryName,
        BackupManifest(
          createdAt: backupTime,
          schemaVersion: 2,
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
    // S04-2: on to 4. S05-1 (2026-12-05): on to 5. S06-1 (2026-12-08): on to 6.
    // S07-1 (2026-12-12): on to 7.
    // S17-1 (2026-12-29): now 10.
    expect(await phone.db.storedSchemaVersion(), 10);
    expect(await phone.db.schemaShape(), await source.db.schemaShape());
    final rows = await phone.rows();
    expect(rows['properties']!.single['name'], 'Old Ranch');
    expect(rows['properties']!.single['owners'], '["Jane Doe"]');
    final owner = rows['property_owners']!.single;
    expect(owner['id'], derivedId(['property_owners', propertyId, '1']));
    expect(owner['name'], 'Jane Doe');
    expect(owner['created_at'], t0);
    expect(
      [
        for (final a in rows['appraisal_accounts']!)
          (a['id'], a['position'], a['account_number'], a['county_fips']),
      ],
      unorderedEquals([
        (derivedId(['appraisal_accounts', propertyId, '1']), 1, 'R1', '48299'),
        (derivedId(['appraisal_accounts', propertyId, '2']), 2, 'R2', '48299'),
      ]),
    );
    // The upgraded data works through the version 3 repositories.
    final data = TestData(phone.db);
    expect((await data.properties.getBoundary(propertyId)).area, isNull);
    await data.entries.add(
      EntryFields(
        propertyId: propertyId,
        activity: Activity.census,
        startDate: DateTime.utc(2026, 3, 1),
        description: 'Spotlight count',
      ),
    );
  });
}
