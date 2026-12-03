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
      ['log_entries', 'entry_features'],
    );
    expect(
      {
        for (final t in tableRegistry.tables)
          if (t.historyColumns.isNotEmpty) t.name: t.historyColumns,
      },
      {
        'properties': {'boundary'},
        'map_features': {'geometry'},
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
        'map_features': [
          {'activity', 'practice_key'},
        ],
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
};
