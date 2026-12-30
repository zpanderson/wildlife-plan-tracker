// S03-21 AC1: the table registry lists every table and column of the Drift
// schema, with its scope, its property, each column's role, history, and
// the column groups of F5.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';

/// What [registry] gets wrong about [db]'s schema: tables or columns missing
/// from it (or listed but not in the schema), and property paths, groups
/// and set-once columns that don't fit the schema. Empty when it is right.
List<String> registryProblems(TableRegistry registry, AppDatabase db) {
  final problems = <String>[];
  final schema = {
    for (final table in db.allTables)
      table.actualTableName: {for (final column in table.$columns) column.name},
  };
  for (final MapEntry(key: table, value: columns) in schema.entries) {
    final spec = registry.lookup(table);
    if (spec == null) {
      problems.add('table $table is missing from the registry');
      continue;
    }
    for (final column in columns) {
      if (!spec.columns.containsKey(column)) {
        problems.add('column $table.$column is missing from the registry');
      }
    }
    for (final column in spec.columns.keys) {
      if (!columns.contains(column)) {
        problems.add('column $table.$column is not in the schema');
      }
    }
    for (final column in creationColumns) {
      if (spec.columns[column] != ColumnRole.setOnce) {
        problems.add('$table.$column is not set once');
      }
    }
    if (columns.contains('property_id') &&
        spec.columns['property_id'] != ColumnRole.setOnce) {
      problems.add('$table.property_id is not set once');
    }
    for (final group in spec.groups) {
      for (final column in group) {
        if (!columns.contains(column)) {
          problems.add('group column $table.$column is not in the schema');
        }
      }
    }
    switch (spec.property) {
      case OwnPropertyColumn(:final column) when !columns.contains(column):
        problems.add('$table names its property in a missing column');
      case ThroughParent(:final column, :final parentTable):
        final parent = registry.lookup(parentTable);
        if (!columns.contains(column) ||
            parent == null ||
            parent.property is! OwnPropertyColumn) {
          problems.add("$table can't reach its property through $column");
        }
      case NoProperty() when spec.isShared:
        problems.add('shared table $table names no property (D14)');
      default:
        break;
    }
    if (spec.history && !spec.isShared) {
      problems.add('local table $table has history on');
    }
  }
  for (final spec in registry.tables) {
    if (!schema.containsKey(spec.name)) {
      problems.add('table ${spec.name} is not in the schema');
    }
  }
  return problems;
}

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('S03-21 AC1: the registry lists every table and column of the Drift '
      'schema, and nothing else', () {
    expect(registryProblems(tableRegistry, db), isEmpty);
    expect(
      tableRegistry.tables.map((t) => t.name).toSet(),
      db.allTables.map((t) => t.actualTableName).toSet(),
    );
  });

  test('S03-21 AC1: the check fails when a table or a column is missing from '
      'the registry', () {
    final withoutTable = TableRegistry(
      tableRegistry.tables.where((t) => t.name != 'reminders'),
    );
    expect(
      registryProblems(withoutTable, db),
      contains('table reminders is missing from the registry'),
    );

    final entries = tableRegistry['log_entries'];
    final withoutColumn = TableRegistry([
      for (final spec in tableRegistry.tables)
        if (spec.name != 'log_entries')
          spec
        else
          TableSpec(
            name: entries.name,
            scope: entries.scope,
            property: entries.property,
            history: entries.history,
            groups: entries.groups,
            columns: {...entries.columns}..remove('notes'),
          ),
    ]);
    expect(
      registryProblems(withoutColumn, db),
      contains('column log_entries.notes is missing from the registry'),
    );
  });

  test('S03-21 AC1: every table is shared except local_settings (and, since '
      'S03-7, file_states); changes is append-only', () {
    expect(
      [
        for (final t in tableRegistry.tables)
          if (!t.isShared) t.name,
      ],
      ['local_settings', 'file_states'],
    );
    expect(
      [
        for (final t in tableRegistry.tables)
          if (t.appendOnly) t.name,
      ],
      ['changes'],
    );
    final settings = tableRegistry['local_settings'];
    expect(settings.property, isA<NoProperty>());
    for (final MapEntry(:key, :value) in settings.columns.entries) {
      expect(
        value,
        creationColumns.contains(key) ? ColumnRole.setOnce : ColumnRole.local,
        reason: key,
      );
    }
  });

  test("S03-21 AC1: each table finds a row's property by its own property_id "
      'or one parent (D14)', () {
    expect(tableRegistry['properties'].property, isA<RowIsProperty>());
    for (final name in [
      'documents',
      'plan_versions',
      'log_entries',
      'practice_completions',
      'reminders',
      // S03-7: new shared tables carry their own property_id (D14).
      'map_features',
      'entry_features',
      'photos',
      'property_owners',
      'appraisal_accounts',
      // S06-1 AC2 (D14): new shared tables carry property_id.
      'report_answers',
      'reports',
      // S07-1 AC7 (2026-12-12, D14): the census tables carry property_id.
      'census_surveys',
      'census_counts',
      'harvest_records',
      'route_visibility',
      'property_species',
      'entry_details', // S10-1 (2026-12-22, D14).
      'feature_practices', // S15-4 (2026-12-25, D14).
      'nest_box_checks', // S17-1 (2026-12-29, D14).
      'feature_facts',
    ]) {
      expect(
        tableRegistry[name].property,
        isA<OwnPropertyColumn>().having(
          (p) => p.column,
          'column',
          'property_id',
        ),
        reason: name,
      );
    }
    for (final name in ['planned_practices', 'plan_documents']) {
      expect(
        tableRegistry[name].property,
        isA<ThroughParent>()
            .having((p) => p.column, 'column', 'plan_version_id')
            .having((p) => p.parentTable, 'parent', 'plan_versions'),
        reason: name,
      );
    }
    expect(tableRegistry['changes'].property, isA<ThroughChangedRow>());
  });

  test('S03-21 AC1: derived columns are the ones F3, F4 and F12 name', () {
    expect(
      {
        for (final t in tableRegistry.tables)
          for (final c in t.columnsWith(ColumnRole.derived)) '${t.name}.$c',
      },
      {
        'log_entries.plan_version_id',
        'plan_versions.version_number',
        'plan_versions.status',
        'plan_versions.effective_to',
        'documents.local_path',
        'properties.appraisal_district',
        'properties.appraisal_district_website',
        'properties.appraisal_district_phone',
        'properties.appraisal_district_address',
        // S03-29 AC6, AC24: worked out from the owner and account rows.
        'properties.owners',
        'properties.account_numbers',
        // S05-1 AC1 (2026-12-05, D36): copies of the latest placement's
        // shape and the latest boundary row's outline.
        'map_features.geometry',
        'properties.boundary',
      },
    );
    expect([
      for (final t in tableRegistry.tables)
        for (final c in t.columnsWith(ColumnRole.local))
          if (t.isShared) '${t.name}.$c',
    ], isEmpty);
  });

  test('S03-21 AC1: id, created_at, created_by and property_id are set once '
      'everywhere', () {
    for (final spec in tableRegistry.tables) {
      final setOnce = spec.columnsWith(ColumnRole.setOnce).toSet();
      expect(setOnce, containsAll(creationColumns), reason: spec.name);
      if (spec.columns.containsKey('property_id')) {
        expect(setOnce, contains('property_id'), reason: spec.name);
      }
      if (spec.appendOnly) {
        expect(setOnce, spec.columns.keys.toSet(), reason: spec.name);
      } else {
        expect(setOnce, {
          ...creationColumns,
          if (spec.columns.containsKey('property_id')) 'property_id',
          // S03-7 AC17 (M10, PHO-10) and D12: its own set-once columns.
          ...?_setOnceSinceS037[spec.name],
        }, reason: spec.name);
      }
    }
  });

  test('S03-21 AC1: history is on for log entries only (Q28, Q71); S03-7 '
      'adds entry_features, and history per column for a feature\'s shape '
      'and the boundary (M10)', () {
    expect(
      [
        for (final t in tableRegistry.tables)
          if (t.history) t.name,
      ],
      // S17-1 (2026-12-29): so are a nest box check's.
      // S07-1 AC7 (2026-12-12): a survey's and a harvest's every field,
      // as their entry's (LOG-9).
      [
        'log_entries',
        'entry_features',
        'census_surveys',
        'harvest_records',
        'nest_box_checks',
      ],
    );
    expect(
      {
        for (final t in tableRegistry.tables)
          if (t.historyColumns.isNotEmpty) t.name: t.historyColumns,
      },
      // S05-1 AC1 (2026-12-05): from schema 5 the history of a shape and of
      // the boundary is kept on the new tables' rows, date and shape both
      // (M10); the derived copies keep none (D7).
      {
        'map_feature_placements': {'effective_from', 'geometry'},
        'property_boundaries': {'effective_from', 'boundary'},
        // S06-1 AC2 (2026-12-08): an answer's earlier values (SYN-4).
        'report_answers': {'value'},
        // S07-1 AC7 (2026-12-12): a line's count, and a measurement's date
        // and values.
        'census_counts': {'count'},
        'route_visibility': {
          'effective_from',
          'visible_acres',
          'readings',
          'route_miles',
        },
        // S10-1 (2026-12-22): an answer's earlier values (LOG-9, SYN-4).
        'entry_details': {'value'},
        // S17-1 (2026-12-29): so are a place's facts'.
        'feature_facts': {'value'},
      },
    );
  });

  test('S03-21 AC1: the column groups are those of F5', () {
    expect(
      {
        for (final t in tableRegistry.tables)
          if (t.groups.isNotEmpty) t.name: t.groups,
      },
      {
        'log_entries': [
          {'start_date', 'end_date'},
          // S03-7 AC17.
          {'logged_latitude', 'logged_longitude', 'logged_accuracy_m'},
        ],
        'properties': [
          {'report_due_month', 'report_due_day'},
          {
            'county',
            'county_fips',
            'appraisal_district',
            'appraisal_district_website',
            'appraisal_district_phone',
            'appraisal_district_address',
          },
          {'ecoregion', 'ecoregion_key'},
          {'total_acres', 'wildlife_acres'},
          // S03-7 AC20; S04-2 AC3 adds the address's point (D22).
          {
            'address_street',
            'address_city',
            'address_state',
            'address_zip',
            'address_point',
          },
          {'high_fence', 'high_fence_note'},
        ],
        'plan_versions': [
          {'preparer', 'prepared_by_owner'},
          {'start_year', 'end_year'},
        ],
        'planned_practices': [
          {'frequency_kind', 'frequency_count'},
          {'window_start_month', 'window_end_month'},
          {'target_amount', 'unit'},
        ],
        'reminders': [
          {'rule_kind', 'weekdays', 'day_of_month'},
        ],
        // S03-7 AC17, AC20, AC23, and the photo CHECKs over several columns
        // (D8).
        'photos': [
          {'log_entry_id', 'map_feature_id'},
          {'taken_at', 'taken_at_source'},
          {'latitude', 'longitude', 'location_source', 'location_accuracy_m'},
        ],
        'property_owners': [
          {'mailing_street', 'mailing_city', 'mailing_state', 'mailing_zip'},
        ],
        'appraisal_accounts': [
          {'account_number', 'county_fips'},
        ],
        // S06-1 AC2 (2026-12-08, D50): the answer and where it was copied
        // from merge as one.
        'report_answers': [
          {'value', 'copied_from_year'},
        ],
        // S07-1 AC7 (2026-12-12; census design 6.2): the age and the weight
        // each with its kind, and a measurement whole.
        'harvest_records': [
          {'age_years', 'age_class'},
          {'weight_lb', 'weight_kind'},
        ],
        'route_visibility': [
          {'visible_acres', 'readings', 'route_miles'},
        ],
      },
    );
    // A column is in one group at most.
    for (final spec in tableRegistry.tables) {
      final all = [for (final g in spec.groups) ...g];
      expect(all.toSet(), hasLength(all.length), reason: spec.name);
    }
    expect(tableRegistry['properties'].groupOf('wildlife_acres'), {
      'total_acres',
      'wildlife_acres',
    });
    expect(tableRegistry['properties'].groupOf('name'), isNull);
  });

  test('S03-21 AC1, observation 64: effective_from is recorded as required '
      'on saved versions', () {
    final rules = tableRegistry['plan_versions'].rules;
    expect(rules, hasLength(1));
    expect(rules.single.columns, {'effective_from', 'status'});
    expect(rules.single.rule, contains('effective_from is required'));
  });

  test('S03-21 AC1: roleOf and the registry refuse names they do not list', () {
    expect(tableRegistry['log_entries'].roleOf('amount'), ColumnRole.shared);
    expect(
      () => tableRegistry['log_entries'].roleOf('amount_typo'),
      throwsArgumentError,
    );
    expect(() => tableRegistry['entries'], throwsArgumentError);
    expect(tableRegistry.lookup('entries'), isNull);
  });

  group('S05-1 AC1: the roles of design 6.2', () {
    test('S05-1 AC1: map_feature_placements is shared, names its property '
        'itself, sets property_id and map_feature_id once, and has '
        'effective_from and geometry shared, each its own merge field, with '
        'history kept for both', () {
      final spec = tableRegistry['map_feature_placements'];
      expect(spec.isShared, isTrue);
      expect(spec.appendOnly, isFalse);
      expect(
        spec.property,
        isA<OwnPropertyColumn>().having(
          (p) => p.column,
          'column',
          'property_id',
        ),
      );
      expect(spec.columnsWith(ColumnRole.setOnce).toSet(), {
        ...creationColumns,
        'property_id',
        'map_feature_id',
      });
      expect(spec.columnsWith(ColumnRole.shared).toSet(), {
        'updated_at',
        'updated_by',
        'deleted_at',
        'effective_from',
        'geometry',
      });
      expect(spec.columnsWith(ColumnRole.derived), isEmpty);
      expect(spec.groups, isEmpty, reason: 'each its own merge field (D8)');
      expect(spec.history, isFalse);
      expect(spec.historyOnInsert, isFalse);
      expect(spec.historyColumns, {'effective_from', 'geometry'});
    });

    test('S05-1 AC1: property_boundaries is shared, names its property '
        'itself, sets property_id once, and has effective_from and boundary '
        'shared, each alone, with history kept for both', () {
      final spec = tableRegistry['property_boundaries'];
      expect(spec.isShared, isTrue);
      expect(
        spec.property,
        isA<OwnPropertyColumn>().having(
          (p) => p.column,
          'column',
          'property_id',
        ),
      );
      expect(spec.columnsWith(ColumnRole.setOnce).toSet(), {
        ...creationColumns,
        'property_id',
      });
      expect(spec.columnsWith(ColumnRole.shared).toSet(), {
        'updated_at',
        'updated_by',
        'deleted_at',
        'effective_from',
        'boundary',
      });
      expect(spec.groups, isEmpty);
      expect(spec.historyColumns, {'effective_from', 'boundary'});
    });

    test('S05-1 AC1: map_features.geometry and properties.boundary are '
        'derived (D36, D7), so neither keeps history any more', () {
      final features = tableRegistry['map_features'];
      final properties = tableRegistry['properties'];
      expect(features.roleOf('geometry'), ColumnRole.derived);
      expect(properties.roleOf('boundary'), ColumnRole.derived);
      expect(features.hasHistory, isFalse);
      expect(properties.hasHistory, isFalse);
    });

    test('S05-1 AC1: the rules no CHECK states are in the registry for the '
        'sync design pass: a live feature has a live placement with a shape, '
        "a placement's shape has its feature's kind, a row with no date and "
        'no shape says nothing, and the two derived copies', () {
      String rules(String table) =>
          [for (final r in tableRegistry[table].rules) r.rule].join('\n');
      expect(
        rules('map_features'),
        contains(
          'a live feature has at least one live map_feature_placements '
          'row with a shape',
        ),
      );
      expect(rules('map_features'), contains('latest live placement'));
      expect(rules('map_feature_placements'), contains("feature's kind"));
      expect(
        rules('map_feature_placements'),
        contains('no date and no shape says nothing'),
      );
      expect(rules('map_feature_placements'), contains('firstPlacementId'));
      expect(
        rules('property_boundaries'),
        contains('no date and no shape says nothing'),
      );
      expect(rules('property_boundaries'), contains('firstBoundaryId'));
      expect(rules('properties'), contains('property_boundaries'));
      for (final table in [
        'map_features',
        'map_feature_placements',
        'property_boundaries',
        'properties',
      ]) {
        for (final rule in tableRegistry[table].rules) {
          for (final column in rule.columns) {
            expect(
              tableRegistry[table].columns,
              contains(column),
              reason: '$table: ${rule.rule}',
            );
          }
        }
      }
    });

    test('S05-1 AC1: the registry check passes with the two new tables, and '
        'fails without either', () {
      expect(registryProblems(tableRegistry, db), isEmpty);
      for (final name in ['map_feature_placements', 'property_boundaries']) {
        final without = TableRegistry(
          tableRegistry.tables.where((t) => t.name != name),
        );
        expect(
          registryProblems(without, db),
          contains('table $name is missing from the registry'),
        );
      }
    });
  });

  group('S06-1 AC2: the roles of design 6.2', () {
    test('S06-1 AC2: report_answers is shared, names its property itself, '
        'sets id, property_id, year and field_key once, shares value and '
        'copied_from_year in one merge group, and keeps the history of '
        'value', () {
      final spec = tableRegistry['report_answers'];
      expect(spec.isShared, isTrue);
      expect(spec.appendOnly, isFalse);
      expect(
        spec.property,
        isA<OwnPropertyColumn>().having(
          (p) => p.column,
          'column',
          'property_id',
        ),
      );
      expect(spec.columnsWith(ColumnRole.setOnce).toSet(), {
        ...creationColumns,
        'property_id',
        'year',
        'field_key',
      });
      expect(spec.columnsWith(ColumnRole.shared).toSet(), {
        'updated_at',
        'updated_by',
        'deleted_at',
        'value',
        'copied_from_year',
      });
      expect(spec.columnsWith(ColumnRole.derived), isEmpty);
      expect(spec.groups, [
        {'value', 'copied_from_year'},
      ]);
      expect(spec.groupOf('copied_from_year'), {'value', 'copied_from_year'});
      expect(spec.history, isFalse);
      expect(spec.historyOnInsert, isFalse);
      expect(spec.historyColumns, {'value'});
      expect(spec.keepsHistoryOf('value'), isTrue);
      expect(spec.keepsHistoryOf('copied_from_year'), isFalse);
    });

    test("S06-1 AC2: report_answers' rules say the id is reportAnswerId's "
        "and that a row with a key or value this build doesn't know is "
        'kept, read as no answer and never rewritten', () {
      final rules = tableRegistry['report_answers'].rules;
      final text = [for (final r in rules) r.rule].join('\n');
      expect(text, contains('reportAnswerId'));
      expect(text, contains('derivedId([report_answers, property_id'));
      expect(text, contains("this build's form doesn't know"));
      expect(text, contains('is kept, read as no answer and never rewritten'));
      expect(
        rules.firstWhere((r) => r.rule.contains('reportAnswerId')).columns,
        {'id', 'property_id', 'year', 'field_key'},
      );
      expect(rules.firstWhere((r) => r.rule.contains('no answer')).columns, {
        'field_key',
        'value',
      });
    });

    test('S06-1 AC2: reports is shared, names its property itself, sets '
        'every build column once, shares filed_on and drive_file_id, and '
        'has no merge group and no history columns', () {
      final spec = tableRegistry['reports'];
      expect(spec.isShared, isTrue);
      expect(
        spec.property,
        isA<OwnPropertyColumn>().having(
          (p) => p.column,
          'column',
          'property_id',
        ),
      );
      expect(spec.columnsWith(ColumnRole.setOnce).toSet(), {
        ...creationColumns,
        'property_id',
        'year',
        'plan_version_id',
        'app_version',
        'form_revision',
        'sections',
        'page_count',
        'size_bytes',
        'content_hash',
      });
      expect(spec.columnsWith(ColumnRole.shared).toSet(), {
        'updated_at',
        'updated_by',
        'deleted_at',
        'filed_on',
        'drive_file_id',
      });
      expect(spec.columnsWith(ColumnRole.derived), isEmpty);
      expect(spec.groups, isEmpty);
      expect(spec.history, isFalse);
      expect(spec.historyColumns, isEmpty);
      expect(spec.hasHistory, isFalse);
      for (final rule in spec.rules) {
        for (final column in rule.columns) {
          expect(spec.columns, contains(column), reason: rule.rule);
        }
      }
    });

    test('S06-1 AC2: the registry check passes with the two new tables, and '
        'fails without either', () {
      expect(registryProblems(tableRegistry, db), isEmpty);
      for (final name in ['report_answers', 'reports']) {
        final without = TableRegistry(
          tableRegistry.tables.where((t) => t.name != name),
        );
        expect(
          registryProblems(without, db),
          contains('table $name is missing from the registry'),
        );
      }
    });
  });

  group('S07-1 AC7: the roles of census design 6.2', () {
    /// The shared columns of [table]: the stamps and deletion, and [own].
    Set<String> sharedWith(Set<String> own) => {
      'updated_at',
      'updated_by',
      'deleted_at',
      ...own,
    };

    String rulesOf(String table) =>
        [for (final r in tableRegistry[table].rules) r.rule].join('\n');

    test('S07-1 AC7: each of the five tables is shared, names its property '
        'itself, and is no local or append-only table', () {
      for (final name in [
        'census_surveys',
        'census_counts',
        'harvest_records',
        'route_visibility',
        'property_species',
      ]) {
        final spec = tableRegistry[name];
        expect(spec.isShared, isTrue, reason: name);
        expect(spec.appendOnly, isFalse, reason: name);
        expect(spec.historyOnInsert, isFalse, reason: name);
        expect(spec.columnsWith(ColumnRole.derived), isEmpty, reason: name);
        expect(spec.columnsWith(ColumnRole.local), isEmpty, reason: name);
        expect(
          spec.property,
          isA<OwnPropertyColumn>().having(
            (p) => p.column,
            'column',
            'property_id',
          ),
          reason: name,
        );
        for (final rule in spec.rules) {
          for (final column in rule.columns) {
            expect(spec.columns, contains(column), reason: rule.rule);
          }
        }
      }
    });

    test('S07-1 AC7: census_surveys sets its entry and method once, shares '
        'every other field, alone, and keeps the history of each', () {
      final spec = tableRegistry['census_surveys'];
      expect(spec.columnsWith(ColumnRole.setOnce).toSet(), {
        ...creationColumns,
        'property_id',
        'log_entry_id',
        'method',
      });
      final shared = {
        'method_name',
        'start_minute',
        'end_minute',
        'observed_from',
        'temperature_f',
        'wind_mph',
        'wind_direction',
        'cloud_cover_pct',
        'weather_notes',
      };
      expect(spec.columnsWith(ColumnRole.shared).toSet(), sharedWith(shared));
      expect(spec.groups, isEmpty);
      expect(spec.history, isTrue);
      for (final column in shared) {
        expect(spec.keepsHistoryOf(column), isTrue, reason: column);
      }
    });

    test('S07-1 AC7: census_counts sets its survey, species and class once '
        'and shares only count, whose history is kept', () {
      final spec = tableRegistry['census_counts'];
      expect(spec.columnsWith(ColumnRole.setOnce).toSet(), {
        ...creationColumns,
        'property_id',
        'survey_id',
        'species_key',
        'class_key',
      });
      expect(
        spec.columnsWith(ColumnRole.shared).toSet(),
        sharedWith({'count'}),
      );
      expect(spec.groups, isEmpty);
      expect(spec.history, isFalse);
      expect(spec.historyColumns, {'count'});
    });

    test('S07-1 AC7: harvest_records sets its entry once, shares the rest '
        'with the age and the weight each merging with its kind and '
        'measurements a field of its own, and keeps the history of each', () {
      final spec = tableRegistry['harvest_records'];
      expect(spec.columnsWith(ColumnRole.setOnce).toSet(), {
        ...creationColumns,
        'property_id',
        'log_entry_id',
      });
      final shared = {
        'species_key',
        'quantity',
        'sex',
        'age_years',
        'age_class',
        'weight_lb',
        'weight_kind',
        'lactating',
        'measurements',
      };
      expect(spec.columnsWith(ColumnRole.shared).toSet(), sharedWith(shared));
      expect(spec.groups, [
        {'age_years', 'age_class'},
        {'weight_lb', 'weight_kind'},
      ]);
      expect(spec.groupOf('measurements'), isNull);
      expect(spec.history, isTrue);
      for (final column in shared) {
        expect(spec.keepsHistoryOf(column), isTrue, reason: column);
      }
    });

    test('S07-1 AC7: route_visibility sets its feature once; its measurement '
        'merges whole and its date alone; the history of both is kept, not '
        'of its notes', () {
      final spec = tableRegistry['route_visibility'];
      expect(spec.columnsWith(ColumnRole.setOnce).toSet(), {
        ...creationColumns,
        'property_id',
        'map_feature_id',
      });
      expect(
        spec.columnsWith(ColumnRole.shared).toSet(),
        sharedWith({
          'effective_from',
          'visible_acres',
          'readings',
          'route_miles',
          'notes',
        }),
      );
      expect(spec.groups, [
        {'visible_acres', 'readings', 'route_miles'},
      ]);
      expect(spec.groupOf('effective_from'), isNull);
      expect(spec.history, isFalse);
      expect(spec.historyColumns, {
        'effective_from',
        'visible_acres',
        'readings',
        'route_miles',
      });
      expect(spec.keepsHistoryOf('notes'), isFalse);
    });

    test('S07-1 AC7: property_species sets its species key once and shares '
        'name, species_group and listed, each alone, with no history', () {
      final spec = tableRegistry['property_species'];
      expect(spec.columnsWith(ColumnRole.setOnce).toSet(), {
        ...creationColumns,
        'property_id',
        'species_key',
      });
      expect(
        spec.columnsWith(ColumnRole.shared).toSet(),
        sharedWith({'name', 'species_group', 'listed'}),
      );
      expect(spec.groups, isEmpty);
      expect(spec.hasHistory, isFalse);
    });

    test("S07-1 AC7: design 6.2's rules for the sync pass are each a line", () {
      for (final table in ['census_surveys', 'harvest_records']) {
        final rules = rulesOf(table);
        expect(rules, contains('the id is derived from log_entry_id'));
        expect(rules, contains("property_id is the entry's"));
        expect(rules, contains("the entry's activity is census"));
        // S17-1 (2026-12-29, D78): reworded, now that there are three.
        expect(rules, contains('an entry has at most one kind of detail'));
        expect(
          rules,
          contains(
            "a live row whose entry is deleted takes the entry's deleted_at",
          ),
        );
      }
      expect(rulesOf('census_surveys'), contains('censusSurveyId'));
      expect(rulesOf('harvest_records'), contains('harvestRecordId'));
      expect(rulesOf('harvest_records'), contains("doesn't know is kept"));
      expect(rulesOf('census_counts'), contains("property_id is the survey's"));
      expect(
        rulesOf('census_counts'),
        contains("a deleted survey's lines take its deleted_at"),
      );
      expect(rulesOf('census_counts'), contains('UUID v4, always'));
      expect(
        rulesOf('route_visibility'),
        contains('the feature is a line of the same property'),
      );
      expect(
        rulesOf('route_visibility'),
        contains("a deleted feature's rows take its deleted_at"),
      );
      expect(
        rulesOf('route_visibility'),
        contains(
          'a row with neither acres nor readable readings says nothing and '
          'is ignored',
        ),
      );
      expect(rulesOf('route_visibility'), contains('firstRouteVisibilityId'));
      expect(rulesOf('property_species'), contains('the id is derived'));
      expect(rulesOf('property_species'), contains('propertySpeciesId'));
      expect(rulesOf('property_species'), contains('a custom key'));
      expect(rulesOf('property_species'), contains('has a name'));
    });

    test('S07-1 AC7: the registry check passes with the five new tables, and '
        'fails without any one', () {
      expect(registryProblems(tableRegistry, db), isEmpty);
      for (final name in [
        'census_surveys',
        'census_counts',
        'harvest_records',
        'route_visibility',
        'property_species',
      ]) {
        final without = TableRegistry(
          tableRegistry.tables.where((t) => t.name != name),
        );
        expect(
          registryProblems(without, db),
          contains('table $name is missing from the registry'),
        );
      }
    });
  });

  test('S10-1: entry_details is shared, names its property itself, sets the '
      'entry and the key once, shares only value, whose history is kept, has '
      'no merge group, and lists its four rules for the sync pass', () {
    final spec = tableRegistry['entry_details'];
    expect(spec.isShared, isTrue);
    expect(spec.appendOnly, isFalse);
    expect(spec.property, isA<OwnPropertyColumn>());
    expect(spec.columnsWith(ColumnRole.setOnce).toSet(), {
      ...creationColumns,
      'property_id',
      'log_entry_id',
      'detail_key',
    });
    expect(spec.columnsWith(ColumnRole.shared).toSet(), {
      'updated_at',
      'updated_by',
      'deleted_at',
      'value',
    });
    expect(spec.groups, isEmpty);
    expect(spec.history, isFalse);
    expect(spec.historyColumns, {'value'});
    expect(spec.historyOnInsert, isFalse);
    final rules = [for (final r in spec.rules) r.rule];
    expect(rules, hasLength(4));
    expect(
      rules[0],
      contains('derivedId([entry_details, log_entry_id, detail_key])'),
    );
    expect(rules[1], "property_id is the entry's");
    expect(
      rules[2],
      "a live detail whose entry is deleted takes the entry's deleted_at (D3)",
    );
    expect(rules[3], contains('never rewritten'));
    for (final rule in spec.rules) {
      expect(spec.columns.keys, containsAll(rule.columns));
    }
  });

  test('S15-4: feature_practices is shared, names its property itself, sets '
      'the place and the practice once, has no merge group and no history, '
      'and lists its four rules for the sync pass', () {
    final spec = tableRegistry['feature_practices'];
    expect(spec.isShared, isTrue);
    expect(spec.appendOnly, isFalse);
    expect(spec.columnsWith(ColumnRole.shared).toSet(), {
      'updated_at',
      'updated_by',
      'deleted_at',
    });
    expect(spec.groups, isEmpty);
    expect(spec.history, isFalse);
    expect(spec.historyColumns, isEmpty);
    expect(spec.rules, hasLength(4));
    expect(
      spec.rules.first.rule,
      contains('derivedId([feature_practices, map_feature_id, practice_key])'),
    );
    for (final rule in spec.rules) {
      expect(spec.columns.keys, containsAll(rule.columns));
    }
  });

  test('S17-1: nest_box_checks is shared, names its property itself, sets '
      'the link once, keeps the history of every field, has no merge group, '
      'and lists its seven rules for the sync pass', () {
    final spec = tableRegistry['nest_box_checks'];
    expect(spec.isShared, isTrue);
    expect(spec.appendOnly, isFalse);
    expect(spec.columnsWith(ColumnRole.shared).toSet(), {
      'updated_at',
      'updated_by',
      'deleted_at',
      'status',
      'species_key',
      'adults',
      'eggs',
      'young',
      'actions',
      'notes',
    });
    expect(spec.groups, isEmpty);
    expect(spec.history, isTrue);
    expect(spec.historyOnInsert, isFalse);
    expect(spec.rules, hasLength(7));
    expect(
      spec.rules.first.rule,
      contains('derivedId([nest_box_checks, entry_feature_id])'),
    );
    for (final rule in spec.rules) {
      expect(spec.columns.keys, containsAll(rule.columns));
    }
  });

  test('S17-1: feature_facts is shared, names its property itself, sets the '
      'place and the key once, shares only value, whose history is kept, has '
      'no merge group, and lists its four rules for the sync pass', () {
    final spec = tableRegistry['feature_facts'];
    expect(spec.isShared, isTrue);
    expect(spec.appendOnly, isFalse);
    expect(spec.columnsWith(ColumnRole.shared).toSet(), {
      'updated_at',
      'updated_by',
      'deleted_at',
      'value',
    });
    expect(spec.groups, isEmpty);
    expect(spec.historyColumns, {'value'});
    expect(spec.rules, hasLength(4));
    expect(
      spec.rules.first.rule,
      contains('derivedId([feature_facts, map_feature_id, fact_key])'),
    );
    for (final rule in spec.rules) {
      expect(spec.columns.keys, containsAll(rule.columns));
    }
  });
}

/// The set-once columns S03-7 adds beyond `id`, `created_*` and
/// `property_id`: the logged position and a photo's origin (AC17), a link's
/// two ids (AC17, D19), and a file's content hash (D12).
const _setOnceSinceS037 = <String, Set<String>>{
  'log_entries': {'logged_latitude', 'logged_longitude', 'logged_accuracy_m'},
  'documents': {'content_hash'},
  'photos': {'origin', 'content_hash'},
  'entry_features': {'log_entry_id', 'map_feature_id'},
  // S04-2 AC3 (D27): only `picture` changes.
  'map_symbol_choices': {'symbol'},
  // S05-1 AC1 (2026-12-05): a placement's feature never changes.
  'map_feature_placements': {'map_feature_id'},
  // S06-1 AC2 (2026-12-08): an answer's year and field, and everything
  // about a build.
  'report_answers': {'year', 'field_key'},
  'reports': {
    'year',
    'plan_version_id',
    'app_version',
    'form_revision',
    'sections',
    'page_count',
    'size_bytes',
    'content_hash',
  },
  // S07-1 AC7 (2026-12-12; census design 6.2): the entry, survey or feature
  // a row belongs to, a survey's method, a line's species and class, and a
  // property's species key.
  'census_surveys': {'log_entry_id', 'method'},
  'census_counts': {'survey_id', 'species_key', 'class_key'},
  'harvest_records': {'log_entry_id'},
  'route_visibility': {'map_feature_id'},
  'property_species': {'species_key'},
  // S10-1 (2026-12-22; log details design 6.1): only `value` changes.
  'entry_details': {'log_entry_id', 'detail_key'},
  // S15-4 (2026-12-25): only whether the place is used changes.
  'feature_practices': {'map_feature_id', 'practice_key'},
  // S17-1 (2026-12-29): the link a check is of, and the place and key of a
  // fact.
  'nest_box_checks': {'entry_feature_id'},
  'feature_facts': {'map_feature_id', 'fact_key'},
};
