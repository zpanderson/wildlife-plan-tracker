/// The report's map as a [MapScene] (S13-3; D21, D93): what the screen
/// would draw of the year, with the places no entry of the year is linked
/// to in gray.
library;

import '../domain/map/activity_colors.dart';
import '../domain/map/map_filter.dart';
import '../domain/report/report_map.dart';
import '../map/map_scene.dart';

/// [map]'s scene: the worked places in their activities' colors, and the
/// rest in [noActivityColor], each with its own picture.
MapScene reportMapScene(ReportMap map) {
  final scene = buildMapScene(
    [for (final place in map.drawn) place.feature],
    map.boundary,
    MapFilter.none(),
    null,
    choices: map.choices,
  );
  final worked = {
    for (final place in map.drawn)
      if (place.worked) place.feature.id,
  };
  return MapScene(
    boundary: scene.boundary,
    areas: [
      for (final area in scene.areas)
        worked.contains(area.featureId)
            ? area
            : SceneArea(
                featureId: area.featureId,
                parts: area.parts,
                strokeColor: noActivityColor,
                strokeWidth: area.strokeWidth,
                fillColor: withOpacity(noActivityColor, areaFillOpacity),
                dashed: area.dashed,
              ),
    ],
    lines: [
      for (final line in scene.lines)
        worked.contains(line.featureId)
            ? line
            : SceneLine(
                featureId: line.featureId,
                points: line.points,
                color: noActivityColor,
                width: line.width,
              ),
    ],
    points: [
      for (final point in scene.points)
        worked.contains(point.featureId)
            ? point
            : ScenePoint(
                featureId: point.featureId,
                point: point.point,
                type: point.type,
                symbol: point.symbol,
                picture: point.picture,
                color: noActivityColor,
                outlineColor: point.outlineColor,
                outlineWidth: point.outlineWidth,
              ),
    ],
  );
}
