// QA for the species file's types (`core/domain/census/species.dart`):
// S07-3 AC19's main species is read from the group's `herdFigures` fact
// alone (Q255), and the picker's order it follows.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';

void main() {
  final catalog = parseSpeciesCatalog(
    File('assets/catalog/species.json').readAsStringSync(),
  );

  /// The bundled file with each group's facts replaced by [facts].
  SpeciesCatalog withFacts(
    ({bool herdFigures, bool antlers, bool lactation}) Function(
      SpeciesGroup group,
    )
    facts,
  ) => SpeciesCatalog(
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
          herdFigures: facts(g).herdFigures,
          antlers: facts(g).antlers,
          lactation: facts(g).lactation,
          formBox: g.formBox,
        ),
    ],
    species: catalog.species,
  );

  group('QA S07-3 AC19 (round 1): the main species', () {
    test('QA S07-3 AC19 (round 1): read from herdFigures, not from antlers '
        'or lactation', () {
      // Deer keep antlers and lactation but lose herd figures; hogs gain
      // them.
      final edited = withFacts(
        (g) => (
          herdFigures: g.key == 'hog',
          antlers: g.key == 'deer',
          lactation: g.key == 'deer',
        ),
      );
      expect(mainSpeciesKey(edited, const []), 'feral_hog');
      // With the hog unlisted, no listed species has herd figures: the
      // file's first of such a group, the feral hog, all the same.
      expect(
        mainSpeciesKey(edited, const [
          PropertySpeciesChoice(key: 'feral_hog', listed: false),
        ]),
        'feral_hog',
      );
    });

    test('QA S07-3 AC19 (round 1): a catalog species listed by its row '
        'comes in the file\'s order, not the rows\' order', () {
      expect(
        mainSpeciesKey(catalog, const [
          PropertySpeciesChoice(key: 'white_tailed_deer', listed: false),
          PropertySpeciesChoice(key: 'sika_deer', listed: true),
          PropertySpeciesChoice(key: 'axis_deer', listed: true),
        ]),
        'axis_deer',
      );
    });

    test('QA S07-3 AC19 (round 1): a custom species listed: false, or with '
        'no name, is passed over', () {
      expect(
        mainSpeciesKey(catalog, const [
          PropertySpeciesChoice(key: 'white_tailed_deer', listed: false),
          PropertySpeciesChoice(
            key: 'custom.a',
            name: 'Red stag',
            group: 'deer',
            listed: false,
          ),
          PropertySpeciesChoice(key: 'custom.b', group: 'deer'),
          PropertySpeciesChoice(key: 'custom.c', name: 'Sambar', group: 'deer'),
        ]),
        'custom.c',
      );
    });

    test('QA S07-3 AC19 (round 1): no group with herd figures gives none', () {
      final edited = withFacts(
        (g) => (herdFigures: false, antlers: true, lactation: true),
      );
      expect(mainSpeciesKey(edited, const []), isNull);
    });
  });
}
