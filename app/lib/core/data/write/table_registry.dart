/// What each table and column is, for the write path and for sync (S03-21,
/// D5, D6, D7, D8, D14; foundations review F1, F3, F4, F5).
///
/// This is data, not behaviour: [RowWriter] reads it to stamp, compare and
/// report writes, and the sync pass will read it to know what to send, how
/// to find a row's property, and which columns merge as one. Names here are
/// SQL names, which are a wire format (D6): they are never renamed.
library;

/// Whether a table's rows are the same on every phone that shares the
/// property, or describe this phone only.
enum TableScope {
  /// Shared rows: written through [RowWriter], and synced later.
  shared,

  /// This phone's own rows, never synced (`local_settings`).
  local,
}

/// What a column holds, for writing and merging.
enum ColumnRole {
  /// A value a person edits, the same on every phone. Changing it stamps the
  /// row and is reported to the change sink. `updated_at`, `updated_by` and
  /// `deleted_at` are shared too; [RowWriter] sets them.
  shared,

  /// A value that describes this phone only. Never synced.
  local,

  /// A value worked out from other rows by one function (D7): written
  /// without stamping the row, never reported as a change and never merged.
  derived,

  /// Set when the row is made and never changed: `id`, `created_at`,
  /// `created_by`, and `property_id` wherever a table has it.
  setOnce,
}

/// How to find the property a row belongs to (D14).
sealed class PropertyPath {
  const PropertyPath();
}

/// The row is the property: its `id` is the property id (`properties`).
final class RowIsProperty extends PropertyPath {
  const RowIsProperty();
}

/// The row names its property in its own [column].
final class OwnPropertyColumn extends PropertyPath {
  const OwnPropertyColumn([this.column = 'property_id']);

  final String column;
}

/// The row names a parent row in [column], and the parent, in [parentTable],
/// names the property in its own `property_id` (one step, D14).
final class ThroughParent extends PropertyPath {
  const ThroughParent({required this.column, required this.parentTable});

  final String column;
  final String parentTable;
}

/// A `changes` row: the property is the changed row's, found through
/// [tableColumn] and [rowIdColumn]. S03-7 adds `changes.property_id`.
final class ThroughChangedRow extends PropertyPath {
  const ThroughChangedRow({
    this.tableColumn = 'table_name',
    this.rowIdColumn = 'row_id',
  });

  final String tableColumn;
  final String rowIdColumn;
}

/// A local table: its rows belong to the phone, not to a property.
final class NoProperty extends PropertyPath {
  const NoProperty();
}

/// A rule about a row that no CHECK states, recorded so the sync design pass
/// can give it a repair rule (foundations review, observation 64). Nothing
/// enforces it here: the app's own writers keep it.
final class RowRule {
  const RowRule({required this.columns, required this.rule});

  /// The columns the rule is about.
  final Set<String> columns;

  /// The rule, in words.
  final String rule;
}

/// One table: its scope, its property, its columns' roles, whether its
/// changes are kept in `changes`, and its columns that change together.
final class TableSpec {
  const TableSpec({
    required this.name,
    required this.scope,
    required this.property,
    required this.columns,
    this.history = false,
    this.groups = const [],
    this.appendOnly = false,
    this.rules = const [],
  });

  /// The SQL table name, e.g. `log_entries`.
  final String name;
  final TableScope scope;
  final PropertyPath property;

  /// Every column, by SQL name, with its role.
  final Map<String, ColumnRole> columns;

  /// Whether the default change sink keeps a `changes` row per changed
  /// field (LOG-9; only `log_entries`, Q28, Q71).
  final bool history;

  /// Columns that change together: a merge takes each group whole, as one
  /// field, so a CHECK over them holds (F5, D8).
  final List<Set<String>> groups;

  /// Rows are only ever inserted, by one writer (`changes`, written only by
  /// the default change sink; S02-5 AC10).
  final bool appendOnly;

  /// Rules about the rows that no CHECK states (see [RowRule]).
  final List<RowRule> rules;

  bool get isShared => scope == TableScope.shared;

  /// The role of [column]. Throws an [ArgumentError] for a column the
  /// registry doesn't list.
  ColumnRole roleOf(String column) =>
      columns[column] ??
      (throw ArgumentError.value(column, 'column', 'is not a column of $name'));

  /// The columns with [role], in table order.
  List<String> columnsWith(ColumnRole role) => [
    for (final MapEntry(:key, :value) in columns.entries)
      if (value == role) key,
  ];

  /// The group [column] belongs to, or null.
  Set<String>? groupOf(String column) {
    for (final group in groups) {
      if (group.contains(column)) return group;
    }
    return null;
  }
}

/// Every table in the database, by name.
final class TableRegistry {
  TableRegistry(Iterable<TableSpec> tables)
    : _tables = {for (final t in tables) t.name: t};

  final Map<String, TableSpec> _tables;

  /// The tables in registry order.
  Iterable<TableSpec> get tables => _tables.values;

  /// The table [name]. Throws an [ArgumentError] for a table the registry
  /// doesn't list.
  TableSpec operator [](String name) =>
      _tables[name] ??
      (throw ArgumentError.value(name, 'table', 'is not in the registry'));

  /// The table [name], or null.
  TableSpec? lookup(String name) => _tables[name];
}

// Common columns (CLAUDE.md): every table has them.

const _setOnceCommon = {
  'id': ColumnRole.setOnce,
  'created_at': ColumnRole.setOnce,
  'created_by': ColumnRole.setOnce,
};

/// The common columns of a shared table: the row's identity and creation are
/// set once; the last change and the deletion are shared.
const _sharedCommon = {
  ..._setOnceCommon,
  'updated_at': ColumnRole.shared,
  'updated_by': ColumnRole.shared,
  'deleted_at': ColumnRole.shared,
};

/// The common columns of a local table.
const _localCommon = {
  ..._setOnceCommon,
  'updated_at': ColumnRole.local,
  'updated_by': ColumnRole.local,
  'deleted_at': ColumnRole.local,
};

/// The columns [RowWriter] stamps on every write; callers never set them.
const stampColumns = {'updated_at', 'updated_by'};

/// The columns [RowWriter] sets when it makes a row.
const creationColumns = {'id', 'created_at', 'created_by'};

/// The registry of today's schema (version 2). A test fails when a table or
/// column in the Drift schema is missing from it, so a schema change updates
/// it in the same story.
final tableRegistry = TableRegistry(const [
  TableSpec(
    name: 'properties',
    scope: TableScope.shared,
    property: RowIsProperty(),
    columns: {
      ..._sharedCommon,
      'name': ColumnRole.shared,
      'county': ColumnRole.shared,
      'county_fips': ColumnRole.shared,
      // A copy of the county directory's district, taken when the county was
      // picked (F12). Derived: CAD-4 designs reading it from the directory.
      'appraisal_district': ColumnRole.derived,
      'appraisal_district_website': ColumnRole.derived,
      'appraisal_district_phone': ColumnRole.derived,
      'appraisal_district_address': ColumnRole.derived,
      'total_acres': ColumnRole.shared,
      'wildlife_acres': ColumnRole.shared,
      'ecoregion': ColumnRole.shared,
      'ecoregion_key': ColumnRole.shared,
      'account_numbers': ColumnRole.shared,
      'owners': ColumnRole.shared,
      'report_required': ColumnRole.shared,
      'report_due_month': ColumnRole.shared,
      'report_due_day': ColumnRole.shared,
    },
    groups: [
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
    ],
  ),
  TableSpec(
    name: 'documents',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'log_entry_id': ColumnRole.shared,
      'kind': ColumnRole.shared,
      'file_name': ColumnRole.shared,
      // Still written, worked out from the ids (F3, S03-23).
      'local_path': ColumnRole.derived,
      'mime_type': ColumnRole.shared,
      'size_bytes': ColumnRole.shared,
      'drive_file_id': ColumnRole.shared,
    },
  ),
  TableSpec(
    name: 'plan_versions',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      // Worked out by `planTimeline` (D7, S02-12 AC7).
      'version_number': ColumnRole.derived,
      'status': ColumnRole.derived,
      'effective_from': ColumnRole.shared,
      'effective_to': ColumnRole.derived,
      'start_year': ColumnRole.shared,
      'end_year': ColumnRole.shared,
      'target_species': ColumnRole.shared,
      'preparer': ColumnRole.shared,
      'prepared_by_owner': ColumnRole.shared,
      'change_note': ColumnRole.shared,
      'activities': ColumnRole.shared,
      'based_on_version_id': ColumnRole.shared,
      'import_step': ColumnRole.shared,
    },
    groups: [
      {'preparer', 'prepared_by_owner'},
      {'start_year', 'end_year'},
    ],
    rules: [
      // Observation 64: `planTimeline` needs it on every saved version. The
      // app never saves a version without it; a restore (S03-26) or another
      // phone could bring one. The sync design pass gives it a repair rule.
      RowRule(
        columns: {'effective_from', 'status'},
        rule:
            'effective_from is required on every saved version (status '
            'active or superseded); only a draft may have none',
      ),
    ],
  ),
  TableSpec(
    name: 'planned_practices',
    scope: TableScope.shared,
    property: ThroughParent(
      column: 'plan_version_id',
      parentTable: 'plan_versions',
    ),
    columns: {
      ..._sharedCommon,
      'plan_version_id': ColumnRole.shared,
      'practice_key': ColumnRole.shared,
      'activity': ColumnRole.shared,
      'catalog_key': ColumnRole.shared,
      'description': ColumnRole.shared,
      'target_amount': ColumnRole.shared,
      'unit': ColumnRole.shared,
      'location': ColumnRole.shared,
      'years': ColumnRole.shared,
      'window_start_month': ColumnRole.shared,
      'window_end_month': ColumnRole.shared,
      'frequency_kind': ColumnRole.shared,
      'frequency_count': ColumnRole.shared,
      'sort_order': ColumnRole.shared,
    },
    groups: [
      {'frequency_kind', 'frequency_count'},
      {'window_start_month', 'window_end_month'},
      {'target_amount', 'unit'},
    ],
  ),
  TableSpec(
    name: 'log_entries',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    history: true,
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'practice_key': ColumnRole.shared,
      'activity': ColumnRole.shared,
      // The version in effect on the start date (PLN-9, D7).
      'plan_version_id': ColumnRole.derived,
      'start_date': ColumnRole.shared,
      'end_date': ColumnRole.shared,
      'amount': ColumnRole.shared,
      'unit': ColumnRole.shared,
      'description': ColumnRole.shared,
      'hours': ColumnRole.shared,
      'cost_cents': ColumnRole.shared,
      'performed_by': ColumnRole.shared,
      'notes': ColumnRole.shared,
    },
    groups: [
      {'start_date', 'end_date'},
    ],
  ),
  TableSpec(
    name: 'practice_completions',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'practice_key': ColumnRole.shared,
      'year': ColumnRole.shared,
    },
  ),
  TableSpec(
    name: 'local_settings',
    scope: TableScope.local,
    property: NoProperty(),
    columns: {
      ..._localCommon,
      'key': ColumnRole.local,
      'value': ColumnRole.local,
    },
  ),
  TableSpec(
    name: 'plan_documents',
    scope: TableScope.shared,
    property: ThroughParent(
      column: 'plan_version_id',
      parentTable: 'plan_versions',
    ),
    columns: {
      ..._sharedCommon,
      'plan_version_id': ColumnRole.shared,
      'document_id': ColumnRole.shared,
      'position': ColumnRole.shared,
    },
  ),
  TableSpec(
    name: 'changes',
    scope: TableScope.shared,
    property: ThroughChangedRow(),
    appendOnly: true,
    // Rows are never changed (S02-5 AC10), so every column is set once.
    columns: {
      'id': ColumnRole.setOnce,
      'created_at': ColumnRole.setOnce,
      'created_by': ColumnRole.setOnce,
      'updated_at': ColumnRole.setOnce,
      'updated_by': ColumnRole.setOnce,
      'deleted_at': ColumnRole.setOnce,
      'table_name': ColumnRole.setOnce,
      'row_id': ColumnRole.setOnce,
      'field': ColumnRole.setOnce,
      'old_value': ColumnRole.setOnce,
      'new_value': ColumnRole.setOnce,
    },
  ),
  TableSpec(
    name: 'reminders',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'owner_id': ColumnRole.shared,
      'practice_key': ColumnRole.shared,
      'title': ColumnRole.shared,
      'rule_kind': ColumnRole.shared,
      'weekdays': ColumnRole.shared,
      'day_of_month': ColumnRole.shared,
      'time_of_day': ColumnRole.shared,
      'enabled': ColumnRole.shared,
    },
    groups: [
      {'rule_kind', 'weekdays', 'day_of_month'},
    ],
  ),
]);
