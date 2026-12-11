// QA round 10 (v0.4.0), S04-38: "Show" keeps a year that doesn't hide the
// feature. `visibleFeatures` now asks `MapFilter.hidesByYear` for its year
// test, so the map's drawing, counts and legend are checked against the
// rule as it was written before (S03-6 AC11, O9, D16) for every filter
// combination below: activities, "No activity", types, the year, features
// with work in several years, and shapes this version can't read.
//
// S06-18 (S05-29), 2026-12-11: `MapFilter.showing` is gone. This file's
// "Show" tests (over the same table, reading 2, reading 3, O9, the year
// boundary and the saved filter's JSON names) are rewritten against
// `showingInView`, design 6.3's "Show", in map_views_test.dart's
// "QA S04-38 (round 10)" group.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_legend.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';

import 'map_filter_test.dart' show feature;

/// The rule as `visibleFeatures` wrote it before S04-38, kept here as the
/// reference: a readable shape, its activity (or "No activity") and type on
/// show, and with a year, work logged in that year.
bool _shownBefore(
  MapFeatureInfo f,
  MapFilter filter,
  Map<String, Set<int>> years,
) {
  if (f.geometry == null) return false;
  final activity = f.activity;
  final activityShown = activity == null
      ? !filter.hideNoActivity
      : !filter.hiddenActivities.contains(activity);
  if (!activityShown || filter.hiddenTypes.contains(f.type)) return false;
  final year = filter.year;
  return year == null || (years[f.id]?.contains(year) ?? false);
}

void main() {
  // Work in several years, in one year, in none; every kind of shape; "No
  // activity"; an "Other point"; and two shapes this version can't read,
  // one of them with work in 2026.
  final features = [
    feature(
      'feeder',
      MapFeatureType.feeder,
      activity: Activity.supplementalFood,
    ),
    feature(
      'plot',
      MapFeatureType.foodPlot,
      activity: Activity.supplementalFood,
    ),
    feature('camera', MapFeatureType.gameCamera, activity: Activity.census),
    feature('route', MapFeatureType.spotlightRoute, activity: Activity.census),
    feature('gate', MapFeatureType.gate),
    feature('photo', MapFeatureType.photoPoint),
    feature(
      'other',
      MapFeatureType.otherPoint,
      activity: Activity.supplementalWater,
    ),
    feature(
      'unreadable-worked',
      MapFeatureType.feeder,
      activity: Activity.supplementalFood,
      unreadable: true,
    ),
    feature('unreadable-idle', MapFeatureType.gate, unreadable: true),
  ];
  final years = <String, Set<int>>{
    'feeder': {2024, 2025, 2026},
    'plot': {2024},
    'camera': {2026},
    'route': {2025, 2026},
    'photo': {2025},
    'other': {2026},
    'unreadable-worked': {2026},
    // Linked to a feature that isn't on this property's list (another
    // property's, or deleted): never drawn.
    'elsewhere': {2026},
  };
  final activitySets = <Set<Activity>>[
    {},
    {Activity.supplementalFood},
    {Activity.census},
    {Activity.supplementalFood, Activity.census, Activity.supplementalWater},
    Activity.values.toSet(),
  ];
  final typeSets = <Set<MapFeatureType>>[
    {},
    {MapFeatureType.feeder},
    {MapFeatureType.gate, MapFeatureType.foodPlot},
    {MapFeatureType.otherPoint, MapFeatureType.spotlightRoute},
    MapFeatureType.values.toSet(),
  ];
  final yearChoices = <int?>[null, 2023, 2024, 2025, 2026, 2027];
  final filters = [
    for (final activities in activitySets)
      for (final noActivity in [false, true])
        for (final types in typeSets)
          for (final year in yearChoices)
            MapFilter(
              hiddenActivities: activities,
              hideNoActivity: noActivity,
              hiddenTypes: types,
              year: year,
            ),
  ];

  group('QA S04-38: visibleFeatures with hidesByYear draws as before', () {
    test('QA S04-38: for ${filters.length} filters (activities, "No '
        'activity", types, year) over features with work in several years '
        'and unreadable shapes, the drawn features, counts, legend and '
        'scene equal the rule before S04-38', () {
      var hiddenSomewhere = 0;
      for (final filter in filters) {
        final expected = [
          for (final f in features)
            if (_shownBefore(f, filter, years)) f,
        ];
        final visible = visibleFeatures(features, filter, years);
        final reason = '$filter';
        expect(visible, expected, reason: reason);
        expect(
          FeatureCounts.of(features, visible),
          FeatureCounts(shown: expected.length, total: 7),
          reason: reason,
        );
        expect(
          MapLegend.of(visible, hasBoundary: false),
          MapLegend.of(expected, hasBoundary: false),
          reason: reason,
        );
        final scene = buildMapScene(
          features,
          null,
          filter,
          null,
          entryYearsByFeature: years,
          choices: SymbolChoices.none,
        );
        expect(scene.featureIds.toSet(), {
          for (final f in expected) f.id,
        }, reason: reason);
        for (final f in features) {
          // The year part alone, and hides as a whole.
          final year = filter.year;
          expect(
            filter.hidesByYear(f, years),
            year != null && !(years[f.id]?.contains(year) ?? false),
            reason: '${f.id} under $reason',
          );
          expect(
            filter.hides(f, years),
            f.geometry != null && !_shownBefore(f, filter, years),
            reason: '${f.id} under $reason',
          );
          if (filter.hides(f, years)) hiddenSomewhere++;
        }
      }
      // The table reaches hidden features, not only shown ones.
      expect(hiddenSomewhere, greaterThan(1000));
    });

    test('QA S04-38: an unreadable shape is never drawn and never "hidden '
        'by the filters", with work that year or not', () {
      for (final filter in filters) {
        for (final f in features.where((f) => f.geometry == null)) {
          expect(visibleFeatures([f], filter, years), isEmpty);
          expect(filter.hides(f, years), isFalse);
        }
      }
    });
  });
}
