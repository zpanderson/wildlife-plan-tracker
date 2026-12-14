// S07-5 (CEN-7; O81, D59): a property's species list as the "Species"
// screen and the species picker show it: the listed set, the two parts,
// "More species", and the advice for two species with one name.
import 'dart:io';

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
      expect(list.isListed('coyote'), isTrue);
      expect(list.isListed('custom.c'), isFalse);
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
          if (!list.isListed(s.key)) s.key,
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

    test('S07-5 AC6: "More species" is the rest of the bundled list alone, '
        'in file order', () {
      final list = PropertySpeciesList.of(catalog, [stag, emu]);
      expect(keys(list.moreSpecies), [
        for (final s in catalog.species)
          if (!defaults.contains(s.key)) s.key,
      ]);
      expect(keys(list.moreSpecies), isNot(contains('custom.c')));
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
}
