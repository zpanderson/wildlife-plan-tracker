// S03-21 AC7: the names of shared tables, their columns and the stored enum
// values are a wire format (D6). This file is the committed list: a test
// fails when a name in it is missing from the schema or the enums, so a
// rename can't pass unnoticed. New names are added here, never renamed or
// removed; a name that stops being used stays listed.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/high_fence.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/report/answer_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart'
    show itemForSegment;
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';

const _common = [
  'id',
  'created_at',
  'created_by',
  'updated_at',
  'updated_by',
  'deleted_at',
];

/// The shared tables and their columns (schema version 2, and the names
/// schemas 3 and 4 add).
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
    // Schema 3 (S03-7 AC1, AC20).
    'boundary',
    'location_description',
    'legal_description',
    'additional_counties',
    'high_fence',
    'high_fence_note',
    'address_street',
    'address_city',
    'address_state',
    'address_zip',
    'map_point',
    // Schema 4 (S04-2 AC1).
    'address_point',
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
    'content_hash',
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
    'logged_latitude',
    'logged_longitude',
    'logged_accuracy_m',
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
    'device_id',
    'seq',
    'property_id',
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
  // Schema 3 (S03-7 AC1, AC17, AC20, AC23).
  'map_features': [
    ..._common,
    'property_id',
    'type',
    'geometry',
    'name',
    'notes',
    'activity',
    'practice_key',
  ],
  'entry_features': [
    ..._common,
    'property_id',
    'log_entry_id',
    'map_feature_id',
  ],
  'photos': [
    ..._common,
    'property_id',
    'log_entry_id',
    'map_feature_id',
    'position',
    'origin',
    'file_name',
    'mime_type',
    'size_bytes',
    'width',
    'height',
    'orientation',
    'content_hash',
    'taken_at',
    'taken_at_source',
    'latitude',
    'longitude',
    'location_source',
    'location_accuracy_m',
    'caption',
    'include_in_report',
    'drive_file_id',
  ],
  'property_owners': [
    ..._common,
    'property_id',
    'position',
    'name',
    'mailing_street',
    'mailing_city',
    'mailing_state',
    'mailing_zip',
    'phone',
  ],
  'appraisal_accounts': [
    ..._common,
    'property_id',
    'position',
    'account_number',
    'county_fips',
  ],
  // Schema 4 (S04-2 AC1; O31, D27). The symbol names and picture ids stored
  // in it are permanent too (D26); S04-6 and S04-9 list them.
  'map_symbol_choices': [..._common, 'property_id', 'symbol', 'picture'],
  // Schema 5 (S05-1 AC1, 2026-12-05; D35, D36).
  'map_feature_placements': [
    ..._common,
    'property_id',
    'map_feature_id',
    'effective_from',
    'geometry',
  ],
  'property_boundaries': [
    ..._common,
    'property_id',
    'effective_from',
    'boundary',
  ],
  // Schema 6 (S06-1 AC2, 2026-12-08; D50, D51).
  'report_answers': [
    ..._common,
    'property_id',
    'year',
    'field_key',
    'value',
    'copied_from_year',
  ],
  'reports': [
    ..._common,
    'property_id',
    'year',
    'plan_version_id',
    'app_version',
    'form_revision',
    'sections',
    'page_count',
    'size_bytes',
    'content_hash',
    'filed_on',
    'drive_file_id',
  ],
};

/// Values stored as plain text in a shared column whose CHECK lists them
/// (S03-7): wire names like the enums' (D6), though no enum holds them yet.
/// `map_features.type` isn't here: it is an open list with no CHECK (D17),
/// and its names are `MapFeatureType`'s, listed with the enums.
const checkedTextValues = <String, List<String>>{
  'photos.origin': ['camera', 'gallery'],
  'photos.mime_type': ['image/jpeg', 'image/png', 'image/heic', 'image/heif'],
  'photos.taken_at_source': ['exif', 'device'],
  'photos.location_source': ['exif', 'device'],
};

/// Values stored as plain text in a shared column whose list will grow, so
/// no CHECK lists them (D17), and no enum holds them yet (S06-1 AC2): wire
/// names all the same (D6). The form's field keys are listed with the
/// form's file (S06-2), not here.
const openTextValues = <String, List<String>>{
  // A check box's answer (D50; reports design 6.2).
  'report_answers.value': ['yes', 'no'],
  // The package's section keys, as a JSON list (D51, D52; design 6.5).
  'reports.sections': [
    'form',
    'cover',
    'summary',
    'work',
    'census',
    'map',
    'photos',
    'documents',
    'expenses',
  ],
};

/// The forms of `report_answers.field_key` that aren't the form's own
/// fields (S06-4; design 6.2, 6.4 and 6.6 at `76e82ff`, Q228 (b)):
/// permanent like a field key (D6). `<documentId>` is a document's id,
/// `<catalogKey>` a catalog practice's key (no dot), `<itemKey>` an item's
/// key in the form's file. There is no `package.include_form` (O68).
const answerKeyForms = [
  'package.document.<documentId>',
  'pwd888.item_for.<catalogKey>.<itemKey>',
];

/// A `choice` answered "neither box, on purpose" (design 6.2 at `76e82ff`,
/// Q228 (a)): stored as the empty value, beside its options' keys (which
/// `test/support/forms/pwd_888_keys_v1.txt` pins with each choice).
const emptyChoiceValue = '';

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
  // Schema 3 (S03-7 AC20).
  'HighFence': ['yes', 'no', 'partial'],
  // `map_features.type`, stored as plain text (D17, S03-7).
  'MapFeatureType': [
    'feeder',
    'waterSource',
    'nestBox',
    'blindOrStand',
    'gameCamera',
    'photoPoint',
    'gate',
    // S04-8 AC1 (D6, D17).
    'trap',
    'erosionStructure',
    'otherPoint',
    'spotlightRoute',
    'fence',
    'road',
    'otherLine',
    'foodPlot',
    'brushTreatment',
    'burnUnit',
    'pasture',
    'otherArea',
  ],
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
  'properties.high_fence': 'HighFence',
  'map_features.activity': 'Activity',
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
  'HighFence': HighFence.values,
  'MapFeatureType': MapFeatureType.values,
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
      ['local_settings', 'file_states'],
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

  test('S03-7 AC20, D6: the values of the plain-text columns with a CHECK '
      'list are still allowed by their table', () async {
    for (final MapEntry(key: column, value: values)
        in checkedTextValues.entries) {
      final [table, name] = column.split('.');
      expect(sharedTableNames[table], contains(name), reason: column);
      final row = await db
          .customSelect(
            "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
            variables: [Variable<String>(table)],
          )
          .getSingle();
      final sql = row.read<String>('sql');
      for (final value in values) {
        expect(sql, contains("'$value'"), reason: '$column $value');
      }
    }
    // The high fence values are listed with the enums (`HighFence`) and in
    // the properties CHECK.
    expect(storedEnumNames['HighFence'], ['yes', 'no', 'partial']);
  });

  test('S06-1 AC2, D6, D17: the values stored in the open-list columns are '
      'listed, their columns are listed shared columns, and no CHECK of '
      'their table lists them', () async {
    expect(openTextValues.keys, ['report_answers.value', 'reports.sections']);
    expect(openTextValues['report_answers.value'], ['yes', 'no']);
    expect(openTextValues['reports.sections'], [
      'form',
      'cover',
      'summary',
      'work',
      'census',
      'map',
      'photos',
      'documents',
      'expenses',
    ]);
    for (final MapEntry(key: column, value: values) in openTextValues.entries) {
      final [table, name] = column.split('.');
      expect(sharedTableNames[table], contains(name), reason: column);
      expect(schema[table], contains(name), reason: column);
      final row = await db
          .customSelect(
            "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
            variables: [Variable<String>(table)],
          )
          .getSingle();
      final sql = row.read<String>('sql');
      for (final value in values) {
        expect(sql, isNot(contains("'$value'")), reason: '$column $value');
      }
    }
  });

  test("S06-4, D6: the answers' stored constants are the listed wire names: "
      "a box's yes and no, a choice's empty value, and the package's and "
      "item_for answers' keys", () {
    expect(checkAnswerValues, openTextValues['report_answers.value']);
    expect([answerYes, answerNo], ['yes', 'no']);
    expect(choiceNeither, emptyChoiceValue);
    final form = parseFormDefinition(
      File('assets/forms/pwd_888.json').readAsStringSync(),
    );
    expect([
      packageDocumentKey('<documentId>'),
      itemForKey(form, '<catalogKey>', '<itemKey>'),
    ], answerKeyForms);
    expect(packageKeySegment, 'package');
    expect(itemForSegment, 'item_for');
  });

  test("S06-5, D6: the report's section keys are the listed wire names", () {
    expect([
      for (final section in ReportSection.values) section.name,
    ], openTextValues['reports.sections']);
  });
}
