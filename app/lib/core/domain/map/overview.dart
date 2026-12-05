/// The rules of the overview of all properties (S04-12; MAP-14, D29;
/// overview design 4.2, 4.4 and 4.5): which properties are on the map,
/// which share a marker at a zoom, and where the camera starts. Pure, so
/// the overview's screens only show what these decide.
library;

import 'dart:math' as math;

import 'geo_point.dart';
import 'geometry.dart';
import 'inner_point.dart';
import 'tile_math.dart';

/// The zoom for a property's map point (S04-4 AC1): about a mile across on
/// a phone, as suits a point that stands for a whole property. The
/// overview's fit goes no deeper (overview design 4.5).
const propertyZoom = 15.0;

/// An overview marker's box, its disc and its label, in dp (overview
/// design 4.2): markers whose anchors are nearer than this in x share one.
const overviewMarkerWidth = 96.0;

/// An overview marker's box height, in dp: markers whose anchors are
/// nearer than this in y (and than [overviewMarkerWidth] in x) share one.
const overviewMarkerHeight = 56.0;

/// How far below the box centered on its point a marker's box is drawn,
/// in dp (S04-13 AC8): the disc's center is on the point and the label
/// hangs below it, so the drawn box is the grouping's box moved down by
/// half the box's height less half the 32 dp disc. Every marker is moved
/// the same way, so boxes the grouping keeps apart stay apart as drawn.
const overviewMarkerBoxOffset = 12.0;

/// The padding round the overview's fit, in dp, so no marker's box is cut
/// by an edge (overview design 4.5).
const overviewFitPadding = 72.0;

/// The top padding of the overview's fit, in dp, so the markers sit below
/// the status cards at the top left (S04-46 AC1; v0.4.0 observation 79):
/// the cards' bottom edge, [cardsBottom] dp from the map's top (0 with no
/// status card), is taken as the map's top edge, and [overviewFitPadding]
/// is kept below it.
///
/// On a map too short for the cards and the fit, it stops where
/// [overviewMarkerHeight] is still left between it and the bottom padding
/// ([overviewFitPadding]), and it is never less than [overviewFitPadding]:
/// min([cardsBottom] + 72, max(72, [mapHeight] − 72 − 56)).
double overviewFitTopPadding({
  required double cardsBottom,
  required double mapHeight,
}) => math.min(
  cardsBottom + overviewFitPadding,
  math.max(
    overviewFitPadding,
    mapHeight - overviewFitPadding - overviewMarkerHeight,
  ),
);

/// A Web Mercator tile's size, in dp, for the world coordinates the
/// markers are grouped in.
const overviewTileSize = 256.0;

/// A box round Texas (about 25.84 to 36.50°N and 106.65 to 93.51°W,
/// overview design 2), rounded outward to a tenth of a degree: the
/// overview's view with no property placed, and the least it shows with
/// one (overview design 4.5).
final texasBounds = GeoBounds(
  southWest: GeoPoint(25.8, -106.7),
  northEast: GeoPoint(36.6, -93.5),
);

/// One property as the overview reads it: its id and name, and the three
/// stored texts that `propertyMapPoint` reads (D22). The overview's data
/// gives one per row of `propertiesProvider`, in its order.
final class OverviewPropertyInput {
  const OverviewPropertyInput({
    required this.id,
    required this.name,
    this.boundary,
    this.mapPoint,
    this.addressPoint,
  });

  final String id;
  final String name;

  /// `properties.boundary`.
  final String? boundary;

  /// `properties.map_point`.
  final String? mapPoint;

  /// `properties.address_point`.
  final String? addressPoint;
}

/// A property on the overview: at its map [point], which came from
/// [source].
final class PlacedProperty {
  const PlacedProperty({
    required this.id,
    required this.name,
    required this.point,
    required this.source,
  });

  final String id;
  final String name;
  final GeoPoint point;
  final MapPointSource source;

  @override
  bool operator ==(Object other) =>
      other is PlacedProperty &&
      other.id == id &&
      other.name == name &&
      other.point == point &&
      other.source == source;

  @override
  int get hashCode => Object.hash(id, name, point, source);

  @override
  String toString() => 'PlacedProperty($id, $point, ${source.name})';
}

/// Why a property isn't on the overview (overview design 4.4).
enum NotOnMapReason {
  /// No point: none stored and no readable boundary ("Not placed").
  noPoint,

  /// A stored point this version can't read ("Shape can't be shown in this
  /// version"; D16, never rewritten by looking).
  unreadable,
}

/// A property that isn't on the overview, and why.
final class NotOnMapProperty {
  const NotOnMapProperty({
    required this.id,
    required this.name,
    required this.reason,
    this.detail,
  });

  final String id;
  final String name;
  final NotOnMapReason reason;

  /// With [NotOnMapReason.unreadable], why the stored point couldn't be
  /// read (for logs); otherwise null.
  final String? detail;

  @override
  bool operator ==(Object other) =>
      other is NotOnMapProperty &&
      other.id == id &&
      other.name == name &&
      other.reason == reason &&
      other.detail == detail;

  @override
  int get hashCode => Object.hash(id, name, reason, detail);

  @override
  String toString() => 'NotOnMapProperty($id, ${reason.name})';
}

/// The overview's properties split into those on the map and those not,
/// each list in the order given.
final class OverviewPlacement {
  OverviewPlacement({
    required List<PlacedProperty> placed,
    required List<NotOnMapProperty> notOnMap,
  }) : placed = List.unmodifiable(placed),
       notOnMap = List.unmodifiable(notOnMap);

  final List<PlacedProperty> placed;
  final List<NotOnMapProperty> notOnMap;
}

/// [properties] split for the overview (S04-12 AC1; overview design 4.2,
/// 4.4). Each goes through `propertyMapPoint` once, and nothing reads its
/// stored texts a second way: a property with a point, from any source (a
/// boundary's inner point, a placed point or the address's), is placed at
/// it; any other is not on the map, with no point or an unreadable one.
/// The order is kept.
OverviewPlacement placeOverviewProperties(
  Iterable<OverviewPropertyInput> properties,
) {
  final placed = <PlacedProperty>[];
  final notOnMap = <NotOnMapProperty>[];
  for (final property in properties) {
    final reading = propertyMapPoint(
      boundary: property.boundary,
      mapPoint: property.mapPoint,
      addressPoint: property.addressPoint,
    );
    switch (reading) {
      case PropertyMapPoint(:final point?, :final source?):
        placed.add(
          PlacedProperty(
            id: property.id,
            name: property.name,
            point: point,
            source: source,
          ),
        );
      case PropertyMapPoint(:final reason?):
        notOnMap.add(
          NotOnMapProperty(
            id: property.id,
            name: property.name,
            reason: NotOnMapReason.unreadable,
            detail: reason,
          ),
        );
      case _:
        notOnMap.add(
          NotOnMapProperty(
            id: property.id,
            name: property.name,
            reason: NotOnMapReason.noPoint,
          ),
        );
    }
  }
  return OverviewPlacement(placed: placed, notOnMap: notOnMap);
}

/// One marker on the overview: the properties it stands for, its
/// [anchor] first. It is drawn at the anchor's point.
final class OverviewMarker {
  OverviewMarker(List<PlacedProperty> members)
    : assert(members.isNotEmpty),
      members = List.unmodifiable(members);

  /// The properties, the anchor first, then in list order.
  final List<PlacedProperty> members;

  /// The property whose point the marker is drawn at.
  PlacedProperty get anchor => members.first;

  GeoPoint get point => anchor.point;

  /// Every member's id, the anchor's first.
  List<String> get memberIds => [for (final m in members) m.id];

  @override
  String toString() => 'OverviewMarker(${memberIds.join(', ')})';
}

/// [point]'s Web Mercator world position at [zoom], in dp: x from the
/// west edge and y from the north edge, with [overviewTileSize] dp tiles
/// (`tile_math.dart`'s formulas without the floor).
({double x, double y}) overviewWorldPosition(GeoPoint point, double zoom) => (
  x: mercatorX(point.longitude, zoom) * overviewTileSize,
  y: mercatorY(point.latitude, zoom) * overviewTileSize,
);

/// The markers for [placed] at [zoom] (S04-12 AC2; overview design 4.2,
/// D29). In list order, a property joins the first marker whose anchor is
/// nearer than [overviewMarkerWidth] in x and nearer than
/// [overviewMarkerHeight] in y, at [zoom]'s world positions in dp;
/// otherwise it starts a marker and is its anchor.
///
/// So no two markers' boxes (centered alike on their anchors) overlap and
/// every property is in exactly one marker. The same list in the same
/// order at the same zoom gives the same markers. O(n × markers).
List<OverviewMarker> groupOverviewMarkers(
  List<PlacedProperty> placed,
  double zoom,
) {
  final anchors = <({double x, double y})>[];
  final groups = <List<PlacedProperty>>[];
  for (final property in placed) {
    final position = overviewWorldPosition(property.point, zoom);
    var joined = false;
    for (var i = 0; i < anchors.length; i++) {
      final anchor = anchors[i];
      if ((position.x - anchor.x).abs() < overviewMarkerWidth &&
          (position.y - anchor.y).abs() < overviewMarkerHeight) {
        groups[i].add(property);
        joined = true;
        break;
      }
    }
    if (!joined) {
      anchors.add(position);
      groups.add([property]);
    }
  }
  return [for (final group in groups) OverviewMarker(group)];
}

/// Where the overview's camera starts (overview design 4.5). A pure value
/// that the overview screen turns into a camera move.
sealed class OverviewStart {
  const OverviewStart();
}

/// Fit [bounds] with [padding] dp all round, going no deeper than
/// [maxZoom].
final class OverviewFit extends OverviewStart {
  const OverviewFit(
    this.bounds, {
    this.padding = overviewFitPadding,
    this.maxZoom = propertyZoom,
  });

  final GeoBounds bounds;
  final double padding;
  final double maxZoom;

  @override
  bool operator ==(Object other) =>
      other is OverviewFit &&
      other.bounds == bounds &&
      other.padding == padding &&
      other.maxZoom == maxZoom;

  @override
  int get hashCode => Object.hash(bounds, padding, maxZoom);

  @override
  String toString() => 'OverviewFit($bounds, $padding, max $maxZoom)';
}

/// Center on [point] at [zoom].
final class OverviewCenter extends OverviewStart {
  const OverviewCenter(this.point, this.zoom);

  final GeoPoint point;
  final double zoom;

  @override
  bool operator ==(Object other) =>
      other is OverviewCenter && other.point == point && other.zoom == zoom;

  @override
  int get hashCode => Object.hash(point, zoom);

  @override
  String toString() => 'OverviewCenter($point, $zoom)';
}

/// The overview's camera for the placed [points] (S04-12 AC4; overview
/// design 4.5):
/// - none: a fit of [texasBounds];
/// - one: a fit of [texasBounds] stretched to hold it, so the view says
///   where in Texas it is and a point outside Texas still shows;
/// - two or more: a fit of their bounds, no deeper than [propertyZoom];
/// - two or more all at one point: centered on it at [propertyZoom].
///
/// Every fit has [overviewFitPadding] and goes no deeper than
/// [propertyZoom].
OverviewStart overviewStart(Iterable<GeoPoint> points) {
  final list = points.toList();
  if (list.isEmpty) return OverviewFit(texasBounds);
  if (list.length == 1) {
    return OverviewFit(
      GeoBounds.around([
        texasBounds.southWest,
        texasBounds.northEast,
        list.single,
      ]),
    );
  }
  final bounds = GeoBounds.around(list);
  if (bounds.isPoint) return OverviewCenter(bounds.southWest, propertyZoom);
  return OverviewFit(bounds);
}

/// The label under a marker for [count] properties: "3 properties"
/// (overview design, texts).
String propertyCountLabel(int count) =>
    count == 1 ? '1 property' : '$count properties';
