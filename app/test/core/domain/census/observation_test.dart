// S07-10: an observation's place (observation.dart): "Observed from"'s
// labels, the Entry screen's line, and the place proposed from the entry's
// map features.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/observation.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

void main() {
  group('S07-10 AC2, AC4: "Observed from"\'s words', () {
    test(
      'S07-10 AC2: the five places\' labels, in the stored words\' order',
      () {
        expect(
          [for (final word in ObservedFromWords.all) observedFromLabel(word)],
          ['Feeder', 'Food plot', 'Blind', 'Vehicle', 'Other'],
        );
      },
    );

    test('S07-10 AC4: the Entry screen\'s line, "Observed from: Feeder"; a '
        "word this build doesn't know, as stored; none when not recorded", () {
      expect(observedFromLine('feeder'), 'Observed from: Feeder');
      expect(observedFromLine('foodPlot'), 'Observed from: Food plot');
      expect(observedFromLine('treeStand'), 'Observed from: treeStand');
      expect(observedFromLine(null), isNull);
      expect(observedFromLine(''), isNull);
      expect(observedFromLine('  '), isNull);
    });
  });

  group('S07-10 AC3: "Observed from" proposed from linked features', () {
    test('S07-10 AC3: a feeder, a food plot, or a blind or stand proposes its '
        'place; any other type, none', () {
      for (final type in MapFeatureType.values) {
        final expected = switch (type) {
          MapFeatureType.feeder => ObservedFromWords.feeder,
          MapFeatureType.foodPlot => ObservedFromWords.foodPlot,
          MapFeatureType.blindOrStand => ObservedFromWords.blind,
          _ => null,
        };
        expect(observedFromOf(type), expected, reason: type.name);
        expect(proposedObservedFrom([type]), expected, reason: type.name);
      }
    });

    test('S07-10 AC3: features naming one place propose it, whatever else is '
        'linked; two places, or none, propose nothing', () {
      expect(proposedObservedFrom(const []), isNull);
      expect(
        proposedObservedFrom([
          MapFeatureType.gate,
          MapFeatureType.feeder,
          MapFeatureType.feeder,
          MapFeatureType.waterSource,
        ]),
        ObservedFromWords.feeder,
      );
      expect(
        proposedObservedFrom([
          MapFeatureType.feeder,
          MapFeatureType.blindOrStand,
        ]),
        isNull,
      );
      expect(
        proposedObservedFrom([MapFeatureType.gate, MapFeatureType.pasture]),
        isNull,
      );
    });
  });
}
