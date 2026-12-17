// QA for the herd figures' words (core/domain/census/herd_texts.dart),
// filed by unit (T1); helpers only from test/support/ (T2).
//
// QA Sprint 7 round 7 (2026-12-17), S07-12 and S07-13 as unified: the
// edges of S07-13's removed figure_texts_test.dart that the merge didn't
// carry into herd_texts_test.dart (a species with no buck or doe in its
// labels, which now reads the file's "other": observation 27; one buck and
// one doe in the singular), and a custom species of kind "Deer" read in
// the deer words.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species_list.dart';

final _catalog = parseSpeciesCatalog(
  File('assets/catalog/species.json').readAsStringSync(),
);

final _list = PropertySpeciesList.of(_catalog, const [
  PropertySpeciesChoice(key: 'custom.1', name: 'Red stag', group: 'other'),
  PropertySpeciesChoice(key: 'custom.2', name: 'Sika deer', group: 'deer'),
]);

HerdRatios _ratios(int bucks, int does, int fawns) =>
    HerdRatios(bucks: bucks, does: does, fawns: fawns);

void main() {
  group("QA S07-12 AC1, S07-13 AC3 (round 7): the words of a species' "
      'classes', () {
    // S07-13's removed figure_texts_test.dart had this edge with "2 males,
    // 1 female" (figure_texts.dart fell back to "male" and "female", as
    // the report's harvest totals still do). herd_texts.dart reads the
    // label set's own words, and a set with no buck or doe gives the
    // species file's "other". No herd figures group of the bundled file has
    // such a set, so no screen or report shows it today (observation 27).
    test(
      'QA S07-13 AC3 (round 7, as built, observation 27): a species whose '
      'labels have no buck or doe (a custom species of group "other") '
      'reads "2 other, 1 other" in the ratios\' lines, where S07-13\'s '
      'removed words read "2 males, 1 female"; a hog reads its own words',
      () {
        final stag = _list.info('custom.1');
        expect(stag.name, 'Red stag');
        expect(
          bucksToDoesLine(_ratios(2, 1, 0), stag),
          'Bucks to does: 1 : 0.50 (2 other, 1 other)',
        );
        expect(
          daylightLine(_ratios(3, 0, 1), stag),
          'With daylight observations: 3 other, 0 other',
        );
        expect(
          bucksToDoesLine(_ratios(2, 1, 0), _list.info('feral_hog')),
          'Bucks to does: 1 : 0.50 (2 boars, 1 sow)',
        );
        // Every group with herd figures in the bundled file names a buck and
        // a doe, so the fallback isn't reached through the app today.
        for (final group in _catalog.groups.where((g) => g.herdFigures)) {
          final labels = _catalog.classLabels.singleWhere(
            (set) => set.key == group.labels,
          );
          expect(labels.labelFor('adultMale'), isNotNull, reason: group.key);
          expect(labels.labelFor('adultFemale'), isNotNull, reason: group.key);
        }
      },
    );

    test('QA S07-12 AC1 (round 7): one buck and one doe read in the '
        'singular: "1 : 1.00 (1 buck, 1 doe)"', () {
      final whiteTail = _list.info('white_tailed_deer');
      expect(
        bucksToDoesLine(_ratios(1, 1, 1), whiteTail),
        'Bucks to does: 1 : 1.00 (1 buck, 1 doe)',
      );
      expect(fawnsPerDoeLine(_ratios(1, 1, 1)), 'Fawns per doe: 1.00');
      expect(
        daylightLine(_ratios(1, 1, 0), whiteTail),
        'With daylight observations: bucks to does 1 : 1.00; 0.00 fawns per '
        'doe',
      );
    });

    test('QA S07-12 AC1 (round 7, reading 3): a custom species of kind '
        '"Deer" has herd figures and the deer words', () {
      final sika = _list.info('custom.2');
      expect(sika.group?.herdFigures, isTrue);
      expect(
        bucksToDoesLine(_ratios(2, 5, 0), sika),
        'Bucks to does: 1 : 2.50 (2 bucks, 5 does)',
      );
    });
  });
}
