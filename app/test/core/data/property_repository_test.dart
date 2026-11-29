import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  test(
    'S01-6 AC2: a new property is stamped from the clock and user',
    () async {
      data.stamps
        ..now = DateTime.utc(2026, 3, 14, 10, 30, 15, 123)
        ..user = 'user-1';
      final created = await data.properties.create(
        const PropertyFields(name: 'Home Ranch', county: 'Llano'),
      );
      final read = (await data.properties.getById(created.id))!;
      for (final property in [created, read]) {
        expect(property.id, isUuidV4);
        expect(property.createdAt, DateTime.utc(2026, 3, 14, 10, 30, 15, 123));
        expect(property.createdAt.isUtc, isTrue);
        expect(property.updatedAt, property.createdAt);
        expect(property.createdBy, 'user-1');
        expect(property.updatedBy, 'user-1');
        expect(property.deletedAt, isNull);
        expect(property.name, 'Home Ranch');
        expect(property.county, 'Llano');
      }
    },
  );

  test(
    'S01-6 AC3: an update an hour later changes only updatedAt/By',
    () async {
      final created = await data.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      data.stamps
        ..advance(const Duration(hours: 1))
        ..user = 'user-2';
      final updated = await data.properties.update(
        created.id,
        const PropertyFields(name: 'Home Ranch North', totalAcres: 1250.5),
      );
      final read = (await data.properties.getById(created.id))!;
      for (final property in [updated, read]) {
        expect(property.updatedAt, DateTime.utc(2026, 3, 14, 11, 30, 15, 123));
        expect(property.updatedBy, 'user-2');
        expect(property.createdAt, created.createdAt);
        expect(property.createdBy, 'user-1');
        expect(property.id, created.id);
        expect(property.name, 'Home Ranch North');
        expect(property.totalAcres, 1250.5);
      }
    },
  );

  test('updating a missing property throws a StateError', () async {
    await expectLater(
      data.properties.update('missing', const PropertyFields(name: 'X')),
      throwsStateError,
    );
  });

  test(
    'S01-6 AC14: watchAll sorts names case-insensitively; lists round-trip',
    () async {
      await data.properties.create(
        const PropertyFields(
          name: 'b Ranch',
          accountNumbers: ['R12345', 'R67890'],
          owners: ['Ana Diaz', 'Ben Diaz'],
        ),
      );
      await data.properties.create(const PropertyFields(name: 'A Ranch'));
      await data.properties.create(
        const PropertyFields(name: 'c Ranch', owners: ['Cy Lee']),
      );
      final all = await data.properties.watchAll().first;
      expect(all.map((p) => p.name), ['A Ranch', 'b Ranch', 'c Ranch']);
      expect(all[1].accountNumbers, ['R12345', 'R67890']);
      expect(all[1].owners, ['Ana Diaz', 'Ben Diaz']);
      expect(all[0].accountNumbers, isEmpty);
      expect(all[0].owners, isEmpty);
      expect(all[2].owners, ['Cy Lee']);
      expect((await data.properties.getAll()).map((p) => p.name), [
        'A Ranch',
        'b Ranch',
        'c Ranch',
      ]);
    },
  );

  test('watchAll emits again when a property is added or renamed', () async {
    final stream = StreamIterator(data.properties.watchAll());
    expect(await stream.moveNext(), isTrue);
    expect(stream.current, isEmpty);
    final created = await data.properties.create(
      const PropertyFields(name: 'Home Ranch'),
    );
    expect(await stream.moveNext(), isTrue);
    expect(stream.current.map((p) => p.name), ['Home Ranch']);
    await data.properties.update(
      created.id,
      PropertyFields.of(created).copyWithName('Away Ranch'),
    );
    expect(await stream.moveNext(), isTrue);
    expect(stream.current.map((p) => p.name), ['Away Ranch']);
    await stream.cancel();
  });
}

extension on PropertyFields {
  PropertyFields copyWithName(String name) => PropertyFields(
    name: name,
    county: county,
    appraisalDistrict: appraisalDistrict,
    totalAcres: totalAcres,
    wildlifeAcres: wildlifeAcres,
    ecoregion: ecoregion,
    accountNumbers: accountNumbers,
    owners: owners,
  );
}
