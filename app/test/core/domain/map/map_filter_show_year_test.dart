// S04-38: `MapFilter.hidesByYear` is the year part of `hides`, which the
// map's `visibleFeatures` uses too.
//
// S06-18 (S05-29), 2026-12-11: `MapFilter.showing` is gone. Its tests here
// (S04-38 AC1 and AC2) are rewritten against `showingInView`, design 6.3's
// "Show", in map_views_test.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';

import 'map_filter_test.dart' show feature;

void main() {
  final feeder = feature(
    'feeder',
    MapFeatureType.feeder,
    activity: Activity.supplementalFood,
  );
  final oldFeeder = feature(
    'old-feeder',
    MapFeatureType.feeder,
    activity: Activity.supplementalFood,
  );
  final gate = feature('gate', MapFeatureType.gate);
  final years = {
    'feeder': {2025, 2026},
    'old-feeder': {2025},
  };

  group('S04-38: the year part of hides is one rule', () {
    test('S04-38: hidesByYear agrees with visibleFeatures for every year '
        'and feature', () {
      for (final year in [null, 2024, 2025, 2026]) {
        final filter = MapFilter(year: year);
        for (final f in [feeder, oldFeeder, gate]) {
          expect(
            filter.hidesByYear(f, years),
            visibleFeatures([f], filter, years).isEmpty,
            reason: '${f.id} under $year',
          );
          expect(filter.hides(f, years), filter.hidesByYear(f, years));
        }
      }
    });
  });
}
