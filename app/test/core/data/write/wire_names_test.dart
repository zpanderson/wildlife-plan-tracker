// S03-21 AC7: the names of shared tables, their columns and the stored enum
// values are a wire format (D6). This file is the committed list: a test
// fails when a name in it is missing from the schema or the enums, so a
// rename can't pass unnoticed. New names are added here, never renamed or
// removed; a name that stops being used stays listed.
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';

const _common = [
  'id',
  'created_at',
  'created_by',
  'updated_at',
  'updated_by',
  'deleted_at',
];

/// The shared tables and their columns (schema version 2).
const sharedTableNames = <String, List<String>>{
  'properties': [
    ..._common,
    'name',
    'county',
    'county_fips',
    'appraisal_district',
    'appraisal_district_website',
    'appraisal_district_phone',
    'appraisal_district_address',
    'total_acres',
    'wildlife_acres',
    'ecoregion',
    'ecoregion_key',
    'account_numbers',
    'owners',
    'report_required',
    'report_due_month',
    'report_due_day',
  ],
  'documents': [
    ..._common,
    'property_id',
    'log_entry_id',
    'kind',
    'file_name',
    'local_path',
    'mime_type',
    'size_bytes',
    'drive_file_id',
  ],
  'plan_versions': [
    ..._common,
    'property_id',
    'version_number',
    'status',
    'effective_from',
    'effective_to',
    'start_year',
    'end_year',
    'target_species',
    'preparer',
    'prepared_by_owner',
    'change_note',
    'activities',
    'based_on_version_id',
    'import_step',
  ],
  'planned_practices': [
    ..._common,
    'plan_version_id',
    'practice_key',
    'activity',
    'catalog_key',
    'description',
    'target_amount',
    'unit',
    'location',
    'years',
    'window_start_month',
    'window_end_month',
    'frequency_kind',
    'frequency_count',
    'sort_order',
  ],
  'log_entries': [
    ..._common,
    'property_id',
    'practice_key',
    'activity',
    'plan_version_id',
    'start_date',
    'end_date',
    'amount',
    'unit',
    'description',
    'hours',
    'cost_cents',
    'performed_by',
    'notes',
  ],
  'practice_completions': [..._common, 'property_id', 'practice_key', 'year'],
  'plan_documents': [..._common, 'plan_version_id', 'document_id', 'position'],
  'changes': [
    ..._common,
    'table_name',
    'row_id',
    'field',
    'old_value',
    'new_value',
  ],
  'reminders': [
    ..._common,
    'property_id',
    'owner_id',
    'practice_key',
    'title',
    'rule_kind',
    'weekdays',
    'day_of_month',
    'time_of_day',
    'enabled',
  ],
};

/// The enum values stored by name, by enum.
const storedEnumNames = <String, List<String>>{
  'Activity': [
    'habitatControl',
    'erosionControl',
    'predatorControl',
    'supplementalWater',
    'supplementalFood',
    'supplementalShelter',
    'census',
  ],
  'PlanVersionStatus': ['draft', 'active', 'superseded'],
  'FrequencyKind': ['once', 'times', 'weekly', 'monthly', 'ongoing'],
  'PracticeUnit': ['acres', 'miles', 'each', 'gallons', 'hours', 'head'],
  'ReportRequirement': ['unknown', 'required', 'notRequired'],
  'ReminderRuleKind': ['weekly', 'monthly'],
  'DocumentKind': ['planSource', 'receipt', 'letter', 'other'],
};

/// The columns that store enum values, one or (in a JSON list) several.
const enumColumns = <String, String>{
  'properties.report_required': 'ReportRequirement',
  'documents.kind': 'DocumentKind',
  'plan_versions.status': 'PlanVersionStatus',
  'plan_versions.activities': 'Activity',
  'planned_practices.activity': 'Activity',
  'planned_practices.unit': 'PracticeUnit',
  'planned_practices.frequency_kind': 'FrequencyKind',
  'log_entries.activity': 'Activity',
  'log_entries.unit': 'PracticeUnit',
  'reminders.rule_kind': 'ReminderRuleKind',
};

/// The enums in the code, by name.
final codeEnums = <String, List<Enum>>{
  'Activity': Activity.values,
  'PlanVersionStatus': PlanVersionStatus.values,
  'FrequencyKind': FrequencyKind.values,
  'PracticeUnit': PracticeUnit.values,
  'ReportRequirement': ReportRequirement.values,
  'ReminderRuleKind': ReminderRuleKind.values,
  'DocumentKind': DocumentKind.values,
};

void main() {
  late AppDatabase db;
  late Map<String, Set<String>> schema;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    schema = {
      for (final table in db.allTables)
        table.actualTableName: {for (final c in table.$columns) c.name},
    };
  });
  tearDown(() => db.close());

  /// The schema dump of the current version: its columns' type converters.
  Map<String, Map<String, Object?>> converters() {
    final dump = jsonDecode(
      File(
        'drift_schemas/app_database/'
        'drift_schema_v${db.schemaVersion}.json',
      ).readAsStringSync(),
    ) as Map<String, Object?>;
    return {
      for (final entity
          in (dump['entities']! as List<Object?>).cast<Map<String, Object?>>())
        if (entity['type'] == 'table')
          for (final column
              in ((entity['data']! as Map<String, Object?>)['columns']!
                      as List<Object?>)
                  .cast<Map<String, Object?>>())
            if (column['type_converter'] case final Map<String, Object?> c)
              '${(entity['data']! as Map<String, Object?>)['name']}.'
                      '${column['name']}':
                  c,
    };
  }

  test('S03-21 AC7: every listed shared table and column is in the schema', () {
    final missing = [
      for (final MapEntry(key: table, value: columns)
          in sharedTableNames.entries)
        if (!schema.containsKey(table))
          table
        else
          for (final column in columns)
            if (!schema[table]!.contains(column)) '$table.$column',
    ];
    expect(missing, isEmpty, reason: 'Shared names are never renamed (D6).');
  });

  test('S03-21 AC7: every stored enum value listed is still in its enum', () {
    final missing = [
      for (final MapEntry(key: name, value: values) in storedEnumNames.entries)
        for (final value in values)
          if (!codeEnums[name]!.any((e) => e.name == value)) '$name.$value',
    ];
    expect(missing, isEmpty, reason: 'Stored enum names are never renamed.');
  });

  test('S03-21 AC7: new shared tables, columns and enum values are added to '
      'the list', () {
    final unlisted = [
      for (final spec in tableRegistry.tables)
        if (spec.isShared)
          for (final column in schema[spec.name]!)
            if (!(sharedTableNames[spec.name]?.contains(column) ?? false))
              '${spec.name}.$column',
      for (final MapEntry(key: name, value: values) in codeEnums.entries)
        for (final value in values)
          if (!storedEnumNames[name]!.contains(value.name))
            '$name.${value.name}',
    ];
    expect(unlisted, isEmpty, reason: 'Add new names to this file.');
    expect(
      [
        for (final t in tableRegistry.tables)
          if (!t.isShared) t.name,
      ],
      ['local_settings'],
    );
  });

  test('S03-21 AC7: every column that stores an enum is listed with its '
      'enum', () {
    final converted = converters();
    final found = <String, String>{};
    for (final MapEntry(key: column, value: converter) in converted.entries) {
      final type = converter['dart_type_name']! as String;
      final element = RegExp(r'^List<(\w+)>$').firstMatch(type)?[1] ?? type;
      final isEnum =
          (converter['dart_expr']! as String).contains('EnumNameConverter') ||
          storedEnumNames.containsKey(element);
      if (isEnum) found[column] = element;
    }
    expect(found, enumColumns);
    for (final MapEntry(key: column, value: name) in enumColumns.entries) {
      expect(storedEnumNames, contains(name), reason: column);
      expect(codeEnums, contains(name), reason: column);
    }
  });

  test('S03-21 AC7: the CHECK lists of the enum columns hold the listed '
      'names', () async {
    // A rename that also edited a CHECK would still fail the tests above;
    // this ties the CHECKs to the list too.
    final sql = [
      for (final row
          in await db
              .customSelect(
                "SELECT sql FROM sqlite_master WHERE type = 'table'",
              )
              .get())
        row.read<String>('sql'),
    ].join('\n');
    for (final MapEntry(key: column, value: name) in enumColumns.entries) {
      if (column == 'plan_versions.activities') continue; // JSON list.
      for (final value in storedEnumNames[name]!) {
        expect(sql, contains("'$value'"), reason: '$column $value');
      }
    }
  });
}
