// S07-4 AC10, AC11: a property's species list (CEN-7, D59): listing and
// unlisting by the derived id, never deleting; the property's own species.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_species_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/write_refusal_matchers.dart';
import 'data_test_helpers.dart' show uuidV4;

void main() {
  late CensusData c;
  late PropertySpeciesRepository repo;
  late String ranch;

  setUp(() async {
    c = CensusData();
    repo = c.species;
    ranch = await c.property();
  });
  tearDown(() => c.close());

  test('S07-4 AC10: listing and unlisting a catalog species writes one row with the derived id, listed 1 then 0, never deleting it', () async {
    final listed = await repo.setListed(ranch, 'mule_deer', listed: true);
    expect(listed.id, propertySpeciesId(ranch, 'mule_deer'));
    expect(listed.speciesKey, 'mule_deer');
    expect(listed.listed, isTrue);
    expect(listed.name, isNull);
    expect(listed.speciesGroup, isNull);
    c.tick();
    final unlisted = await repo.setListed(ranch, 'mule_deer', listed: false);
    expect(unlisted.id, listed.id);
    expect(unlisted.listed, isFalse);
    expect(unlisted.isDeleted, isFalse);
    final unlistedDefault = await repo.setListed(
      ranch,
      'white_tailed_deer',
      listed: false,
    );
    expect(unlistedDefault.listed, isFalse);
    expect(await c.rawCount('property_species'), 2);
    expect(await c.rawCount('property_species', 'deleted_at IS NOT NULL'), 0);
    expect(
      [for (final s in await repo.speciesFor(ranch)) (s.speciesKey, s.listed)],
      [('mule_deer', false), ('white_tailed_deer', false)],
    );
  });

  test('S07-4 AC10: adding a custom species writes custom. and a UUID v4 as its key, its name and group, listed 1', () async {
    final added = await repo.addCustom(
      ranch,
      name: '  Red stag ',
      group: 'hoofed',
    );
    expect(added.speciesKey, startsWith('custom.'));
    expect(added.speciesKey.substring('custom.'.length), matches(uuidV4));
    expect(added.id, propertySpeciesId(ranch, added.speciesKey));
    expect(added.name, 'Red stag');
    expect(added.speciesGroup, 'hoofed');
    expect(added.listed, isTrue);
    final unlisted = await repo.setListed(
      ranch,
      added.speciesKey,
      listed: false,
    );
    expect(unlisted.name, 'Red stag');
    expect(unlisted.listed, isFalse);
  });

  test('S07-4 AC10: renaming changes name and species_group only', () async {
    final added = await repo.addCustom(
      ranch,
      name: 'Red stag',
      group: 'hoofed',
    );
    await repo.setListed(ranch, added.speciesKey, listed: false);
    c.tick();
    final renamed = await repo.rename(
      ranch,
      added.speciesKey,
      name: 'Red deer',
      group: 'deer',
    );
    expect(renamed.id, added.id);
    expect(renamed.speciesKey, added.speciesKey);
    expect(renamed.name, 'Red deer');
    expect(renamed.speciesGroup, 'deer');
    expect(renamed.listed, isFalse);
    final groupOnly = await repo.rename(
      ranch,
      added.speciesKey,
      group: 'other',
    );
    expect(groupOnly.name, 'Red deer');
    expect(groupOnly.speciesGroup, 'other');
  });

  test('S07-4 AC10, AC11: a custom row without a name (or over 60 characters) is refused (invalid), writing nothing; so is renaming a catalog species or listing a custom key with no row', () async {
    for (final name in ['', '   ', 'x' * 61]) {
      await expectLater(
        repo.addCustom(ranch, name: name, group: 'other'),
        throwsRefused(WriteRefusalReason.invalid),
      );
    }
    await expectLater(
      repo.setListed(
        ranch,
        'custom.0b8a2f3e-1c4d-4e5f-8a6b-7c8d9e0f1a2b',
        listed: true,
      ),
      throwsRefused(WriteRefusalReason.invalid),
    );
    await expectLater(
      repo.rename(ranch, 'mule_deer', name: 'Mulie'),
      throwsRefused(WriteRefusalReason.invalid),
    );
    expect(await c.rawCount('property_species'), 0);
    final added = await repo.addCustom(ranch, name: 'x' * 60, group: 'other');
    await expectLater(
      repo.rename(ranch, added.speciesKey, name: ' '),
      throwsRefused(WriteRefusalReason.invalid),
    );
    expect((await repo.speciesFor(ranch)).single.name, 'x' * 60);
    await expectLater(
      repo.rename(
        ranch,
        'custom.0b8a2f3e-1c4d-4e5f-8a6b-7c8d9e0f1a2b',
        name: 'Elk',
      ),
      throwsRefused(WriteRefusalReason.gone),
    );
  });
}
