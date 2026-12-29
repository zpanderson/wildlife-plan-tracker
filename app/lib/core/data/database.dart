import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/activity.dart';
import '../domain/document_kind.dart';
import '../domain/frequency.dart';
import '../domain/high_fence.dart';
import '../domain/ids.dart';
import '../domain/plan_rules.dart';
import '../domain/practice_unit.dart';
import '../domain/reminder_rule.dart';
import '../domain/report_requirement.dart';
import 'converters.dart';
import 'database.steps.dart';
import 'repositories/stamped_repository.dart' show newId;
import 'tables/appraisal_accounts.dart';
import 'tables/census_counts.dart';
import 'tables/census_surveys.dart';
import 'tables/changes.dart';
import 'tables/documents.dart';
import 'tables/entry_details.dart';
import 'tables/entry_features.dart';
import 'tables/feature_facts.dart';
import 'tables/feature_practices.dart';
import 'tables/file_states.dart';
import 'tables/harvest_records.dart';
import 'tables/local_settings.dart';
import 'tables/log_entries.dart';
import 'tables/map_feature_placements.dart';
import 'tables/map_features.dart';
import 'tables/map_symbol_choices.dart';
import 'tables/nest_box_checks.dart';
import 'tables/photos.dart';
import 'tables/plan_documents.dart';
import 'tables/plan_versions.dart';
import 'tables/planned_practices.dart';
import 'tables/practice_completions.dart';
import 'tables/properties.dart';
import 'tables/property_boundaries.dart';
import 'tables/property_owners.dart';
import 'tables/property_species.dart';
import 'tables/reminders.dart';
import 'tables/report_answers.dart';
import 'tables/reports.dart';
import 'tables/route_visibility.dart';

part 'database.g.dart';

/// The app's local SQLite database (SYN-1): every screen reads and writes
/// here first.
@DriftDatabase(
  tables: [
    Properties,
    Documents,
    PlanVersions,
    PlannedPractices,
    LogEntries,
    PracticeCompletions,
    LocalSettings,
    PlanDocuments,
    Changes,
    Reminders,
    MapFeatures,
    EntryFeatures,
    Photos,
    FileStates,
    PropertyOwners,
    AppraisalAccounts,
    MapSymbolChoices,
    MapFeaturePlacements,
    PropertyBoundaries,
    ReportAnswers,
    Reports,
    CensusSurveys,
    CensusCounts,
    HarvestRecords,
    RouteVisibility,
    PropertySpecies,
    EntryDetails,
    FeaturePractices,
    NestBoxChecks,
    FeatureFacts,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the database on [executor], e.g. `driftDatabase(name: ...)` in
  /// the app or `NativeDatabase.memory()` in tests.
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 10;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: _upgrade,
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// The database's size in bytes, as its pages count it (S03-26 AC3).
  Future<int> sizeInBytes() async {
    final count = await customSelect('PRAGMA page_count').getSingle();
    final size = await customSelect('PRAGMA page_size').getSingle();
    return (count.data.values.first as int) * (size.data.values.first as int);
  }

  /// Writes a consistent copy of the whole database to the new file at
  /// [path] with `VACUUM INTO` (S03-26 AC3, AC6). It writes no table here;
  /// outside a transaction only.
  Future<void> vacuumInto(String path) =>
      customStatement('VACUUM INTO ?', [path]);

  /// Checks the database file at [path] without opening it as the app's
  /// (S03-26 AC5): attached for a moment, it runs `PRAGMA integrity_check`
  /// and reads its `user_version`, writing nothing. A file that isn't a
  /// database fails the check.
  Future<({bool intact, int schemaVersion})> inspectFile(String path) async {
    const name = 'backup_check';
    await customStatement('ATTACH DATABASE ? AS $name', [path]);
    try {
      final check = await customSelect('PRAGMA $name.integrity_check').get();
      final intact =
          check.length == 1 && check.single.data.values.single == 'ok';
      final version = await customSelect('PRAGMA $name.user_version')
          .getSingle();
      return (intact: intact, schemaVersion: version.data.values.first as int);
    } finally {
      await customStatement('DETACH DATABASE $name');
    }
  }

  /// A description of this database's schema, one sorted line per thing,
  /// for comparing a restored database with a fresh one (S03-26, D03-52):
  /// - every table, index, view and trigger SQLite keeps in
  ///   `sqlite_master`, whatever its name, except SQLite's own objects,
  ///   matched by type and exact name ([_isSqliteInternal], D03-71);
  /// - every column of every table, with its type, NOT NULL, default,
  ///   primary key position and whether it is hidden or generated;
  /// - every foreign key, and every index's columns, uniqueness and origin
  ///   (an index SQLite makes for a UNIQUE or PRIMARY KEY constraint goes
  ///   by its origin, not its name).
  ///
  /// Names come from the file, so they are passed to the pragma functions
  /// as parameters, never put in the SQL. Reads only.
  Future<List<String>> schemaShape() async {
    final lines = <String>[];
    final objects = await customSelect(
      'SELECT type, name, tbl_name, sql FROM sqlite_master',
    ).get();
    final tables = <String>[];
    for (final row in objects) {
      final type = row.read<String>('type');
      final name = row.read<String>('name');
      if (_isSqliteInternal(type, name, row.readNullable<String>('sql'))) {
        continue;
      }
      lines.add('$type $name on ${row.read<String>('tbl_name')}');
      if (type == 'table') tables.add(name);
    }
    for (final table in tables) {
      for (final column in await customSelect(
        'SELECT * FROM pragma_table_xinfo(?)',
        variables: [Variable<String>(table)],
      ).get()) {
        final c = column.data;
        lines.add(
          'column $table.${c['name']} type=${c['type']} '
          'notnull=${c['notnull']} default=${c['dflt_value']} pk=${c['pk']} '
          'hidden=${c['hidden']}',
        );
      }
      for (final key in await customSelect(
        'SELECT * FROM pragma_foreign_key_list(?)',
        variables: [Variable<String>(table)],
      ).get()) {
        final k = key.data;
        lines.add(
          'foreign key $table.${k['from']} -> ${k['table']}.${k['to']} '
          'id=${k['id']} seq=${k['seq']} on update ${k['on_update']} '
          'on delete ${k['on_delete']} match ${k['match']}',
        );
      }
      for (final index in await customSelect(
        'SELECT * FROM pragma_index_list(?)',
        variables: [Variable<String>(table)],
      ).get()) {
        final i = index.data;
        final name = i['name']! as String;
        final columns = await customSelect(
          'SELECT name FROM pragma_index_info(?) ORDER BY seqno',
          variables: [Variable<String>(name)],
        ).get();
        lines.add(
          'index on $table '
          '${i['origin'] == 'c' ? name : 'origin=${i['origin']}'} '
          'unique=${i['unique']} partial=${i['partial']} '
          '(${columns.map((c) => c.data['name']).join(', ')})',
        );
      }
    }
    return lines..sort();
  }

  /// Whether the `sqlite_master` row ([type], [name], [sql]) is one of
  /// SQLite's own objects, which [schemaShape] leaves out (D03-71). Only
  /// these, by type and exact name; anything else whose name starts with
  /// `sqlite_` (SQLite won't create one, but loads one written with
  /// `PRAGMA writable_schema`) counts like any other object, so a trigger
  /// or view a fresh database doesn't have is always an extra:
  /// - `sqlite_sequence` (AUTOINCREMENT) and `sqlite_stat1` to
  ///   `sqlite_stat4` (`ANALYZE`, `PRAGMA optimize`), as tables;
  /// - `sqlite_autoindex_…` indexes with no SQL, which SQLite makes for a
  ///   UNIQUE or PRIMARY KEY constraint (a fresh database has one per such
  ///   constraint). Their names follow the table's history, so each is
  ///   compared by its origin with its table's indexes instead.
  static bool _isSqliteInternal(String type, String name, String? sql) =>
      switch (type) {
        'table' => const {
          'sqlite_sequence',
          'sqlite_stat1',
          'sqlite_stat2',
          'sqlite_stat3',
          'sqlite_stat4',
        }.contains(name),
        'index' => name.startsWith('sqlite_autoindex_') && sql == null,
        _ => false,
      };

  /// How many rows break a foreign key (`PRAGMA foreign_key_check`), as the
  /// upgrade checks before it commits (D02-3). Reads only.
  Future<int> foreignKeyProblems() async =>
      (await customSelect('PRAGMA foreign_key_check').get()).length;

  /// The `user_version` the file holds. Reads only.
  Future<int> storedSchemaVersion() async {
    final row = await customSelect('PRAGMA user_version').getSingle();
    return row.data.values.first as int;
  }

  /// Upgrades in one transaction, so a failed or interrupted upgrade leaves
  /// the old file exactly as it was, and the next start tries again (NFR-4,
  /// D02-2).
  ///
  /// - drift's `stepByStep` writes `user_version` inside the transaction, and
  ///   drift writes the final version only after this returns, so both roll
  ///   back with the steps.
  /// - Each `alterTable` runs as a savepoint inside it.
  /// - Foreign keys are turned off first, outside the transaction (SQLite
  ///   ignores that pragma inside one), so tables can be rebuilt. They are
  ///   checked before the commit: a broken reference rolls the upgrade back
  ///   on every start, not only the first (D02-3). `beforeOpen` turns them on.
  Future<void> _upgrade(Migrator m, int from, int to) async {
    await customStatement('PRAGMA foreign_keys = OFF');
    await transaction(() async {
      await stepByStep(
        from1To2: _from1To2,
        from2To3: _from2To3,
        from3To4: _from3To4,
        from4To5: _from4To5,
        from5To6: _from5To6,
        from6To7: _from6To7,
        from7To8: _from7To8,
        from8To9: _from8To9,
        from9To10: _from9To10,
      )(m, from, to);
      final problems = await customSelect('PRAGMA foreign_key_check').get();
      if (problems.isNotEmpty) {
        throw StateError(
          'Migration to version $to broke ${problems.length} foreign keys: '
          '${problems.map((row) => row.data).join(', ')}',
        );
      }
    });
  }

  /// Version 2 (S02-5): the `changes`, `reminders` and `plan_documents`
  /// tables, the new property and plan version columns, and each version's
  /// `source_document_id` moved to a `plan_documents` row at position 1.
  Future<void> _from1To2(Migrator m, Schema2 schema) async {
    await m.createTable(schema.planDocuments);
    await m.createIndex(schema.planDocumentsVersionPosition);
    await m.createTable(schema.changes);
    await m.createIndex(schema.changesTableRow);
    await m.createTable(schema.reminders);

    // The link copies the version's stamps and deletion, as raw text.
    final linked = await customSelect(
      'SELECT id, source_document_id, created_at, created_by, updated_at, '
      'updated_by, deleted_at FROM plan_versions '
      'WHERE source_document_id IS NOT NULL ORDER BY created_at, id',
    ).get();
    for (final row in linked) {
      await customStatement(
        'INSERT INTO plan_documents (id, created_at, created_by, updated_at, '
        'updated_by, deleted_at, plan_version_id, document_id, position) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1)',
        [
          newId(),
          row.data['created_at'],
          row.data['created_by'],
          row.data['updated_at'],
          row.data['updated_by'],
          row.data['deleted_at'],
          row.data['id'],
          row.data['source_document_id'],
        ],
      );
    }

    // Rebuilt, so the new table-level CHECKs apply (ADD COLUMN can't add a
    // CHECK over two columns); `source_document_id` is dropped.
    final properties = schema.properties;
    await m.alterTable(
      TableMigration(
        properties,
        newColumns: [
          properties.countyFips,
          properties.appraisalDistrictWebsite,
          properties.appraisalDistrictPhone,
          properties.appraisalDistrictAddress,
          properties.ecoregionKey,
          properties.reportRequired,
          properties.reportDueMonth,
          properties.reportDueDay,
        ],
      ),
    );
    final versions = schema.planVersions;
    await m.alterTable(
      TableMigration(
        versions,
        newColumns: [versions.preparedByOwner, versions.basedOnVersionId],
      ),
    );
  }

  /// Version 3 (S03-7): the map's tables (`map_features`, `entry_features`),
  /// `photos` and the local `file_states`, the property's owners
  /// (`property_owners`, O16) and appraisal accounts (`appraisal_accounts`,
  /// O17), the new property and entry columns, `documents.content_hash` and
  /// its foreign key to `log_entries`, and the device, order and property of
  /// each change (F1).
  ///
  /// D9 as O15 leaves it: the step uses only [schema]'s objects and SQL,
  /// does no file or network work, and derives the ids of the rows it makes
  /// ([derivedId], table name first), so it makes the same rows on every
  /// phone. Documents' content hashes are filled after the database opens
  /// (`ContentHashBackfill`, AC13), not here.
  Future<void> _from2To3(Migrator m, Schema3 schema) async {
    await m.createTable(schema.mapFeatures);
    await m.createIndex(schema.mapFeaturesProperty);
    await m.createTable(schema.entryFeatures);
    await m.createIndex(schema.entryFeaturesEntry);
    await m.createIndex(schema.entryFeaturesFeature);
    await m.createTable(schema.photos);
    await m.createIndex(schema.photosEntryPosition);
    await m.createIndex(schema.photosFeaturePosition);
    await m.createIndex(schema.photosProperty);
    await m.createTable(schema.fileStates);
    await m.createTable(schema.propertyOwners);
    await m.createIndex(schema.propertyOwnersProperty);
    await m.createTable(schema.appraisalAccounts);
    await m.createIndex(schema.appraisalAccountsProperty);

    // Rebuilt, so the new columns' CHECKs apply; every existing value is
    // copied unchanged, and `additional_counties` takes its default `[]`.
    final properties = schema.properties;
    await m.alterTable(
      TableMigration(
        properties,
        newColumns: [
          properties.boundary,
          properties.locationDescription,
          properties.legalDescription,
          properties.additionalCounties,
          properties.highFence,
          properties.highFenceNote,
          properties.addressStreet,
          properties.addressCity,
          properties.addressState,
          properties.addressZip,
          properties.mapPoint,
        ],
      ),
    );
    // Rebuilt for the logged position and the date format CHECKs (F8).
    final entries = schema.logEntries;
    await m.alterTable(
      TableMigration(
        entries,
        newColumns: [
          entries.loggedLatitude,
          entries.loggedLongitude,
          entries.loggedAccuracyM,
        ],
      ),
    );
    // Rebuilt for the foreign key on `log_entry_id`, and `content_hash`.
    final documents = schema.documents;
    await m.alterTable(
      TableMigration(documents, newColumns: [documents.contentHash]),
    );
    // Nullable, with no CHECK: added in place. Old rows keep nulls.
    final changes = schema.changes;
    await m.addColumn(changes, changes.deviceId);
    await m.addColumn(changes, changes.seq);
    await m.addColumn(changes, changes.propertyId);
    await m.createIndex(schema.changesDeviceSeq);

    await _ownersAndAccountsFromLists();
  }

  /// Version 4 (S04-2): the address's point, `properties.address_point`
  /// (O25, D22), and a property's map icon choices, `map_symbol_choices`
  /// (O31, D27), in one step so every build at version 4 has both (D9).
  ///
  /// No row is changed or created: `properties` is rebuilt so the new
  /// column's CHECK applies, every existing value copied unchanged and the
  /// new column null, as [_from2To3] did for `map_point`.
  Future<void> _from3To4(Migrator m, Schema4 schema) async {
    await m.createTable(schema.mapSymbolChoices);
    await m.createIndex(schema.mapSymbolChoicesProperty);
    final properties = schema.properties;
    await m.alterTable(
      TableMigration(properties, newColumns: [properties.addressPoint]),
    );
  }

  /// Version 5 (S05-1): where features and the boundary were (D35, D36;
  /// map history design 6.7). `map_feature_placements` and
  /// `property_boundaries`, with their indexes, and one row "from the
  /// beginning" for every existing shape, so every year's map reads as
  /// today's did.
  ///
  /// - Every `map_features` row, deleted ones included, gets one placement
  ///   with the id [firstPlacementId]: the feature's `property_id`, stamps
  ///   and `deleted_at` copied as stored, no date, and its `geometry` text
  ///   copied unread (D16).
  /// - Every `properties` row with a boundary gets one row the same way,
  ///   with the id [firstBoundaryId].
  ///
  /// No existing table is rebuilt and no existing value changes. Only SQL
  /// and [schema]'s objects, with every id derived, so the step makes the
  /// same rows on every phone and from every backup (D9).
  Future<void> _from4To5(Migrator m, Schema5 schema) async {
    await m.createTable(schema.mapFeaturePlacements);
    await m.createIndex(schema.mapFeaturePlacementsProperty);
    await m.createIndex(schema.mapFeaturePlacementsFeature);
    await m.createTable(schema.propertyBoundaries);
    await m.createIndex(schema.propertyBoundariesProperty);

    const stamps = 'created_at, created_by, updated_at, updated_by, deleted_at';
    final features = await customSelect(
      'SELECT id, property_id, geometry, created_at, created_by, updated_at, '
      'updated_by, deleted_at FROM map_features ORDER BY id',
    ).get();
    for (final row in features) {
      final feature = row.data;
      await customStatement(
        'INSERT INTO map_feature_placements (id, $stamps, property_id, '
        'map_feature_id, effective_from, geometry) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, NULL, ?)',
        [
          firstPlacementId(feature['id']! as String),
          feature['created_at'],
          feature['created_by'],
          feature['updated_at'],
          feature['updated_by'],
          feature['deleted_at'],
          feature['property_id'],
          feature['id'],
          feature['geometry'],
        ],
      );
    }
    final properties = await customSelect(
      'SELECT id, boundary, created_at, created_by, updated_at, updated_by, '
      'deleted_at FROM properties WHERE boundary IS NOT NULL ORDER BY id',
    ).get();
    for (final row in properties) {
      final property = row.data;
      await customStatement(
        'INSERT INTO property_boundaries (id, $stamps, property_id, '
        'effective_from, boundary) VALUES (?, ?, ?, ?, ?, ?, ?, NULL, ?)',
        [
          firstBoundaryId(property['id']! as String),
          property['created_at'],
          property['created_by'],
          property['updated_at'],
          property['updated_by'],
          property['deleted_at'],
          property['id'],
          property['boundary'],
        ],
      );
    }
  }

  /// Version 6 (S06-1): a year's report answers and the built reports
  /// (D50, D51; reports design 6.2, 6.3), and `file_states.kind` without
  /// its list CHECK (D17), so a `report` row, or any later kind, needs no
  /// rebuild.
  ///
  /// 1. `report_answers` and its index.
  /// 2. `reports` and its index.
  /// 3. `file_states` rebuilt with [TableMigration] for its changed CHECK,
  ///    every row copied as stored.
  ///
  /// No row is created and no existing value changes, so there are no ids
  /// to derive (D9). Only [schema]'s objects.
  Future<void> _from5To6(Migrator m, Schema6 schema) async {
    await m.createTable(schema.reportAnswers);
    await m.createIndex(schema.reportAnswersPropertyYear);
    await m.createTable(schema.reports);
    await m.createIndex(schema.reportsPropertyYear);
    await m.alterTable(TableMigration(schema.fileStates));
  }

  /// Version 7 (S07-1): census and harvest records (D57 to D59, D61, D63;
  /// census design 6.2, 6.9). The five census tables and their seven
  /// indexes:
  ///
  /// 1. `census_surveys`, by entry and by property;
  /// 2. `census_counts`, by survey;
  /// 3. `harvest_records`, by entry and by property;
  /// 4. `route_visibility`, by feature;
  /// 5. `property_species`, by property.
  ///
  /// Nothing else: no existing table changes, no row is rewritten and none
  /// is created, so there are no ids to derive (D9). Only [schema]'s
  /// objects.
  Future<void> _from6To7(Migrator m, Schema7 schema) async {
    await m.createTable(schema.censusSurveys);
    await m.createIndex(schema.censusSurveysEntry);
    await m.createIndex(schema.censusSurveysProperty);
    await m.createTable(schema.censusCounts);
    await m.createIndex(schema.censusCountsSurvey);
    await m.createTable(schema.harvestRecords);
    await m.createIndex(schema.harvestRecordsEntry);
    await m.createIndex(schema.harvestRecordsProperty);
    await m.createTable(schema.routeVisibility);
    await m.createIndex(schema.routeVisibilityFeature);
    await m.createTable(schema.propertySpecies);
    await m.createIndex(schema.propertySpeciesProperty);
  }

  /// Version 8 (S10-1): what a person said about each job (D84; log details
  /// design 6.1). `entry_details` and its two indexes, by entry and by
  /// property.
  ///
  /// Nothing else: no existing table changes, no row is rewritten and none
  /// is created, so there are no ids to derive (D9). Only [schema]'s
  /// objects.
  Future<void> _from7To8(Migrator m, Schema8 schema) async {
    await m.createTable(schema.entryDetails);
    await m.createIndex(schema.entryDetailsEntry);
    await m.createIndex(schema.entryDetailsProperty);
  }

  /// Version 9 (S15-4): what a place is used for (D102; plan places design
  /// 4.1).
  ///
  /// 1. `feature_practices` and its two indexes.
  /// 2. One row for every `map_features` row that names a practice, with
  ///    the id [featurePracticeId] and the feature's `property_id` and
  ///    stamps, so every phone and every backup makes the same rows (D9). A
  ///    deleted feature's row isn't deleted: a link outlives its feature's
  ///    delete as `entry_features` does, and a restored place has its uses.
  /// 3. `map_features` rebuilt with [TableMigration] without its CHECK that
  ///    a practice needs an activity, every row copied as stored. Its
  ///    `practice_key` is retired with its old values (D6), so the CHECK
  ///    would stop an old value's place from ever taking "No activity".
  Future<void> _from8To9(Migrator m, Schema9 schema) async {
    await m.createTable(schema.featurePractices);
    await m.createIndex(schema.featurePracticesProperty);
    await m.createIndex(schema.featurePracticesFeature);

    final features = await customSelect(
      'SELECT id, property_id, practice_key, created_at, created_by, '
      'updated_at, updated_by FROM map_features '
      'WHERE length(trim(practice_key, char(9, 10, 13, 32))) > 0 '
      'ORDER BY id',
    ).get();
    for (final row in features) {
      final feature = row.data;
      await customStatement(
        'INSERT INTO feature_practices (id, created_at, created_by, '
        'updated_at, updated_by, deleted_at, property_id, map_feature_id, '
        'practice_key) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?)',
        [
          featurePracticeId(
            feature['id']! as String,
            feature['practice_key']! as String,
          ),
          feature['created_at'],
          feature['created_by'],
          feature['updated_at'],
          feature['updated_by'],
          feature['property_id'],
          feature['id'],
          feature['practice_key'],
        ],
      );
    }
    await m.alterTable(TableMigration(schema.mapFeatures));
  }

  /// Version 10 (S17-1): what was found in each box, and a place's own
  /// facts (D78, D109; nest box design 5.3). `nest_box_checks`, by link and
  /// by property, and `feature_facts`, by feature and by property.
  ///
  /// Nothing else: no existing table changes, no row is rewritten and none
  /// is created, so there are no ids to derive (D9). Only [schema]'s
  /// objects.
  Future<void> _from9To10(Migrator m, Schema10 schema) async {
    await m.createTable(schema.nestBoxChecks);
    await m.createIndex(schema.nestBoxChecksLink);
    await m.createIndex(schema.nestBoxChecksProperty);
    await m.createTable(schema.featureFacts);
    await m.createIndex(schema.featureFactsFeature);
    await m.createIndex(schema.featureFactsProperty);
  }

  /// One `property_owners` row per name in each property's `owners`, and
  /// one `appraisal_accounts` row per number in its `account_numbers`, in
  /// the property's county (AC19, AC22). Blank items are skipped and the
  /// rest take positions 1 to n. Each row's id is derived from the
  /// property id and the position, and it takes the property's stamps and
  /// deletion (D1, D3, D9). A list that isn't a JSON list of strings gives
  /// no rows for that property, and the upgrade goes on. Values are copied
  /// as stored, unchecked.
  Future<void> _ownersAndAccountsFromLists() async {
    final rows = await customSelect(
      'SELECT id, created_at, created_by, updated_at, updated_by, '
      'deleted_at, owners, account_numbers, county_fips FROM properties '
      'ORDER BY id',
    ).get();
    for (final row in rows) {
      final property = row.data;
      final id = property['id']! as String;
      final stamps = [
        property['created_at'],
        property['created_by'],
        property['updated_at'],
        property['updated_by'],
        property['deleted_at'],
      ];
      for (final (i, name) in _listItems(property['owners']).indexed) {
        final position = i + 1;
        await customStatement(
          'INSERT INTO property_owners (id, created_at, created_by, '
          'updated_at, updated_by, deleted_at, property_id, position, name) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            derivedId(['property_owners', id, '$position']),
            ...stamps,
            id,
            position,
            name,
          ],
        );
      }
      for (final (i, number) in _listItems(
        property['account_numbers'],
      ).indexed) {
        final position = i + 1;
        await customStatement(
          'INSERT INTO appraisal_accounts (id, created_at, created_by, '
          'updated_at, updated_by, deleted_at, property_id, position, '
          'account_number, county_fips) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            derivedId(['appraisal_accounts', id, '$position']),
            ...stamps,
            id,
            position,
            number,
            property['county_fips'],
          ],
        );
      }
    }
  }

  /// The non-blank strings of [stored], a JSON list of strings, in order;
  /// none when it is anything else.
  static List<String> _listItems(Object? stored) {
    if (stored is! String) return const [];
    final Object? list;
    try {
      list = jsonDecode(stored);
    } on FormatException {
      return const [];
    }
    if (list is! List<Object?> || list.any((item) => item is! String)) {
      return const [];
    }
    return [
      for (final item in list.cast<String>())
        if (item.trim().isNotEmpty) item,
    ];
  }
}
