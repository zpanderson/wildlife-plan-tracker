// S07-2 (design 6.2) and S07-3 AC19: the species file's types, a key read
// for showing, the picker's listed species and the main species.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';

void main() {
  final catalog = parseSpeciesCatalog(
    File('assets/catalog/species.json').readAsStringSync(),
  );

  group('S07-2: reading a key for showing (design 6.2; Q252)', () {
    test('S07-2: a file species reads its singular after 1 and its plural '
        'otherwise; no word is lower-cased by code', () {
      final deer = resolveSpecies('white_tailed_deer', catalog);
      expect(deer.counted(1), '1 white-tailed deer');
      expect(deer.counted(90), '90 white-tailed deer');
      expect(deer.classLabel('adultMale').counted(1), '1 buck');
      expect(deer.classLabel('adultFemale').counted(36), '36 does');
      expect(resolveSpecies('coyote', catalog).counted(1), '1 coyote');
      expect(resolveSpecies('ducks', catalog).counted(1), '1 duck');
      expect(resolveSpecies('geese', catalog).counted(1), '1 goose');
      expect(resolveSpecies('songbirds', catalog).counted(1), '1 songbird');
      expect(
        resolveSpecies('rio_grande_turkey', catalog).counted(1),
        '1 Rio Grande turkey',
      );
      expect(
        resolveSpecies('virginia_opossum', catalog).counted(2),
        '2 Virginia opossums',
      );
    });

    test('S07-2: a class the species\' labels don\'t name, or this build '
        'doesn\'t know, is "Other"', () {
      final deer = resolveSpecies('white_tailed_deer', catalog);
      expect(deer.classLabel('adult').label, 'Other');
      expect(deer.classLabel('yearling').counted(2), '2 other');
      expect(deer.classLabel('yearling').counted(1), '1 other');
    });

    test('S07-2: a property\'s own species stands as typed for both words; '
        'an unknown key is "Unknown species"', () {
      final own = resolveSpecies(
        'custom.1',
        catalog,
        custom: {
          'custom.1': const PropertySpeciesChoice(
            key: 'custom.1',
            name: 'Red stag',
            group: 'predator',
          ),
        },
      );
      expect(own.name, 'Red stag');
      expect(own.counted(1), '1 Red stag');
      expect(own.counted(3), '3 Red stag');
      expect(own.group!.key, 'predator');
      final unknown = resolveSpecies('beaver', catalog);
      expect(unknown.known, isFalse);
      expect(unknown.name, 'Unknown species');
      expect(unknown.counted(3), '3 unknown species');
      expect(unknown.classLabel('adultMale').label, 'Other');
      // A custom key whose row hasn't arrived yet (design 6.10).
      expect(resolveSpecies('custom.2', catalog).name, 'Unknown species');
    });
  });

  group('S07-3 AC19: the main species (Q255)', () {
    test('S07-3 AC19: with no rows, the first listed species with herd '
        'figures: white-tailed deer', () {
      expect(mainSpeciesKey(catalog, const []), 'white_tailed_deer');
    });

    test('S07-3 AC19: the first listed in the picker\'s order whose group '
        'has herdFigures', () {
      // Mule deer listed, white-tailed deer unlisted.
      expect(
        mainSpeciesKey(catalog, const [
          PropertySpeciesChoice(key: 'white_tailed_deer', listed: false),
          PropertySpeciesChoice(key: 'mule_deer', listed: true),
        ]),
        'mule_deer',
      );
      // Both listed: the file's order.
      expect(
        mainSpeciesKey(catalog, const [
          PropertySpeciesChoice(key: 'axis_deer', listed: true),
          PropertySpeciesChoice(key: 'mule_deer', listed: true),
        ]),
        'white_tailed_deer',
      );
    });

    test('S07-3 AC19: custom species come after the file\'s, by name, and '
        'count when their kind has herd figures', () {
      const rows = [
        PropertySpeciesChoice(key: 'white_tailed_deer', listed: false),
        PropertySpeciesChoice(key: 'custom.b', name: 'Sambar', group: 'deer'),
        PropertySpeciesChoice(key: 'custom.a', name: 'Red stag', group: 'deer'),
        PropertySpeciesChoice(
          key: 'custom.c',
          name: 'Aardvark',
          group: 'other',
        ),
      ];
      expect(mainSpeciesKey(catalog, rows), 'custom.a');
      expect(
        [for (final s in listedSpecies(catalog, rows)) s.name].sublist(5),
        ['Aardvark', 'Red stag', 'Sambar'],
      );
    });

    test('S07-3 AC19: with no listed species of such a group, the file\'s '
        'first species of one (white-tailed deer)', () {
      expect(
        mainSpeciesKey(catalog, const [
          PropertySpeciesChoice(key: 'white_tailed_deer', listed: false),
          PropertySpeciesChoice(key: 'coyote', listed: true),
        ]),
        'white_tailed_deer',
      );
    });

    test('S07-3 AC19: the fact is read from the group, not the key "deer"', () {
      final edited = SpeciesCatalog(
        version: 1,
        updated: DateTime.utc(2026, 12, 12),
        sourceName: 'test',
        sourceUrl: 'https://example.gov/',
        retrievedOn: DateTime.utc(2026, 12, 12),
        classLabels: catalog.classLabels,
        groups: [
          for (final g in catalog.groups)
            SpeciesGroup(
              key: g.key,
              name: g.name,
              labels: g.labels,
              herdFigures: g.key == 'hog',
            ),
        ],
        species: catalog.species,
      );
      expect(mainSpeciesKey(edited, const []), 'feral_hog');
    });
  });
}
