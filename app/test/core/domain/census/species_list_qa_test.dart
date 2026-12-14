// QA for species_list.dart (S07-5 AC1, AC2, AC4, AC6): rows as another
// build or phone may hold them (no name, no `listed`, a key the file
// doesn't know, two species of one name), and what the advice compares.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species_list.dart';

void main() {
  final catalog = parseSpeciesCatalog(
    File('assets/catalog/species.json').readAsStringSync(),
  );
  List<String> keys(List<SpeciesInfo> species) => [
    for (final s in species) s.key,
  ];

  test('QA S07-5 AC1, AC2 (round 3): a custom row with no name and a key '
      "the file doesn't know are in neither part and not counted; a row "
      "with no `listed` takes the file's default, a custom one is "
      'listed', () {
    final list = PropertySpeciesList.of(catalog, const [
      PropertySpeciesChoice(key: 'custom.nameless', group: 'deer'),
      PropertySpeciesChoice(key: 'elk', listed: true),
      PropertySpeciesChoice(key: 'mule_deer'),
      PropertySpeciesChoice(key: 'coyote'),
      PropertySpeciesChoice(key: 'custom.x', name: 'Emu', group: 'reptile'),
    ]);
    expect(list.listedCount, 7);
    expect(keys(list.shown), [
      'white_tailed_deer',
      'feral_hog',
      'rio_grande_turkey',
      'bobwhite_quail',
      'mourning_dove',
      'coyote',
      'custom.x',
    ]);
    for (final hidden in ['custom.nameless', 'elk']) {
      expect(keys(list.shown), isNot(contains(hidden)));
      expect(keys(list.notShown), isNot(contains(hidden)));
      expect(keys(list.moreSpecies), isNot(contains(hidden)));
    }
    expect(keys(list.notShown).first, 'mule_deer');
    // A kind the file doesn't know reads as "Other".
    expect(list.kindNameOf(list.shown.last), 'Other');
    expect(list.info('elk').name, 'Unknown species');
  });

  // S07-21 (2026-12-14): "More species" was the bundled list alone (S07-5
  // AC6 as built); it is now "Not shown", so the two unlisted custom
  // species end it, in the same order.
  test('QA S07-5 AC2 (round 3), S07-21 AC4: two custom species of one name '
      "are both listed, by name and then by key, whatever the names' case; "
      'the unlisted ones end "More species" (changed by S07-21)', () {
    final list = PropertySpeciesList.of(catalog, const [
      PropertySpeciesChoice(key: 'custom.b', name: 'ringtail'),
      PropertySpeciesChoice(key: 'custom.c', name: 'Bison'),
      PropertySpeciesChoice(key: 'custom.a', name: 'Ringtail'),
      PropertySpeciesChoice(key: 'custom.d', name: 'Ringtail', listed: false),
      PropertySpeciesChoice(key: 'custom.e', name: 'aardvark', listed: false),
    ]);
    expect(keys(list.shown).skip(6), ['custom.c', 'custom.a', 'custom.b']);
    expect(keys(list.notShown).reversed.take(2), ['custom.d', 'custom.e']);
    // "More species" is "Not shown" (S07-21): the unlisted custom species
    // end it, by name.
    expect(keys(list.moreSpecies).where((k) => k.startsWith('custom.')), [
      'custom.e',
      'custom.d',
    ]);
  });

  test('QA S07-5 AC4 (round 3): the advice compares trimmed and without '
      'case, against catalog species shown or not, never against a '
      'nameless row; spaces inside a name are compared as they are', () {
    final list = PropertySpeciesList.of(catalog, const [
      PropertySpeciesChoice(key: 'coyote', listed: false),
      PropertySpeciesChoice(key: 'custom.nameless'),
      PropertySpeciesChoice(key: 'custom.a', name: 'Red stag'),
    ]);
    expect(
      list.sameNameAdvice('\tCOYOTE\n')?.text,
      'Another species is already called Coyote.',
    );
    expect(
      list.sameNameAdvice('mule DEER')?.text,
      'Another species is already called Mule deer.',
    );
    expect(list.sameNameAdvice('Red  stag'), isNull);
    expect(list.sameNameAdvice('Unknown species'), isNull);
    expect(list.sameNameAdvice('   '), isNull);
    // A catalog species is never "the one being edited" of a custom name.
    expect(
      list.sameNameAdvice('Coyote', except: 'custom.a')?.text,
      'Another species is already called Coyote.',
    );
  });
}
