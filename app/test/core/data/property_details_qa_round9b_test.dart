// QA, Sprint 3 round 9b: S03-29 batch 1 below the form. What blocks is
// only a value's own shape (O18, Q110, Q111); owners and accounts are
// written through RowWriter with the property in one transaction
// (PropertyService); unchanged items are neither checked nor stamped
// (S03-31 AC8); deleted items come back; another property's id is refused
// before anything is written; and the changes history names the property
// of each owner and account row (for sync).
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/property_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/high_fence.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';

import '../../support/test_app.dart' show FakeFileStore;
import 'data_test_helpers.dart';

const _llano = '48299';
const _burnet = '48053';
const _sanSaba = '48411';
const _repeat = 'This account number is already listed';

/// Every change the write path reports, for sync and history (S03-21).
class _RecordingSink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}

Matcher _refuses(String name, [Object? message]) => throwsA(
  isA<ArgumentError>()
      .having((e) => e.name, 'name', name)
      .having((e) => e.message, 'message', message ?? anything),
);

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  Future<List<Map<String, Object?>>> rows(String table) async => [
    for (final row
        in await data.db.customSelect('SELECT * FROM $table ORDER BY id').get())
      Map.of(row.data),
  ];

  /// A PropertyService whose writes are reported to [sink].
  PropertyService serviceWith(_RecordingSink sink) => PropertyService(
    db: data.db,
    properties: PropertyRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
      changeSink: sink,
    ),
    ownerRepository: PropertyOwnerRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
      changeSink: sink,
    ),
    accountRepository: AppraisalAccountRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
      changeSink: sink,
    ),
  );

  /// Every table S03-29 writes, as raw rows, to show nothing changed.
  Future<Map<String, List<Map<String, Object?>>>> snapshot() async => {
    for (final table in [
      'properties',
      'property_owners',
      'appraisal_accounts',
      'changes',
    ])
      table: await rows(table),
  };

  /// Home Ranch in Llano with Burnet as an additional county, two owners
  /// and three accounts, saved an hour before the test's writes.
  Future<Property> homeRanch() async {
    final property = await data.propertyService.save(
      fields: const PropertyFields(
        name: 'Home Ranch',
        county: 'Llano County',
        countyFips: _llano,
        additionalCounties: [_burnet],
      ),
      owners: const [
        OwnerFields(name: 'Jane Doe', mailingState: 'TX', mailingZip: '78643'),
        OwnerFields(name: 'John Doe'),
      ],
      accounts: const [
        AccountFields(number: 'R1', countyFips: _llano),
        AccountFields(number: 'R1', countyFips: _burnet),
        AccountFields(number: 'R2', countyFips: _llano),
      ],
    );
    data.stamps.advance(const Duration(hours: 1));
    return property;
  }

  group('QA S03-29 O18, Q110: mismatches never block', () {
    test('QA S03-29 AC24, AC25 (O18): an account whose county left the '
        'property, a new account with no county and a stored one with no '
        'county all save through the service, as given', () async {
      final property = await homeRanch();
      final stored = await data.accounts.getForProperty(property.id);
      final noCounty = (await data.seedAccounts(property.id, ['R9'])).single;
      await data.propertyService.save(
        propertyId: property.id,
        // Burnet leaves the property; R1 stays in Burnet.
        fields: PropertyFields.of((await data.properties.getById(property.id))!)
            .copyWith(additionalCounties: const []),
        accounts: [
          for (final a in stored) AccountFields.of(a),
          AccountFields.of(noCounty),
          const AccountFields(number: 'R10'),
        ],
      );
      final saved = await data.accounts.getForProperty(property.id);
      expect(
        [for (final a in saved) (a.accountNumber, a.countyFips)],
        [
          ('R1', _llano),
          ('R1', _burnet),
          ('R2', _llano),
          ('R9', null),
          ('R10', null),
        ],
      );
      final after = (await data.properties.getById(property.id))!;
      expect(PropertyFields.of(after).additionalCounties, isEmpty);
      // Advice for the three, Property details' words.
      final counties = accountCounties(
        countyFips: after.countyFips,
        additionalCounties: const [],
      );
      expect(
        accountCountyAdvice(
          _burnet,
          counties: counties,
          countyName: 'Burnet County',
          inForm: false,
        )?.text,
        "Burnet County isn't one of this property's counties. Each account "
        "should name one of them, for its appraisal district's forms. Edit "
        'the property to choose another county, remove the account, or add '
        'Burnet County back.',
      );
      final none = accountCountyAdvice(null, counties: counties, inForm: false);
      expect(none?.level, AdviceLevel.caution);
      expect(none?.kind, AdviceKind.recommendation);
      expect(none?.link, isNull);
      expect(
        none?.text,
        'This account has no county. Each account should name one of this '
        "property's counties, for its appraisal district's forms. Edit the "
        'property to choose one.',
      );
    });

    test('QA S03-29 AC24 (Q111, Q110): no county is one county for repeats '
        'below the form too: a new "r 9" beside a stored "R9" with no county '
        'is refused, and nothing is written; in Llano it saves', () async {
      final property = await homeRanch();
      final stored = await data.accounts.getForProperty(property.id);
      final noCounty = (await data.seedAccounts(property.id, ['R9'])).single;
      final before = await snapshot();
      await expectLater(
        data.propertyService.save(
          propertyId: property.id,
          fields: PropertyFields.of(
            (await data.properties.getById(property.id))!,
          ).copyWith(name: 'Hill Ranch'),
          owners: [
            for (final o in await data.owners.getForProperty(property.id))
              OwnerFields.of(o),
            const OwnerFields(name: 'Pat Roe'),
          ],
          accounts: [
            for (final a in stored) AccountFields.of(a),
            AccountFields.of(noCounty),
            const AccountFields(number: 'r 9'),
          ],
        ),
        _refuses('number', _repeat),
      );
      expect(await snapshot(), before);

      await data.propertyService.save(
        propertyId: property.id,
        fields: PropertyFields.of(
          (await data.properties.getById(property.id))!,
        ),
        accounts: [
          for (final a in stored) AccountFields.of(a),
          AccountFields.of(noCounty),
          const AccountFields(number: 'r 9', countyFips: _llano),
        ],
      );
      expect((await data.properties.getById(property.id))!.accountNumbers, [
        'R1',
        'R1',
        'R2',
        'R9',
        'r 9',
      ]);
    });

    test(
      'QA S03-29 AC7, AC14: "Partial" with no note saves through the '
      'service and gives the info advice; a blank note is stored as none',
      () async {
        final property = await data.propertyService.save(
          fields: PropertyFields(
            name: 'Home Ranch',
            highFence: HighFence.partial,
            highFenceNote: cleanMultiline('   \n  '),
          ),
        );
        expect(property.highFence, HighFence.partial);
        expect(property.highFenceNote, isNull);
        final advice = highFenceAdvice(
          property.highFence,
          property.highFenceNote,
        );
        expect(advice?.level, AdviceLevel.info);
        expect(advice?.kind, AdviceKind.recommendation);
        expect(
          advice?.text,
          "TPWD's wildlife management plan form asks you to describe a partial "
          'high fence.',
        );
        expect(highFenceAdvice(HighFence.partial, '  '), isNotNull);
        expect(highFenceAdvice(null, null), isNull);
      },
    );

    test(
      'QA S03-29 AC1, AC24: only a value\'s own shape blocks: a county '
      'code that isn\'t 48 and 3 digits, a 31-character number, a bad '
      'state or ZIP on an owner, each refused before anything is written',
      () async {
        final property = await homeRanch();
        final before = await snapshot();
        final fields = PropertyFields.of(
          (await data.properties.getById(property.id))!,
        ).copyWith(name: 'Changed');
        for (final (owners, accounts, name)
            in <(List<OwnerFields>, List<AccountFields>, String)>[
              (
                const [],
                const [AccountFields(number: 'R1', countyFips: '12345')],
                'countyFips',
              ),
              (const [], [AccountFields(number: 'R' * 31)], 'number'),
              (
                const [OwnerFields(name: 'A', mailingState: 'ZZ')],
                const [],
                'mailingState',
              ),
              (
                const [OwnerFields(name: 'A', mailingZip: '7864')],
                const [],
                'mailingZip',
              ),
              (
                const [
                  OwnerFields(
                    name: 'A',
                    phone: '0123456789012345678901234567890',
                  ),
                ],
                const [],
                'phone',
              ),
              (const [OwnerFields(name: '  ')], const [], 'name'),
            ]) {
          await expectLater(
            data.propertyService.save(
              propertyId: property.id,
              fields: fields,
              owners: owners,
              accounts: accounts,
            ),
            _refuses(name),
            reason: name,
          );
          expect(await snapshot(), before, reason: name);
        }
      },
    );
  });

  group('QA S03-29 AC4, AC24 (S03-31 AC8): unchanged items', () {
    test('QA S03-29 AC4, AC24: stored owners and accounts that break rules '
        '(a 101-character name, a repeated owner, "R#1", a repeat in Llano) '
        'are neither checked nor stamped when a save '
        'leaves them as they are; nothing is reported for them', () async {
      final property = await homeRanch();
      final badOwners = await data.seedOwners(property.id, [
        'O' * 101,
        'jane  doe',
      ]);
      await data.writer.insert(
        data.db.appraisalAccounts,
        AppraisalAccountsCompanion(
          propertyId: Value(property.id),
          position: const Value(4),
          accountNumber: const Value('R#1'),
          countyFips: const Value(_llano),
        ),
        data.stamps.stamp,
      );
      await data.writer.insert(
        data.db.appraisalAccounts,
        AppraisalAccountsCompanion(
          propertyId: Value(property.id),
          position: const Value(5),
          accountNumber: const Value('r2'),
          countyFips: const Value(_llano),
        ),
        data.stamps.stamp,
      );
      expect(badOwners, hasLength(2));
      data.stamps.advance(const Duration(hours: 1));
      final ownersBefore = await rows('property_owners');
      final accountsBefore = await rows('appraisal_accounts');
      final sink = _RecordingSink();

      await serviceWith(sink).save(
        propertyId: property.id,
        fields: PropertyFields.of((await data.properties.getById(property.id))!)
            .copyWith(totalAcres: 120.0),
        owners: [
          for (final o in await data.owners.getForProperty(property.id))
            OwnerFields.of(o),
        ],
        accounts: [
          for (final a in await data.accounts.getForProperty(property.id))
            AccountFields.of(a),
        ],
      );
      expect(await rows('property_owners'), ownersBefore);
      expect(await rows('appraisal_accounts'), accountsBefore);
      // Only the property's total acres is reported.
      expect(
        [for (final c in sink.changes) '${c.table.name}: ${c.fields.join()}'],
        ['properties: total_acres'],
      );

      // Changing one of the stored bad accounts checks it.
      final stored = await data.accounts.getForProperty(property.id);
      await expectLater(
        data.accounts.setAccounts(property.id, [
          for (final a in stored)
            a.accountNumber == 'R#1'
                ? AccountFields(id: a.id, number: 'R#1', countyFips: _burnet)
                : AccountFields.of(a),
        ]),
        _refuses('number'),
      );
    });

    test('QA S03-29 AC24: changing only an unchanged account\'s position '
        '(Move up for owners, a reorder for accounts) stamps it, but checks '
        'nothing, so a stored "R#1" can still move', () async {
      final property = await homeRanch();
      final bad = await data.seedAccounts(property.id, [
        'R#1',
      ], countyFips: _llano);
      data.stamps.advance(const Duration(hours: 1));
      final stored = await data.accounts.getForProperty(property.id);
      await data.accounts.setAccounts(property.id, [
        AccountFields.of(stored.last),
        for (final a in stored.take(stored.length - 1)) AccountFields.of(a),
      ]);
      final after = await data.accounts.getForProperty(property.id);
      expect(after.first.id, bad.single.id);
      expect(after.first.position, 1);
      expect(after.first.updatedAt.isAtSameMomentAs(data.stamps.now), isTrue);
    });
  });

  group('QA S03-29 AC4, AC24: ids', () {
    test('QA S03-29 AC4, AC24 (O18, Q110): a deleted owner and a deleted '
        'account named by id come back through the service, keeping their '
        'ids, with the derived lists following', () async {
      final property = await homeRanch();
      final owners = await data.owners.getForProperty(property.id);
      final accounts = await data.accounts.getForProperty(property.id);
      // Another writer removes John Doe and R2.
      await data.owners.setOwners(property.id, [OwnerFields.of(owners.first)]);
      await data.accounts.setAccounts(property.id, [
        for (final a in accounts.take(2)) AccountFields.of(a),
      ]);
      expect((await data.properties.getById(property.id))!.owners, [
        'Jane Doe',
      ]);
      data.stamps.advance(const Duration(minutes: 5));
      // A form opened before the delete saves them as they were.
      await data.propertyService.save(
        propertyId: property.id,
        fields: PropertyFields.of(property),
        owners: [for (final o in owners) OwnerFields.of(o)],
        accounts: [for (final a in accounts) AccountFields.of(a)],
      );
      final back = await data.owners.getForProperty(property.id);
      expect([for (final o in back) o.id], [for (final o in owners) o.id]);
      expect(back.last.deletedAt, isNull);
      expect(back.last.updatedAt.isAtSameMomentAs(data.stamps.now), isTrue);
      final backAccounts = await data.accounts.getForProperty(property.id);
      expect(
        [for (final a in backAccounts) a.id],
        [for (final a in accounts) a.id],
      );
      final saved = (await data.properties.getById(property.id))!;
      expect(saved.owners, ['Jane Doe', 'John Doe']);
      expect(saved.accountNumbers, ['R1', 'R1', 'R2']);
    });

    test('QA S03-29 AC4, AC24: another property\'s owner or account id, '
        'given to the service with a changed property, is refused and '
        'nothing is written, the property included', () async {
      final home = await homeRanch();
      final creek = await data.propertyService.save(
        fields: const PropertyFields(name: 'Creek Place', countyFips: _llano),
        owners: const [OwnerFields(name: 'Sam Poe')],
        accounts: const [AccountFields(number: 'C1', countyFips: _llano)],
      );
      final creekOwner = (await data.owners.getForProperty(creek.id)).single;
      final creekAccount = (await data.accounts.getForProperty(creek.id))
          .single;
      final before = await snapshot();
      final fields = PropertyFields.of(home).copyWith(name: 'Renamed');
      await expectLater(
        data.propertyService.save(
          propertyId: home.id,
          fields: fields,
          owners: [OwnerFields.of(creekOwner)],
        ),
        _refuses('owners', "Not this property's owner"),
      );
      expect(await snapshot(), before);
      await expectLater(
        data.propertyService.save(
          propertyId: home.id,
          fields: fields,
          accounts: [AccountFields.of(creekAccount)],
        ),
        _refuses('accounts', "Not this property's account"),
      );
      expect(await snapshot(), before);
      // A deleted owner of another property is refused too, not brought
      // back here.
      await data.owners.setOwners(creek.id, const []);
      final deletedElsewhere = await snapshot();
      await expectLater(
        data.owners.setOwners(home.id, [OwnerFields.of(creekOwner)]),
        _refuses('owners', "Not this property's owner"),
      );
      expect(await snapshot(), deletedElsewhere);
    });
  });

  group('QA S03-29 AC4, AC24 (D7): what the write path reports', () {
    test('QA S03-29 AC4, AC24: new, changed and removed owners and accounts '
        'are reported as changes of their own rows, each naming the '
        'property (for sync); the property itself, and the derived owners '
        'and account_numbers, are never reported', () async {
      final property = await homeRanch();
      final owners = await data.owners.getForProperty(property.id);
      final accounts = await data.accounts.getForProperty(property.id);
      final sink = _RecordingSink();
      await serviceWith(sink).save(
        propertyId: property.id,
        fields: PropertyFields.of(property),
        owners: [
          OwnerFields.of(owners.first),
          OwnerFields(id: owners.last.id, name: 'John Q. Doe'),
          const OwnerFields(name: 'Pat Roe'),
        ],
        accounts: [
          for (final a in accounts.take(2)) AccountFields.of(a),
          const AccountFields(number: 'S1', countyFips: _sanSaba),
        ],
      );
      final reported = [
        for (final c in sink.changes) (c.table.name, c.kind, c.propertyId),
      ];
      expect(
        reported,
        unorderedEquals([
          ('property_owners', RowChangeKind.update, property.id),
          ('property_owners', RowChangeKind.insert, property.id),
          ('appraisal_accounts', RowChangeKind.delete, property.id),
          ('appraisal_accounts', RowChangeKind.insert, property.id),
        ]),
      );
      expect([
        for (final c in sink.changes)
          if (c.table.name == 'properties') c,
      ], isEmpty);
      final saved = (await data.properties.getById(property.id))!;
      expect(saved.owners, ['Jane Doe', 'John Q. Doe', 'Pat Roe']);
      expect(saved.accountNumbers, ['R1', 'R1', 'S1']);
      expect(saved.updatedAt.isAtSameMomentAs(property.updatedAt), isTrue);
    });
  });

  group('QA S03-29 AC25 (D16): the wizard\'s Property step', () {
    PlanImportService importService() => PlanImportService(
      db: data.db,
      plans: data.plans,
      properties: data.properties,
      documents: data.documents,
      planDocuments: data.planDocuments,
      store: FakeFileStore(),
    );

    test('QA S03-29 AC25 (observation 163): with a stored list that a merge '
        'left with a repeat, changing the County to one of its counties '
        'makes the step refuse the save', () async {
      final stored = await data.writer.insert(
        data.db.properties,
        const PropertiesCompanion(
          name: Value('Home Ranch'),
          county: Value('Llano County'),
          countyFips: Value(_llano),
          additionalCounties: Value('["48053","48411","48411"]'),
        ),
        data.stamps.stamp,
      );
      final service = importService();
      final draft = await service.openDraft(stored.id);
      await expectLater(
        service.savePropertyStep(
          draft!.id,
          const PropertyStepValues(
            county: 'Burnet County',
            countyFips: _burnet,
            startYear: 2026,
          ),
        ),
        throwsArgumentError,
      );
      // With the County unchanged it saves, keeping the list (D16).
      await service.savePropertyStep(
        draft.id,
        const PropertyStepValues(
          county: 'Llano County',
          countyFips: _llano,
          totalAcres: 50,
          startYear: 2026,
        ),
      );
      final saved = (await data.properties.getById(stored.id))!;
      expect(saved.totalAcres, 50);
      expect(saved.additionalCounties, '["48053","48411","48411"]');
    });

    test('QA S03-29 AC25 (D16): an unreadable stored list survives a County '
        'change in the step, unrewritten', () async {
      final stored = await data.writer.insert(
        data.db.properties,
        const PropertiesCompanion(
          name: Value('Home Ranch'),
          county: Value('Llano County'),
          countyFips: Value(_llano),
          additionalCounties: Value('{"not": "a list"}'),
        ),
        data.stamps.stamp,
      );
      final service = importService();
      final draft = await service.openDraft(stored.id);
      await service.savePropertyStep(
        draft!.id,
        const PropertyStepValues(
          county: 'Burnet County',
          countyFips: _burnet,
          startYear: 2026,
        ),
      );
      final saved = (await data.properties.getById(stored.id))!;
      expect(saved.countyFips, _burnet);
      expect(saved.additionalCounties, '{"not": "a list"}');
    });
  });
}
