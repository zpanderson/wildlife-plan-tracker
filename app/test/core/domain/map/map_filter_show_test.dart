// S04-31 AC3: `MapFilter.hides` says when a feature's sheet carries "Your
// filters hide this feature.".
//
// S06-18 (S05-29), 2026-12-11: `MapFilter.showing` is gone. Its tests here
// (S04-31 AC1 and AC2, and AC3's "after Show") are rewritten against
// `showingInView`, design 6.3's "Show", in map_views_test.dart.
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
  final gate = feature('gate', MapFeatureType.gate);
  final unreadable = feature(
    'odd',
    MapFeatureType.otherArea,
    activity: Activity.habitatControl,
    unreadable: true,
  );

  group('S04-31 AC3: whether the filters hide a feature', () {
    test('S04-31 AC3: hidden by its activity, "No activity", its type or '
        'the year', () {
      expect(
        MapFilter(hiddenActivities: [Activity.supplementalFood])
            .hides(feeder, const {}),
        isTrue,
      );
      expect(MapFilter(hideNoActivity: true).hides(gate, const {}), isTrue);
      expect(
        MapFilter(hiddenTypes: [MapFeatureType.feeder]).hides(feeder, const {}),
        isTrue,
      );
      expect(MapFilter(year: 2026).hides(feeder, const {}), isTrue);
      expect(
        MapFilter(year: 2026).hides(feeder, const {
          'feeder': {2025},
        }),
        isTrue,
      );
    });

    test('S04-31 AC3: a feature the filters show is not hidden', () {
      expect(MapFilter.none().hides(feeder, const {}), isFalse);
      expect(
        MapFilter(hiddenActivities: [Activity.census]).hides(feeder, const {}),
        isFalse,
      );
      expect(
        MapFilter(year: 2026).hides(feeder, const {
          'feeder': {2025, 2026},
        }),
        isFalse,
      );
    });

    test("S04-31 AC3: a shape this version can't read is never drawn, so "
        "the filters don't hide it (D16)", () {
      expect(MapFilter.none().hides(unreadable, const {}), isFalse);
      expect(
        MapFilter(
          hiddenActivities: [Activity.habitatControl],
          year: 2026,
        ).hides(unreadable, const {}),
        isFalse,
      );
    });
  });
}
