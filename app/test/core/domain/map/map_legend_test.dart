// S03-13: the filter changes the sheet makes (AC1, AC5), the "Showing 8 of
// 12 features" counts (AC2), the legend's rows (AC6), and the activity
// colors used only from `activityColor` (AC7).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_legend.dart';

import 'map_filter_test.dart' show feature;

void main() {
  final feeder = feature(
    'feeder',
    MapFeatureType.feeder,
    activity: Activity.supplementalFood,
  );
  final plot = feature(
    'plot',
    MapFeatureType.foodPlot,
    activity: Activity.supplementalFood,
  );
  final camera = feature(
    'camera',
    MapFeatureType.gameCamera,
    activity: Activity.census,
  );
  final route = feature(
    'route',
    MapFeatureType.spotlightRoute,
    activity: Activity.census,
  );
  final gate = feature('gate', MapFeatureType.gate);
  final water = feature(
    'water',
    MapFeatureType.waterSource,
    activity: Activity.supplementalWater,
  );
  final unreadable = feature(
    'odd',
    MapFeatureType.otherArea,
    activity: Activity.habitatControl,
    unreadable: true,
  );

  group('S03-13 AC1: the sheet changes one thing at a time', () {
    test('S03-13 AC1: deselecting and selecting an activity', () {
      final hidden = MapFilter.none().withActivity(
        Activity.supplementalFood,
        shown: false,
      );
      expect(hidden.hiddenActivities, {Activity.supplementalFood});
      expect(hidden.showsActivity(Activity.supplementalFood), isFalse);
      expect(hidden.showsActivity(Activity.census), isTrue);
      final again = hidden.withActivity(Activity.supplementalFood, shown: true);
      expect(again, MapFilter.none());
      expect(again.isDefault, isTrue);
    });

    test('S03-13 AC1: "No activity" is its own chip (O10)', () {
      final hidden = MapFilter.none().withActivity(null, shown: false);
      expect(hidden.hideNoActivity, isTrue);
      expect(hidden.hiddenActivities, isEmpty);
      expect(hidden.showsActivity(null), isFalse);
      expect(hidden.withActivity(null, shown: true), MapFilter.none());
    });

    test('S03-13 AC1: deselecting and selecting a type keeps the rest', () {
      final filter = MapFilter(
        hiddenActivities: [Activity.census],
        year: 2026,
      ).withType(MapFeatureType.otherLine, shown: false);
      expect(filter.hiddenTypes, {MapFeatureType.otherLine});
      expect(filter.showsType(MapFeatureType.otherLine), isFalse);
      expect(filter.hiddenActivities, {Activity.census});
      expect(filter.year, 2026);
      expect(
        filter.withType(MapFeatureType.otherLine, shown: true),
        MapFilter(hiddenActivities: [Activity.census], year: 2026),
      );
    });

    test('S03-13 AC1: a year, then "Any year"', () {
      final filter = MapFilter(hideNoActivity: true).withYear(2025);
      expect(filter.year, 2025);
      expect(filter.hideNoActivity, isTrue);
      expect(filter.withYear(null), MapFilter(hideNoActivity: true));
    });

    test('S03-13 AC1: each change round-trips through the stored text', () {
      final filter = MapFilter.none()
          .withActivity(Activity.supplementalFood, shown: false)
          .withActivity(null, shown: false)
          .withType(MapFeatureType.gate, shown: false)
          .withYear(2026);
      expect(MapFilter.fromJson(filter.toJson()), filter);
    });
  });

  group('S03-13 AC2: the counts', () {
    test('S03-13 AC2: with Supplemental food hidden, 8 of 12 show', () {
      final features = [
        for (var i = 0; i < 4; i++)
          feature(
            'food$i',
            i.isEven ? MapFeatureType.feeder : MapFeatureType.foodPlot,
            activity: Activity.supplementalFood,
          ),
        for (var i = 0; i < 8; i++)
          feature(
            'other$i',
            MapFeatureType.gameCamera,
            activity: Activity.census,
          ),
      ];
      final filter = MapFilter(hiddenActivities: [Activity.supplementalFood]);
      final counts = FeatureCounts.of(
        features,
        visibleFeatures(features, filter, const {}),
      );
      expect(counts, const FeatureCounts(shown: 8, total: 12));
      expect(counts.hidesAny, isTrue);
    });

    test('S03-13 AC2: nothing hidden, so no bar; a shape this version '
        "can't read isn't counted, since it is never drawn (D16)", () {
      final features = [feeder, plot, unreadable];
      final counts = FeatureCounts.of(
        features,
        visibleFeatures(features, MapFilter.none(), const {}),
      );
      expect(counts, const FeatureCounts(shown: 2, total: 2));
      expect(counts.hidesAny, isFalse);
    });

    test('S03-13 AC2: a filter that hides nothing on this property shows '
        'no bar', () {
      final features = [feeder, plot];
      final filter = MapFilter(hiddenActivities: [Activity.predatorControl]);
      final counts = FeatureCounts.of(
        features,
        visibleFeatures(features, filter, const {}),
      );
      expect(counts.hidesAny, isFalse);
    });
  });

  // Changed on 2026-12-04 by S04-31: `showingActivityAndTypeOf` became
  // `showing`, which also sets any year (Q121). The first two tests have no
  // year and expect what they did; the third asserted the year was kept,
  // which S04-31 AC1 replaces.
  group('S03-13 AC5: "Show"', () {
    test("S03-13 AC5: shows the feature's activity and type again, and "
        'keeps the rest', () {
      final filter = MapFilter(
        hiddenActivities: [Activity.supplementalFood, Activity.census],
        hiddenTypes: [MapFeatureType.feeder, MapFeatureType.gate],
      );
      final shown = filter.showing(feeder);
      expect(shown.hiddenActivities, {Activity.census});
      expect(shown.hiddenTypes, {MapFeatureType.gate});
      expect(visibleFeatures([feeder], shown, const {}), [feeder]);
    });

    test('S03-13 AC5: for a feature with no activity, shows "No activity" '
        '(O10)', () {
      final filter = MapFilter(
        hideNoActivity: true,
        hiddenTypes: [MapFeatureType.gate],
      );
      expect(filter.showing(gate), MapFilter.none());
    });

    test('S03-13 AC5, S04-31 AC1: the year is no longer kept: "Show" sets '
        '"Any year" (Q121)', () {
      final filter = MapFilter(
        hiddenActivities: [Activity.supplementalFood],
        year: 2026,
      );
      final shown = filter.showing(feeder);
      expect(shown, MapFilter.none());
      // A new feature has no entries yet; with any year it shows.
      expect(visibleFeatures([feeder], shown, const {}), [feeder]);
    });
  });

  group('S03-13 AC6: the legend', () {
    test('S03-13 AC6: each activity on show in order, "No activity", each '
        'point type on show in order, and the boundary', () {
      final legend = MapLegend.of([
        gate,
        camera,
        route,
        plot,
        feeder,
        water,
      ], hasBoundary: true);
      expect(legend.activities, [
        Activity.supplementalWater,
        Activity.supplementalFood,
        Activity.census,
      ]);
      expect(legend.noActivity, isTrue);
      // Points only: the route and the plot are a line and an area.
      expect(legend.pointTypes, [
        MapFeatureType.feeder,
        MapFeatureType.waterSource,
        MapFeatureType.gameCamera,
        MapFeatureType.gate,
      ]);
      expect(legend.boundary, isTrue);
      expect(legend.isEmpty, isFalse);
    });

    test('S03-13 AC6: only what the filters leave on show', () {
      final features = [feeder, plot, camera, gate];
      final filter = MapFilter(
        hiddenActivities: [Activity.census],
        hideNoActivity: true,
      );
      final legend = MapLegend.of(
        visibleFeatures(features, filter, const {}),
        hasBoundary: false,
      );
      expect(legend.activities, [Activity.supplementalFood]);
      expect(legend.noActivity, isFalse);
      expect(legend.pointTypes, [MapFeatureType.feeder]);
      expect(legend.boundary, isFalse);
    });

    test('S03-13 AC6: nothing on show and no boundary is empty; a boundary '
        'alone is not', () {
      expect(MapLegend.of(const [], hasBoundary: false).isEmpty, isTrue);
      final boundaryOnly = MapLegend.of(const [], hasBoundary: true);
      expect(boundaryOnly.isEmpty, isFalse);
      expect(boundaryOnly, MapLegend(boundary: true));
    });
  });

  group('S03-13 AC7: one source for activity colors', () {
    test('S03-13 AC7: no file in lib/ but activity_colors.dart writes an '
        "activity's color, or the gray for none, as a number", () {
      final colors = {
        for (final activity in [...Activity.values, null])
          activityColor(activity),
      };
      final literals = {
        for (final color in colors)
          color.toRadixString(16).toUpperCase().padLeft(8, '0'),
      };
      final offenders = <String>[];
      for (final file in Directory('lib').listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        if (file.path.endsWith('activity_colors.dart')) continue;
        if (file.path.endsWith('.g.dart')) continue;
        final text = file.readAsStringSync().toUpperCase();
        for (final literal in literals) {
          if (text.contains('0X$literal')) {
            offenders.add('${file.path} $literal');
          }
          // The same color without its alpha, as `Color(0x…)` or `#…`.
          final rgb = literal.substring(2);
          if (text.contains('#$rgb') ||
              RegExp('0X[0-9A-F]{2}$rgb\\b').hasMatch(text)) {
            offenders.add('${file.path} $rgb');
          }
        }
      }
      expect(offenders.toSet(), isEmpty);
    });
  });
}
