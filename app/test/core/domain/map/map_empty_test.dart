// S04-35 AC6 (R2.7): the property map's empty card's condition written out
// (S04-4 AC5), not "the start is Texas".
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';

import '../../map/map_start_test.dart'
    show boundary, feeder, mapPoint, plot, unreadable;

void main() {
  group('S04-35 AC6: mapHasNothingToShow', () {
    test('S04-35 AC6: no boundary, no feature with a readable shape and no '
        'map point: nothing to show', () {
      for (final features in [
        <MapFeatureInfo>[],
        [unreadable],
      ]) {
        expect(
          mapHasNothingToShow(
            boundary: null,
            features: features,
            mapPoint: null,
          ),
          isTrue,
          reason: '$features',
        );
      }
    });

    test('S04-35 AC6: a readable boundary, a feature with a readable shape '
        '(shown or hidden by the filters) or a map point: something to '
        'show', () {
      expect(
        mapHasNothingToShow(boundary: boundary, features: [], mapPoint: null),
        isFalse,
      );
      for (final features in [
        [feeder],
        [plot, unreadable],
      ]) {
        expect(
          mapHasNothingToShow(
            boundary: null,
            features: features,
            mapPoint: null,
          ),
          isFalse,
          reason: '$features',
        );
      }
      expect(
        mapHasNothingToShow(boundary: null, features: [], mapPoint: mapPoint),
        isFalse,
      );
    });

    test('S04-35 AC6: it agrees with every start but Texas today, whatever '
        'the filters show', () {
      for (final AreaGeometry? area in [null, boundary]) {
        for (final features in [
          <MapFeatureInfo>[],
          [unreadable],
          [feeder],
          [feeder, plot, unreadable],
        ]) {
          for (final visible in [<MapFeatureInfo>[], features]) {
            for (final point in [null, mapPoint]) {
              final start = mapStart(
                boundary: area,
                features: features,
                visible: visible,
                mapPoint: point,
              );
              expect(
                mapHasNothingToShow(
                  boundary: area,
                  features: features,
                  mapPoint: point,
                ),
                start is MapStartTexas,
                reason: '$area $features $visible $point: $start',
              );
            }
          }
        }
      }
    });
  });
}
