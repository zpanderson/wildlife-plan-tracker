// S07-5 (CEN-7; O81, D59): a property's species list as the "Species"
// screen and the species picker show it: the listed set, the two parts,
// "More species", and the advice for two species with one name. S07-21:
// "More species" is "Not shown".
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species_list.dart';

void main() {
  final catalog = parseSpeciesCatalog(
    File('assets/catalog/species.json').readAsStringSync(),
  );
  const defaults = [
    'white_tailed_deer',
    'feral_hog',
    'rio_grande_turkey',
    'bobwhite_quail',
    'mourning_dove',
    'coyote',
  ];
  List<String> keys(List<SpeciesInfo> species) => [
    for (final s in species) s.key,
  ];
  const stag = PropertySpeciesChoice(
    key: 'custom.b',
    name: 'Red stag',
    group: 'hoofed',
  );
  const bison = PropertySpeciesChoice(
    key: 'custom.a',
    name: 'bison',
    group: 'nongame',
  );
  const emu = PropertySpeciesChoice(
    key: 'custom.c',
    name: 'Emu',
    group: 'other',
    listed: false,
  );

  group('S07-5 AC1, AC2: the listed set and the two parts', () {
    test('S07-5 AC1: with no rows, the file\'s six defaults are listed '
        '(O81): "6 listed"', () {
      final list = PropertySpeciesList.of(catalog, const []);
      expect(keys(list.shown), defaults);
      expect(list.listedCount, 6);
      expect(SpeciesTexts.listed(list.listedCount), '6 listed');
      expect(SpeciesTexts.listed(1), '1 listed');
    });

    test("S07-5 AC1: a row's listed wins over the file's default; a custom "
        'species is listed unless its row says not', () {
      final list = PropertySpeciesList.of(catalog, const [
        PropertySpeciesChoice(key: 'white_tailed_deer', listed: false),
        PropertySpeciesChoice(key: 'mule_deer', listed: true),
        PropertySpeciesChoice(key: 'coyote'),
        stag,
        emu,
      ]);
      expect(keys(list.shown), [
        'mule_deer',
        'feral_hog',
        'rio_grande_turkey',
        'bobwhite_quail',
        'mourning_dove',
        'coyote',
        'custom.b',
      ]);
      expect(list.listedCount, 7);
      expect(list.shown.any((s) => s.key == 'coyote'), isTrue);
      expect(list.shown.any((s) => s.key == 'custom.c'), isFalse);
    });

    test('S07-5 AC2: "Shown in pickers" is the file\'s order then custom by '
        'name; "Not shown" the rest of the bundled list in file order, then '
        'the unlisted custom species by name', () {
      final list = PropertySpeciesList.of(catalog, [
        stag,
        bison,
        emu,
        const PropertySpeciesChoice(
          key: 'custom.d',
          name: 'Alpaca',
          group: 'other',
          listed: false,
        ),
        const PropertySpeciesChoice(key: 'feral_hog', listed: false),
      ]);
      expect(keys(list.shown), [
        'white_tailed_deer',
        'rio_grande_turkey',
        'bobwhite_quail',
        'mourning_dove',
        'coyote',
        'custom.a',
        'custom.b',
      ]);
      final bundledRest = [
        for (final s in catalog.species)
          if (!list.shown.any((l) => l.key == s.key)) s.key,
      ];
      expect(bundledRest, contains('feral_hog'));
      expect(keys(list.notShown), [...bundledRest, 'custom.d', 'custom.c']);
      // Every species is in exactly one part.
      expect(
        {...keys(list.shown), ...keys(list.notShown)}.length,
        catalog.species.length + 4,
      );
      expect(list.kindNameOf(list.info('custom.b')), 'Other hoofed animals');
      expect(list.kindNameOf(list.info('coyote')), isNull);
    });

    // S07-21 (2026-12-14): "More species" was the rest of the bundled list
    // alone (S07-5's reading 3); it now also lists the unlisted custom
    // species, after the bundled ones, by name. The bundled part is still
    // pinned in file order, and the listed custom species is still out.
    test('S07-5 AC6, S07-21 AC1: "More species" is the rest of the bundled '
        'list in file order, then the unlisted custom species', () {
      final list = PropertySpeciesList.of(catalog, [stag, emu]);
      expect(keys(list.moreSpecies), [
        for (final s in catalog.species)
          if (!defaults.contains(s.key)) s.key,
        'custom.c',
      ]);
      expect(keys(list.moreSpecies), isNot(contains('custom.b')));
    });

    test('S07-5 AC2: a row whose key is in neither the file nor a named '
        'custom species is in neither part', () {
      final list = PropertySpeciesList.of(catalog, const [
        PropertySpeciesChoice(key: 'beaver', listed: true),
        PropertySpeciesChoice(key: 'custom.x', listed: true),
      ]);
      expect(keys(list.shown), defaults);
      expect(keys(list.notShown), isNot(contains('beaver')));
      expect(keys(list.notShown), isNot(contains('custom.x')));
    });

    test('S07-5 AC3: "Kind" offers the file\'s groups in file order, "Other" '
        'by default', () {
      final list = PropertySpeciesList.of(catalog, const []);
      expect(
        [for (final k in list.kinds) k.name],
        [
          'Deer',
          'Other hoofed animals',
          'Feral hogs',
          'Turkeys',
          'Game birds',
          'Waterfowl',
          'Predators',
          'Small game',
          'Nongame',
          'Other',
        ],
      );
      expect(list.defaultKind, 'other');
    });
  });

  group('S07-5 AC4: two species with one name', () {
    final list = PropertySpeciesList.of(catalog, [stag, emu]);

    test('S07-5 AC4: a catalog name, trimmed and without case, is advised '
        'as a Recommendation with the other species\' name', () {
      final advice = list.sameNameAdvice('  coYOTE ');
      expect(
        advice,
        const Advice.recommendation(
          'Another species is already called Coyote.',
        ),
      );
      expect(advice!.kind, AdviceKind.recommendation);
    });

    test('S07-5 AC4: a custom name, listed or not, is advised too', () {
      expect(
        list.sameNameAdvice('red STAG')?.text,
        'Another species is already called Red stag.',
      );
      expect(
        list.sameNameAdvice('emu')?.text,
        'Another species is already called Emu.',
      );
    });

    test('S07-5 AC4: the species being edited is not "another"; a new name '
        'or a blank one has no advice', () {
      expect(list.sameNameAdvice('Red stag', except: 'custom.b'), isNull);
      expect(list.sameNameAdvice('Emu', except: 'custom.b'), isNotNull);
      expect(list.sameNameAdvice('Ringtail'), isNull);
      expect(list.sameNameAdvice('   '), isNull);
    });
  });

  group('S07-21 AC4: "More species" is "Not shown"', () {
    /// [catalog] with the species [keep] picks, each listed by default as
    /// [listedByDefault] says.
    SpeciesCatalog catalogOf(
      bool Function(CatalogSpecies s) keep,
      bool Function(CatalogSpecies s) listedByDefault,
    ) => SpeciesCatalog(
      version: catalog.version,
      updated: catalog.updated,
      sourceName: catalog.sourceName,
      sourceUrl: catalog.sourceUrl,
      retrievedOn: catalog.retrievedOn,
      classLabels: catalog.classLabels,
      groups: catalog.groups,
      species: [
        for (final s in catalog.species)
          if (keep(s))
            CatalogSpecies(
              key: s.key,
              name: s.name,
              singular: s.singular,
              plural: s.plural,
              group: s.group,
              listed: listedByDefault(s),
            ),
      ],
    );

    void expectSame(PropertySpeciesList list, String reason) {
      expect(
        [for (final s in list.moreSpecies) (s.key, s.name, s.group?.key)],
        [for (final s in list.notShown) (s.key, s.name, s.group?.key)],
        reason: reason,
      );
    }

    test('S07-21 AC4: the bundled file, with no rows and with rows of every '
        'kind', () {
      expectSame(PropertySpeciesList.of(catalog, const []), 'no rows');
      final list = PropertySpeciesList.of(catalog, [
        stag,
        bison,
        emu,
        const PropertySpeciesChoice(
          key: 'custom.d',
          name: 'alpaca',
          group: 'hoofed',
          listed: false,
        ),
        const PropertySpeciesChoice(key: 'feral_hog', listed: false),
        const PropertySpeciesChoice(key: 'mule_deer', listed: true),
        const PropertySpeciesChoice(key: 'beaver', listed: false),
        const PropertySpeciesChoice(key: 'custom.x', listed: false),
      ]);
      expectSame(list, 'rows of every kind');
      expect(keys(list.moreSpecies).sublist(list.moreSpecies.length - 2), [
        'custom.d',
        'custom.c',
      ]);
    });

    test('S07-21 AC4: an empty file, and one where every species is listed '
        'by default', () {
      final empty = catalogOf((_) => false, (_) => false);
      expectSame(PropertySpeciesList.of(empty, const []), 'empty, no rows');
      expectSame(PropertySpeciesList.of(empty, [stag, emu]), 'empty, own');
      final all = catalogOf((_) => true, (_) => true);
      expectSame(PropertySpeciesList.of(all, const []), 'all, no rows');
      expectSame(PropertySpeciesList.of(all, [emu]), 'all, own unlisted');
    });

    test('S07-21 AC4: 200 seeded catalogs and row sets', () {
      final random = Random(2112);
      const names = ['Red stag', 'emu', 'Bison', 'alpaca', 'Zebu', 'Emu'];
      for (var round = 0; round < 200; round++) {
        final cut = catalogOf(
          (_) => random.nextInt(4) != 0,
          (_) => random.nextInt(3) == 0,
        );
        final own = random.nextInt(5);
        final rows = <PropertySpeciesChoice>[
          for (final s in catalog.species)
            if (random.nextInt(4) == 0)
              PropertySpeciesChoice(
                key: s.key,
                listed: [true, false, null][random.nextInt(3)],
              ),
          for (var i = 0; i < own; i++)
            PropertySpeciesChoice(
              key: 'custom.$round-$i',
              name: random.nextInt(6) == 0
                  ? null
                  : names[random.nextInt(names.length)],
              group: catalog.groups[random.nextInt(catalog.groups.length)].key,
              listed: [true, false, null][random.nextInt(3)],
            ),
        ];
        expectSame(PropertySpeciesList.of(cut, rows), 'round $round');
      }
    });
  });

  group('S07-30 AC2, AC3: "Not shown" under its groups', () {
    test('S07-30 AC2: notShownByGroup is notShown under the file\'s groups, '
        'in file order, each with its species in notShown\'s order; a group '
        'with none is left out', () {
      final list = PropertySpeciesList.of(catalog, const [
        PropertySpeciesChoice(key: 'feral_hog', listed: false),
        PropertySpeciesChoice(key: 'eastern_bluebird', listed: true),
        stag,
        PropertySpeciesChoice(
          key: 'custom.d',
          name: 'Aaa deer',
          group: 'hoofed',
          listed: false,
        ),
        emu,
      ]);
      final sections = list.notShownByGroup;
      // Every species not shown is under exactly one heading: the file's
      // in file order, "Aaa deer" after the file's hoofed animals, "Emu"
      // under "Other".
      final bundled = [
        for (final s in catalog.species)
          if (!keys(list.shown).contains(s.key)) s.key,
      ];
      final afterHoofed = bundled.indexOf('nilgai') + 1;
      expect(keys(list.notShown), [...bundled, 'custom.d', 'custom.c']);
      expect(
        [for (final s in sections) ...keys(s.species)],
        [
          ...bundled.take(afterHoofed),
          'custom.d',
          ...bundled.skip(afterHoofed),
          'custom.c',
        ],
      );
      expect(
        [for (final s in sections) s.group.key],
        [
          'deer',
          'hoofed',
          'hog',
          'turkey',
          'gameBird',
          'waterfowl',
          'predator',
          'smallGame',
          'nongame',
          'other',
        ],
      );
      final byKey = {for (final s in sections) s.group.key: s};
      expect(keys(byKey['hog']!.species), ['feral_hog']);
      // A property's own species is under its kind, after the file's.
      expect(keys(byKey['hoofed']!.species).last, 'custom.d');
      expect(keys(byKey['other']!.species), ['custom.c']);
      expect(byKey['nongame']!.species.map((s) => s.key), [
        'nine_banded_armadillo',
        'virginia_opossum',
        'songbirds',
        'carolina_chickadee',
        'tufted_titmouse',
        'black_crested_titmouse',
        'carolina_wren',
        'bewicks_wren',
        'great_crested_flycatcher',
        'ash_throated_flycatcher',
        'purple_martin',
        'eastern_screech_owl',
        'barn_owl',
        'american_kestrel',
        'bats',
      ]);
      expect(byKey['nongame']!.group.name, 'Nongame');
      expect(SpeciesTexts.speciesCount(15), '15 species');
    });

    test('S07-30 AC2: with every species of a group listed, that group has '
        'no heading', () {
      final list = PropertySpeciesList.of(catalog, const []);
      expect([
        for (final s in list.notShownByGroup) s.group.key,
      ], isNot(contains('hog')));
      expect([
        for (final s in list.notShownByGroup) s.group.key,
      ], isNot(contains('other')));
    });

    test('S07-30 AC3: a species shown first (O81) or turned on is in shown, '
        'under no heading', () {
      final list = PropertySpeciesList.of(catalog, const [
        PropertySpeciesChoice(key: 'eastern_bluebird', listed: true),
      ]);
      expect(keys(list.shown), [...defaults, 'eastern_bluebird']);
      final grouped = {
        for (final s in list.notShownByGroup) ...keys(s.species),
      };
      for (final key in keys(list.shown)) {
        expect(grouped, isNot(contains(key)), reason: key);
      }
    });
  });
}
