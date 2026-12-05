// S03-29 AC4 and AC6: a property's owners are rows of their own, written by
// setOwners through RowWriter, and `properties.owners` is derived from them.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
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

void main() {
  late TestData data;
  late _RecordingSink sink;
  late PropertyOwnerRepository owners;
  late Property property;

  setUp(() async {
    data = TestData();
    sink = _RecordingSink();
    owners = PropertyOwnerRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
      changeSink: sink,
    );
    property = await data.property();
    data.stamps.advance(const Duration(hours: 1));
  });
  tearDown(() => data.close());

  Future<List<PropertyOwner>> allRows() =>
      (data.db.select(data.db.propertyOwners)..orderBy([
            (o) => OrderingTerm.asc(o.position),
            (o) => OrderingTerm.asc(o.id),
          ]))
          .get();

  Future<Property> stored() async =>
      (await data.properties.getById(property.id))!;

  const jane = OwnerFields(
    name: 'Jane Doe',
    mailingStreet: 'PO Box 12',
    mailingCity: 'Llano',
    mailingState: 'TX',
    mailingZip: '78643',
    phone: '325-555-0100',
  );
  const john = OwnerFields(name: 'John Doe');

  group('S03-29 AC4: reading', () {
    test('S03-29 AC4: watchForProperty and getForProperty return the live '
        'owners by position, then created_at, then id', () async {
      await owners.setOwners(property.id, [jane, john]);
      final other = await data.property('Other Ranch');
      await owners.setOwners(other.id, [const OwnerFields(name: 'Pat')]);
      expect(
        [for (final o in await owners.getForProperty(property.id)) o.name],
        ['Jane Doe', 'John Doe'],
      );
      expect(
        [
          for (final o in await owners.watchForProperty(property.id).first)
            o.name,
        ],
        ['Jane Doe', 'John Doe'],
      );
      // Equal positions (a merge could leave them): created_at, then id.
      final [a, b] = await owners.getForProperty(property.id);
      await data.db.customStatement(
        'UPDATE property_owners SET position = 1 WHERE property_id = ?',
        [property.id],
      );
      final tied = await owners.getForProperty(property.id);
      final expected = [a, b]
        ..sort((x, y) {
          final byTime = x.createdAt.compareTo(y.createdAt);
          return byTime != 0 ? byTime : x.id.compareTo(y.id);
        });
      expect([for (final o in tied) o.id], [for (final o in expected) o.id]);
    });
  });

  group('S03-29 AC4: setOwners', () {
    test('S03-29 AC4: makes the live owners exactly the list, in order, with '
        'UUID v4 ids, positions 1 to n and every field', () async {
      await owners.setOwners(property.id, [jane, john]);
      final rows = await allRows();
      expect(rows, hasLength(2));
      expect([for (final r in rows) r.position], [1, 2]);
      expect(rows.first.id, isUuidV4);
      expect(rows.first.propertyId, property.id);
      expect(OwnerFields.of(rows.first).sameAs(rows.first), isTrue);
      expect(rows.first.mailingStreet, 'PO Box 12');
      expect(rows.first.mailingZip, '78643');
      expect(rows.first.phone, '325-555-0100');
      expect(rows.first.createdAt, data.stamps.now);
      expect(rows.first.createdBy, data.stamps.user);
      expect((await stored()).owners, ['Jane Doe', 'John Doe']);
    });

    test('S03-29 AC4: an unchanged owner isn\'t stamped; a changed one is; '
        'one left out is soft-deleted with one deleted_at', () async {
      await owners.setOwners(property.id, [
        jane,
        john,
        const OwnerFields(name: 'Pat'),
      ]);
      final [r1, r2, r3] = await allRows();
      data.stamps.advance(const Duration(hours: 1));
      final later = data.stamps.now;
      await owners.setOwners(property.id, [
        OwnerFields.of(r1),
        OwnerFields(id: r2.id, name: 'John Q. Doe'),
      ]);
      final rows = {for (final r in await allRows()) r.id: r};
      expect(rows[r1.id]!.updatedAt, r1.updatedAt);
      expect(rows[r2.id]!.name, 'John Q. Doe');
      expect(rows[r2.id]!.updatedAt, later);
      expect(rows[r3.id]!.deletedAt, later);
      expect((await stored()).owners, ['Jane Doe', 'John Q. Doe']);
      // Removing two at once gives them one deleted_at (D3).
      data.stamps.advance(const Duration(minutes: 5));
      await owners.setOwners(property.id, const []);
      final gone = await allRows();
      expect({for (final r in gone) r.deletedAt}, {later, data.stamps.now});
      expect(
        [
          for (final r in gone)
            if (r.id != r3.id) r.deletedAt,
        ],
        [data.stamps.now, data.stamps.now],
      );
      expect((await stored()).owners, isEmpty);
      expect(await owners.getForProperty(property.id), isEmpty);
    });

    test('S03-29 AC4: moving an owner up keeps every id and renumbers the '
        'positions', () async {
      await owners.setOwners(property.id, [jane, john]);
      final [a, b] = await allRows();
      await owners.setOwners(property.id, [
        OwnerFields.of(b),
        OwnerFields.of(a),
      ]);
      final rows = await owners.getForProperty(property.id);
      expect([for (final r in rows) r.id], [b.id, a.id]);
      expect([for (final r in rows) r.position], [1, 2]);
      expect((await stored()).owners, ['John Doe', 'Jane Doe']);
    });

    test(
      'S03-29 AC4: each owner is checked before anything is written',
      () async {
        await owners.setOwners(property.id, [jane]);
        final before = await allRows();
        final cases = <(List<OwnerFields>, String, String)>[
          (
            [jane, const OwnerFields(name: 'JANE  DOE')],
            'name',
            'This owner is already listed',
          ),
          (
            [jane, OwnerFields(name: 'O' * 101)],
            'name',
            'Use 100 characters or fewer',
          ),
          (
            [jane, const OwnerFields(name: '  ')],
            'name',
            "Enter the owner's name",
          ),
          (
            [jane, OwnerFields(name: 'Pat', mailingStreet: 'S' * 201)],
            'mailingStreet',
            'Use 200 characters or fewer',
          ),
          (
            [jane, OwnerFields(name: 'Pat', mailingCity: 'C' * 101)],
            'mailingCity',
            'Use 100 characters or fewer',
          ),
          (
            [jane, const OwnerFields(name: 'Pat', mailingState: 'ZZ')],
            'mailingState',
            'Use a 2-letter state code, such as TX',
          ),
          (
            [jane, const OwnerFields(name: 'Pat', mailingZip: '7864')],
            'mailingZip',
            'Enter a 5-digit ZIP code, or ZIP+4 such as 78643-1234',
          ),
          (
            [jane, OwnerFields(name: 'Pat', phone: '1' * 31)],
            'phone',
            'Use 30 characters or fewer',
          ),
        ];
        for (final (list, field, message) in cases) {
          await expectLater(
            owners.setOwners(property.id, list),
            refuses(field, message),
            reason: message,
          );
          expect(await allRows(), before, reason: message);
        }
        // State "CO" and ZIP+4 save (AC9), as does a phone with an extension.
        await owners.setOwners(property.id, [
          jane,
          const OwnerFields(
            name: 'Pat',
            mailingState: 'CO',
            mailingZip: '80202-1234',
            phone: '+44 20 7946 0958 ext. 12',
          ),
        ]);
        expect((await stored()).owners, ['Jane Doe', 'Pat']);
      },
    );

    test('S03-29 AC4 (Q110): an unchanged stored owner that breaks a rule '
        'isn\'t checked again; a new or changed owner is, against the others '
        'before or after it', () async {
      final [long, rep1, rep2] = await data.seedOwners(property.id, [
        'O' * 101,
        'Jane Doe',
        'jane doe',
      ]);
      // Two stored, unchanged owners that repeat each other aren't compared.
      await owners.setOwners(property.id, [
        OwnerFields.of(long),
        OwnerFields.of(rep1),
        OwnerFields.of(rep2),
        const OwnerFields(name: 'Pat'),
      ]);
      expect((await stored()).owners, [
        'O' * 101,
        'Jane Doe',
        'jane doe',
        'Pat',
      ]);
      final live = [
        for (final r in await owners.getForProperty(property.id))
          OwnerFields.of(r),
      ];
      // A new owner before the one it repeats.
      await expectLater(
        owners.setOwners(property.id, [
          const OwnerFields(name: 'PAT'),
          ...live,
        ]),
        refuses('name', 'This owner is already listed'),
      );
      // A changed owner is checked.
      await expectLater(
        owners.setOwners(property.id, [
          OwnerFields(id: long.id, name: 'P' * 101),
          ...live.skip(1),
        ]),
        refuses('name', 'Use 100 characters or fewer'),
      );
      // Changing another field of a stored bad owner checks it.
      await expectLater(
        owners.setOwners(property.id, [
          OwnerFields(id: long.id, name: 'O' * 101, phone: '1'),
          ...live.skip(1),
        ]),
        refuses('name', 'Use 100 characters or fewer'),
      );
    });

    test('S03-29 AC4: an id of another property\'s owner, or of no owner, '
        'throws before anything is written', () async {
      final other = await data.property('Other Ranch');
      await owners.setOwners(other.id, [const OwnerFields(name: 'Pat')]);
      final [theirs] = await owners.getForProperty(other.id);
      await owners.setOwners(property.id, [jane]);
      final before = await allRows();
      await expectLater(
        owners.setOwners(property.id, [
          const OwnerFields(name: 'Lee'),
          OwnerFields(id: theirs.id, name: 'Pat'),
        ]),
        throwsArgumentError,
      );
      await expectLater(
        owners.setOwners(property.id, [
          const OwnerFields(id: 'no-such-owner', name: 'Lee'),
        ]),
        throwsArgumentError,
      );
      expect(await allRows(), before);
      await expectLater(
        owners.setOwners('no-such-property', [jane]),
        throwsStateError,
      );
    });

    test('S03-29 AC4 (O18, Q110): an id naming a deleted owner of this '
        'property brings it back, with its fields written', () async {
      await owners.setOwners(property.id, [jane, john]);
      final [a, b] = await allRows();
      // Another writer removes John while the form is open.
      await owners.setOwners(property.id, [OwnerFields.of(a)]);
      expect((await allRows())[1].deletedAt, isNotNull);
      data.stamps.advance(const Duration(minutes: 1));
      await owners.setOwners(property.id, [
        OwnerFields.of(a),
        OwnerFields(id: b.id, name: 'John Doe', phone: '555'),
      ]);
      final back = (await allRows()).singleWhere((r) => r.id == b.id);
      expect(back.deletedAt, isNull);
      expect(back.phone, '555');
      expect(back.updatedAt, data.stamps.now);
      expect((await stored()).owners, ['Jane Doe', 'John Doe']);
    });

    test('S03-29 AC4: it runs inside the caller\'s transaction', () async {
      await expectLater(
        data.db.transaction(() async {
          await owners.setOwners(property.id, [jane]);
          expect(await owners.getForProperty(property.id), hasLength(1));
          throw StateError('the caller fails');
        }),
        throwsStateError,
      );
      expect(await allRows(), isEmpty);
      expect((await stored()).owners, isEmpty);
    });

    test(
      'S03-29 AC4 (D7): when only owners change, the property keeps its '
      'updated_at and updated_by, and no change of it is reported or kept',
      () async {
        final before = await stored();
        data.stamps.user = 'user-2';
        await owners.setOwners(property.id, [jane, john]);
        final after = await stored();
        expect(after.owners, ['Jane Doe', 'John Doe']);
        expect(after.updatedAt, before.updatedAt);
        expect(after.updatedBy, before.updatedBy);
        expect(
          {for (final c in sink.changes) c.table.name},
          {'property_owners'},
        );
        expect(await data.rawCount('changes', "table_name = 'properties'"), 0);
      },
    );
  });

  group('S03-29 AC6: properties.owners is derived', () {
    test('S03-29 AC6: the registry marks it derived', () {
      expect(tableRegistry['properties'].roleOf('owners'), ColumnRole.derived);
    });

    test('S03-29 AC6: an owner row written through RowWriter alone, then '
        'deriveOwners, and owners follows; running it again changes '
        'nothing', () async {
      await data.writer.insert(
        data.db.propertyOwners,
        PropertyOwnersCompanion(
          propertyId: Value(property.id),
          position: const Value(1),
          name: const Value('Jane Doe'),
        ),
        data.stamps.stamp,
      );
      expect((await stored()).owners, isEmpty);
      await owners.deriveOwners(property.id);
      final first = await stored();
      expect(first.owners, ['Jane Doe']);
      expect(first.updatedAt, property.updatedAt);
      await owners.deriveOwners(property.id);
      final second = await stored();
      expect(second.owners, ['Jane Doe']);
      expect(second.updatedAt, first.updatedAt);
      expect(sink.changes, isEmpty);
    });

    test('S03-29 AC6: setDerived is the only write to owners in lib/', () {
      // S03-21 AC2's scan covers writes that bypass RowWriter; this checks
      // that no RowWriter write other than deriveOwners sets the column.
      final offenders = derivedColumnWrites('owners');
      expect(offenders, [
        'lib/core/data/repositories/property_owner_repository.dart',
      ]);
    });
  });
}
