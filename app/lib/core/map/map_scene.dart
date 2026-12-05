// What a map draws (S03-8 AC4; M9, D21): the boundary and the features'
// points, lines and areas, with colors as ARGB numbers and widths in dp.
// Pure Dart with no Flutter or map-package type, so the screens draw it
// through `MapSurface` and the report can draw the same scene.
import 'dart:math' as math;

import '../domain/map/activity_colors.dart';
import '../domain/map/geo_point.dart';
import '../domain/map/geometry.dart';
import '../domain/map/inner_point.dart';
import '../domain/map/map_feature.dart';
import '../domain/map/map_filter.dart';
import '../domain/map/map_symbol.dart';
import '../domain/map/overview.dart';
import '../domain/map/symbol_library.dart';

/// An area's outline width, in dp.
const areaOutlineWidth = 3.0;

/// The selected area's outline width, in dp.
const selectedAreaOutlineWidth = 6.0;

/// An area's fill: its activity's color at this opacity.
const areaFillOpacity = 0.3;

/// A line's width, in dp.
const lineWidth = 4.0;

/// The selected line's width, in dp.
const selectedLineWidth = 7.0;

/// The boundary's outline width, in dp.
const boundaryOutlineWidth = 3.0;

/// A point's disc diameter, in dp; its touch target is at least 48 dp.
const pointDiscDiameter = 32.0;

/// A point's outline width, in dp, and the selected point's.
const pointOutlineWidth = 1.5;
const selectedPointOutlineWidth = 4.0;

/// An outline around a point's disc, so it stands out on imagery.
const pointOutlineColor = 0xFF000000;

/// The selected point's outline.
const selectedPointOutlineColor = 0xFFFFFFFF;

/// An area to draw: a feature's, or the boundary's.
final class SceneArea {
  const SceneArea({
    required this.featureId,
    required this.parts,
    required this.strokeColor,
    required this.strokeWidth,
    required this.fillColor,
    required this.dashed,
    this.selected = false,
  });

  /// The feature's id; null for the boundary.
  final String? featureId;

  /// Each part's outer ring and holes (open rings).
  final List<AreaPart> parts;

  final int strokeColor;
  final double strokeWidth;

  /// ARGB, with 0 for no fill.
  final int fillColor;

  /// Whether the outline is dashed (the boundary).
  final bool dashed;
  final bool selected;

  @override
  String toString() => 'SceneArea(${featureId ?? 'boundary'})';
}

/// A line to draw.
final class SceneLine {
  const SceneLine({
    required this.featureId,
    required this.points,
    required this.color,
    required this.width,
    this.selected = false,
  });

  final String featureId;
  final List<GeoPoint> points;
  final int color;
  final double width;
  final bool selected;

  @override
  String toString() => 'SceneLine($featureId)';
}

/// A point to draw: a disc of [color] showing [picture] in [iconColor].
/// The scene names the point's [symbol] beside its [type], and carries the
/// picture its property shows for it (S04-6 AC5; D24, D26): the surface
/// draws that picture and never chooses one.
final class ScenePoint {
  const ScenePoint({
    required this.featureId,
    required this.point,
    required this.type,
    required this.symbol,
    required this.picture,
    required this.color,
    required this.outlineColor,
    required this.outlineWidth,
    this.iconColor = pointIconColor,
    this.selected = false,
    this.draggable = false,
  });

  final String featureId;
  final GeoPoint point;
  final MapFeatureType type;

  /// `featureSymbol(type, activity)`.
  final MapSymbol symbol;

  /// `choices.pictureFor(symbol)` for the point's property.
  final SymbolPicture picture;
  final int color;
  final int iconColor;
  final int outlineColor;
  final double outlineWidth;
  final bool selected;

  /// Whether the surface lets the point be dragged (S03-10's "Move").
  final bool draggable;

  @override
  String toString() => 'ScenePoint($featureId, ${type.name})';
}

/// A property marker (S04-4 AC3; MAP-14, D25, D29): on a property's own
/// map, where its map point is when it comes from a placed point or the
/// address, drawn above lines and below feature points; on the overview,
/// one per marker, standing for the properties in [memberIds].
///
/// The fields MAP-14 added have defaults that leave a property's own map
/// as v0.3.1 drew it (S04-12 AC6): [memberIds] is the one [propertyId],
/// [label] is null (no label is drawn) and [selected] is false.
final class SceneProperty {
  const SceneProperty({
    required this.propertyId,
    required this.name,
    required this.point,
    required this.approximate,
    this._memberIds,
    this.label,
    this.selected = false,
  });

  /// The property's id; on the overview, the marker's anchor's.
  final String propertyId;
  final String name;
  final GeoPoint point;

  /// Whether [point] is the address's (approximate), not a placed one.
  final bool approximate;

  final List<String>? _memberIds;

  /// The ids of the properties the marker stands for, [propertyId] first.
  List<String> get memberIds => List.unmodifiable(_memberIds ?? [propertyId]);

  /// The text under the marker: the property's name for one, "3
  /// properties" for several (S04-12 AC5); null on a property's own map.
  final String? label;

  /// Whether the marker is selected (its sheet is open on the overview).
  final bool selected;

  @override
  bool operator ==(Object other) =>
      other is SceneProperty &&
      other.propertyId == propertyId &&
      other.name == name &&
      other.point == point &&
      other.approximate == approximate &&
      _sameIds(other.memberIds, memberIds) &&
      other.label == label &&
      other.selected == selected;

  @override
  int get hashCode => Object.hash(
    propertyId,
    name,
    point,
    approximate,
    Object.hashAll(memberIds),
    label,
    selected,
  );

  @override
  String toString() =>
      'SceneProperty($propertyId, $point, approximate: $approximate'
      '${memberIds.length > 1 ? ', members: ${memberIds.join(', ')}' : ''}'
      '${label == null ? '' : ', label: $label'}'
      '${selected ? ', selected' : ''})';
}

bool _sameIds(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// A line drawn for reference above the imagery and under everything
/// else, which takes no taps (overview design 4.6, 10.6): the outline of
/// Texas on the overview. Each ring is drawn as one line through its points
/// in order, in the line's [color] and [width]; a closed ring repeats its
/// first point at its end, and an open border is a run like any other.
final class SceneReferenceLine {
  SceneReferenceLine({
    required this.id,
    required List<List<GeoPoint>> rings,
    this.color = referenceLineColor,
    this.width = referenceLineWidth,
  }) : rings = List.unmodifiable([
         for (final ring in rings) List<GeoPoint>.unmodifiable(ring),
       ]);

  /// The line's permanent id in its data file (for example `texas`).
  final String id;
  final List<List<GeoPoint>> rings;

  /// ARGB, opaque (D32; S04-17 AC4).
  final int color;

  /// In dp.
  final double width;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SceneReferenceLine ||
        other.id != id ||
        other.color != color ||
        other.width != width ||
        other.rings.length != rings.length) {
      return false;
    }
    for (var i = 0; i < rings.length; i++) {
      final a = rings[i];
      final b = other.rings[i];
      if (a.length != b.length) return false;
      for (var j = 0; j < a.length; j++) {
        if (a[j] != b[j]) return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(id, color, width, rings.length);

  @override
  String toString() => 'SceneReferenceLine($id, ${rings.length} rings)';
}

/// A name drawn with the reference lines (S04-45 AC8; D33): a county's
/// name, centered on [point], which the names' rule chose
/// (`placeCountyNames`). Renderers draw it there as it is: they never
/// place, move or drop a name. It takes no taps and isn't read by a screen
/// reader.
final class SceneReferenceLabel {
  const SceneReferenceLabel({required this.text, required this.point});

  final String text;

  /// Where the text's center is drawn.
  final GeoPoint point;

  @override
  bool operator ==(Object other) =>
      other is SceneReferenceLabel &&
      other.text == text &&
      other.point == point;

  @override
  int get hashCode => Object.hash(text, point);

  @override
  String toString() => 'SceneReferenceLabel($text, $point)';
}

/// A reference line's color unless it has its own: opaque white (S04-17
/// AC4, D32; it replaces S04-13 AC5's white at 60%).
const referenceLineColor = 0xFFFFFFFF;

/// A reference line's width unless it has its own, in dp (S04-13 AC5).
const referenceLineWidth = 1.5;

/// The property marker's disc: white, so it is no activity's color.
const propertyMarkerColor = 0xFFFFFFFF;

/// A vertex handle of the shape being edited (S03-11): a 20 dp dot in a
/// 48 dp target that the surface lets the user drag.
final class SceneHandle {
  const SceneHandle({
    required this.featureId,
    required this.index,
    required this.point,
  });

  final String featureId;
  final int index;
  final GeoPoint point;
}

/// The id the handles of a shape being drawn carry (S03-11): it isn't a
/// feature yet.
const sketchId = 'sketch';

/// The id the boundary's handles carry while it is edited (S03-12).
const boundaryId = 'boundary';

/// A shape being drawn or edited (S03-11 AC1, AC6; S03-12): its own layer
/// over the features, redrawn as points are added or a handle moves while
/// the layers under it stay as they are (map design 3.7). An open line, or
/// a ring closed back to its first point.
final class SceneSketch {
  SceneSketch({
    required List<GeoPoint> points,
    required this.closed,
    required this.strokeColor,
    required this.strokeWidth,
    this.fillColor = 0,
    this.dashed = false,
  }) : points = List.unmodifiable(points);

  final List<GeoPoint> points;
  final bool closed;
  final int strokeColor;
  final double strokeWidth;

  /// ARGB, with 0 for no fill.
  final int fillColor;
  final bool dashed;

  @override
  String toString() => 'SceneSketch(${points.length} points, closed: $closed)';
}

/// A new line or area's outline while it is drawn: white, which shows on
/// imagery and is no activity's color (section 1).
const sketchStrokeColor = 0xFFFFFFFF;

/// A new area's fill while it is drawn.
const sketchFillColor = 0x33FFFFFF;

/// Everything a map draws, bottom to top: [reference], [referenceLabels],
/// [boundary], [areas], [lines], [properties], [points], [sketch],
/// [handles], and then [myLocation].
final class MapScene {
  MapScene({
    List<SceneReferenceLine> reference = const [],
    List<SceneReferenceLabel> referenceLabels = const [],
    List<SceneArea> boundary = const [],
    List<SceneArea> areas = const [],
    List<SceneLine> lines = const [],
    List<SceneProperty> properties = const [],
    List<ScenePoint> points = const [],
    List<SceneHandle> handles = const [],
    this.sketch,
    this.myLocation,
  }) : reference = List.unmodifiable(reference),
       referenceLabels = List.unmodifiable(referenceLabels),
       boundary = List.unmodifiable(boundary),
       areas = List.unmodifiable(areas),
       lines = List.unmodifiable(lines),
       properties = List.unmodifiable(properties),
       points = List.unmodifiable(points),
       handles = List.unmodifiable(handles);

  /// A scene sharing lists that are already unmodifiable, so a surface can
  /// tell by identity which layers are unchanged.
  MapScene._shared({
    required this.reference,
    required this.referenceLabels,
    required this.boundary,
    required this.areas,
    required this.lines,
    required this.properties,
    required this.points,
    required this.handles,
    required this.sketch,
    required this.myLocation,
  });

  /// An empty scene.
  static final empty = MapScene();

  /// Reference lines (the outline of Texas on the overview, S04-12 AC5,
  /// S04-17 AC5, and the county lines with the option on, S04-45 AC3):
  /// above the imagery and under everything else, taking no
  /// taps. Empty on a property's own map. A surface keeps its line layer
  /// while these are the same objects in the same order (S04-17 AC7).
  final List<SceneReferenceLine> reference;

  /// Names drawn with [reference] (the counties' names on the overview,
  /// S04-45 AC8): above the reference lines and under everything else,
  /// taking no taps and left out of the screen reader's tree. Empty by
  /// default, and on a property's own map.
  final List<SceneReferenceLabel> referenceLabels;

  /// The boundary, a white dashed outline with no fill, under everything
  /// but [reference].
  final List<SceneArea> boundary;

  /// Feature areas, largest first; the selected one last.
  final List<SceneArea> areas;

  /// Feature lines; the selected one last.
  final List<SceneLine> lines;

  /// On a property's own map, its marker when its map point is placed or
  /// the address's (S04-4 AC3); none when it comes from the boundary. On
  /// the overview, one per marker, the selected one last (S04-12 AC5).
  final List<SceneProperty> properties;

  /// Feature points; the selected one last.
  final List<ScenePoint> points;

  /// Vertex handles of a shape being drawn or edited.
  final List<SceneHandle> handles;

  /// The shape being drawn or edited (S03-11), over the features.
  final SceneSketch? sketch;

  /// "Go to my location"'s dot (S03-8 AC9); it doesn't follow the phone.
  final GeoPoint? myLocation;

  /// This scene with [myLocation] set to [location]. The other layers are
  /// the same lists.
  MapScene withMyLocation(GeoPoint? location) => MapScene._shared(
    reference: reference,
    referenceLabels: referenceLabels,
    boundary: boundary,
    areas: areas,
    lines: lines,
    properties: properties,
    points: points,
    handles: handles,
    sketch: sketch,
    myLocation: location,
  );

  /// This scene with [point] in place of its feature's point, drawn last
  /// (on top): S03-10's "Move", where the point is draggable and follows
  /// the finger.
  MapScene withMovingPoint(ScenePoint point) => MapScene(
    reference: reference,
    referenceLabels: referenceLabels,
    boundary: boundary,
    areas: areas,
    lines: lines,
    properties: properties,
    points: [
      for (final p in points)
        if (p.featureId != point.featureId) p,
      point,
    ],
    handles: handles,
    sketch: sketch,
    myLocation: myLocation,
  );

  /// This scene without feature [featureId] (when given) and, with
  /// [withoutBoundary], without the boundary: the shape being edited is
  /// drawn as the sketch instead (S03-11 AC6, S03-12 AC6). Lists that lose
  /// nothing are kept as they are.
  MapScene hiding({String? featureId, bool withoutBoundary = false}) {
    List<T> drop<T>(List<T> list, String? Function(T) id) =>
        featureId == null || !list.any((e) => id(e) == featureId)
        ? list
        : List.unmodifiable([
            for (final e in list)
              if (id(e) != featureId) e,
          ]);
    return MapScene._shared(
      reference: reference,
      referenceLabels: referenceLabels,
      boundary: withoutBoundary ? const [] : boundary,
      areas: drop(areas, (a) => a.featureId),
      lines: drop(lines, (l) => l.featureId),
      properties: properties,
      points: drop(points, (p) => p.featureId),
      handles: handles,
      sketch: sketch,
      myLocation: myLocation,
    );
  }

  /// This scene with [sketch] and its [handles] over everything else. The
  /// other layers are the same lists, so they aren't drawn again while a
  /// handle moves (map design 3.7).
  MapScene withSketch(SceneSketch? sketch, List<SceneHandle> handles) =>
      MapScene._shared(
        reference: reference,
        referenceLabels: referenceLabels,
        boundary: boundary,
        areas: areas,
        lines: lines,
        properties: properties,
        points: points,
        handles: List.unmodifiable(handles),
        sketch: sketch,
        myLocation: myLocation,
      );

  /// Every feature id in the scene, in drawing order.
  Iterable<String> get featureIds sync* {
    for (final area in areas) {
      yield area.featureId!;
    }
    for (final line in lines) {
      yield line.featureId;
    }
    for (final point in points) {
      yield point.featureId;
    }
  }
}

/// The scene for [features] under [filter] (S03-8 AC4):
/// - areas in their activity's color, a 3 dp outline and a 30% fill,
///   largest first, so a small area inside a large one is on top;
/// - lines 4 dp wide in their activity's color;
/// - points named by type and symbol, on a disc of their activity's
///   color, each with the picture [choices] give its symbol (S04-6 AC5);
/// - gray for a feature with no activity (O10);
/// - [boundary] as a white dashed outline with no fill, under everything;
/// - no feature the filter hides, and none with no shape (S03-6 AC11,
///   AC2), using [entryYearsByFeature] for the year filter;
/// - the feature [selection] last in its list, with a wider outline;
/// - the property's marker, [properties] (S04-4 AC3), above lines and
///   below points; the filters never hide it.
MapScene buildMapScene(
  Iterable<MapFeatureInfo> features,
  AreaGeometry? boundary,
  MapFilter filter,
  String? selection, {
  Map<String, Set<int>> entryYearsByFeature = const {},
  List<SceneProperty> properties = const [],
  required SymbolChoices choices,
}) {
  final shown = visibleFeatures(features, filter, entryYearsByFeature);
  final areas = <(double, SceneArea)>[];
  final lines = <SceneLine>[];
  final points = <ScenePoint>[];
  SceneArea? selectedArea;
  SceneLine? selectedLine;
  ScenePoint? selectedPoint;
  for (final feature in shown) {
    final selected = feature.id == selection;
    final color = activityColor(feature.activity);
    switch (feature.geometry) {
      case final AreaGeometry area:
        final scene = SceneArea(
          featureId: feature.id,
          parts: area.parts,
          strokeColor: color,
          strokeWidth: selected ? selectedAreaOutlineWidth : areaOutlineWidth,
          fillColor: withOpacity(color, areaFillOpacity),
          dashed: false,
          selected: selected,
        );
        if (selected) {
          selectedArea = scene;
        } else {
          areas.add((_drawnSize(area), scene));
        }
      case final LineGeometry line:
        final scene = SceneLine(
          featureId: feature.id,
          points: line.points,
          color: color,
          width: selected ? selectedLineWidth : lineWidth,
          selected: selected,
        );
        if (selected) {
          selectedLine = scene;
        } else {
          lines.add(scene);
        }
      case final PointGeometry point:
        final symbol = featureSymbol(feature.type, feature.activity);
        final scene = ScenePoint(
          featureId: feature.id,
          point: point.point,
          type: feature.type,
          symbol: symbol,
          picture: choices.pictureFor(symbol),
          color: color,
          outlineColor: selected
              ? selectedPointOutlineColor
              : pointOutlineColor,
          outlineWidth: selected
              ? selectedPointOutlineWidth
              : pointOutlineWidth,
          selected: selected,
        );
        if (selected) {
          selectedPoint = scene;
        } else {
          points.add(scene);
        }
      case null:
        break;
    }
  }
  // Largest first; a stable sort keeps equal sizes in feature order.
  final ordered =
      [for (var i = 0; i < areas.length; i++) (areas[i].$1, i, areas[i].$2)]
        ..sort((a, b) {
          final bySize = b.$1.compareTo(a.$1);
          return bySize != 0 ? bySize : a.$2.compareTo(b.$2);
        });
  return MapScene(
    boundary: [
      if (boundary != null)
        SceneArea(
          featureId: null,
          parts: boundary.parts,
          strokeColor: boundaryColor,
          strokeWidth: boundaryOutlineWidth,
          fillColor: 0,
          dashed: true,
        ),
    ],
    areas: [for (final (_, _, area) in ordered) area, ?selectedArea],
    lines: [...lines, ?selectedLine],
    properties: properties,
    points: [...points, ?selectedPoint],
  );
}

/// The overview's scene (S04-12 AC5; MAP-14, D29, overview design 4.2):
/// - one [SceneProperty] per marker in [markers], with its anchor's id as
///   `propertyId`, every member's id in `memberIds` (the anchor first),
///   and its `label`: the property's name for one, "3 properties" for
///   several;
/// - `selected` on the marker whose members include [selection], drawn
///   last;
/// - [reference] as the reference lines, and [referenceLabels] as their
///   names (S04-45);
/// - no boundary, feature, point, sketch, handle or position.
///
/// Renderers draw it as it is: they never group and never make a label.
MapScene buildOverviewScene(
  List<OverviewMarker> markers, {
  String? selection,
  List<SceneReferenceLine> reference = const [],
  List<SceneReferenceLabel> referenceLabels = const [],
}) {
  final properties = <SceneProperty>[];
  SceneProperty? selected;
  for (final marker in markers) {
    final anchor = marker.anchor;
    final memberIds = marker.memberIds;
    final isSelected = selection != null && memberIds.contains(selection);
    final scene = SceneProperty(
      propertyId: anchor.id,
      name: anchor.name,
      point: anchor.point,
      approximate: anchor.source == MapPointSource.address,
      memberIds: memberIds,
      label: memberIds.length == 1
          ? anchor.name
          : propertyCountLabel(memberIds.length),
      selected: isSelected,
    );
    if (isSelected && selected == null) {
      selected = scene;
    } else {
      properties.add(scene);
    }
  }
  return MapScene(
    reference: reference,
    referenceLabels: referenceLabels,
    properties: [...properties, ?selected],
  );
}

/// How large [area] looks, for ordering only: the outer rings' shoelace
/// area in a plane scaled by the cosine of the middle latitude. Unlike
/// `areaAcres`, it gives a size for a shape that can't be measured, such as
/// one whose edges cross.
double _drawnSize(AreaGeometry area) {
  final bounds = boundsOf(area);
  final midLatitude =
      (bounds.southWest.latitude + bounds.northEast.latitude) / 2;
  final xScale = math.cos(midLatitude * math.pi / 180);
  var size = 0.0;
  for (final part in area.parts) {
    final ring = part.outer;
    // Relative to the first point, so large coordinates don't cancel.
    final origin = ring.first;
    double x(GeoPoint p) => (p.longitudeE6 - origin.longitudeE6) * xScale;
    double y(GeoPoint p) => (p.latitudeE6 - origin.latitudeE6).toDouble();
    var sum = 0.0;
    for (var i = 0; i < ring.length; i++) {
      final a = ring[i];
      final b = ring[(i + 1) % ring.length];
      sum += x(a) * y(b) - x(b) * y(a);
    }
    size += sum.abs() / 2;
  }
  return size;
}
