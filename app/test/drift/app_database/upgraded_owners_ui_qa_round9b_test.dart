// QA, Sprint 3 round 9b: S03-29 batch 1 on a property upgraded from
// v0.2.0. A version 2 database is built from the committed v2 schema,
// filled with raw SQL as v0.2.0 left it (owners and account numbers as
// JSON lists on the property), upgraded by the app's own AppDatabase
// (S03-7 makes the owner and account rows), and its rows are copied as
// they are into the widget test's database. Property details and Edit
// property then show and edit them.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';
import 'generated/schema.dart';
import 'generated/schema_v2.dart' as v2;

const _user = 'local:11111111-2222-4333-8444-555555555555';
const _t0 = '2025-03-14T10:30:15.123Z';
const _t1 = '2025-12-31T23:59:59.999Z';

const _tables = ['properties', 'property_owners', 'appraisal_accounts'];

/// The upgraded rows of [_tables], as SQLite stores them.
late Map<String, List<Map<String, Object?>>> _upgraded;

Future<void> _upgrade() async {
  final verifier = SchemaVerifier(GeneratedHelper());
  final schema = await verifier.schemaAt(2);
  final old = v2.DatabaseAtV2(schema.newConnection());
  Future<void> property(
    String id,
    String name, {
    String? county,
    String? fips,
    String? district,
    required String owners,
    required String accounts,
  }) => old.customStatement(
    'INSERT INTO properties (id, created_at, created_by, updated_at, '
    'updated_by, name, county, county_fips, appraisal_district, '
    'total_acres, account_numbers, owners) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      id,
      _t0,
      _user,
      _t1,
      _user,
      name,
      county,
      fips,
      district,
      250.0,
      accounts,
      owners,
    ],
  );
  // Picked from the directory in v0.2.0: County Llano with its FIPS code.
  await property(
    'p-hilltop',
    'Hilltop Ranch',
    county: 'Llano County',
    fips: llanoFips,
    district: 'Llano Appraisal District',
    owners: '["Jane Doe","John Doe"]',
    accounts: '["R12345","R 678"]',
  );
  // Sprint 1's free-text County, with no FIPS code.
  await property(
    'p-old',
    'Old Place',
    county: 'Llano',
    owners: '["Pat Roe"]',
    accounts: '["A1"]',
  );
  await old.close();
  final db = AppDatabase(schema.newConnection());
  await verifier.migrateAndValidate(db, 3);
  _upgraded = {
    for (final table in _tables)
      table: [
        for (final row
            in await db.customSelect('SELECT * FROM $table ORDER BY id').get())
          Map.of(row.data),
      ],
  };
  await db.close();
}

/// Copies the upgraded rows into [app]'s database, as they are.
Future<void> _copyInto(TestApp app) async {
  for (final table in _tables) {
    for (final row in _upgraded[table]!) {
      final columns = row.keys.toList();
      await app.db.customStatement(
        'INSERT INTO $table (${columns.join(', ')}) '
        'VALUES (${List.filled(columns.length, '?').join(', ')})',
        [for (final c in columns) row[c]],
      );
    }
  }
}

Future<Map<String, List<Map<String, Object?>>>> _rows(TestApp app) async => {
  for (final table in _tables)
    table: [
      for (final row
          in await app.db
              .customSelect('SELECT * FROM $table ORDER BY id')
              .get())
        Map.of(row.data),
    ],
};

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(_upgrade);

  test('QA S03-29 with S03-7: the upgrade made the owner and account rows '
      'this round\'s UI tests read', () {
    expect(
      [
        for (final o in _upgraded['property_owners']!)
          (o['property_id'], o['position'], o['name']),
      ],
      unorderedEquals([
        ('p-hilltop', 1, 'Jane Doe'),
        ('p-hilltop', 2, 'John Doe'),
        ('p-old', 1, 'Pat Roe'),
      ]),
    );
    expect(
      [
        for (final a in _upgraded['appraisal_accounts']!)
          (a['property_id'], a['account_number'], a['county_fips']),
      ],
      unorderedEquals([
        ('p-hilltop', 'R12345', llanoFips),
        ('p-hilltop', 'R 678', llanoFips),
        ('p-old', 'A1', null),
      ]),
    );
  });

  testWidgets('QA S03-29 (upgrade): Property details shows a v0.2.0 '
      'property\'s owners and accounts, upgraded, with no advice', (
    tester,
  ) async {
    useScreenSize(tester, height: 2600);
    final app = TestApp();
    await _copyInto(app);
    final property = (await app.properties.getById('p-hilltop'))!;
    await openDetails(tester, app, property);
    expect(find.text('R12345 · Llano County'), findsOneWidget);
    expect(find.text('R 678 · Llano County'), findsOneWidget);
    expect(find.textContaining("isn't one of this property's"), findsNothing);
    expect(find.textContaining('This account has no county'), findsNothing);
    expect(find.text('Jane Doe'), findsOneWidget);
    expect(find.text('John Doe'), findsOneWidget);
    expect(find.text('No mailing address'), findsNWidgets(2));
    expect(find.text('No phone'), findsNWidgets(2));
    expect(
      find.descendant(
        of: find
            .ancestor(
              of: find.text('Additional counties'),
              matching: find.byType(Column),
            )
            .first,
        matching: find.text('None'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('QA S03-29 (upgrade): Edit property shows the upgraded owners '
      'and accounts; Save with no change writes nothing; then an owner\'s '
      'mailing address and a new account save, the others keep their '
      'stamps', (tester) async {
    useScreenSize(tester, height: 2600);
    final app = TestApp();
    await _copyInto(app);
    final property = (await app.properties.getById('p-hilltop'))!;
    // The upgraded property's ecoregion and address are unset, so the form
    // has nothing to match or prefill into the stored row.
    final before = await _rows(app);
    await openEdit(tester, app, property);
    expect(textIn(tester, 'Name', index: 1), 'Jane Doe');
    expect(textIn(tester, 'Name', index: 2), 'John Doe');
    // A stored owner's State shows as stored (none); a new card gets "TX".
    expect(textIn(tester, 'State', index: 1), '');
    expect(textIn(tester, 'Account number'), 'R12345');
    expect(textIn(tester, 'Account number', index: 1), 'R 678');
    // One county: no dropdown.
    expect(accountCountyDropdowns(), findsNothing);
    await saveForm(tester);
    expect(find.text('Edit property'), findsNothing);
    expect(await _rows(app), before);

    app.now = app.now.add(const Duration(days: 1));
    await tapHomeMenu(tester, 'Edit property');
    await typeIn(tester, 'Street or PO box', 'PO Box 12');
    await typeIn(tester, 'City', 'Llano', index: 1);
    await typeIn(tester, 'State', 'tx', index: 1);
    await typeIn(tester, 'ZIP', '786431234', index: 1);
    await tapVisible(tester, find.text('Add account number'));
    await typeIn(tester, 'Account number', 'r 12345', index: 2);
    await saveForm(tester);
    // "r 12345" repeats R12345 in Llano: Save waits.
    expect(
      errorUnder(tester, 'Account number', index: 2),
      'This account number is already listed',
    );
    await typeIn(tester, 'Account number', 'R999', index: 2);
    await saveForm(tester);
    expect(find.text('Edit property'), findsNothing);

    final owners = await app.owners.getForProperty(property.id);
    final jane = owners.first;
    expect(
      (
        jane.mailingStreet,
        jane.mailingCity,
        jane.mailingState,
        jane.mailingZip,
      ),
      ('PO Box 12', 'Llano', 'TX', '78643-1234'),
    );
    final after = await _rows(app);
    final john = after['property_owners']!.singleWhere(
      (o) => o['name'] == 'John Doe',
    );
    expect(
      john,
      before['property_owners']!.singleWhere((o) => o['name'] == 'John Doe'),
    );
    expect(john['updated_at'], _t1);
    final accounts = await app.accounts.getForProperty(property.id);
    expect(
      [for (final a in accounts) (a.accountNumber, a.countyFips)],
      [('R12345', llanoFips), ('R 678', llanoFips), ('R999', llanoFips)],
    );
    final saved = (await app.properties.getById(property.id))!;
    expect(saved.owners, ['Jane Doe', 'John Doe']);
    expect(saved.accountNumbers, ['R12345', 'R 678', 'R999']);
    expect(saved.updatedAt.toUtc().toIso8601String(), _t1);
  });

  testWidgets('QA S03-29 (upgrade): a Sprint 1 property\'s account with no '
      'county shows no advice while the property has no counties; picking '
      'County Llano in Edit property stores it in Llano (section 1)', (
    tester,
  ) async {
    useScreenSize(tester, height: 2600);
    final app = TestApp();
    await _copyInto(app);
    final property = (await app.properties.getById('p-old'))!;
    await openDetails(tester, app, property);
    expect(find.text('A1'), findsOneWidget);
    expect(find.textContaining('This account has no county'), findsNothing);
    await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
    expect(accountCountyDropdowns(), findsNothing);
    await pickCounty(tester, 'Llano', 'Llano County');
    expect(accountCountyDropdowns(), findsNothing);
    await saveForm(tester);
    expect(find.text('A1 · Llano County'), findsOneWidget);
    final account = (await app.accounts.getForProperty(property.id)).single;
    expect(account.countyFips, llanoFips);
    expect(
      (await app.owners.getForProperty(property.id)).single.name,
      'Pat Roe',
    );
  });
}
