/// What each table and column is, for the write path and for sync (S03-21,
/// D5, D6, D7, D8, D14; foundations review F1, F3, F4, F5).
///
/// This is data, not behavior: [RowWriter] reads it to stamp, compare and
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
/// [tableColumn] and [rowIdColumn]. Rows recorded since S03-7 also hold it
/// in `changes.property_id` (F1); older rows have none there.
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
    this.historyColumns = const {},
    this.historyOnInsert = false,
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
  /// field of every column (LOG-9; `log_entries`, Q28, Q71, and
  /// `entry_features`, M10).
  final bool history;

  /// The columns whose changes are kept when the table's [history] is off:
  /// history per column (M10), e.g. a feature's `geometry` but not its
  /// name.
  final Set<String> historyColumns;

  /// Whether creating a row is kept too: a link row's existence is all it
  /// holds, so linking is recorded like unlinking (`entry_features`, S03-7
  /// AC5). Elsewhere `created_*` records the creation.
  final bool historyOnInsert;

  /// Whether the default change sink keeps the changes of [column].
  bool keepsHistoryOf(String column) =>
      history || historyColumns.contains(column);

  /// Whether any change to this table is kept.
  bool get hasHistory => history || historyColumns.isNotEmpty;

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

/// The registry of today's schema (version 10). A test fails when a table or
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
      // The live accounts' numbers and owners' names, in order, worked out
      // from `appraisal_accounts` and `property_owners` (S03-29 AC6, AC24;
      // D7). Kept for older readers; written only through setDerived.
      'account_numbers': ColumnRole.derived,
      'owners': ColumnRole.derived,
      'report_required': ColumnRole.shared,
      'report_due_month': ColumnRole.shared,
      'report_due_day': ColumnRole.shared,
      // S03-7 (M5, O16). From schema 5 a copy of the latest
      // `property_boundaries` row's outline, null included (S05-1, D36,
      // D7): written only by `PropertyRepository.deriveBoundary` through
      // setDerived. Its history is kept on the rows (M10).
      'boundary': ColumnRole.derived,
      'location_description': ColumnRole.shared,
      'legal_description': ColumnRole.shared,
      'additional_counties': ColumnRole.shared,
      'high_fence': ColumnRole.shared,
      'high_fence_note': ColumnRole.shared,
      'address_street': ColumnRole.shared,
      'address_city': ColumnRole.shared,
      'address_state': ColumnRole.shared,
      'address_zip': ColumnRole.shared,
      'map_point': ColumnRole.shared,
      // S04-2 (O25, D22): the address's point, stored with the address.
      'address_point': ColumnRole.shared,
    },
    // The boundary's earlier text is kept on its `property_boundaries`
    // rows from schema 5 (S05-1); `changes` rows recorded here before stay.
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
      // O16: an address merges whole, and so does the fence with its note.
      // The address's point merges with it, so a merge can't leave a point
      // beside an address it didn't come from (D22).
      {
        'address_street',
        'address_city',
        'address_state',
        'address_zip',
        'address_point',
      },
      {'high_fence', 'high_fence_note'},
    ],
    rules: [
      RowRule(
        columns: {'boundary'},
        rule:
            "boundary is the outline of the property's latest live "
            'property_boundaries row that says something, by date (null '
            'first), then created_at, then id, null included; null with '
            'none; worked out again after any change to the rows (D7)',
      ),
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
      // With the id, the file's identity (D12). Documents saved before
      // S03-7 get it once, from their file (`RowWriter.fillSetOnce`, AC13).
      'content_hash': ColumnRole.setOnce,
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
      // Where the phone was when the entry was first saved (S03-19, M10).
      'logged_latitude': ColumnRole.setOnce,
      'logged_longitude': ColumnRole.setOnce,
      'logged_accuracy_m': ColumnRole.setOnce,
    },
    groups: [
      {'start_date', 'end_date'},
      {'logged_latitude', 'logged_longitude', 'logged_accuracy_m'},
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
      // F1 (S03-7): the phone, its order there, and the changed row's
      // property. Null on rows recorded before.
      'device_id': ColumnRole.setOnce,
      'seq': ColumnRole.setOnce,
      'property_id': ColumnRole.setOnce,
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
  TableSpec(
    name: 'map_features',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'type': ColumnRole.shared,
      // From schema 5 a copy of the shape of the feature's latest placement
      // that has one (S05-1, D36, D7): written only by
      // `MapFeatureRepository.deriveGeometry` through setDerived, and given
      // its first value when the feature is added. NOT NULL, so a feature
      // taken down keeps the last shape it had.
      'geometry': ColumnRole.derived,
      'name': ColumnRole.shared,
      'notes': ColumnRole.shared,
      'activity': ColumnRole.shared,
      // Retired at schema 9 (S15-4, D102): `feature_practices` replaced it.
      // Its old values stay, and nothing reads or writes them.
      'practice_key': ColumnRole.shared,
    },
    // An edit of the name, notes, type or activity isn't kept (M10, Q71). A
    // shape's earlier text is kept on its placement from schema 5 (S05-1);
    // `changes` rows recorded here before stay.
    rules: [
      // Map history design 6.2: no CHECK states it (D8).
      RowRule(
        columns: {'id', 'deleted_at'},
        rule:
            'a live feature has at least one live map_feature_placements '
            'row with a shape',
      ),
      RowRule(
        columns: {'geometry'},
        rule:
            "geometry is the shape of the feature's latest live placement "
            'that has one, by date (null first), then created_at, then id; '
            'worked out again after any change to its placements (D7)',
      ),
    ],
  ),
  TableSpec(
    name: 'entry_features',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    // Linking, unlinking and linking again are each kept (M10, AC5).
    history: true,
    historyOnInsert: true,
    columns: {
      ..._sharedCommon,
      // Only `deleted_at` changes on a link (D19).
      'property_id': ColumnRole.setOnce,
      'log_entry_id': ColumnRole.setOnce,
      'map_feature_id': ColumnRole.setOnce,
    },
    rules: [
      RowRule(
        columns: {'property_id', 'log_entry_id', 'map_feature_id'},
        rule:
            "the entry and the feature belong to the link's property, and "
            'the id is derivedId([entry_features, log_entry_id, '
            'map_feature_id])',
      ),
    ],
  ),
  TableSpec(
    name: 'photos',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'log_entry_id': ColumnRole.shared,
      'map_feature_id': ColumnRole.shared,
      'position': ColumnRole.shared,
      // Taken in the app or imported (PHO-10): set when added.
      'origin': ColumnRole.setOnce,
      'file_name': ColumnRole.shared,
      'mime_type': ColumnRole.shared,
      'size_bytes': ColumnRole.shared,
      'width': ColumnRole.shared,
      'height': ColumnRole.shared,
      'orientation': ColumnRole.shared,
      // With the id, the file's identity (D12).
      'content_hash': ColumnRole.setOnce,
      'taken_at': ColumnRole.shared,
      'taken_at_source': ColumnRole.shared,
      'latitude': ColumnRole.shared,
      'longitude': ColumnRole.shared,
      'location_source': ColumnRole.shared,
      'location_accuracy_m': ColumnRole.shared,
      'caption': ColumnRole.shared,
      'include_in_report': ColumnRole.shared,
      'drive_file_id': ColumnRole.shared,
    },
    // The CHECKs over several columns (D8).
    groups: [
      {'log_entry_id', 'map_feature_id'},
      {'taken_at', 'taken_at_source'},
      {'latitude', 'longitude', 'location_source', 'location_accuracy_m'},
    ],
  ),
  TableSpec(
    name: 'file_states',
    scope: TableScope.local,
    property: NoProperty(),
    columns: {
      ..._localCommon,
      'file_id': ColumnRole.local,
      'kind': ColumnRole.local,
      'has_original': ColumnRole.local,
      'has_display': ColumnRole.local,
      'display_size_bytes': ColumnRole.local,
      'upload_state': ColumnRole.local,
      'gallery_copy': ColumnRole.local,
    },
  ),
  TableSpec(
    name: 'property_owners',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'position': ColumnRole.shared,
      'name': ColumnRole.shared,
      'mailing_street': ColumnRole.shared,
      'mailing_city': ColumnRole.shared,
      'mailing_state': ColumnRole.shared,
      'mailing_zip': ColumnRole.shared,
      'phone': ColumnRole.shared,
    },
    groups: [
      // Two phones can't mix two addresses (O16).
      {'mailing_street', 'mailing_city', 'mailing_state', 'mailing_zip'},
    ],
  ),
  TableSpec(
    name: 'appraisal_accounts',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'position': ColumnRole.shared,
      'account_number': ColumnRole.shared,
      'county_fips': ColumnRole.shared,
    },
    groups: [
      // An account is a number in one county's district (O17).
      {'account_number', 'county_fips'},
    ],
  ),
  // S04-2 (O31, D27): a property's map icon choices. One row per property
  // and symbol; `picture` is the one field that changes (null for the
  // default), so the later write wins whatever the sync design does.
  TableSpec(
    name: 'map_symbol_choices',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'symbol': ColumnRole.setOnce,
      'picture': ColumnRole.shared,
    },
    rules: [
      RowRule(
        columns: {'id', 'property_id', 'symbol'},
        rule:
            'the id is derivedId([map_symbol_choices, property_id, symbol]) '
            '(mapSymbolChoiceId), so there is one row per property and '
            'symbol',
      ),
    ],
  ),
  // S05-1 (D35; map history design 6.2): where a feature was. The date and
  // the shape are each their own merge field (no CHECK joins them, D8), and
  // the history of both is kept (M10: a slip in "Edit shape" replaces
  // minutes of drawing).
  TableSpec(
    name: 'map_feature_placements',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'map_feature_id': ColumnRole.setOnce,
      'effective_from': ColumnRole.shared,
      'geometry': ColumnRole.shared,
    },
    historyColumns: {'effective_from', 'geometry'},
    rules: [
      RowRule(
        columns: {'id', 'map_feature_id'},
        rule:
            "the feature's first placement has the id "
            'derivedId([map_feature_placements, map_feature_id]) '
            '(firstPlacementId); every later one a UUID v4',
      ),
      RowRule(
        columns: {'property_id', 'map_feature_id'},
        rule: "property_id is the feature's property",
      ),
      RowRule(
        columns: {'geometry', 'map_feature_id'},
        rule: "a placement's shape has its feature's kind (D15)",
      ),
      RowRule(
        columns: {'deleted_at', 'map_feature_id'},
        rule:
            "a deleted feature's live placements get its deleted_at (D3), "
            'as its photos do',
      ),
      RowRule(
        columns: {'effective_from', 'geometry'},
        rule: 'a row with no date and no shape says nothing and is ignored',
      ),
    ],
  ),
  // S05-1 (D36; design 6.2, 6.5): the boundary over time, in its own table
  // so its role check stays apart from the features' (USR-4).
  TableSpec(
    name: 'property_boundaries',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'effective_from': ColumnRole.shared,
      'boundary': ColumnRole.shared,
    },
    historyColumns: {'effective_from', 'boundary'},
    rules: [
      RowRule(
        columns: {'id', 'property_id'},
        rule:
            "the property's first row has the id "
            'derivedId([property_boundaries, property_id]) '
            '(firstBoundaryId): drawing a boundary with no live row writes '
            'or restores it; every later row is a UUID v4',
      ),
      RowRule(
        columns: {'effective_from', 'boundary'},
        rule: 'a row with no date and no shape says nothing and is ignored',
      ),
    ],
  ),
  // S06-1 (D50; reports design 6.2, 6.11): a year's answers, one row per
  // property, year and field. The answer and the year it was copied from
  // merge as one, so a merge can't leave one phone's text marked as
  // another's copy. An answer is a written, signed statement, so its
  // earlier values are kept (SYN-4). The app never deletes one.
  TableSpec(
    name: 'report_answers',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'year': ColumnRole.setOnce,
      'field_key': ColumnRole.setOnce,
      'value': ColumnRole.shared,
      'copied_from_year': ColumnRole.shared,
    },
    groups: [
      {'value', 'copied_from_year'},
    ],
    historyColumns: {'value'},
    rules: [
      RowRule(
        columns: {'id', 'property_id', 'year', 'field_key'},
        rule:
            'the id is derivedId([report_answers, property_id, year in '
            'decimal, field_key]) (reportAnswerId), so there is one row per '
            'property, year and field',
      ),
      RowRule(
        columns: {'field_key', 'value'},
        rule:
            "a row whose field_key this build's form doesn't know, or whose "
            "value isn't one its field can hold, is kept, read as no answer "
            'and never rewritten (D16, D17)',
      ),
    ],
  ),
  // S06-1 (D51; design 6.2, 6.11): one row per PDF built. Everything about
  // the build is set once; "Mark as filed" and the Drive id are the only
  // changes. No merge groups, no history beyond the row.
  TableSpec(
    name: 'reports',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'year': ColumnRole.setOnce,
      'plan_version_id': ColumnRole.setOnce,
      'app_version': ColumnRole.setOnce,
      'form_revision': ColumnRole.setOnce,
      'sections': ColumnRole.setOnce,
      'page_count': ColumnRole.setOnce,
      'size_bytes': ColumnRole.setOnce,
      // With the id, the file's identity (D12).
      'content_hash': ColumnRole.setOnce,
      'filed_on': ColumnRole.shared,
      'drive_file_id': ColumnRole.shared,
    },
    rules: [
      RowRule(
        columns: {'sections'},
        rule:
            'sections is a JSON list of section keys; keys this build '
            "doesn't know are kept, and sections that isn't a list of "
            'strings is read as unknown and never rewritten (D16, D17)',
      ),
    ],
  ),
  // S07-1 (D57; census design 6.2): what a survey has beyond its entry, one
  // row per entry at most. Its method is set once; every other field is
  // shared, each alone, and every change is kept, as its entry's are
  // (LOG-9).
  TableSpec(
    name: 'census_surveys',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    history: true,
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'log_entry_id': ColumnRole.setOnce,
      'method': ColumnRole.setOnce,
      'method_name': ColumnRole.shared,
      'start_minute': ColumnRole.shared,
      'end_minute': ColumnRole.shared,
      'observed_from': ColumnRole.shared,
      'temperature_f': ColumnRole.shared,
      'wind_mph': ColumnRole.shared,
      'wind_direction': ColumnRole.shared,
      'cloud_cover_pct': ColumnRole.shared,
      'weather_notes': ColumnRole.shared,
    },
    rules: [
      RowRule(
        columns: {'id', 'log_entry_id'},
        rule:
            'the id is derived from log_entry_id: derivedId([census_surveys, '
            'log_entry_id]) (censusSurveyId), so an entry has one survey at '
            'most',
      ),
      RowRule(
        columns: {'property_id', 'log_entry_id'},
        rule: "property_id is the entry's",
      ),
      RowRule(
        columns: {'log_entry_id'},
        rule: "the entry's activity is census",
      ),
      RowRule(
        columns: {'log_entry_id'},
        rule:
            'an entry has at most one kind of detail: a census_surveys row, a '
            'harvest_records row or nest_box_checks rows; were two live after '
            'a merge, the survey reads first, then the harvest',
      ),
      RowRule(
        columns: {'deleted_at', 'log_entry_id'},
        rule:
            "a live row whose entry is deleted takes the entry's deleted_at "
            '(D3)',
      ),
      RowRule(
        columns: {'method', 'observed_from', 'wind_direction'},
        rule:
            "a method, observed_from or wind_direction word this build doesn't "
            'know is kept, read with a fallback and never rewritten (D16, '
            'D17); no CHECK lists them',
      ),
    ],
  ),
  // S07-1 (D58; design 6.2): a survey's counts as lines that add up. Only a
  // line's count and its deletion ever change; the history of the count is
  // kept.
  TableSpec(
    name: 'census_counts',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'survey_id': ColumnRole.setOnce,
      'species_key': ColumnRole.setOnce,
      'class_key': ColumnRole.setOnce,
      'count': ColumnRole.shared,
    },
    historyColumns: {'count'},
    rules: [
      RowRule(
        columns: {'id'},
        rule: 'the id is a UUID v4, always, never derived (D58)',
      ),
      RowRule(
        columns: {'property_id', 'survey_id'},
        rule: "property_id is the survey's",
      ),
      RowRule(
        columns: {'deleted_at', 'survey_id'},
        rule: "a deleted survey's lines take its deleted_at (D3)",
      ),
      RowRule(
        columns: {'survey_id', 'species_key', 'class_key', 'count'},
        rule:
            'the count of a species and class in a survey is the sum of its '
            'live lines; only count and deleted_at ever change on a line',
      ),
      RowRule(
        columns: {'species_key', 'class_key'},
        rule:
            "a species_key in neither the species file nor the property's "
            "rows, or a class_key this build doesn't know, is kept, read with "
            'a fallback and never rewritten (D16, D17); no CHECK lists them',
      ),
    ],
  ),
  // S07-1 (D57, O80; design 6.2): what a harvest has beyond its entry, one
  // row per entry at most. The age and the weight each merge with their
  // kind; the measurements are one field (D15's reasoning, D59). Every
  // change is kept, as its entry's are (LOG-9).
  TableSpec(
    name: 'harvest_records',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    history: true,
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'log_entry_id': ColumnRole.setOnce,
      'species_key': ColumnRole.shared,
      'quantity': ColumnRole.shared,
      'sex': ColumnRole.shared,
      'age_years': ColumnRole.shared,
      'age_class': ColumnRole.shared,
      'weight_lb': ColumnRole.shared,
      'weight_kind': ColumnRole.shared,
      'lactating': ColumnRole.shared,
      'measurements': ColumnRole.shared,
    },
    groups: [
      {'age_years', 'age_class'},
      {'weight_lb', 'weight_kind'},
    ],
    rules: [
      RowRule(
        columns: {'id', 'log_entry_id'},
        rule:
            'the id is derived from log_entry_id: derivedId([harvest_records, '
            'log_entry_id]) (harvestRecordId), so an entry has one harvest '
            'record at most',
      ),
      RowRule(
        columns: {'property_id', 'log_entry_id'},
        rule: "property_id is the entry's",
      ),
      RowRule(
        columns: {'log_entry_id'},
        rule: "the entry's activity is census",
      ),
      RowRule(
        columns: {'log_entry_id'},
        rule:
            'an entry has at most one kind of detail: a census_surveys row, a '
            'harvest_records row or nest_box_checks rows; were two live after '
            'a merge, the survey reads first, then the harvest',
      ),
      RowRule(
        columns: {'deleted_at', 'log_entry_id'},
        rule:
            "a live row whose entry is deleted takes the entry's deleted_at "
            '(D3)',
      ),
      RowRule(
        columns: {'measurements'},
        rule:
            'measurements is one JSON object of numbers by key; a key this '
            "build doesn't know is kept, a value that isn't a number is read "
            'as not recorded and kept, and a Save writes the stored object '
            'with its changed keys, never a rebuilt one (D16, D59)',
      ),
      RowRule(
        columns: {'species_key', 'age_class', 'weight_kind'},
        rule:
            "a species_key, age_class or weight_kind this build doesn't know "
            'is kept, read with a fallback and never rewritten (D16, D17); '
            'no CHECK lists them',
      ),
    ],
  ),
  // S07-1 (D61; design 6.2): a route's visible acres, by date. A
  // measurement merges whole; its date is its own field, as a placement's
  // is (D35). The history of both is kept.
  TableSpec(
    name: 'route_visibility',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'map_feature_id': ColumnRole.setOnce,
      'effective_from': ColumnRole.shared,
      'visible_acres': ColumnRole.shared,
      'readings': ColumnRole.shared,
      'route_miles': ColumnRole.shared,
      'notes': ColumnRole.shared,
    },
    groups: [
      {'visible_acres', 'readings', 'route_miles'},
    ],
    historyColumns: {
      'effective_from',
      'visible_acres',
      'readings',
      'route_miles',
    },
    rules: [
      RowRule(
        columns: {'id', 'map_feature_id'},
        rule:
            "the route's first row has the id derivedId([route_visibility, "
            'map_feature_id]) (firstRouteVisibilityId); every later one a '
            'UUID v4',
      ),
      RowRule(
        columns: {'property_id', 'map_feature_id'},
        rule: 'the feature is a line of the same property',
      ),
      RowRule(
        columns: {'deleted_at', 'map_feature_id'},
        rule:
            "a deleted feature's rows take its deleted_at (D3, D38), as its "
            'placements do',
      ),
      RowRule(
        columns: {'visible_acres', 'readings'},
        rule:
            'a row with neither acres nor readable readings says nothing and '
            'is ignored',
      ),
      RowRule(
        columns: {'readings'},
        rule:
            "readings that aren't a list of pairs of numbers are read as no "
            'readings and kept (D16)',
      ),
    ],
  ),
  // S07-1 (D59, D27's shape; design 6.2): a property's species list. The
  // key is set once; a custom species' name and kind, and whether a
  // species is listed, are shared, each alone. No history beyond the row.
  TableSpec(
    name: 'property_species',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'species_key': ColumnRole.setOnce,
      'name': ColumnRole.shared,
      'species_group': ColumnRole.shared,
      'listed': ColumnRole.shared,
    },
    rules: [
      RowRule(
        columns: {'id', 'property_id', 'species_key'},
        rule:
            'the id is derived: derivedId([property_species, property_id, '
            'species_key]) (propertySpeciesId), so there is one row per '
            'property and species',
      ),
      RowRule(
        columns: {'species_key', 'name'},
        rule: 'a custom key (custom. and a UUID v4) has a name',
      ),
      RowRule(
        columns: {'deleted_at', 'listed'},
        rule:
            'a row is never deleted by the app: remove writes listed = 0, so '
            'a count never points at a species with no name',
      ),
    ],
  ),
  // S10-1 (D84; log details design 6.1): what a person said about one job,
  // one row per entry and question. The answer is the one field that
  // changes, and its earlier values are kept (LOG-9, SYN-4).
  TableSpec(
    name: 'entry_details',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'log_entry_id': ColumnRole.setOnce,
      'detail_key': ColumnRole.setOnce,
      'value': ColumnRole.shared,
    },
    historyColumns: {'value'},
    rules: [
      RowRule(
        columns: {'id', 'log_entry_id', 'detail_key'},
        rule:
            'the id is derivedId([entry_details, log_entry_id, detail_key]) '
            '(entryDetailId), so there is one row per entry and question',
      ),
      RowRule(
        columns: {'property_id', 'log_entry_id'},
        rule: "property_id is the entry's",
      ),
      RowRule(
        columns: {'deleted_at', 'log_entry_id'},
        rule:
            "a live detail whose entry is deleted takes the entry's "
            'deleted_at (D3)',
      ),
      RowRule(
        columns: {'detail_key', 'value'},
        rule:
            "a row whose detail_key this build doesn't know, or whose value "
            "or option it can't read, is kept, read as not answered and "
            'never rewritten; a Save that changes one option of a list '
            'writes the stored list with that one changed (D16, D17)',
      ),
    ],
  ),
  // S15-4 (D102, D19): what a place is used for, one row per place and
  // practice. Ticking and unticking change only `deleted_at`. No history:
  // a place's other fields have none (M10, Q71).
  TableSpec(
    name: 'feature_practices',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'map_feature_id': ColumnRole.setOnce,
      'practice_key': ColumnRole.setOnce,
    },
    rules: [
      RowRule(
        columns: {'id', 'map_feature_id', 'practice_key'},
        rule:
            'the id is derivedId([feature_practices, map_feature_id, '
            'practice_key]) (featurePracticeId), so there is one row per '
            'place and practice',
      ),
      RowRule(
        columns: {'property_id', 'map_feature_id'},
        rule: "property_id is the feature's",
      ),
      RowRule(
        columns: {'deleted_at', 'practice_key'},
        rule:
            'a live row has a live planned_practices row with its '
            'practice_key in a live version of the property; one without is '
            'deleted, in the transaction that ended the practice and again '
            'after a merge (D103)',
      ),
      RowRule(
        columns: {'deleted_at', 'map_feature_id'},
        rule:
            "a deleted feature's live row stays live and is read as not "
            'there, so a restored place has its uses again',
      ),
    ],
  ),
  // S17-1 (D78, D79; nest box design 5.3): what an entry found in a box, the
  // detail row of its link to the box. Every change is kept, as its entry's
  // are (LOG-9).
  TableSpec(
    name: 'nest_box_checks',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    history: true,
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'entry_feature_id': ColumnRole.setOnce,
      'status': ColumnRole.shared,
      'species_key': ColumnRole.shared,
      'adults': ColumnRole.shared,
      'eggs': ColumnRole.shared,
      'young': ColumnRole.shared,
      'actions': ColumnRole.shared,
      'notes': ColumnRole.shared,
    },
    rules: [
      RowRule(
        columns: {'id', 'entry_feature_id'},
        rule:
            'the id is derived from entry_feature_id: '
            'derivedId([nest_box_checks, entry_feature_id]) (nestBoxCheckId), '
            'so a round has one check per box at most',
      ),
      RowRule(
        columns: {'property_id', 'entry_feature_id'},
        rule: "property_id is the link's",
      ),
      RowRule(
        columns: {'deleted_at', 'entry_feature_id'},
        rule:
            "a live check whose link is deleted takes the link's deleted_at, "
            "and one whose link's entry is deleted takes the entry's (D3); "
            "one whose box is deleted stays live, as the round's link does "
            '(D38)',
      ),
      RowRule(
        columns: {'entry_feature_id'},
        rule:
            'an entry has at most one kind of detail: a census_surveys row, a '
            'harvest_records row or nest_box_checks rows; were two live after '
            'a merge, the survey reads first, then the harvest',
      ),
      RowRule(
        columns: {'status', 'species_key', 'adults', 'eggs', 'young'},
        rule:
            'when status is empty, the species and the three numbers are not '
            'read: the form clears them, and a merge may leave them',
      ),
      RowRule(
        columns: {'actions'},
        rule:
            'actions is one JSON list of words, sorted, each once; a Save '
            'writes the stored list with the changed words added or removed '
            '(D16)',
      ),
      RowRule(
        columns: {'status', 'species_key', 'actions'},
        rule:
            "a status, species_key or action this build doesn't know is "
            'kept, read with a fallback and never rewritten (D16, D17); no '
            'CHECK lists them',
      ),
    ],
  ),
  // S17-1 (D109): a place's own facts, one row per place and fact, shaped
  // as entry_details. The value is the one field that changes, and its
  // earlier values are kept.
  TableSpec(
    name: 'feature_facts',
    scope: TableScope.shared,
    property: OwnPropertyColumn(),
    columns: {
      ..._sharedCommon,
      'property_id': ColumnRole.setOnce,
      'map_feature_id': ColumnRole.setOnce,
      'fact_key': ColumnRole.setOnce,
      'value': ColumnRole.shared,
    },
    historyColumns: {'value'},
    rules: [
      RowRule(
        columns: {'id', 'map_feature_id', 'fact_key'},
        rule:
            'the id is derivedId([feature_facts, map_feature_id, fact_key]) '
            '(featureFactId), so there is one row per place and fact',
      ),
      RowRule(
        columns: {'property_id', 'map_feature_id'},
        rule: "property_id is the feature's",
      ),
      RowRule(
        columns: {'deleted_at', 'map_feature_id'},
        rule:
            "a deleted feature's live row stays live and is read as not "
            'there, so a restored place has its facts again',
      ),
      RowRule(
        columns: {'fact_key', 'value'},
        rule:
            "a row whose fact_key this build doesn't know, or whose value it "
            "can't read, is kept, read as not set and never rewritten (D16, "
            'D17)',
      ),
    ],
  ),
]);
