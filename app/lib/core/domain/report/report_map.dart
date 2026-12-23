/// The report's map page (S13-3; RPT-6, D93; map-work.md 4.6): what the
/// year's map holds, and where each part of it goes on the page. Pure: the
/// renderer in `core/report/pdf/` draws what [layoutMapPage] placed, over
/// the scene `reportMapScene` builds from the same [ReportMap] (D21, D52).
library;

import 'dart:math' as math;

import '../map/geo_point.dart';
import '../map/geometry.dart';
import '../map/inner_point.dart';
import '../map/map_feature.dart';
import '../map/map_fit.dart';
import '../map/map_symbol.dart';
import '../map/symbol_library.dart';
import '../map/tile_math.dart';
import 'font_metrics.dart';

/// The map's width on the page, in points: the sections' width on Letter.
const mapPageWidth = 504.0;

/// The least and most its height may be: the property's own shape decides
/// between them, and the most leaves room for the title and what is under
/// the map.
const mapPageMinHeight = 300.0;
const mapPageMaxHeight = 470.0;

/// The clear space around the property: room for a place at its edge, with
/// its number.
const mapPagePadding = 30.0;

/// The closest a map page looks: about 850 ft across. A property smaller
/// than that, or a lone place, isn't enlarged further.
const mapPageMaxZoom = 18.0;

/// A place's disc, the ring round one worked in the year, and its picture,
/// in points.
const mapDiscRadius = 8.0;
const mapRingRadius = 11.0;
const mapPictureSize = 12.0;

/// A place's number: bold, on a white box beside its disc, large enough to
/// read on a black and white print.
const mapNumberSize = 9.0;
const mapNumberHeight = 12.0;
const mapNumberMargin = 2.5;

/// The longest the scale bar is.
const mapScaleBarMaxLength = 120.0;

/// One place of the year's map.
final class ReportMapPlace {
  const ReportMapPlace({
    required this.feature,
    required this.worked,
    required this.point,
    required this.number,
  });

  /// The place, as it last was in the year (D37).
  final MapFeatureInfo feature;

  /// Whether an entry of the year is linked to it.
  final bool worked;

  /// Where its picture and number go; null when this version can't read
  /// its shape (D16): it is listed, not drawn.
  final GeoPoint? point;

  /// Its number on the map and in the list, from 1; null when not drawn.
  final int? number;

  @override
  String toString() => 'ReportMapPlace($number, ${feature.name})';
}

/// The year's map, as the report draws it.
final class ReportMap {
  ReportMap._({
    required this.year,
    required this.boundary,
    required this.fit,
    required this.bounds,
    required Iterable<ReportMapPlace> places,
    required this.choices,
  }) : places = List.unmodifiable(places);

  final int year;

  /// The year's boundary, or null with none this version can read.
  final AreaGeometry? boundary;

  /// The whole map's place on the page.
  final MapFit fit;

  /// Around everything drawn.
  final GeoBounds bounds;

  /// Every place that was there in the year: those drawn by number, then
  /// those whose shape can't be read, by name.
  final List<ReportMapPlace> places;

  /// The property's own pictures (D26).
  final SymbolChoices choices;

  /// The places drawn, by number.
  Iterable<ReportMapPlace> get drawn => places.where((p) => p.number != null);

  SymbolPicture pictureOf(ReportMapPlace place) => choices.pictureFor(
    featureSymbol(place.feature.type, place.feature.activity),
  );
}

/// The year's map from its [boundary] and its [features], each as the year
/// draws it (`boundaryIn`, `featuresIn`; D37), with [workedIds] the places
/// the year's entries are linked to. Null when there is nothing to draw
/// (D52).
///
/// Places are numbered as the page is read, in rows from the north, west to
/// east, so a number is near its neighbors and is quick to find.
ReportMap? reportMapOf({
  required int year,
  required AreaGeometry? boundary,
  required Iterable<MapFeatureInfo> features,
  required Set<String> workedIds,
  required SymbolChoices choices,
}) {
  final drawn = [
    for (final feature in features)
      if (feature.geometry != null) feature,
  ];
  if (boundary == null && drawn.isEmpty) return null;
  final bounds = GeoBounds.around([
    ...?boundary?.allPoints,
    for (final feature in drawn) ...feature.geometry!.allPoints,
  ]);
  final inner = mapPageWidth - 2 * mapPagePadding;
  final fit = fitBounds(
    bounds,
    width: mapPageWidth,
    height: (heightForWidth(bounds) * inner + 2 * mapPagePadding).clamp(
      mapPageMinHeight,
      mapPageMaxHeight,
    ),
    padding: mapPagePadding,
    maxZoom: mapPageMaxZoom,
  );

  const rowHeight = 3 * mapDiscRadius;
  final placed = [
    for (final feature in drawn)
      if (markerPoint(feature.geometry!) case final point)
        (feature: feature, point: point, at: fit.project(point)),
  ];
  int rowOf((double, double) at) => at.$2 ~/ rowHeight;
  placed.sort((a, b) {
    final byRow = rowOf(a.at).compareTo(rowOf(b.at));
    if (byRow != 0) return byRow;
    final byX = a.at.$1.compareTo(b.at.$1);
    return byX != 0 ? byX : _byName(a.feature, b.feature);
  });
  final unread = [
    for (final feature in features)
      if (feature.geometry == null) feature,
  ]..sort(_byName);
  return ReportMap._(
    year: year,
    boundary: boundary,
    fit: fit,
    bounds: bounds,
    choices: choices,
    places: [
      for (final (index, place) in placed.indexed)
        ReportMapPlace(
          feature: place.feature,
          worked: workedIds.contains(place.feature.id),
          point: place.point,
          number: index + 1,
        ),
      for (final feature in unread)
        ReportMapPlace(
          feature: feature,
          worked: workedIds.contains(feature.id),
          point: null,
          number: null,
        ),
    ],
  );
}

int _byName(MapFeatureInfo a, MapFeatureInfo b) {
  final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
  return byName != 0 ? byName : a.id.compareTo(b.id);
}

/// Where a place's picture and number go: a point itself, halfway along a
/// line, or inside an area (its box's center when it can't be measured).
GeoPoint markerPoint(Geometry geometry) => switch (geometry) {
  PointGeometry(:final point) => point,
  LineGeometry(:final points) => _halfway(points),
  final AreaGeometry area => areaInnerPoint(area) ?? _centerOf(boundsOf(area)),
};

GeoPoint _centerOf(GeoBounds bounds) => GeoPoint(
  (bounds.southWest.latitude + bounds.northEast.latitude) / 2,
  (bounds.southWest.longitude + bounds.northEast.longitude) / 2,
);

GeoPoint _halfway(List<GeoPoint> points) {
  final lengths = [
    for (var i = 1; i < points.length; i++)
      lengthMeters(LineGeometry([points[i - 1], points[i]])),
  ];
  var left = lengths.fold(0.0, (sum, length) => sum + length) / 2;
  for (final (i, length) in lengths.indexed) {
    if (left <= length && length > 0) {
      final a = points[i];
      final b = points[i + 1];
      final t = left / length;
      return GeoPoint(
        a.latitude + (b.latitude - a.latitude) * t,
        a.longitude + (b.longitude - a.longitude) * t,
      );
    }
    left -= length;
  }
  return points.first;
}

// ----------------------------------------------------------------- imagery

/// The imagery layer the page may be drawn on, as plain values, and which
/// of its tiles this phone has.
final class MapImagery {
  MapImagery({
    required this.attribution,
    required this.minZoom,
    required this.maxNativeZoom,
    required this.tileSize,
    Iterable<TileId> onPhone = const [],
  }) : onPhone = Set.unmodifiable(onPhone);

  /// The credit the layer's file gives (D39).
  final String attribution;
  final int minZoom;
  final int maxNativeZoom;
  final int tileSize;
  final Set<TileId> onPhone;

  int _zoomFor(ReportMap map) => pageTileZoom(
    map.fit,
    minZoom: minZoom,
    maxNativeZoom: maxNativeZoom,
    tileSize: tileSize,
  );

  /// The tiles that fill [map]'s page: what a build fetches.
  List<TileId> tilesFor(ReportMap map) =>
      tilesTouching(map.fit, _wholePage(map), _zoomFor(map));

  /// Those under the property itself, which the page can't do without.
  List<TileId> neededFor(ReportMap map) => tilesTouching(
    map.fit,
    map.fit.boxOf(map.bounds).intersect(_wholePage(map)),
    _zoomFor(map),
  );
}

MapBox _wholePage(ReportMap map) => MapBox(0, 0, map.fit.width, map.fit.height);

// ---------------------------------------------------------------- the page

/// A tile of the page's imagery and where it goes.
typedef PlacedTile = ({TileId tile, MapBox box});

/// A place's disc, centered at ([x], [y]), and the box its number is in.
final class MapMarker {
  const MapMarker({
    required this.place,
    required this.x,
    required this.y,
    required this.numberBox,
  });

  final ReportMapPlace place;
  final double x;
  final double y;
  final MapBox numberBox;

  String get number => '${place.number}';
}

/// The map page, placed: in points from the map's top left.
final class MapPage {
  MapPage._({
    required this.map,
    required this.frame,
    required Iterable<PlacedTile> tiles,
    required this.credit,
    required Iterable<MapMarker> markers,
    required this.scaleBar,
  }) : tiles = List.unmodifiable(tiles),
       markers = List.unmodifiable(markers);

  final ReportMap map;

  /// The part of the map that is drawn: all of it, or, when this phone has
  /// only the tiles under the property, as far as they reach.
  final MapBox frame;

  /// The imagery, or none for a plain ground.
  final List<PlacedTile> tiles;

  /// The imagery's credit, printed under it; null on a plain ground.
  final String? credit;

  final List<MapMarker> markers;
  final MapScaleBar scaleBar;

  bool get hasImagery => tiles.isNotEmpty;
}

/// Places [map] on the page, with its numbers set in [numberFont].
///
/// It has imagery only when no part of it would be bare (D93): with every
/// tile of the page on the phone the whole map is on imagery; with every
/// tile under the property, which is what "Save imagery for offline use"
/// keeps, the map ends where they do. With any of those missing, or no
/// [imagery], it is on a plain ground.
MapPage layoutMapPage(
  ReportMap map, {
  required FontMetrics numberFont,
  MapImagery? imagery,
}) {
  final fit = map.fit;
  var frame = _wholePage(map);
  var tiles = const <PlacedTile>[];
  List<PlacedTile> placed(List<TileId> ids) => [
    for (final id in ids) (tile: id, box: tileBox(fit, id)),
  ];
  if (imagery != null) {
    final all = imagery.tilesFor(map);
    final needed = imagery.neededFor(map);
    if (all.every(imagery.onPhone.contains)) {
      tiles = placed(all);
    } else if (needed.every(imagery.onPhone.contains)) {
      tiles = placed(needed);
      // Row by row, so the first and last are the block's corners.
      final first = tiles.first.box;
      final last = tiles.last.box;
      frame = frame.intersect(
        MapBox(first.left, first.top, last.right, last.bottom),
      );
    }
  }
  return MapPage._(
    map: map,
    frame: frame,
    tiles: tiles,
    credit: tiles.isEmpty ? null : imagery!.attribution,
    markers: _placeNumbers(map, frame, numberFont),
    scaleBar: scaleBarFor(fit, mapScaleBarMaxLength),
  );
}

/// Each place's disc, and its number beside it where it covers least of the
/// discs and the numbers placed before it: on its right when that is clear.
List<MapMarker> _placeNumbers(ReportMap map, MapBox frame, FontMetrics font) {
  final centers = [
    for (final place in map.drawn)
      (place: place, at: map.fit.project(place.point!)),
  ];
  final discs = [
    for (final (:place, :at) in centers)
      if (place.worked ? mapRingRadius : mapDiscRadius case final r)
        MapBox(at.$1 - r, at.$2 - r, at.$1 + r, at.$2 + r),
  ];
  final numbers = <MapBox>[];
  final markers = <MapMarker>[];
  for (final (index, (:place, :at)) in centers.indexed) {
    final (x, y) = at;
    final disc = discs[index];
    final width =
        font.width('${place.number}', mapNumberSize) + 2 * mapNumberMargin;
    final middle = y - mapNumberHeight / 2;
    MapBox numberAt(double left, double top) =>
        MapBox(left, top, left + width, top + mapNumberHeight);
    final choices = [
      numberAt(disc.right, middle),
      numberAt(disc.left - width, middle),
      numberAt(x - width / 2, disc.top - mapNumberHeight),
      numberAt(x - width / 2, disc.bottom),
      numberAt(disc.right - 2, disc.top - mapNumberHeight + 2),
      numberAt(disc.right - 2, disc.bottom - 2),
      numberAt(disc.left - width + 2, disc.top - mapNumberHeight + 2),
      numberAt(disc.left - width + 2, disc.bottom - 2),
    ];
    double cost(MapBox box) {
      var covered = box.width * box.height - box.overlap(frame);
      for (final (other, disc) in discs.indexed) {
        if (other != index) covered += box.overlap(disc);
      }
      // A number under another number is lost, so it costs more.
      for (final number in numbers) {
        covered += 4 * box.overlap(number);
      }
      return covered;
    }

    var best = choices.first;
    var least = double.infinity;
    for (final choice in choices) {
      final covered = cost(choice);
      if (covered < math.max(0, least - 0.01)) {
        best = choice;
        least = covered;
      }
    }
    numbers.add(best);
    markers.add(MapMarker(place: place, x: x, y: y, numberBox: best));
  }
  return markers;
}
