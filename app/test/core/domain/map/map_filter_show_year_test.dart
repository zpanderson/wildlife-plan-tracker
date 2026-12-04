// S04-38: "Show" keeps a year that doesn't hide the feature. With the years
// of work the map draws with, `MapFilter.showing` keeps the year when the
// feature has work logged in it (AC1) and sets any year when it hasn't
// (AC2). `MapFilter.hidesByYear` is the year part of `hides`, which the
// map's `visibleFeatures` uses too.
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

  group('S04-38 AC1: a year the feature has work in is kept', () {
    test('S04-38 AC1: hidden by its activity and type under 2026, a feeder '
        'with 2026 work: "Show" shows the activity and type and keeps 2026; '
        'the rest stays hidden', () {
      final filter = MapFilter(
        hiddenActivities: [Activity.supplementalFood, Activity.census],
        hiddenTypes: [MapFeatureType.feeder, MapFeatureType.gate],
        year: 2026,
      );
      expect(filter.hides(feeder, years), isTrue);
      expect(filter.hidesByYear(feeder, years), isFalse);
      final shown = filter.showing(feeder, entryYearsByFeature: years);
      expect(
        shown,
        MapFilter(
          hiddenActivities: [Activity.census],
          hiddenTypes: [MapFeatureType.gate],
          year: 2026,
        ),
      );
      expect(shown.hides(feeder, years), isFalse);
    });

    test('S04-38 AC1: after "Show", only features with work that year come '
        'back: a feeder with only 2025 work and a gate with none stay '
        'hidden', () {
      final filter = MapFilter(
        hiddenActivities: [Activity.supplementalFood],
        hideNoActivity: true,
        year: 2026,
      );
      expect(
        visibleFeatures([feeder, oldFeeder, gate], filter, years),
        isEmpty,
      );
      final shown = filter.showing(feeder, entryYearsByFeature: years);
      expect(shown, MapFilter(hideNoActivity: true, year: 2026));
      expect(visibleFeatures([feeder, oldFeeder, gate], shown, years), [
        feeder,
      ]);
    });

    test('S04-38 AC1: a "No activity" gate with 2026 work, hidden by "No '
        'activity" under 2026: "No activity" is shown again and 2026 '
        'kept', () {
      final filter = MapFilter(hideNoActivity: true, year: 2026);
      final shown = filter.showing(
        gate,
        entryYearsByFeature: const {
          'gate': {2026},
        },
      );
      expect(shown, MapFilter(year: 2026));
    });
  });

  group('S04-38 AC2: a year the feature has no work in is cleared', () {
    test('S04-38 AC2: work in other years only: "Show" also sets "Any '
        'year"', () {
      final filter = MapFilter(
        hiddenActivities: [Activity.supplementalFood, Activity.census],
        year: 2026,
      );
      expect(filter.hidesByYear(oldFeeder, years), isTrue);
      final shown = filter.showing(oldFeeder, entryYearsByFeature: years);
      expect(shown, MapFilter(hiddenActivities: [Activity.census]));
      expect(shown.hides(oldFeeder, years), isFalse);
    });

    test('S04-38 AC2: a feature with no work in any year (a new feature) '
        'gets "Any year", with or without the years given (Q121)', () {
      final filter = MapFilter(
        hiddenTypes: [MapFeatureType.feeder],
        year: 2026,
      );
      final newFeeder = feature(
        'new-feeder',
        MapFeatureType.feeder,
        activity: Activity.supplementalFood,
      );
      expect(
        filter.showing(newFeeder, entryYearsByFeature: years),
        MapFilter.none(),
      );
      expect(filter.showing(newFeeder), MapFilter.none());
      expect(
        filter.showing(
          newFeeder,
          entryYearsByFeature: const {'new-feeder': <int>{}},
        ),
        MapFilter.none(),
      );
    });

    test('S04-38 AC2: with no year set, nothing changes the year', () {
      final filter = MapFilter(hiddenActivities: [Activity.supplementalFood]);
      expect(
        filter.showing(feeder, entryYearsByFeature: years),
        MapFilter.none(),
      );
      expect(filter.hidesByYear(feeder, years), isFalse);
      expect(filter.hidesByYear(gate, years), isFalse);
    });
  });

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
