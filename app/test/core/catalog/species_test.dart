// S07-2: the species file, `assets/catalog/species.json`, and its parser.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart'
    show CensusClassKeys;

String _bundledText() => File('assets/catalog/species.json').readAsStringSync();

Map<String, Object?> _bundledJson() =>
    jsonDecode(_bundledText()) as Map<String, Object?>;

List<Map<String, Object?>> _list(Map<String, Object?> json, String name) =>
    (json[name]! as List<Object?>).cast<Map<String, Object?>>();

/// The bundled file with [edit] applied, as JSON text.
String _edited(void Function(Map<String, Object?> json) edit) {
  final json = _bundledJson();
  edit(json);
  return jsonEncode(json);
}

const _speciesKeys = [
  'white_tailed_deer',
  'mule_deer',
  'axis_deer',
  'fallow_deer',
  'sika_deer',
  'pronghorn',
  'javelina',
  'aoudad',
  'blackbuck',
  'nilgai',
  'feral_hog',
  'rio_grande_turkey',
  'eastern_turkey',
  'bobwhite_quail',
  'scaled_quail',
  'mourning_dove',
  'white_winged_dove',
  'sandhill_crane',
  'ducks',
  'geese',
  // S07-30 AC1: the 17 shelter and nest-box species, where section 4 of
  // nest-boxes.md puts them.
  'wood_duck',
  'black_bellied_whistling_duck',
  'coyote',
  'bobcat',
  'gray_fox',
  'raccoon',
  'striped_skunk',
  'mountain_lion',
  'house_sparrow',
  'european_starling',
  'cottontail_rabbit',
  'black_tailed_jackrabbit',
  'fox_squirrel',
  'nine_banded_armadillo',
  'virginia_opossum',
  'songbirds',
  'eastern_bluebird',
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
];

const _groupKeys = [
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
];

const _labelSetKeys = ['deer', 'turkey', 'hog', 'sexed', 'aged', 'count'];

/// Design 6.2's group keys that aren't all lowercase (stored in
/// `property_species.species_group`, so permanent, D6).
const _camelCaseGroupKeys = {'gameBird', 'smallGame'};

void main() {
  final catalog = parseSpeciesCatalog(_bundledText());

  test('S07-2 AC1, S07-30 AC1: species.json has format 1, version 2, its '
      'source and the date it was checked, and the three lists', () {
    final json = _bundledJson();
    // The header follows counties.json's (the architect's answer to Q251).
    expect(json.keys.toList(), [
      'format',
      'version',
      'updated',
      'source',
      'classLabels',
      'groups',
      'species',
    ]);
    expect(json['format'], 1);
    // S07-30 AC1 (2026-12-21): version 2, read again on 2026-12-20.
    expect(json['version'], 2);
    expect(json['updated'], '2026-12-21');
    expect(
      (json['source']! as Map<String, Object?>)['retrievedOn'],
      '2026-12-20',
    );
    expect(_bundledText(), startsWith('{\n  "format": 1,\n'));
    expect(catalog.format, 1);
    expect(catalog.version, 2);
    expect(catalog.updated, DateTime.utc(2026, 12, 21));
    expect(catalog.retrievedOn, DateTime.utc(2026, 12, 20));
    expect(catalog.sourceUrl, 'https://tpwd.texas.gov/huntwild/wild/species/');
    expect(catalog.sourceName, contains('docs/catalog/species-review.md'));
  });

  test('S07-2 AC2: six label sets with their keys, labels, singulars and '
      'plurals', () {
    List<(String, String, String, String)> set(String key) => [
      for (final c in catalog.labelsByKey(key)!.classes)
        (c.key, c.label, c.singular, c.plural),
    ];
    const unidentified = (
      'unidentified',
      'Unidentified',
      'unidentified',
      'unidentified',
    );
    expect([for (final l in catalog.classLabels) l.key], _labelSetKeys);
    expect(set('deer'), [
      ('adultMale', 'Buck', 'buck', 'bucks'),
      ('adultFemale', 'Doe', 'doe', 'does'),
      ('young', 'Fawn', 'fawn', 'fawns'),
      unidentified,
    ]);
    expect(set('turkey'), [
      ('adultMale', 'Gobbler', 'gobbler', 'gobblers'),
      ('adultFemale', 'Hen', 'hen', 'hens'),
      ('young', 'Poult', 'poult', 'poults'),
      unidentified,
    ]);
    expect(set('hog'), [
      ('adultMale', 'Boar', 'boar', 'boars'),
      ('adultFemale', 'Sow', 'sow', 'sows'),
      ('young', 'Piglet', 'piglet', 'piglets'),
      unidentified,
    ]);
    expect(set('sexed'), [
      ('adultMale', 'Male', 'male', 'males'),
      ('adultFemale', 'Female', 'female', 'females'),
      ('young', 'Young', 'young', 'young'),
      unidentified,
    ]);
    expect(set('aged'), [
      ('adult', 'Adult', 'adult', 'adults'),
      ('young', 'Young', 'young', 'young'),
      unidentified,
    ]);
    expect(set('count'), [('unidentified', 'Count', 'count', 'count')]);
    // Each class names its key in `class`, with every word written out.
    for (final labelSet in _list(_bundledJson(), 'classLabels')) {
      for (final c
          in (labelSet['classes']! as List<Object?>)
              .cast<Map<String, Object?>>()) {
        expect(c.keys.toList(), ['class', 'label', 'singular', 'plural']);
      }
    }
  });

  test('S07-2 AC3: ten groups with their names and facts as named fields; '
      'formBox only where a group has one', () {
    expect(
      [
        for (final g in catalog.groups)
          (
            g.key,
            g.name,
            g.labels,
            g.herdFigures,
            g.antlers,
            g.lactation,
            g.formBox,
          ),
      ],
      [
        ('deer', 'Deer', 'deer', true, true, true, 'deer'),
        ('hoofed', 'Other hoofed animals', 'sexed', false, false, false, null),
        ('hog', 'Feral hogs', 'hog', false, false, false, null),
        ('turkey', 'Turkeys', 'turkey', false, false, false, 'gameBirds'),
        ('gameBird', 'Game birds', 'count', false, false, false, 'gameBirds'),
        ('waterfowl', 'Waterfowl', 'count', false, false, false, 'gameBirds'),
        ('predator', 'Predators', 'count', false, false, false, null),
        ('smallGame', 'Small game', 'count', false, false, false, null),
        ('nongame', 'Nongame', 'count', false, false, false, null),
        ('other', 'Other', 'count', false, false, false, null),
      ],
    );
    const facts = [
      'key',
      'name',
      'labels',
      'herdFigures',
      'antlers',
      'lactation',
    ];
    for (final group in _list(_bundledJson(), 'groups')) {
      final hasBox = group['formBox'] != null;
      expect(group.keys.toList(), [
        ...facts,
        if (hasBox) 'formBox',
      ], reason: '${group['key']}');
    }
  });

  test('S07-2 AC4, S07-30 AC1: the 49 species with their names, singulars, '
      'plurals, groups and the six listed by default (O81)', () {
    expect(
      [
        for (final s in catalog.species)
          (s.key, s.name, s.singular, s.plural, s.group, s.listed),
      ],
      [
        (
          'white_tailed_deer',
          'White-tailed deer',
          'white-tailed deer',
          'white-tailed deer',
          'deer',
          true,
        ),
        ('mule_deer', 'Mule deer', 'mule deer', 'mule deer', 'deer', false),
        ('axis_deer', 'Axis deer', 'axis deer', 'axis deer', 'deer', false),
        (
          'fallow_deer',
          'Fallow deer',
          'fallow deer',
          'fallow deer',
          'deer',
          false,
        ),
        ('sika_deer', 'Sika deer', 'sika deer', 'sika deer', 'deer', false),
        ('pronghorn', 'Pronghorn', 'pronghorn', 'pronghorn', 'hoofed', false),
        ('javelina', 'Javelina', 'javelina', 'javelinas', 'hoofed', false),
        ('aoudad', 'Aoudad', 'aoudad', 'aoudad', 'hoofed', false),
        ('blackbuck', 'Blackbuck', 'blackbuck', 'blackbuck', 'hoofed', false),
        ('nilgai', 'Nilgai', 'nilgai', 'nilgai', 'hoofed', false),
        ('feral_hog', 'Feral hog', 'feral hog', 'feral hogs', 'hog', true),
        (
          'rio_grande_turkey',
          'Rio Grande turkey',
          'Rio Grande turkey',
          'Rio Grande turkeys',
          'turkey',
          true,
        ),
        (
          'eastern_turkey',
          'Eastern turkey',
          'eastern turkey',
          'eastern turkeys',
          'turkey',
          false,
        ),
        (
          'bobwhite_quail',
          'Bobwhite quail',
          'bobwhite quail',
          'bobwhite quail',
          'gameBird',
          true,
        ),
        (
          'scaled_quail',
          'Scaled quail',
          'scaled quail',
          'scaled quail',
          'gameBird',
          false,
        ),
        (
          'mourning_dove',
          'Mourning dove',
          'mourning dove',
          'mourning doves',
          'gameBird',
          true,
        ),
        (
          'white_winged_dove',
          'White-winged dove',
          'white-winged dove',
          'white-winged doves',
          'gameBird',
          false,
        ),
        (
          'sandhill_crane',
          'Sandhill crane',
          'sandhill crane',
          'sandhill cranes',
          'gameBird',
          false,
        ),
        ('ducks', 'Ducks', 'duck', 'ducks', 'waterfowl', false),
        ('geese', 'Geese', 'goose', 'geese', 'waterfowl', false),
        (
          'wood_duck',
          'Wood duck',
          'wood duck',
          'wood ducks',
          'waterfowl',
          false,
        ),
        (
          'black_bellied_whistling_duck',
          'Black-bellied whistling duck',
          'black-bellied whistling duck',
          'black-bellied whistling ducks',
          'waterfowl',
          false,
        ),
        ('coyote', 'Coyote', 'coyote', 'coyotes', 'predator', true),
        ('bobcat', 'Bobcat', 'bobcat', 'bobcats', 'predator', false),
        ('gray_fox', 'Gray fox', 'gray fox', 'gray foxes', 'predator', false),
        ('raccoon', 'Raccoon', 'raccoon', 'raccoons', 'predator', false),
        (
          'striped_skunk',
          'Striped skunk',
          'striped skunk',
          'striped skunks',
          'predator',
          false,
        ),
        (
          'mountain_lion',
          'Mountain lion',
          'mountain lion',
          'mountain lions',
          'predator',
          false,
        ),
        (
          'house_sparrow',
          'House sparrow',
          'house sparrow',
          'house sparrows',
          'predator',
          false,
        ),
        (
          'european_starling',
          'European starling',
          'European starling',
          'European starlings',
          'predator',
          false,
        ),
        (
          'cottontail_rabbit',
          'Cottontail rabbit',
          'cottontail rabbit',
          'cottontail rabbits',
          'smallGame',
          false,
        ),
        (
          'black_tailed_jackrabbit',
          'Black-tailed jackrabbit',
          'black-tailed jackrabbit',
          'black-tailed jackrabbits',
          'smallGame',
          false,
        ),
        (
          'fox_squirrel',
          'Fox squirrel',
          'fox squirrel',
          'fox squirrels',
          'smallGame',
          false,
        ),
        (
          'nine_banded_armadillo',
          'Nine-banded armadillo',
          'nine-banded armadillo',
          'nine-banded armadillos',
          'nongame',
          false,
        ),
        (
          'virginia_opossum',
          'Virginia opossum',
          'Virginia opossum',
          'Virginia opossums',
          'nongame',
          false,
        ),
        ('songbirds', 'Songbirds', 'songbird', 'songbirds', 'nongame', false),
        (
          'eastern_bluebird',
          'Eastern bluebird',
          'eastern bluebird',
          'eastern bluebirds',
          'nongame',
          false,
        ),
        (
          'carolina_chickadee',
          'Carolina chickadee',
          'Carolina chickadee',
          'Carolina chickadees',
          'nongame',
          false,
        ),
        (
          'tufted_titmouse',
          'Tufted titmouse',
          'tufted titmouse',
          'tufted titmice',
          'nongame',
          false,
        ),
        (
          'black_crested_titmouse',
          'Black-crested titmouse',
          'black-crested titmouse',
          'black-crested titmice',
          'nongame',
          false,
        ),
        (
          'carolina_wren',
          'Carolina wren',
          'Carolina wren',
          'Carolina wrens',
          'nongame',
          false,
        ),
        (
          'bewicks_wren',
          "Bewick's wren",
          "Bewick's wren",
          "Bewick's wrens",
          'nongame',
          false,
        ),
        (
          'great_crested_flycatcher',
          'Great crested flycatcher',
          'great crested flycatcher',
          'great crested flycatchers',
          'nongame',
          false,
        ),
        (
          'ash_throated_flycatcher',
          'Ash-throated flycatcher',
          'ash-throated flycatcher',
          'ash-throated flycatchers',
          'nongame',
          false,
        ),
        (
          'purple_martin',
          'Purple martin',
          'purple martin',
          'purple martins',
          'nongame',
          false,
        ),
        (
          'eastern_screech_owl',
          'Eastern screech-owl',
          'eastern screech-owl',
          'eastern screech-owls',
          'nongame',
          false,
        ),
        ('barn_owl', 'Barn owl', 'barn owl', 'barn owls', 'nongame', false),
        (
          'american_kestrel',
          'American kestrel',
          'American kestrel',
          'American kestrels',
          'nongame',
          false,
        ),
        ('bats', 'Bats', 'bat', 'bats', 'nongame', false),
      ],
    );
    expect(
      [for (final s in catalog.listedByDefault) s.key],
      [
        'white_tailed_deer',
        'feral_hog',
        'rio_grande_turkey',
        'bobwhite_quail',
        'mourning_dove',
        'coyote',
      ],
    );
    // The file holds every word written out; S07-30's two facts only
    // where they are true, as a group's formBox.
    for (final species in _list(_bundledJson(), 'species')) {
      expect(species.keys.toList(), [
        'key',
        'name',
        'singular',
        'plural',
        'group',
        'listed',
        if (species['nestBox'] == true) 'nestBox',
        if (species['unprotectedBird'] == true) 'unprotectedBird',
      ], reason: '${species['key']}');
    }
  });

  group('S07-2 AC5: the bundled file holds its keys', () {
    final json = _bundledJson();
    final labelSets = _list(json, 'classLabels');
    final groups = _list(json, 'groups');
    final species = _list(json, 'species');
    final keyPattern = RegExp(r'^[a-z][a-z0-9_]*$');

    test('S07-2 AC5: keys are unique within each list; species and label '
        'set keys match ^[a-z][a-z0-9_]*\$, and group keys do except for '
        "design 6.2's camel case (gameBird, smallGame); none starts with "
        'custom. or has a dot', () {
      for (final (name, entries) in [
        ('classLabels', labelSets),
        ('groups', groups),
        ('species', species),
      ]) {
        final keys = [for (final e in entries) e['key']! as String];
        expect(keys.toSet(), hasLength(keys.length), reason: name);
        for (final key in keys) {
          expect(key, isNot(startsWith('custom.')), reason: key);
          expect(key, isNot(contains('.')), reason: key);
          expect(key, matches(speciesFileReadKeyPattern), reason: key);
          // AC5's pattern, which AC3's two camel-case group keys break
          // (the handoff names it for the analyst).
          if (name != 'groups' || !_camelCaseGroupKeys.contains(key)) {
            expect(key, matches(keyPattern), reason: '$name $key');
          }
        }
      }
      for (final set in labelSets) {
        final classKeys = [
          for (final c
              in (set['classes']! as List<Object?>)
                  .cast<Map<String, Object?>>())
            c['class']! as String,
        ];
        expect(classKeys.toSet(), hasLength(classKeys.length));
      }
      expect(speciesFileKeyPattern.pattern, keyPattern.pattern);
    });

    test("S07-2 AC5: every species' group and every group's label set is in "
        'the file, every label set names only the five class keys, and '
        'every group with herdFigures names the four herd classes', () {
      final groupKeys = {for (final g in groups) g['key']};
      final setKeys = {for (final l in labelSets) l['key']};
      for (final s in species) {
        expect(groupKeys, contains(s['group']), reason: '${s['key']}');
      }
      for (final g in groups) {
        expect(setKeys, contains(g['labels']), reason: '${g['key']}');
      }
      for (final set in labelSets) {
        for (final c
            in (set['classes']! as List<Object?>)
                .cast<Map<String, Object?>>()) {
          expect(
            CensusClassKeys.all,
            contains(c['class']),
            reason: '${set['key']}',
          );
        }
      }
      expect(CensusClassKeys.all, [
        'adultMale',
        'adultFemale',
        'young',
        'adult',
        'unidentified',
      ]);
      // Q255: a group with herd figures names the four classes the ratios
      // and the tally's buttons need.
      for (final g in groups.where((g) => g['herdFigures'] == true)) {
        final set = labelSets.singleWhere((l) => l['key'] == g['labels']);
        expect(
          [
            for (final c
                in (set['classes']! as List<Object?>)
                    .cast<Map<String, Object?>>())
              c['class'],
          ],
          containsAll(['adultMale', 'adultFemale', 'young', 'unidentified']),
          reason: '${g['key']}',
        );
        expect(
          catalog.labelsByKey(g['labels']! as String)!.namesHerdClasses,
          isTrue,
        );
      }
      expect(catalog.labelsByKey('count')!.namesHerdClasses, isFalse);
      // The parser drops nothing from the bundled file.
      expect(catalog.species, hasLength(species.length));
      expect(catalog.groups, hasLength(groups.length));
      expect(catalog.classLabels, hasLength(labelSets.length));
    });

    test('S07-2 AC5, S07-30 AC1: the 49 species keys, the 10 group keys and '
        'the 6 label set keys are pinned whole', () {
      expect([for (final s in species) s['key']], _speciesKeys);
      expect(_speciesKeys, hasLength(49));
      expect([for (final g in groups) g['key']], _groupKeys);
      expect([for (final l in labelSets) l['key']], _labelSetKeys);
    });
  });

  group('S07-2 AC6: parseSpeciesCatalog', () {
    test('S07-2 AC6: a format above 1 is refused, naming the file', () {
      for (final format in [2, 3, 0, '1', null]) {
        expect(
          () => parseSpeciesCatalog(_edited((json) => json['format'] = format)),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              allOf(contains('species.json'), contains('"format"')),
            ),
          ),
          reason: '$format',
        );
      }
    });

    test('S07-2 AC6: within format 1, a species with an unknown group reads '
        'as group other', () {
      final read = parseSpeciesCatalog(
        _edited((json) {
          _list(json, 'species').first['group'] = 'cervid';
          _list(json, 'species')[1].remove('group');
        }),
      );
      expect(read.speciesByKey('white_tailed_deer')!.group, 'other');
      expect(read.speciesByKey('mule_deer')!.group, 'other');
      expect(read.speciesByKey('axis_deer')!.group, 'deer');
    });

    test('S07-2 AC6: within format 1, an unknown field is ignored', () {
      final read = parseSpeciesCatalog(
        _edited((json) {
          json['translations'] = {'es': 'Venado cola blanca'};
          _list(json, 'species').first['beardLength'] = true;
          _list(json, 'groups').first['tusks'] = false;
          _list(json, 'classLabels').first['icon'] = 'deer.svg';
        }),
      );
      expect(read.species, hasLength(49));
      expect(read.speciesByKey('white_tailed_deer')!.name, 'White-tailed deer');
      expect(read.groupByKey('deer')!.herdFigures, isTrue);
      expect(read.labelsByKey('deer')!.classes, hasLength(4));
    });

    test('S07-2 AC6: within format 1, a duplicate key keeps the first', () {
      final read = parseSpeciesCatalog(
        _edited((json) {
          _list(json, 'species').add({
            'key': 'coyote',
            'name': 'Second coyote',
            'singular': 'second coyote',
            'plural': 'second coyotes',
            'group': 'other',
            'listed': false,
          });
          _list(
            json,
            'groups',
          ).add({'key': 'deer', 'name': 'Second deer', 'labels': 'count'});
          _list(json, 'classLabels').add({
            'key': 'deer',
            'classes': [
              {'class': 'unidentified', 'label': 'Second'},
            ],
          });
        }),
      );
      expect(read.species, hasLength(49));
      expect(read.speciesByKey('coyote')!.name, 'Coyote');
      expect(read.speciesByKey('coyote')!.listed, isTrue);
      expect(read.groupByKey('deer')!.name, 'Deer');
      expect(read.labelsByKey('deer')!.labelFor('adultMale')!.label, 'Buck');
    });

    test('S07-2 AC6: an entry this build cannot use is skipped, a class key '
        'it does not know is dropped, a group with unknown labels counts with '
        'count, and a word left out reads as one given', () {
      final read = parseSpeciesCatalog(
        _edited((json) {
          _list(json, 'species')
            ..add({'key': 'custom.abc', 'name': 'Dotted'})
            ..add({'key': 'no_name'})
            ..add({'key': 'elk', 'name': 'Elk', 'group': 'deer'});
          _list(json, 'groups')
            ..add({'key': 'bats', 'name': 'Bats', 'labels': 'roost'})
            ..add({'labels': 'count', 'name': 'No key'});
          (_list(json, 'classLabels').first['classes']! as List<Object?>)
            ..add({'class': 'yearling', 'label': 'Yearling'})
            ..add({'class': 'adult', 'label': 'Adult'});
        }),
      );
      expect(read.speciesByKey('custom.abc'), isNull);
      expect(read.speciesByKey('no_name'), isNull);
      final elk = read.speciesByKey('elk')!;
      expect((elk.singular, elk.plural, elk.listed), ('Elk', 'Elk', false));
      final bats = read.groupByKey('bats')!;
      expect(
        (bats.labels, bats.herdFigures, bats.formBox),
        ('count', false, null),
      );
      expect(read.groups, hasLength(11));
      expect(read.labelsByKey('deer')!.classKeys, [
        'adultMale',
        'adultFemale',
        'young',
        'unidentified',
        'adult',
      ]);
      final adult = read.labelsByKey('deer')!.labelFor('adult')!;
      expect((adult.singular, adult.plural), ('Adult', 'Adult'));
    });

    test('S07-2 AC6: the top level is checked: version, updated, source, '
        'the three lists, the other group and the count labels', () {
      for (final (field, value) in <(String, Object?)>[
        ('version', 0),
        ('version', '1'),
        ('updated', '2026-02-30'),
        ('updated', null),
        ('source', 'TPWD'),
        ('classLabels', null),
        ('groups', 'none'),
        ('species', {'a': 1}),
      ]) {
        expect(
          () => parseSpeciesCatalog(_edited((json) => json[field] = value)),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              allOf(contains('species.json'), contains('"$field"')),
            ),
          ),
          reason: '$field: $value',
        );
      }
      for (final (field, value) in <(String, Object?)>[
        ('name', ''),
        ('url', 'http://tpwd.texas.gov/'),
        ('url', null),
        // S07-30: a day after version 2's updated.
        ('retrievedOn', '2026-12-22'),
        ('retrievedOn', '2026-13-01'),
      ]) {
        expect(
          () => parseSpeciesCatalog(
            _edited(
              (json) =>
                  (json['source']! as Map<String, Object?>)[field] = value,
            ),
          ),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              allOf(contains('species.json "source"'), contains('"$field"')),
            ),
          ),
          reason: '$field: $value',
        );
      }
      expect(
        () => parseSpeciesCatalog(
          _edited(
            (json) => _list(
              json,
              'groups',
            ).removeWhere((g) => g['key'] == SpeciesGroups.other),
          ),
        ),
        throwsFormatException,
      );
      expect(
        () => parseSpeciesCatalog(
          _edited(
            (json) => _list(
              json,
              'classLabels',
            ).removeWhere((l) => l['key'] == 'count'),
          ),
        ),
        throwsFormatException,
      );
      expect(() => parseSpeciesCatalog('[]'), throwsFormatException);
      expect(() => parseSpeciesCatalog('{'), throwsFormatException);
    });

    test('S07-2 AC6: the screens\' message when the file can\'t be read', () {
      expect(
        speciesListLoadFailedMessage,
        "The species list couldn't be loaded.",
      );
    });
  });

  group('S07-30 AC1: the shelter and nest-box species', () {
    const nestBox = [
      'wood_duck',
      'black_bellied_whistling_duck',
      'fox_squirrel',
      'eastern_bluebird',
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
    ];

    test('S07-30 AC1: nestBox is true for the 15 box species and fox '
        'squirrel, in file order; unprotectedBird for house sparrow and '
        'European starling only; every other species reads both as false', () {
      expect([
        for (final s in catalog.species)
          if (s.nestBox) s.key,
      ], nestBox);
      expect(
        [
          for (final s in catalog.species)
            if (s.unprotectedBird) s.key,
        ],
        ['house_sparrow', 'european_starling'],
      );
      expect(catalog.speciesByKey('white_tailed_deer')!.nestBox, isFalse);
      expect(
        catalog.speciesByKey('white_tailed_deer')!.unprotectedBird,
        isFalse,
      );
    });

    test('S07-30 AC1: the 17 species are new, count with count, and none is '
        "listed; the 32 keys before them and O81's six are unchanged (D6)", () {
      final added = [
        for (final key in nestBox)
          if (key != 'fox_squirrel') key,
        'house_sparrow',
        'european_starling',
      ];
      expect(added, hasLength(17));
      // Version 1's 32 keys stay, in their order (D6).
      expect([
        for (final k in _speciesKeys)
          if (!added.contains(k)) k,
      ], hasLength(32));
      expect(_speciesKeys, containsAllInOrder(['ducks', 'geese', 'coyote']));
      for (final key in added) {
        final species = catalog.speciesByKey(key)!;
        expect(species.listed, isFalse, reason: key);
        expect(
          catalog.groupOrOther(species.group).labels,
          'count',
          reason: key,
        );
      }
      expect(
        {for (final k in added) catalog.speciesByKey(k)!.group},
        {'waterfowl', 'predator', 'nongame'},
      );
      expect(
        [for (final s in catalog.listedByDefault) s.key],
        [
          'white_tailed_deer',
          'feral_hog',
          'rio_grande_turkey',
          'bobwhite_quail',
          'mourning_dove',
          'coyote',
        ],
      );
    });

    test('S07-30 AC1: the parser reads nestBox and unprotectedBird, and reads '
        'each as false when absent or not true', () {
      final read = parseSpeciesCatalog(
        _edited((json) {
          final species = _list(json, 'species');
          species.firstWhere((s) => s['key'] == 'coyote')
            ..['nestBox'] = true
            ..['unprotectedBird'] = true;
          species
              .firstWhere((s) => s['key'] == 'eastern_bluebird')
              .remove('nestBox');
          species.firstWhere(
            (s) => s['key'] == 'house_sparrow',
          )['unprotectedBird'] = 'yes';
          species.firstWhere((s) => s['key'] == 'barn_owl')['nestBox'] = 1;
        }),
      );
      final coyote = read.speciesByKey('coyote')!;
      expect((coyote.nestBox, coyote.unprotectedBird), (true, true));
      expect(read.speciesByKey('eastern_bluebird')!.nestBox, isFalse);
      expect(read.speciesByKey('house_sparrow')!.unprotectedBird, isFalse);
      expect(read.speciesByKey('barn_owl')!.nestBox, isFalse);
      expect(read.speciesByKey('purple_martin')!.nestBox, isTrue);
    });
  });
}
