// QA round 10 (v0.4.0), S04-38: "Show" keeps a year that doesn't hide the
// feature. `visibleFeatures` now asks `MapFilter.hidesByYear` for its year
// test, so the map's drawing, counts and legend are checked against the
// rule as it was written before (S03-6 AC11, O9, D16) for every filter
// combination below: activities, "No activity", types, the year, features
// with work in several years, and shapes this version can't read. Then
// "Show" over the same table: the feature comes back, the year is kept
// exactly when the feature has work in it, nothing else is hidden that
// wasn't, a second "Show" changes nothing, and the default (no years) is
// S04-31's "Any year".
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

  group('QA S04-38: "Show" over the same table', () {
    test('QA S04-38 AC1, AC2: for every filter and every feature it hides, '
        '"Show" brings the feature back, keeps the year exactly when the '
        'feature has work in it, hides nothing new, keeps the other hidden '
        'activities and types, and a second "Show" changes nothing', () {
      var kept = 0;
      var cleared = 0;
      for (final filter in filters) {
        final before = visibleFeatures(features, filter, years).toSet();
        for (final f in features.where((f) => filter.hides(f, years))) {
          final reason = '${f.id} under $filter';
          final shown = filter.showing(f, entryYearsByFeature: years);
          expect(shown.hides(f, years), isFalse, reason: reason);
          expect(visibleFeatures([f], shown, years), [f], reason: reason);
          final hasWork =
              filter.year != null &&
              (years[f.id]?.contains(filter.year) ?? false);
          if (filter.year == null) {
            expect(shown.year, isNull, reason: reason);
          } else if (hasWork) {
            expect(shown.year, filter.year, reason: reason);
            kept++;
          } else {
            expect(shown.year, isNull, reason: reason);
            cleared++;
          }
          expect(
            shown.hiddenActivities,
            filter.hiddenActivities.difference({?f.activity}),
            reason: reason,
          );
          expect(
            shown.hideNoActivity,
            f.activity == null ? false : filter.hideNoActivity,
            reason: reason,
          );
          expect(
            shown.hiddenTypes,
            filter.hiddenTypes.difference({f.type}),
            reason: reason,
          );
          final after = visibleFeatures(features, shown, years).toSet();
          expect(after.containsAll(before), isTrue, reason: reason);
          expect(
            shown.showing(f, entryYearsByFeature: years),
            shown,
            reason: reason,
          );
        }
      }
      expect(kept, greaterThan(100));
      expect(cleared, greaterThan(100));
    });

    test('QA S04-38 reading 3: a feature hidden only by the year always '
        'gets "Any year", and nothing else changes', () {
      for (final filter in filters.where((f) => f.year != null)) {
        for (final f in features) {
          if (f.geometry == null || !filter.shows(f)) continue;
          if (!filter.hides(f, years)) continue;
          final shown = filter.showing(f, entryYearsByFeature: years);
          expect(shown, filter.withYear(null), reason: '${f.id} $filter');
        }
      }
    });

    test('QA S04-38 reading 2: with no years given (the default), "Show" is '
        "S04-31's: every filter gets \"Any year\"", () {
      for (final filter in filters) {
        for (final f in features) {
          expect(
            filter.showing(f),
            filter
                .withActivity(f.activity, shown: true)
                .withType(f.type, shown: true)
                .withYear(null),
            reason: '${f.id} under $filter',
          );
          expect(
            filter.showing(f, entryYearsByFeature: const {}),
            filter.showing(f),
          );
        }
      }
    });

    test('QA S04-38: an entry linked to two features gives its year to '
        'each (O9): "Show" on one keeps the year, and the other comes back '
        'only when its own activity and type are on show', () {
      final feeder = features.first;
      final gate = features[4];
      const linked = {
        'feeder': {2026},
        'gate': {2026},
      };
      final filter = MapFilter(
        hiddenActivities: [Activity.supplementalFood],
        hiddenTypes: [MapFeatureType.gate],
        year: 2026,
      );
      final shown = filter.showing(feeder, entryYearsByFeature: linked);
      expect(shown, MapFilter(hiddenTypes: [MapFeatureType.gate], year: 2026));
      expect(visibleFeatures([feeder, gate], shown, linked), [feeder]);
      final both = shown.showing(gate, entryYearsByFeature: linked);
      expect(both, MapFilter(year: 2026));
      expect(visibleFeatures([feeder, gate], both, linked), [feeder, gate]);
    });

    test('QA S04-38: work in the year before or after, not in it, never '
        'keeps the year (year boundary)', () {
      final feeder = features.first;
      final filter = MapFilter(
        hiddenActivities: [Activity.supplementalFood],
        year: 2026,
      );
      for (final other in [
        {2025},
        {2027},
        {2025, 2027},
        <int>{},
      ]) {
        expect(
          filter.showing(feeder, entryYearsByFeature: {'feeder': other}).year,
          isNull,
          reason: '$other',
        );
      }
      expect(
        filter
            .showing(
              feeder,
              entryYearsByFeature: const {
                'feeder': {2025, 2026, 2027},
              },
            )
            .year,
        2026,
      );
    });
  });

  group('QA S04-38: the saved filter\'s JSON names (D6)', () {
    test('QA S04-38 AC3: a kept year writes the same four JSON names, and '
        'a filter saved before S04-38 reads and shows as before', () {
      const stored =
          '{"hiddenActivities":["supplementalFood","census"],'
          '"hideNoActivity":true,"hiddenTypes":["feeder"],"year":2026}';
      final filter = MapFilter.fromJson(stored);
      final shown = filter.showing(features.first, entryYearsByFeature: years);
      // S05-2 AC9 (2026-12-05): the text gains `onlyWithWork` after the
      // four keys, which keep their names and values (D6).
      expect(
        shown.toJson(),
        '{"hiddenActivities":["census"],"hideNoActivity":true,'
        '"hiddenTypes":[],"year":2026,"onlyWithWork":true}',
      );
      expect(MapFilter.fromJson(shown.toJson()), shown);
    });
  });
}
