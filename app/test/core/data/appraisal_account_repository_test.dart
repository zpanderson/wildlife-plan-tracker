// S03-29 AC24 (O17, O18, Q110, Q111): a property's appraisal accounts are
// rows, each naming its county, written by setAccounts through RowWriter;
// `properties.account_numbers` is derived from them.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';

import 'data_test_helpers.dart';

class _RecordingSink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}

Matcher refuses(String name, String message) => throwsA(
  isA<ArgumentError>()
      .having((e) => e.name, 'name', name)
      .having((e) => e.message, 'message', message),
);

const _llano = '48299';
const _burnet = '48053';
const _repeat = 'This account number is already listed';

void main() {
  late TestData data;
  late _RecordingSink sink;
  late AppraisalAccountRepository accounts;
  late Property property;

  setUp(() async {
    data = TestData();
    sink = _RecordingSink();
    accounts = AppraisalAccountRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
      changeSink: sink,
    );
    property = await data.properties.create(
      const PropertyFields(
        name: 'Home Ranch',
        county: 'Llano County',
        countyFips: _llano,
      ),
    );
    data.stamps.advance(const Duration(hours: 1));
  });
  tearDown(() => data.close());

  Future<List<AppraisalAccount>> allRows() =>
      (data.db.select(data.db.appraisalAccounts)..orderBy([
            (a) => OrderingTerm.asc(a.position),
            (a) => OrderingTerm.asc(a.id),
          ]))
          .get();

  Future<Property> stored() async =>
      (await data.properties.getById(property.id))!;

  group('S03-29 AC24: reading', () {
    test('S03-29 AC24: watchForProperty and getForProperty return the live '
        'accounts by position, then created_at, then id', () async {
      await accounts.setAccounts(property.id, const [
        AccountFields(number: 'R1', countyFips: _llano),
        AccountFields(number: 'R2', countyFips: _burnet),
      ]);
      final other = await data.property('Other Ranch');
      await accounts.setAccounts(other.id, const [AccountFields(number: 'X')]);
      expect(
        [
          for (final a in await accounts.getForProperty(property.id))
            a.accountNumber,
        ],
        ['R1', 'R2'],
      );
      expect(
        [
          for (final a in await accounts.watchForProperty(property.id).first)
            (a.accountNumber, a.countyFips),
        ],
        [('R1', _llano), ('R2', _burnet)],
      );
      await data.db.customStatement(
        'UPDATE appraisal_accounts SET position = 1 WHERE property_id = ?',
        [property.id],
      );
      final tied = await accounts.getForProperty(property.id);
      final ids = [for (final a in tied) a.id];
      expect(ids, [...ids]..sort());
    });
  });

  group('S03-29 AC24: setAccounts', () {
    test('S03-29 AC24: makes the live accounts exactly the list, in order, '
        'with UUID v4 ids, positions 1 to n, numbers and counties', () async {
      await accounts.setAccounts(property.id, const [
        AccountFields(number: 'R12345', countyFips: _llano),
        AccountFields(number: 'r 12345', countyFips: _burnet),
        AccountFields(number: 'R9'),
      ]);
      final rows = await allRows();
      expect([for (final r in rows) r.position], [1, 2, 3]);
      expect([for (final r in rows) r.countyFips], [_llano, _burnet, null]);
      expect(rows.first.id, isUuidV4);
      expect((await stored()).accountNumbers, ['R12345', 'r 12345', 'R9']);
    });

    test('S03-29 AC24: an unchanged account isn\'t stamped; a changed one '
        'is; one left out is soft-deleted, with one deleted_at', () async {
      await accounts.setAccounts(property.id, const [
        AccountFields(number: 'R1', countyFips: _llano),
        AccountFields(number: 'R2', countyFips: _llano),
        AccountFields(number: 'R3', countyFips: _llano),
      ]);
      final [r1, r2, r3] = await allRows();
      data.stamps.advance(const Duration(hours: 1));
      await accounts.setAccounts(property.id, [
        AccountFields.of(r1),
        AccountFields(id: r2.id, number: 'R2', countyFips: _burnet),
      ]);
      final rows = {for (final r in await allRows()) r.id: r};
      expect(rows[r1.id]!.updatedAt, r1.updatedAt);
      expect(rows[r2.id]!.countyFips, _burnet);
      expect(rows[r2.id]!.updatedAt, data.stamps.now);
      expect(rows[r3.id]!.deletedAt, data.stamps.now);
      data.stamps.advance(const Duration(minutes: 1));
      await accounts.setAccounts(property.id, const []);
      final gone = [
        for (final r in await allRows())
          if (r.id != r3.id) r.deletedAt,
      ];
      expect(gone, [data.stamps.now, data.stamps.now]);
      expect((await stored()).accountNumbers, isEmpty);
    });

    test('S03-29 AC24: each new or changed account is checked before '
        'anything is written: the number rules, a repeat within its county, '
        'and the county code', () async {
      await accounts.setAccounts(property.id, const [
        AccountFields(number: 'R12345', countyFips: _llano),
      ]);
      final before = await allRows();
      final kept = AccountFields.of(before.single);
      final cases = <(AccountFields, String, String)>[
        (const AccountFields(number: ' '), 'number', 'Enter an account number'),
        (
          AccountFields(number: 'A' * 31),
          'number',
          'Use 30 characters or fewer',
        ),
        (
          const AccountFields(number: 'R1#'),
          'number',
          'Use only letters, numbers, spaces, hyphens, periods and slashes',
        ),
        (
          const AccountFields(number: 'r 12345', countyFips: _llano),
          'number',
          _repeat,
        ),
        (
          const AccountFields(number: 'R2', countyFips: '4829'),
          'countyFips',
          'Not a Texas county code: "4829"',
        ),
        (
          const AccountFields(number: 'R2', countyFips: '47001'),
          'countyFips',
          'Not a Texas county code: "47001"',
        ),
      ];
      for (final (account, field, message) in cases) {
        await expectLater(
          accounts.setAccounts(property.id, [kept, account]),
          refuses(field, message),
          reason: message,
        );
        expect(await allRows(), before, reason: message);
      }
      // The same number in another county is no repeat.
      await accounts.setAccounts(property.id, [
        kept,
        const AccountFields(number: 'r 12345', countyFips: _burnet),
      ]);
      expect((await stored()).accountNumbers, ['R12345', 'r 12345']);
    });

    test('S03-29 AC24 (Q111): accounts with no county count as one county '
        'for repeats', () async {
      await expectLater(
        accounts.setAccounts(property.id, const [
          AccountFields(number: 'R1'),
          AccountFields(number: 'r1'),
        ]),
        refuses('number', _repeat),
      );
      await accounts.setAccounts(property.id, const [
        AccountFields(number: 'R1'),
        AccountFields(number: 'R1', countyFips: _llano),
      ]);
      expect(await allRows(), hasLength(2));
    });

    test('S03-29 AC24 (O18, Q110): it doesn\'t read the property\'s counties: '
        'an account in another county, and one with no county, are stored as '
        'given', () async {
      // The property's counties are Llano alone.
      await accounts.setAccounts(property.id, const [
        AccountFields(number: 'R1', countyFips: _burnet),
        AccountFields(number: 'R2'),
      ]);
      expect([for (final r in await allRows()) r.countyFips], [_burnet, null]);
      // Stored again, unchanged: still saved.
      await accounts.setAccounts(property.id, [
        for (final r in await allRows()) AccountFields.of(r),
        const AccountFields(number: 'R3', countyFips: _llano),
      ]);
      expect((await stored()).accountNumbers, ['R1', 'R2', 'R3']);
    });

    test('S03-29 AC24 (Q110): an account equal to its stored row isn\'t '
        'checked again, so a stored bad account never stops a save of '
        'another; two stored accounts aren\'t compared', () async {
      final [bad, a, b] = await data.seedAccounts(property.id, [
        'R#1',
        'R2',
        'r2',
      ], countyFips: _llano);
      await accounts.setAccounts(property.id, [
        AccountFields.of(bad),
        AccountFields.of(a),
        AccountFields.of(b),
        const AccountFields(number: 'R4', countyFips: _llano),
      ]);
      expect((await stored()).accountNumbers, ['R#1', 'R2', 'r2', 'R4']);
      // Changing the stored bad account's county checks it.
      await expectLater(
        accounts.setAccounts(property.id, [
          AccountFields(id: bad.id, number: 'R#1', countyFips: _burnet),
        ]),
        refuses(
          'number',
          'Use only letters, numbers, spaces, hyphens, periods and slashes',
        ),
      );
      // A new account repeating a stored one, before it, is refused.
      await expectLater(
        accounts.setAccounts(property.id, [
          const AccountFields(number: 'R 4', countyFips: _llano),
          for (final r in await accounts.getForProperty(property.id))
            AccountFields.of(r),
        ]),
        refuses('number', _repeat),
      );
    });

    test('S03-29 AC24: an id of another property\'s account, or of no '
        'account, throws before anything is written', () async {
      final other = await data.property('Other Ranch');
      await accounts.setAccounts(other.id, const [AccountFields(number: 'X1')]);
      final [theirs] = await accounts.getForProperty(other.id);
      await accounts.setAccounts(property.id, const [
        AccountFields(number: 'R1', countyFips: _llano),
      ]);
      final before = await allRows();
      await expectLater(
        accounts.setAccounts(property.id, [
          const AccountFields(number: 'R2'),
          AccountFields(id: theirs.id, number: 'X1'),
        ]),
        throwsArgumentError,
      );
      await expectLater(
        accounts.setAccounts(property.id, const [
          AccountFields(id: 'no-such-account', number: 'R2'),
        ]),
        throwsArgumentError,
      );
      expect(await allRows(), before);
      await expectLater(
        accounts.setAccounts('no-such-property', const []),
        throwsStateError,
      );
    });

    test('S03-29 AC24 (O18, Q110): an id naming a deleted account of this '
        'property brings it back', () async {
      await accounts.setAccounts(property.id, const [
        AccountFields(number: 'R1', countyFips: _llano),
        AccountFields(number: 'R2', countyFips: _llano),
      ]);
      final [r1, r2] = await allRows();
      await accounts.setAccounts(property.id, [AccountFields.of(r1)]);
      await accounts.setAccounts(property.id, [
        AccountFields.of(r1),
        AccountFields.of(r2),
      ]);
      final back = (await allRows()).singleWhere((r) => r.id == r2.id);
      expect(back.deletedAt, isNull);
      expect((await stored()).accountNumbers, ['R1', 'R2']);
    });

    test('S03-29 AC24: it runs inside the caller\'s transaction', () async {
      await expectLater(
        data.db.transaction(() async {
          await accounts.setAccounts(property.id, const [
            AccountFields(number: 'R1'),
          ]);
          throw StateError('the caller fails');
        }),
        throwsStateError,
      );
      expect(await allRows(), isEmpty);
    });

    test('S03-29 AC24 (D7): when only accounts change, the property keeps '
        'its updated_at and updated_by, and no change of it is reported or '
        'kept', () async {
      final before = await stored();
      data.stamps.user = 'user-2';
      await accounts.setAccounts(property.id, const [
        AccountFields(number: 'R1', countyFips: _llano),
      ]);
      final after = await stored();
      expect(after.accountNumbers, ['R1']);
      expect(after.updatedAt, before.updatedAt);
      expect(after.updatedBy, before.updatedBy);
      expect(
        {for (final c in sink.changes) c.table.name},
        {'appraisal_accounts'},
      );
      expect(await data.rawCount('changes', "table_name = 'properties'"), 0);
    });
  });

  group('S03-29 AC24: properties.account_numbers is derived', () {
    test('S03-29 AC24: the registry marks it derived', () {
      expect(
        tableRegistry['properties'].roleOf('account_numbers'),
        ColumnRole.derived,
      );
    });

    test('S03-29 AC24: an account row written through RowWriter alone, then '
        'deriveAccountNumbers, and account_numbers follows; running it again '
        'changes nothing', () async {
      await data.writer.insert(
        data.db.appraisalAccounts,
        AppraisalAccountsCompanion(
          propertyId: Value(property.id),
          position: const Value(1),
          accountNumber: const Value('R1'),
          countyFips: const Value(_llano),
        ),
        data.stamps.stamp,
      );
      expect((await stored()).accountNumbers, isEmpty);
      await accounts.deriveAccountNumbers(property.id);
      final first = await stored();
      expect(first.accountNumbers, ['R1']);
      expect(first.updatedAt, property.updatedAt);
      await accounts.deriveAccountNumbers(property.id);
      expect((await stored()).updatedAt, first.updatedAt);
      expect(sink.changes, isEmpty);
    });

    test('S03-29 AC24: setDerived is the only write to account_numbers in '
        'lib/', () {
      expect(derivedColumnWrites('accountNumbers'), [
        'lib/core/data/repositories/appraisal_account_repository.dart',
      ]);
    });
  });
}
