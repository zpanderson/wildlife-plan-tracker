// S04-31: "Show" brings a hidden feature back. `MapFilter.showing` shows
// the feature's activity and type again and sets any year (AC1, AC2), and
// `MapFilter.hides` says when a feature's sheet carries "Your filters hide
// this feature." (AC3).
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

  group('S04-31 AC1: with a year set', () {
    test('S04-31 AC1: "Show" shows the activity and type again and sets '
        '"Any year", so a new feature (no entries) shows', () {
      final filter = MapFilter(
        hiddenActivities: [Activity.supplementalFood, Activity.census],
        hiddenTypes: [MapFeatureType.feeder, MapFeatureType.gate],
        year: 2026,
      );
      expect(visibleFeatures([feeder], filter, const {}), isEmpty);
      final shown = filter.showing(feeder);
      expect(
        shown,
        MapFilter(
          hiddenActivities: [Activity.census],
          hiddenTypes: [MapFeatureType.gate],
        ),
      );
      expect(shown.year, isNull);
      expect(visibleFeatures([feeder], shown, const {}), [feeder]);
    });

    test('S04-31 AC1: a year that alone hides the feature is cleared, and '
        'nothing else changes', () {
      expect(MapFilter(year: 2025).showing(gate), MapFilter.none());
      expect(
        MapFilter(hideNoActivity: true, year: 2025).showing(gate),
        MapFilter.none(),
      );
    });
  });

  group('S04-31 AC2: with no year set', () {
    test('S04-31 AC2: "Show" does as before: the activity (or "No '
        'activity") and type again, the rest kept, any year still', () {
      final filter = MapFilter(
        hiddenActivities: [Activity.supplementalFood, Activity.census],
        hideNoActivity: true,
        hiddenTypes: [MapFeatureType.feeder, MapFeatureType.gate],
      );
      expect(
        filter.showing(feeder),
        MapFilter(
          hiddenActivities: [Activity.census],
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.gate],
        ),
      );
      expect(
        filter.showing(gate),
        MapFilter(
          hiddenActivities: [Activity.supplementalFood, Activity.census],
          hiddenTypes: [MapFeatureType.feeder],
        ),
      );
      expect(MapFilter.none().showing(feeder), MapFilter.none());
    });
  });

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

    test('S04-31 AC3: after "Show", the feature is no longer hidden', () {
      final filter = MapFilter(
        hiddenTypes: [MapFeatureType.feeder],
        hideNoActivity: true,
        year: 2026,
      );
      expect(filter.hides(feeder, const {}), isTrue);
      expect(filter.showing(feeder).hides(feeder, const {}), isFalse);
      expect(filter.hides(gate, const {}), isTrue);
      expect(filter.showing(gate).hides(gate, const {}), isFalse);
    });
  });
}
