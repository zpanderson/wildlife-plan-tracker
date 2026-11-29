// QA tests for S02-5 AC1, AC3 and AC4: the version 2 schema on a new
// database.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';

import 'data_test_helpers.dart';

Matcher get throwsConstraint => throwsA(
  isA<SqliteException>().having(
    (e) => e.message,
    'message',
    anyOf(
      contains('CHECK constraint failed'),
      contains('NOT NULL constraint failed'),
    ),
  ),
);

void main() {
  late TestData data;
  setUp(() => data = TestData());
  tearDown(() => data.close());

  Future<Map<String, String>> columns(String table) async => {
    for (final c
        in await data.db.customSelect('PRAGMA table_info($table)').get())
      c.read<String>('name'):
          '${c.data['type']} notnull=${c.data['notnull']} '
          'default=${c.data['dflt_value']}',
  };

  test('QA S02-5 AC1: the new columns have the types, nullability and defaults of the notes', () async {
    final properties = await columns('properties');
    expect(properties['county_fips'], 'TEXT notnull=0 default=null');
    for (final name in [
      'appraisal_district_website',
      'appraisal_district_phone',
      'appraisal_district_address',
      'ecoregion_key',
    ]) {
      expect(properties[name], 'TEXT notnull=0 default=null', reason: name);
    }
    expect(properties['report_required'], "TEXT notnull=1 default='unknown'");
    expect(properties['report_due_month'], 'INTEGER notnull=0 default=null');
    expect(properties['report_due_day'], 'INTEGER notnull=0 default=null');

    final versions = await columns('plan_versions');
    expect(versions['based_on_version_id'], 'TEXT notnull=0 default=null');
    expect(versions['prepared_by_owner'], 'INTEGER notnull=1 default=0');
    expect(versions.containsKey('source_document_id'), isFalse);

    final links = await columns('plan_documents');
    expect(links['plan_version_id'], 'TEXT notnull=1 default=null');
    expect(links['document_id'], 'TEXT notnull=1 default=null');
    expect(links['position'], 'INTEGER notnull=1 default=null');

    final changes = await columns('changes');
    for (final name in ['table_name', 'row_id', 'field']) {
      expect(changes[name], 'TEXT notnull=1 default=null', reason: name);
    }
    expect(changes['old_value'], 'TEXT notnull=0 default=null');
    expect(changes['new_value'], 'TEXT notnull=0 default=null');

    final reminders = await columns('reminders');
    expect(reminders['owner_id'], 'TEXT notnull=1 default=null');
    expect(reminders['weekdays'], "TEXT notnull=1 default='[]'");
    expect(reminders['enabled'], 'INTEGER notnull=1 default=1');
    expect(reminders['time_of_day'], 'INTEGER notnull=1 default=null');
    expect(reminders['day_of_month'], 'INTEGER notnull=0 default=null');

    for (final table in ['plan_documents', 'changes', 'reminders']) {
      final c = await columns(table);
      expect(c['id'], 'TEXT notnull=1 default=null', reason: table);
      expect(c['created_at'], 'TEXT notnull=1 default=null', reason: table);
      expect(c['deleted_at'], 'TEXT notnull=0 default=null', reason: table);
    }
  });

  test('QA S02-5 AC1: the two indexes cover the notes\' columns, and position is not unique', () async {
    Future<List<String>> indexColumns(String index) async => [
      for (final c
          in await data.db.customSelect('PRAGMA index_info($index)').get())
        c.read<String>('name'),
    ];
    expect(await indexColumns('plan_documents_version_position'), [
      'plan_version_id',
      'position',
    ]);
    expect(await indexColumns('changes_table_row'), ['table_name', 'row_id']);
    final unique = await data.db
        .customSelect(
          "SELECT name FROM pragma_index_list('plan_documents') WHERE \"unique\" = 1 "
          "AND origin <> 'pk'",
        )
        .get();
    expect(unique, isEmpty);

    // Two links at the same position can exist in the middle of a reorder.
    final property = await data.property();
    final draft = await data.plans.getOrCreateDraft(property.id);
    for (final name in ['a.pdf', 'b.pdf']) {
      final document = await data.documents.add(
        propertyId: property.id,
        kind: DocumentKind.planSource,
        fileName: name,
        localPath: 'documents/$name',
      );
      await data.db.customStatement(
        'INSERT INTO plan_documents (id, created_at, created_by, updated_at, '
        'updated_by, plan_version_id, document_id, position) VALUES (?, '
        "'2026-01-01T00:00:00.000Z', 'u', '2026-01-01T00:00:00.000Z', 'u', ?, ?, 1)",
        [newId(), draft.id, document.id],
      );
    }
    expect(await data.rawCount('plan_documents', 'position = 1'), 2);
  });

  group('QA S02-5 AC3: CHECKs', () {
    late Property property;
    setUp(() async => property = await data.property());

    Future<void> setProperty(
      String assignments, [
      List<Object?> args = const [],
    ]) => data.db.customStatement(
      'UPDATE properties SET $assignments WHERE id = ?',
      [...args, property.id],
    );

    test(
      'QA S02-5 AC3: each month\'s last day passes and the next day fails',
      () async {
        const longest = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
        for (var month = 1; month <= 12; month++) {
          final last = longest[month - 1];
          await setProperty('report_due_month = ?, report_due_day = ?', [
            month,
            last,
          ]);
          await setProperty('report_due_month = ?, report_due_day = ?', [
            month,
            1,
          ]);
          await expectLater(
            setProperty('report_due_month = ?, report_due_day = ?', [
              month,
              last + 1,
            ]),
            throwsConstraint,
            reason: '$month/${last + 1}',
          );
          await expectLater(
            setProperty('report_due_month = ?, report_due_day = ?', [month, 0]),
            throwsConstraint,
            reason: '$month/0',
          );
        }
        for (final (month, day) in [(0, 1), (13, 1), (-1, 1), (2, -1)]) {
          await expectLater(
            setProperty('report_due_month = ?, report_due_day = ?', [
              month,
              day,
            ]),
            throwsConstraint,
            reason: '$month/$day',
          );
        }
      },
    );

    test('QA S02-5 AC3: report_required can\'t be NULL or another case, and county_fips needs exactly 48 and three digits', () async {
      for (final bad in ['Required', 'REQUIRED', 'not_required', 'maybe', '']) {
        await expectLater(
          setProperty('report_required = ?', [bad]),
          throwsConstraint,
          reason: bad,
        );
      }
      await expectLater(
        setProperty('report_required = NULL'),
        throwsConstraint,
      );
      for (final ok in ['48001', '48507', '48299']) {
        await setProperty('county_fips = ?', [ok]);
      }
      for (final bad in [
        '48A01',
        '4829',
        '47001',
        ' 48299',
        '48299 ',
        '048299',
        '48.99',
        'x',
      ]) {
        await expectLater(
          setProperty('county_fips = ?', [bad]),
          throwsConstraint,
          reason: bad,
        );
      }
    });

    test('QA S02-5 AC3: prepared_by_owner true needs a NULL preparer (an empty string fails too)', () async {
      final draft = await data.plans.getOrCreateDraft(property.id);
      Future<void> setVersion(String assignments) => data.db.customStatement(
        'UPDATE plan_versions SET $assignments WHERE id = ?',
        [draft.id],
      );
      await setVersion('prepared_by_owner = 1, preparer = NULL');
      await expectLater(setVersion("preparer = ''"), throwsConstraint);
      await expectLater(setVersion("preparer = 'Jane'"), throwsConstraint);
      await expectLater(setVersion('prepared_by_owner = 2'), throwsConstraint);
      await setVersion("prepared_by_owner = 0, preparer = 'Jane'");
    });
  });

  test('QA S02-5 AC4: notRequired and unknown are stored by name, and every new field round-trips through create, update and PropertyFields.of', () async {
    final created = await data.properties.create(
      PropertyFields(
        name: 'Home Ranch',
        county: 'DeWitt County',
        countyFips: '48123',
        appraisalDistrict: 'DeWitt Appraisal District',
        appraisalDistrictWebsite: 'http://www.dewittcad.org/',
        appraisalDistrictPhone: '(361) 275-5753',
        appraisalDistrictAddress: '103 E. Bailey St., Cuero, TX 77954-2400',
        ecoregion: 'Blackland Prairies',
        ecoregionKey: 'blackland_prairies',
        reportRequired: ReportRequirement.notRequired,
        reportDue: MonthDay(2, 29),
      ),
    );
    Future<String> rawRequired() async =>
        (await data.db
                .customSelect(
                  'SELECT report_required FROM properties WHERE id = ?',
                  variables: [Variable(created.id)],
                )
                .getSingle())
            .read<String>('report_required');
    expect(await rawRequired(), 'notRequired');
    final copy = PropertyFields.of(created);
    expect(copy.countyFips, '48123');
    expect(
      copy.appraisalDistrictAddress,
      '103 E. Bailey St., Cuero, TX 77954-2400',
    );
    expect(copy.ecoregionKey, 'blackland_prairies');
    expect(copy.reportRequired, ReportRequirement.notRequired);
    expect(copy.reportDue, MonthDay(2, 29));

    // Saving the same fields back changes nothing but the stamps.
    data.stamps.advance(const Duration(minutes: 1));
    final same = await data.properties.update(created.id, copy);
    expect(PropertyFields.of(same).reportDue, MonthDay(2, 29));
    expect(same.countyFips, '48123');

    final cleared = await data.properties.update(
      created.id,
      copy.copyWith(reportRequired: ReportRequirement.unknown, reportDue: null),
    );
    expect(await rawRequired(), 'unknown');
    expect(cleared.reportDueMonth, isNull);
    expect(cleared.reportDueDay, isNull);
    expect(cleared.countyFips, '48123');
  });
}
