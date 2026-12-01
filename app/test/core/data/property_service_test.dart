// S03-29 AC3, AC5 and AC25: PropertyFields' new fields, and PropertyService
// saving a property with its owners and accounts in one transaction (D10).
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/high_fence.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';

import '../../support/test_app.dart' show FakeFileStore;
import 'data_test_helpers.dart';

const _llano = '48299';
const _burnet = '48053';
const _sanSaba = '48411';

Matcher refuses(String name, [String? message]) => throwsA(
  isA<ArgumentError>()
      .having((e) => e.name, 'name', name)
      .having((e) => e.message, 'message', message ?? anything),
);

/// Every field S03-29 adds, filled.
const _details = PropertyFields(
  name: 'Home Ranch',
  county: 'Llano County',
  countyFips: _llano,
  additionalCounties: [_burnet, _sanSaba],
  locationDescription: '12 miles north of Llano on SH 16',
  legalDescription: 'Abstract 123, Survey 45',
  highFence: HighFence.partial,
  highFenceNote: 'East side only',
  addressStreet: '1234 County Road 102',
  addressCity: 'Llano',
  addressState: 'TX',
  addressZip: '78643-1234',
);

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  Future<List<Map<String, Object?>>> rawRows(String table) async => [
    for (final row
        in await data.db.customSelect('SELECT * FROM $table ORDER BY id').get())
      Map.of(row.data),
  ];

  group('S03-29 AC3: PropertyFields', () {
    test('S03-29 AC3: the new fields round-trip through create, of and '
        'copyWith', () async {
      final property = await data.properties.create(_details);
      final fields = PropertyFields.of(property);
      expect(fields.additionalCounties, [_burnet, _sanSaba]);
      expect(fields.locationDescription, _details.locationDescription);
      expect(fields.legalDescription, _details.legalDescription);
      expect(fields.highFence, HighFence.partial);
      expect(fields.highFenceNote, 'East side only');
      expect(fields.addressStreet, '1234 County Road 102');
      expect(fields.addressCity, 'Llano');
      expect(fields.addressState, 'TX');
      expect(fields.addressZip, '78643-1234');
      expect(property.additionalCounties, '["48053","48411"]');

      final changed = fields.copyWith(
        additionalCounties: [_sanSaba],
        locationDescription: null,
        highFence: HighFence.yes,
        highFenceNote: null,
        addressZip: '78643',
      );
      expect(changed.additionalCounties, [_sanSaba]);
      expect(changed.locationDescription, isNull);
      expect(changed.legalDescription, _details.legalDescription);
      expect(changed.highFence, HighFence.yes);
      expect(changed.highFenceNote, isNull);
      expect(changed.addressZip, '78643');
      expect(changed.addressStreet, '1234 County Road 102');
    });

    test('S03-29 AC3: the wizard\'s Property step, which doesn\'t show them, '
        'saves them unchanged', () async {
      final property = await data.properties.create(_details);
      final service = _importService(data);
      final draft = await service.openDraft(property.id);
      await service.savePropertyStep(
        draft!.id,
        const PropertyStepValues(
          county: 'Llano County',
          countyFips: _llano,
          totalAcres: 640,
          startYear: 2026,
          preparedByOwner: false,
        ),
      );
      final saved = (await data.properties.getById(property.id))!;
      expect(saved.totalAcres, 640);
      final fields = PropertyFields.of(saved);
      expect(fields.additionalCounties, _details.additionalCounties);
      expect(fields.locationDescription, _details.locationDescription);
      expect(fields.highFence, _details.highFence);
      expect(fields.addressZip, _details.addressZip);
    });

    test('S03-29 AC3: validate runs AC1\'s rules on the new fields', () {
      final cases = <(PropertyFields, String, String)>[
        (
          PropertyFields(name: 'H', addressStreet: 'S' * 201),
          'addressStreet',
          'Use 200 characters or fewer',
        ),
        (
          PropertyFields(name: 'H', addressCity: 'C' * 101),
          'addressCity',
          'Use 100 characters or fewer',
        ),
        (
          const PropertyFields(name: 'H', addressState: 'ZZ'),
          'addressState',
          'Use a 2-letter state code, such as TX',
        ),
        (
          const PropertyFields(name: 'H', addressZip: '7864'),
          'addressZip',
          'Enter a 5-digit ZIP code, or ZIP+4 such as 78643-1234',
        ),
        (
          PropertyFields(name: 'H', locationDescription: 'L' * 501),
          'locationDescription',
          'Use 500 characters or fewer',
        ),
        (
          PropertyFields(name: 'H', legalDescription: 'D' * 10001),
          'legalDescription',
          'Use 10,000 characters or fewer',
        ),
        (
          PropertyFields(name: 'H', highFenceNote: 'H' * 501),
          'highFenceNote',
          'Use 500 characters or fewer',
        ),
      ];
      for (final (fields, name, message) in cases) {
        expect(fields.validate, refuses(name, message), reason: name);
      }
      // At the limits, and every field empty: valid.
      PropertyFields(
        name: 'H',
        addressStreet: 'S' * 200,
        addressCity: 'C' * 100,
        addressState: 'tx',
        addressZip: '786431234',
        locationDescription: 'L' * 500,
        legalDescription: 'D' * 10000,
        highFenceNote: 'H' * 500,
      ).validate();
      const PropertyFields(name: 'H').validate();
    });

    test('S03-29 AC3: validate refuses an additional county that isn\'t 48 '
        'and 3 digits, appears twice, or equals the County, with an '
        'ArgumentError naming the first failure (D11)', () {
      for (final fields in [
        const PropertyFields(name: 'H', additionalCounties: ['4805']),
        const PropertyFields(name: 'H', additionalCounties: ['47053']),
        const PropertyFields(name: 'H', additionalCounties: [_burnet, _burnet]),
        const PropertyFields(
          name: 'H',
          countyFips: _llano,
          additionalCounties: [_burnet, _llano],
        ),
      ]) {
        expect(
          fields.validate,
          refuses('additionalCounties'),
          reason: '${fields.additionalCounties}',
        );
      }
      expect(
        PropertyFields(
          name: 'N' * 101,
          additionalCounties: const ['4'],
        ).validate,
        refuses('name'),
      );
    });

    test('S03-29 AC3 (Q110): update checks the new fields only when they '
        'differ from the stored row', () async {
      final stored = await data.writer.insert(
        data.db.properties,
        PropertiesCompanion(
          name: const Value('Home Ranch'),
          countyFips: const Value(_llano),
          // A repeat and the County: only another writer could store these.
          additionalCounties: const Value('["48053","48053","48299"]'),
          addressZip: const Value('7864'),
          legalDescription: Value('D' * 10001),
        ),
        data.stamps.stamp,
      );
      final saved = await data.properties.update(
        stored.id,
        PropertyFields.of(stored).copyWith(totalAcres: 100.0),
      );
      expect(saved.totalAcres, 100);
      expect(saved.addressZip, '7864');
      expect(saved.additionalCounties, '["48053","48053","48299"]');
      await expectLater(
        data.properties.update(
          stored.id,
          PropertyFields.of(saved).copyWith(addressZip: '786'),
        ),
        refuses('addressZip'),
      );
      // Changing the County runs the "not the County" rule, which reads it.
      await expectLater(
        data.properties.update(
          stored.id,
          PropertyFields.of(saved).copyWith(countyFips: _burnet),
        ),
        refuses('additionalCounties'),
      );
    });

    test('S03-29 notes (D16): an additional_counties value that isn\'t a JSON '
        'list of strings reads as none and isn\'t rewritten until it '
        'changes', () async {
      final stored = await data.writer.insert(
        data.db.properties,
        const PropertiesCompanion(
          name: Value('Home Ranch'),
          additionalCounties: Value('{"not": "a list"}'),
        ),
        data.stamps.stamp,
      );
      final fields = PropertyFields.of(stored);
      expect(fields.additionalCounties, isEmpty);
      final saved = await data.properties.update(
        stored.id,
        fields.copyWith(totalAcres: 50.0),
      );
      expect(saved.additionalCounties, '{"not": "a list"}');
      final changed = await data.properties.update(
        stored.id,
        PropertyFields.of(saved).copyWith(additionalCounties: [_burnet]),
      );
      expect(changed.additionalCounties, '["48053"]');
    });

    test('S03-29 AC3: problems() covers the new fields, and no longer owners '
        'or account numbers', () {
      final problems = PropertyFields(
        name: 'Home Ranch',
        legalDescription: 'D' * 10001,
      ).problems();
      expect(problems.single.label, 'Legal description');
      expect(
        storedValueAdvice(problems.single.label, problems.single.message),
        const Advice.recommendation(
          'Legal description: Use 10,000 characters or fewer. This step keeps '
          'it as it is. Fix it in Edit property.',
        ),
      );
    });
  });

  group('S03-29 AC5: PropertyService.save', () {
    test('S03-29 AC5: creating returns the new property with its owners '
        'readable at once', () async {
      final property = await data.propertyService.save(
        fields: const PropertyFields(name: 'Home Ranch'),
        owners: const [
          OwnerFields(name: 'Jane Doe', mailingCity: 'Llano'),
          OwnerFields(name: 'John Doe'),
        ],
      );
      expect(property.name, 'Home Ranch');
      expect(property.owners, ['Jane Doe', 'John Doe']);
      final owners = await data.owners.getForProperty(property.id);
      expect([for (final o in owners) o.mailingCity], ['Llano', null]);
    });

    test('S03-29 AC5: when an owner fails its check, nothing is written, the '
        'property included', () async {
      await expectLater(
        data.propertyService.save(
          fields: const PropertyFields(name: 'Home Ranch'),
          owners: const [
            OwnerFields(name: 'Jane'),
            OwnerFields(name: 'JANE'),
          ],
        ),
        refuses('name', 'This owner is already listed'),
      );
      expect(await data.rawCount('properties'), 0);
      expect(await data.rawCount('property_owners'), 0);

      final property = await data.property();
      data.stamps.advance(const Duration(hours: 1));
      final before = await rawRows('properties');
      await expectLater(
        data.propertyService.save(
          propertyId: property.id,
          fields: PropertyFields.of(property).copyWith(totalAcres: 120.0),
          owners: [OwnerFields(name: 'O' * 101)],
        ),
        refuses('name', 'Use 100 characters or fewer'),
      );
      expect(await rawRows('properties'), before);
      expect(await data.rawCount('property_owners'), 0);
      expect(await data.rawCount('changes'), 0);
    });

    test('S03-29 AC5: updating writes the property, its owners and its '
        'accounts together', () async {
      final property = await data.property();
      final saved = await data.propertyService.save(
        propertyId: property.id,
        fields: PropertyFields.of(property).copyWith(totalAcres: 120.0),
        owners: const [OwnerFields(name: 'Jane Doe')],
        accounts: const [AccountFields(number: 'R1')],
      );
      expect(saved.totalAcres, 120);
      expect(saved.owners, ['Jane Doe']);
      expect(saved.accountNumbers, ['R1']);
    });
  });

  group('S03-29 AC25: accounts in the same transaction', () {
    test('S03-29 AC25: a new property with County 48299, additional county '
        '48053 and an account in 48053 saves in one call', () async {
      final property = await data.propertyService.save(
        fields: const PropertyFields(
          name: 'Home Ranch',
          county: 'Llano County',
          countyFips: _llano,
          additionalCounties: [_burnet],
        ),
        accounts: const [AccountFields(number: 'R1', countyFips: _burnet)],
      );
      final [account] = await data.accounts.getForProperty(property.id);
      expect(account.countyFips, _burnet);
      expect(property.accountNumbers, ['R1']);
    });

    test('S03-29 AC25 (O18): removing 48053 from the additional counties '
        'while an account still names it saves both; the account then gets '
        'the advice', () async {
      final property = await data.propertyService.save(
        fields: const PropertyFields(
          name: 'Home Ranch',
          countyFips: _llano,
          additionalCounties: [_burnet],
        ),
        accounts: const [AccountFields(number: 'R1', countyFips: _burnet)],
      );
      final [account] = await data.accounts.getForProperty(property.id);
      final saved = await data.propertyService.save(
        propertyId: property.id,
        fields: PropertyFields.of(property).copyWith(additionalCounties: []),
        accounts: [AccountFields.of(account)],
      );
      expect(PropertyFields.of(saved).additionalCounties, isEmpty);
      final [kept] = await data.accounts.getForProperty(property.id);
      expect(kept.countyFips, _burnet);
      expect(
        accountCountyAdvice(
          kept.countyFips,
          counties: accountCounties(
            countyFips: saved.countyFips,
            additionalCounties: const [],
          ),
          countyName: 'Burnet County',
          inForm: false,
        ),
        isNotNull,
      );
    });

    test('S03-29 AC25: an account that fails its own checks throws, and '
        'nothing is written, the property included', () async {
      await expectLater(
        data.propertyService.save(
          fields: const PropertyFields(name: 'Home Ranch', countyFips: _llano),
          accounts: const [
            AccountFields(number: 'R12345', countyFips: _llano),
            AccountFields(number: 'R12345', countyFips: _llano),
          ],
        ),
        refuses('number', 'This account number is already listed'),
      );
      expect(await data.rawCount('properties'), 0);
      expect(await data.rawCount('appraisal_accounts'), 0);
    });

    test('S03-29 notes (D16): with the County unchanged, the wizard\'s '
        'Property step leaves a stored list holding the County\'s code (a '
        'merge could leave one) as it is', () async {
      final stored = await data.writer.insert(
        data.db.properties,
        const PropertiesCompanion(
          name: Value('Home Ranch'),
          county: Value('Llano County'),
          countyFips: Value(_llano),
          additionalCounties: Value('["48299","48053"]'),
        ),
        data.stamps.stamp,
      );
      final service = _importService(data);
      final draft = await service.openDraft(stored.id);
      await service.savePropertyStep(
        draft!.id,
        const PropertyStepValues(
          county: 'Llano County',
          countyFips: _llano,
          totalAcres: 50,
          startYear: 2026,
        ),
      );
      final saved = (await data.properties.getById(stored.id))!;
      expect(saved.totalAcres, 50);
      expect(saved.additionalCounties, '["48299","48053"]');
    });

    test('S03-29 AC25: the wizard\'s Property step takes a County that is '
        'among the additional counties out of them, and leaves the accounts '
        'as they are', () async {
      final property = await data.propertyService.save(
        fields: const PropertyFields(
          name: 'Home Ranch',
          county: 'Llano County',
          countyFips: _llano,
          additionalCounties: [_burnet, _sanSaba],
        ),
        accounts: const [
          AccountFields(number: 'R1', countyFips: _llano),
          AccountFields(number: 'R2'),
        ],
      );
      final accountsBefore = await rawRows('appraisal_accounts');
      final service = _importService(data);
      final draft = await service.openDraft(property.id);
      await service.savePropertyStep(
        draft!.id,
        const PropertyStepValues(
          county: 'Burnet County',
          countyFips: _burnet,
          startYear: 2026,
          preparedByOwner: false,
        ),
      );
      final saved = (await data.properties.getById(property.id))!;
      expect(saved.countyFips, _burnet);
      expect(PropertyFields.of(saved).additionalCounties, [_sanSaba]);
      expect(await rawRows('appraisal_accounts'), accountsBefore);
      // R1 is now in a county that isn't the property's: advice only.
      final counties = accountCounties(
        countyFips: saved.countyFips,
        additionalCounties: PropertyFields.of(saved).additionalCounties,
      );
      expect(counties, [_burnet, _sanSaba]);
      expect(
        accountCountyAdvice(
          _llano,
          counties: counties,
          countyName: 'Llano County',
          inForm: false,
        ),
        isNotNull,
      );
      expect(withoutCounty(const [_burnet, _sanSaba], _burnet), [_sanSaba]);
    });
  });
}

PlanImportService _importService(TestData data) => PlanImportService(
  db: data.db,
  plans: data.plans,
  properties: data.properties,
  documents: data.documents,
  planDocuments: data.planDocuments,
  store: FakeFileStore(),
);
