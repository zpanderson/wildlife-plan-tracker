// S13-3 (B3): the report map's scene: worked places in their activities'
// colors, the rest gray.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart'
    show areaFillOpacity;
import 'package:wildlife_plan_tracker/core/report/report_map_scene.dart';

import '../../support/report_map_fixtures.dart';

void main() {
  /// Each place's color in the scene of a report with [worked].
  Map<String, int> colorsOf(List<String> worked) {
    final scene = reportMapScene(ranchReport(worked: worked).map!);
    return {
      for (final area in scene.areas) area.featureId!: area.strokeColor,
      for (final line in scene.lines) line.featureId: line.color,
      for (final point in scene.points) point.featureId: point.color,
    };
  }

  test('S13-3: a place an entry of the year is linked to is in its '
      "activity's color, whatever its shape; the rest are gray", () {
    final all = ['gate', 'feeder', 'route', 'plot', 'box'];
    final activities = {
      for (final place in ranchPlaces) place.info.id: place.info.activity,
    };
    expect(activities['feeder'], Activity.supplementalFood);
    for (final worked in [
      <String>[],
      ['route'],
      ['plot', 'box'],
      all,
    ]) {
      expect(colorsOf(worked), {
        for (final id in all)
          id: worked.contains(id)
              ? activityColor(activities[id])
              : noActivityColor,
      });
    }
  });

  test('S13-3: the fill of a gray area is gray too, and the boundary is '
      'drawn', () {
    final scene = reportMapScene(ranchReport(worked: []).map!);
    expect(
      scene.areas.single.fillColor,
      withOpacity(noActivityColor, areaFillOpacity),
    );
    expect(scene.boundary, hasLength(1));
  });
}
