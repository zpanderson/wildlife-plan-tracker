// S02-5 AC1, AC3 and AC4: the version 2 schema on a new database.
import 'package:drift/drift.dart' show Value, Variable;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';

import 'data_test_helpers.dart';

const commonColumns = {
  'id',
  'created_at',
  'created_by',
  'updated_at',
  'updated_by',
  'deleted_at',
};

Matcher get throwsCheckFailure => throwsA(
  isA<SqliteException>().having(
    (e) => e.message,
    'message',
    contains('CHECK constraint failed'),
  ),
);

void main() {
  late TestData data;
  setUp(() => data = TestData());
  tearDown(() => data.close());

  Future<Set<String>> columnsOf(String table) async => {
    for (final row
        in await data.db.customSelect('PRAGMA table_info($table)').get())
      row.read<String>('name'),
  };

  test('S02-5 AC1: schemaVersion is 2, the three new tables have the common columns', () async {
    // S03-7: changes has three more columns. S04-2: the latest version is
    // 4. S05-1 (2026-12-05): the latest version is 5. S06-1 (2026-12-08): the latest
    // version is 6. S07-1 (2026-12-12): the latest version is 7.
    // S17-1 (2026-12-29): now 10.
    expect(data.db.schemaVersion, 10);
    expect(await columnsOf('changes'), {
      ...commonColumns,
      'table_name',
      'row_id',
      'field',
      'old_value',
      'new_value',
      'device_id',
      'seq',
      'property_id',
    });
    expect(await columnsOf('reminders'), {
      ...commonColumns,
      'property_id',
      'owner_id',
      'practice_key',
      'title',
      'rule_kind',
      'weekdays',
      'day_of_month',
      'time_of_day',
      'enabled',
    });
    expect(await columnsOf('plan_documents'), {
      ...commonColumns,
      'plan_version_id',
      'document_id',
      'position',
    });
    final indexes = {
      for (final row
          in await data.db
              .customSelect(
                "SELECT name FROM sqlite_master WHERE type = 'index' "
                "AND name NOT LIKE 'sqlite_%'",
              )
              .get())
        row.read<String>('name'),
    };
    expect(
      indexes,
      containsAll(['plan_documents_version_position', 'changes_table_row']),
    );
  });

  test('S02-5 AC1: properties and plan_versions have the new columns; source_document_id is gone', () async {
    expect(
      await columnsOf('properties'),
      containsAll([
        'county_fips',
        'appraisal_district_website',
        'appraisal_district_phone',
        'appraisal_district_address',
        'ecoregion_key',
        'report_required',
        'report_due_month',
        'report_due_day',
      ]),
    );
    final versionColumns = await columnsOf('plan_versions');
    expect(
      versionColumns,
      containsAll(['based_on_version_id', 'prepared_by_owner']),
    );
    expect(versionColumns, isNot(contains('source_document_id')));
  });

  group('S02-5 AC3: CHECK constraints', () {
    late Property property;
    setUp(() async => property = await data.property());

    Future<void> setProperty(
      String assignments, [
      List<Object?> args = const [],
    ]) => data.db.customStatement(
      'UPDATE properties SET $assignments WHERE id = ?',
      [...args, property.id],
    );

    test('S02-5 AC3: report_required accepts only unknown, required and notRequired', () async {
      await expectLater(
        setProperty("report_required = 'maybe'"),
        throwsCheckFailure,
      );
      for (final ok in ['unknown', 'required', 'notRequired']) {
        await setProperty('report_required = ?', [ok]);
      }
    });

    test('S02-5 AC3: the due month and day are both set or neither, and name a real day', () async {
      await expectLater(
        setProperty('report_due_month = 4'),
        throwsCheckFailure,
      );
      await expectLater(setProperty('report_due_day = 30'), throwsCheckFailure);
      for (final (month, day) in [(2, 29), (12, 31), (4, 30), (1, 1)]) {
        await setProperty('report_due_month = ?, report_due_day = ?', [
          month,
          day,
        ]);
      }
      for (final (month, day) in [
        (2, 30),
        (4, 31),
        (13, 1),
        (1, 0),
        (0, 10),
        (6, 31),
        (11, 31),
        (9, 31),
      ]) {
        await expectLater(
          setProperty('report_due_month = ?, report_due_day = ?', [month, day]),
          throwsCheckFailure,
          reason: '($month, $day)',
        );
      }
      await setProperty('report_due_month = NULL, report_due_day = NULL');
    });

    test('S02-5 AC3: county_fips must be 48 and three digits', () async {
      await setProperty("county_fips = '48299'");
      for (final bad in ['48A01', '4829', '47001', '482990', '']) {
        await expectLater(
          setProperty('county_fips = ?', [bad]),
          throwsCheckFailure,
          reason: bad,
        );
      }
      await setProperty('county_fips = NULL');
    });

    test('S02-5 AC3: prepared_by_owner true with a preparer fails', () async {
      final draft = await data.plans.getOrCreateDraft(property.id);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(preparedByOwner: Value(true)),
      );
      await expectLater(
        data.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(preparer: Value('Jane Doe')),
        ),
        throwsCheckFailure,
      );
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          preparedByOwner: Value(false),
          preparer: Value('Jane Doe'),
        ),
      );
    });

    test('S02-5 AC3: a plan_documents row with position 0 fails', () async {
      final draft = await data.plans.getOrCreateDraft(property.id);
      final document = await data.documents.add(
        propertyId: property.id,
        kind: DocumentKind.planSource,
        fileName: 'plan.pdf',
        localPath: 'documents/plan.pdf',
      );
      Future<void> insert(int position) => data.db.customStatement(
        'INSERT INTO plan_documents (id, created_at, created_by, updated_at, '
        'updated_by, plan_version_id, document_id, position) VALUES '
        "(?, '2026-01-01T00:00:00.000Z', 'u', '2026-01-01T00:00:00.000Z', "
        "'u', ?, ?, ?)",
        [newId(), draft.id, document.id, position],
      );
      await expectLater(insert(0), throwsCheckFailure);
      await expectLater(insert(-1), throwsCheckFailure);
      await insert(1);
    });

    test('S02-5 AC3: reminder rows need a practice or title, weekdays for weekly, a day only for monthly', () async {
      Future<void> insert(
        String kind,
        String weekdays,
        int? day, {
        String? title = 'T',
        int time = 420,
      }) => data.db.customStatement(
        'INSERT INTO reminders (id, created_at, created_by, updated_at, '
        'updated_by, property_id, owner_id, title, rule_kind, weekdays, '
        "day_of_month, time_of_day) VALUES (?, '2026-01-01T00:00:00.000Z', "
        "'u', '2026-01-01T00:00:00.000Z', 'u', ?, 'u', ?, ?, ?, ?, ?)",
        [newId(), property.id, title, kind, weekdays, day, time],
      );
      await insert('weekly', '[1,4]', null);
      await insert('monthly', '[]', 15);
      await expectLater(insert('weekly', '[]', null), throwsCheckFailure);
      await expectLater(insert('weekly', '[1]', 3), throwsCheckFailure);
      await expectLater(insert('monthly', '[]', null), throwsCheckFailure);
      await expectLater(insert('monthly', '[]', 32), throwsCheckFailure);
      await expectLater(insert('daily', '[1]', null), throwsCheckFailure);
      await expectLater(
        insert('weekly', '[1]', null, title: null),
        throwsCheckFailure,
      );
      await expectLater(
        insert('weekly', '[1]', null, time: 1440),
        throwsCheckFailure,
      );
    });
  });

  test('S02-5 AC4: a property updated with the directory, ecoregion and report fields reads them back', () async {
    final property = await data.property();
    final updated = await data.properties.update(
      property.id,
      PropertyFields.of(property).copyWith(
        county: 'Llano County',
        countyFips: '48299',
        appraisalDistrict: 'Llano Appraisal District',
        appraisalDistrictWebsite: 'http://www.llanocad.net',
        appraisalDistrictPhone: '(325) 247-3065',
        appraisalDistrictAddress: '103 E. Sandstone St., Llano, TX 78643-2039',
        ecoregion: 'Edwards Plateau',
        ecoregionKey: 'edwards_plateau',
        reportRequired: ReportRequirement.required,
        reportDue: MonthDay(4, 30),
      ),
    );
    final read = (await data.properties.getById(property.id))!;
    for (final row in [updated, read]) {
      expect(row.county, 'Llano County');
      expect(row.countyFips, '48299');
      expect(row.appraisalDistrict, 'Llano Appraisal District');
      expect(row.appraisalDistrictWebsite, 'http://www.llanocad.net');
      expect(row.appraisalDistrictPhone, '(325) 247-3065');
      expect(
        row.appraisalDistrictAddress,
        '103 E. Sandstone St., Llano, TX 78643-2039',
      );
      expect(row.ecoregion, 'Edwards Plateau');
      expect(row.ecoregionKey, 'edwards_plateau');
      expect(row.reportRequired, ReportRequirement.required);
      expect(row.reportDueMonth, 4);
      expect(row.reportDueDay, 30);
    }
    final raw = await data.db
        .customSelect(
          'SELECT report_required FROM properties WHERE id = ?',
          variables: [Variable(property.id)],
        )
        .getSingle();
    expect(raw.read<String>('report_required'), 'required');
    expect(PropertyFields.of(read).reportDue, MonthDay(4, 30));
  });

  test(
    'S02-5: a new property defaults to report "unknown" with no due date',
    () async {
      final property = await data.property();
      expect(property.reportRequired, ReportRequirement.unknown);
      expect(property.reportDueMonth, isNull);
      expect(PropertyFields.of(property).reportDue, isNull);
    },
  );

  test(
    'S02-5: copyWith keeps fields it isn\'t given and clears ones set to null',
    () {
      final fields = PropertyFields(
        name: 'Home Ranch',
        county: 'Llano County',
        countyFips: '48299',
        reportDue: MonthDay(4, 30),
      );
      final copy = fields.copyWith(countyFips: null, name: 'Other');
      expect(copy.name, 'Other');
      expect(copy.county, 'Llano County');
      expect(copy.countyFips, isNull);
      expect(copy.reportDue, MonthDay(4, 30));
    },
  );
}
