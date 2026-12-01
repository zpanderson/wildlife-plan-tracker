// S03-29 AC26 (O17, O18, Q110, Q111): the property form's account rows,
// each naming its county; a county that isn't the property's, or none, is
// highlighted with advice and never blocks Save.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

const _repeat = 'This account number is already listed';
const _burnetAdvice =
    "Burnet County isn't one of this property's counties. Each account should "
    "name one of them, for its appraisal district's forms. Choose another "
    'county, remove the account, or add Burnet County back under Additional '
    'counties.';
const _llanoAdvice =
    "Llano County isn't one of this property's counties. Each account should "
    "name one of them, for its appraisal district's forms. Choose another "
    'county, remove the account, or add Llano County back under Additional '
    'counties.';
const _noCountyAdvice =
    'This account has no county. Each account should name one of this '
    "property's counties, for its appraisal district's forms. Choose one.";
const _noCountyDetails =
    'This account has no county. Each account should name one of this '
    "property's counties, for its appraisal district's forms. Edit the "
    'property to choose one.';

/// Llano, picked from the directory.
const _llano = PropertyFields(
  name: 'Home Ranch',
  county: 'Llano County',
  countyFips: llanoFips,
  appraisalDistrict: 'Llano Appraisal District',
);

Finder get _highlights => find.byKey(const ValueKey('account-row-highlight'));

Finder adviceOf(String number) =>
    find.byKey(ValueKey('account-county-advice-$number'));

Future<List<AppraisalAccount>> accountsOf(TestApp app, String id) =>
    app.accounts.getForProperty(id);

void main() {
  testWidgets('S03-29 AC26: with County Llano and Additional counties '
      'Burnet, each row has a "County" dropdown listing Llano County and '
      'Burnet County, in that order; a new row is preset to Llano County', (
    tester,
  ) async {
    useScreenSize(tester);
    final app = TestApp();
    final property = await app.propertyService.save(
      fields: _llano.copyWith(additionalCounties: [burnetFips]),
      accounts: const [AccountFields(number: 'R1', countyFips: burnetFips)],
    );
    await openEdit(tester, app, property);
    expect(find.text('Appraisal account numbers'), findsOneWidget);
    expect(textField('Account number'), findsOneWidget);
    expect(find.byTooltip('Remove account number'), findsOneWidget);
    expect(accountCountyItems(tester), ['Llano County', 'Burnet County']);
    expect(accountCountyShown(tester), 'Burnet County');
    await tapVisible(tester, find.text('Add account number'));
    expect(accountCountyDropdowns(), findsNWidgets(2));
    expect(accountCountyShown(tester, index: 1), 'Llano County');
    await typeIn(tester, 'Account number', 'R2', index: 1);
    await saveForm(tester);
    final accounts = await accountsOf(app, property.id);
    expect(
      [for (final a in accounts) (a.accountNumber, a.countyFips)],
      [('R1', burnetFips), ('R2', llanoFips)],
    );
    expect(_highlights, findsNothing);
  });

  testWidgets('S03-29 AC26: with only County Llano no row has a dropdown and '
      'Save stores every account in Llano; with no County and no additional '
      'counties, accounts are saved with no county', (tester) async {
    useScreenSize(tester);
    final app = TestApp();
    await openAdd(tester, app);
    await typeIn(tester, 'Name', 'Home Ranch');
    await tapVisible(tester, find.text('Add account number'));
    await typeIn(tester, 'Account number', 'R0');
    expect(accountCountyDropdowns(), findsNothing);
    expect(_highlights, findsNothing);
    await pickCounty(tester, 'Llano', 'Llano County');
    await tapVisible(tester, find.text('Add account number'));
    await typeIn(tester, 'Account number', 'R1', index: 1);
    expect(accountCountyDropdowns(), findsNothing);
    await saveForm(tester);
    final property = (await app.properties.getAll()).single;
    expect(
      [for (final a in await accountsOf(app, property.id)) a.countyFips],
      [llanoFips, llanoFips],
    );

    final bare = await app.addProperty('Bare Ranch');
    await app.setLastProperty(bare.id);
    await tester.pumpAndSettle();
    await tapHomeMenu(tester, 'Edit property');
    await tapVisible(tester, find.text('Add account number'));
    await typeIn(tester, 'Account number', 'B1');
    expect(accountCountyDropdowns(), findsNothing);
    expect(_highlights, findsNothing);
    await saveForm(tester);
    final [b1] = await accountsOf(app, bare.id);
    expect(b1.countyFips, isNull);
  });

  testWidgets('S03-29 AC26: "R12345" in Llano and "r 12345" in Burnet both '
      'save; changing the second to Llano shows the repeat error', (
    tester,
  ) async {
    useScreenSize(tester);
    final app = TestApp();
    final property = await app.properties.create(
      _llano.copyWith(additionalCounties: [burnetFips]),
    );
    await openEdit(tester, app, property);
    await tapVisible(tester, find.text('Add account number'));
    await typeIn(tester, 'Account number', 'R12345');
    await tapVisible(tester, find.text('Add account number'));
    await typeIn(tester, 'Account number', 'r 12345', index: 1);
    expect(errorUnder(tester, 'Account number', index: 1), _repeat);
    await chooseInDropdown(
      tester,
      accountCountyDropdown(index: 1),
      'Burnet County',
    );
    expect(errorUnder(tester, 'Account number', index: 1), isNull);
    await saveForm(tester);
    expect(
      [
        for (final a in await accountsOf(app, property.id))
          (a.accountNumber, a.countyFips),
      ],
      [('R12345', llanoFips), ('r 12345', burnetFips)],
    );

    await tapHomeMenu(tester, 'Edit property');
    expect(accountCountyShown(tester, index: 1), 'Burnet County');
    await chooseInDropdown(
      tester,
      accountCountyDropdown(index: 1),
      'Llano County',
    );
    expect(errorUnder(tester, 'Account number', index: 1), _repeat);
    await saveForm(tester);
    expect(appBarText('Edit property'), findsOneWidget);
  });

  testWidgets('S03-29 AC26 (O18): removing Burnet County keeps R2 in Burnet, '
      'listed last as "(not on this property)", highlighted with advice and '
      'no error; Save works, and Property details shows the advice', (
    tester,
  ) async {
    useScreenSize(tester);
    final app = TestApp();
    final property = await app.propertyService.save(
      fields: _llano.copyWith(additionalCounties: [burnetFips]),
      accounts: const [
        AccountFields(number: 'R1', countyFips: llanoFips),
        AccountFields(number: 'R2', countyFips: burnetFips),
      ],
    );
    await openEdit(tester, app, property);
    expect(accountCountyDropdowns(), findsNWidgets(2));
    expect(_highlights, findsNothing);
    await tapVisible(tester, find.byTooltip('Remove Burnet County'));
    expect(accountCountyDropdowns(), findsOneWidget);
    expect(accountCountyItems(tester), [
      'Llano County',
      'Burnet County (not on this property)',
    ]);
    expect(accountCountyShown(tester), 'Burnet County (not on this property)');
    expect(_highlights, findsOneWidget);
    expect(
      find.descendant(of: _highlights, matching: find.text('R2')),
      findsOneWidget,
    );
    expect(find.text(_burnetAdvice), findsOneWidget);
    expect(find.text('Recommendation'), findsOneWidget);
    expect(errorUnder(tester, 'Account number', index: 1), isNull);

    // Adding Burnet County back clears it, and R2 is in Burnet again.
    await addAdditionalCounty(tester, 'Burnet', 'Burnet County');
    expect(_highlights, findsNothing);
    expect(find.text(_burnetAdvice), findsNothing);
    expect(accountCountyShown(tester, index: 1), 'Burnet County');
    // Removed again, then choosing Llano County clears it.
    await tapVisible(tester, find.byTooltip('Remove Burnet County'));
    expect(find.text(_burnetAdvice), findsOneWidget);
    await chooseInDropdown(tester, accountCountyDropdown(), 'Llano County');
    expect(_highlights, findsNothing);
    expect(find.text(_burnetAdvice), findsNothing);
    // Both rows are in Llano, the one county: no dropdown.
    expect(accountCountyDropdowns(), findsNothing);
    await saveForm(tester);
    expect((await accountsOf(app, property.id))[1].countyFips, llanoFips);
  });

  testWidgets('S03-29 AC26 (O18): Save with R2 left in a removed Burnet '
      'County stores the property without Burnet and R2 still in Burnet; '
      'removing R2 instead clears the advice', (tester) async {
    useScreenSize(tester);
    final app = TestApp();
    final property = await app.propertyService.save(
      fields: _llano.copyWith(additionalCounties: [burnetFips]),
      accounts: const [
        AccountFields(number: 'R1', countyFips: llanoFips),
        AccountFields(number: 'R2', countyFips: burnetFips),
      ],
    );
    await openDetails(tester, app, property);
    await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
    await tapVisible(tester, find.byTooltip('Remove Burnet County'));
    expect(find.text(_burnetAdvice), findsOneWidget);
    await saveForm(tester);
    expect(find.byType(PropertyDetailsScreen), findsOneWidget);
    final saved = (await app.properties.getById(property.id))!;
    expect(PropertyFields.of(saved).additionalCounties, isEmpty);
    expect(
      [
        for (final a in await accountsOf(app, property.id))
          (a.accountNumber, a.countyFips),
      ],
      [('R1', llanoFips), ('R2', burnetFips)],
    );
    expect(find.text('R2 · Burnet County'), findsOneWidget);
    expect(
      find.textContaining(
        "Burnet County isn't one of this property's counties.",
      ),
      findsOneWidget,
    );

    await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
    expect(find.text(_burnetAdvice), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Remove account number').at(1));
    expect(find.text(_burnetAdvice), findsNothing);
    expect(_highlights, findsNothing);
  });

  testWidgets('S03-29 AC26: changing County from Llano to Burnet keeps the '
      'account in Llano, highlighted with the Llano advice; Edit shows it '
      'again; choosing Burnet then saving clears it', (tester) async {
    useScreenSize(tester);
    final app = TestApp();
    final property = await app.propertyService.save(
      fields: _llano,
      accounts: const [AccountFields(number: 'R1', countyFips: llanoFips)],
    );
    await openEdit(tester, app, property);
    expect(accountCountyDropdowns(), findsNothing);
    await pickCounty(tester, 'Burnet', 'Burnet County');
    expect(accountCountyItems(tester), [
      'Burnet County',
      'Llano County (not on this property)',
    ]);
    expect(accountCountyShown(tester), 'Llano County (not on this property)');
    expect(_highlights, findsOneWidget);
    expect(find.text(_llanoAdvice), findsOneWidget);
    await saveForm(tester);
    final [account] = await accountsOf(app, property.id);
    expect(account.countyFips, llanoFips);
    expect((await app.properties.getById(property.id))!.countyFips, burnetFips);

    await tapHomeMenu(tester, 'Edit property');
    expect(_highlights, findsOneWidget);
    expect(find.text(_llanoAdvice), findsOneWidget);
    await chooseInDropdown(tester, accountCountyDropdown(), 'Burnet County');
    expect(_highlights, findsNothing);
    await saveForm(tester);
    final [moved] = await accountsOf(app, property.id);
    expect(moved.countyFips, burnetFips);
    await tapHomeMenu(tester, 'Edit property');
    expect(_highlights, findsNothing);
    expect(accountCountyDropdowns(), findsNothing);
  });

  testWidgets('S03-29 AC26 (Q110, Q111): with no County and two additional '
      'counties, a stored and a new account with no county are highlighted '
      'with the no-county advice and no error, and save with no county; a '
      'repeat among them is an error', (tester) async {
    useScreenSize(tester);
    final app = TestApp();
    final property = await app.propertyService.save(
      fields: const PropertyFields(
        name: 'Home Ranch',
        additionalCounties: [burnetFips, sanSabaFips],
      ),
      accounts: const [AccountFields(number: 'R3')],
    );
    await openEdit(tester, app, property);
    expect(accountCountyItems(tester), ['Burnet County', 'San Saba County']);
    expect(accountCountyShown(tester), isNull);
    expect(_highlights, findsOneWidget);
    expect(adviceOf('R3'), findsOneWidget);
    expect(find.text(_noCountyAdvice), findsOneWidget);

    await tapVisible(tester, find.text('Add account number'));
    await typeIn(tester, 'Account number', 'R4', index: 1);
    expect(accountCountyShown(tester, index: 1), isNull);
    expect(_highlights, findsNWidgets(2));
    expect(find.text(_noCountyAdvice), findsNWidgets(2));
    expect(errorUnder(tester, 'Account number', index: 1), isNull);
    // Q111: two rows with no county repeat each other.
    await tapVisible(tester, find.text('Add account number'));
    await typeIn(tester, 'Account number', 'r3', index: 2);
    expect(errorUnder(tester, 'Account number', index: 2), _repeat);
    await tapVisible(tester, find.byTooltip('Remove account number').at(2));

    await saveForm(tester);
    expect(
      [
        for (final a in await accountsOf(app, property.id))
          (a.accountNumber, a.countyFips),
      ],
      [('R3', null), ('R4', null)],
    );
    await tapHomeMenu(tester, 'Property details');
    expect(find.text(_noCountyDetails), findsNWidgets(2));
    expect(find.text('R3'), findsOneWidget);
    expect(find.text('R4'), findsOneWidget);

    await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
    await chooseInDropdown(
      tester,
      accountCountyDropdown(index: 1),
      'San Saba County',
    );
    expect(_highlights, findsOneWidget);
    expect(adviceOf('R3'), findsOneWidget);
    expect(adviceOf('R4'), findsNothing);
  });

  testWidgets('S03-29 AC26: after Save, Edit property shows each row\'s '
      'number and county as saved', (tester) async {
    useScreenSize(tester);
    final app = TestApp();
    final property = await app.properties.create(
      _llano.copyWith(additionalCounties: [burnetFips, sanSabaFips]),
    );
    await openEdit(tester, app, property);
    for (final (i, number) in ['A-1', 'B-2', 'C-3'].indexed) {
      await tapVisible(tester, find.text('Add account number'));
      await typeIn(tester, 'Account number', number, index: i);
    }
    await chooseInDropdown(
      tester,
      accountCountyDropdown(index: 1),
      'Burnet County',
    );
    await chooseInDropdown(
      tester,
      accountCountyDropdown(index: 2),
      'San Saba County',
    );
    await saveForm(tester);
    await tapHomeMenu(tester, 'Edit property');
    expect(
      [for (var i = 0; i < 3; i++) textIn(tester, 'Account number', index: i)],
      ['A-1', 'B-2', 'C-3'],
    );
    expect(
      [for (var i = 0; i < 3; i++) accountCountyShown(tester, index: i)],
      ['Llano County', 'Burnet County', 'San Saba County'],
    );
    // The form passes each row's id back: the rows keep their ids.
    final before = await accountsOf(app, property.id);
    await typeIn(tester, 'Account number', 'B-22', index: 1);
    await saveForm(tester);
    final after = await accountsOf(app, property.id);
    expect([for (final a in after) a.id], [for (final a in before) a.id]);
    expect(after[1].accountNumber, 'B-22');
  });
}
